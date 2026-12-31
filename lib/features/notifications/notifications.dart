import '../account/domain/order_presentation.dart' show OrderPresenter;
import '../../core/theme/app_palette.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_paths.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/platform/home_surfaces.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/digits.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/motion/stagger_in.dart';
import '../../shared/navigation/nav_model.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/back_header.dart';
import '../../app/router/routes.dart';
import '../account/bloc/recalls_controller.dart';
import '../auth/bloc/auth_bloc.dart';
import '../home/presentation/widgets/home_bits.dart' show RiyalText;
import '../settings/bloc/locale_cubit.dart';
import '../settings/data/app_preferences.dart';
import '../../shared/widgets/chat_bubble_icon.dart';
import 'presentation/notification_kind.dart';
import 'presentation/notifications_wide.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';
import '../../shared/icons/hj_icons.dart';

/// One stored notification — the old app's model: bilingual title/body +
/// route, persisted locally (get_storage there, SharedPreferences here).
final class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    this.titleAr,
    this.titleEn,
    this.bodyAr,
    this.bodyEn,
    this.route,
    required this.date,
  });

  final String id;
  final String? titleAr;
  final String? titleEn;
  final String? bodyAr;
  final String? bodyEn;
  final String? route;
  final DateTime date;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String body(String lang) =>
      (lang == 'ar' ? bodyAr : bodyEn) ?? bodyEn ?? bodyAr ?? '';

  Map<String, dynamic> toJson() => {
    'id': id,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'bodyAr': bodyAr,
    'bodyEn': bodyEn,
    'route': route,
    'date': date.toIso8601String(),
  };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id']?.toString() ?? '',
    titleAr: j['titleAr']?.toString(),
    titleEn: j['titleEn']?.toString(),
    bodyAr: j['bodyAr']?.toString(),
    bodyEn: j['bodyEn']?.toString(),
    route: j['route']?.toString(),
    date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now(),
  );

  factory AppNotification.fromMessage(RemoteMessage m) => AppNotification(
    id: m.messageId ?? DateTime.now().microsecondsSinceEpoch.toString(),
    titleAr: m.data['titleAr'] ?? m.notification?.title,
    titleEn: m.data['titleEn'] ?? m.notification?.title,
    bodyAr: m.data['bodyAr'] ?? m.notification?.body,
    bodyEn: m.data['bodyEn'] ?? m.notification?.body,
    route: PushService.resolveRoute(m.data),
    date: DateTime.now(),
  );

  @override
  List<Object?> get props => [id];
}

/// Local notification inbox + unread badge. App-lifetime singleton.
final class NotificationsCubit extends Cubit<(List<AppNotification>, int)> {
  NotificationsCubit(this._prefs) : super((const [], 0)) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'app_notifications';
  static const _unreadKey = 'app_notifications_unread';

  void _load() {
    final raw = _prefs.getString(_key);
    final unread = _prefs.getInt(_unreadKey) ?? 0;
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
      emit((list, unread));
    } catch (_) {}
  }

  Future<void> add(AppNotification n) async {
    final list = [n, ...state.$1].take(100).toList();
    final unread = state.$2 + 1;
    emit((list, unread));
    await _prefs.setString(
      _key,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
    await _prefs.setInt(_unreadKey, unread);
  }

  static const _seenKey = 'app_notifications_seen_at';

  /// When the inbox was opened before the current visit: items newer than
  /// this are this visit's unread ones (mockup Notifications: a brand dot
  /// on the new rows only). Null until the inbox was opened once.
  DateTime? get previousVisit => _previousVisit;
  DateTime? _previousVisit;

  static const _viewedKey = 'app_notifications_viewed';

  /// Inbox row ids the user has actually viewed (row shown on screen or
  /// opened). Persisted, newest last, capped.
  late final List<String> _viewed = [...?_prefs.getStringList(_viewedKey)];

  /// [_viewed] as it was when the current visit started: a row viewed
  /// during this visit keeps its "new" dot until the user comes back.
  Set<String> _viewedBefore = const {};

  /// The inbox page opened. Unlike [markAllRead] this clears nothing —
  /// opening the list is not reading it; each row is marked by
  /// [markViewed] once it was really in view.
  void beginVisit() {
    final ms = _prefs.getInt(_seenKey);
    _previousVisit = ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms);
    _viewedBefore = {..._viewed};
  }

  /// Whether row [id] (dated [date]) shows as new in this visit.
  bool isUnread(String id, DateTime? date, DateTime now) =>
      !_viewedBefore.contains(id) &&
      notificationIsUnread(date, _previousVisit, now);

  /// Row [id] was viewed (scrolled into view or opened). Lowers the badge
  /// by one when the row was still unread; idempotent.
  /// [push]: a row of the device push inbox — each one was counted in
  /// the badge when it arrived ([add]), so viewing it lowers the badge.
  Future<void> markViewed(
    String id, {
    DateTime? date,
    DateTime? now,
    bool push = false,
  }) async {
    if (id.isEmpty || _viewed.contains(id)) return;
    final wasUnread =
        push ||
        notificationIsUnread(date, _previousVisit, now ?? DateTime.now());
    _viewed.add(id);
    if (_viewed.length > 500) _viewed.removeRange(0, _viewed.length - 500);
    if (wasUnread && state.$2 > 0) {
      emit((state.$1, state.$2 - 1));
      await _prefs.setInt(_unreadKey, state.$2);
    }
    await _prefs.setStringList(_viewedKey, _viewed);
  }

  /// Whether row [id] was viewed at any time (this visit included).
  bool wasViewed(String id) => _viewed.contains(id);

  /// Whether device push [id] was unviewed when this visit started (its
  /// dot stays for the visit, like the inbox rows).
  bool isNewPush(String id) => !_viewedBefore.contains(id);

  /// Every new row of the inbox has now been viewed: the badge (a count of
  /// pushes, which can exceed the inbox rows) clears.
  Future<void> clearBadge() async {
    if (state.$2 == 0) return;
    emit((state.$1, 0));
    await _prefs.setInt(_unreadKey, 0);
  }

  /// Everything read at once (explicit action only — never on open).
  Future<void> markAllRead({DateTime? now}) async {
    final ms = _prefs.getInt(_seenKey);
    _previousVisit = ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms);
    emit((state.$1, 0));
    await _prefs.setInt(_unreadKey, 0);
    await _prefs.setInt(
      _seenKey,
      (now ?? DateTime.now()).millisecondsSinceEpoch,
    );
  }

  Future<void> clear() async {
    emit((const [], 0));
    await _prefs.remove(_key);
    await _prefs.setInt(_unreadKey, 0);
  }
}

/// FCM bootstrap — the old app's cycle: init Firebase, high-importance
/// channel, foreground local-notification display, token registered to
/// Web_Users.Token whenever a user signs in.
final class PushService {
  PushService._();

  static final _local = FlutterLocalNotificationsPlugin();

  /// Kept for pushes from older dashboards that name it explicitly.
  static const _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'General',
    importance: Importance.high,
  );

  /// One Android channel per category, so the system's own notification
  /// settings list the same switches as Settings → Notifications. The
  /// backend sends `android_channel_id` = [NotificationCategory.channelId].
  static const _categoryChannels =
      <NotificationCategory, AndroidNotificationChannel>{
        NotificationCategory.service: AndroidNotificationChannel(
          'service_updates',
          'Service & your car',
          description: 'Bookings, reminders, workshop stages, car ready',
          importance: Importance.high,
        ),
        NotificationCategory.payments: AndroidNotificationChannel(
          'payments',
          'Invoices & payments',
          description: 'Invoices, payment links and payment results',
          importance: Importance.high,
        ),
        NotificationCategory.orders: AndroidNotificationChannel(
          'orders',
          'Orders & requests',
          description: 'Car orders, finance requests, parts, complaints',
          importance: Importance.defaultImportance,
        ),
        NotificationCategory.marketing: AndroidNotificationChannel(
          'marketing',
          'Offers & news',
          description: 'Offers, new models and campaigns',
          importance: Importance.low,
        ),
      };

  /// A safety recall / service campaign push (`recall`, `vehicle_recall`;
  /// docs/integration/vehicle_recalls.md).
  static bool isRecallPush(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString().toLowerCase().trim();
    return type == 'recall' || type == 'vehicle_recall';
  }

  /// Whether Settings › Notifications keeps [data] out of the tray. Safety
  /// recalls ride the service channel but can never be muted (the
  /// settings footer says so).
  static bool mutedBySettings(
    Map<String, dynamic> data,
    bool Function(NotificationCategory c) isOn,
  ) {
    if (isRecallPush(data)) return false;
    final category = categoryOf(data);
    return category != null && !isOn(category);
  }

  /// Push `type` → category. Unknown types are treated as general.
  static NotificationCategory? categoryOf(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString();
    if (isRecallPush(data)) return NotificationCategory.service;
    if (type.startsWith('booking') ||
        type.startsWith('workshop') ||
        type.startsWith('vehicle') ||
        type == 'service_due' ||
        type == 'maintenance_tracking') {
      return NotificationCategory.service;
    }
    if (type.startsWith('invoice') || type.startsWith('payment')) {
      return NotificationCategory.payments;
    }
    if (type.startsWith('finance') ||
        type.startsWith('order') ||
        type.startsWith('complaint') ||
        type == 'orders_tracking') {
      return NotificationCategory.orders;
    }
    if (type.startsWith('offer') || type == 'new_model' || type == 'new_car') {
      return NotificationCategory.marketing;
    }
    return null;
  }

  /// Brand-scoped topic the dashboard should use for offers & campaigns
  /// (instead of 'all'), so opting out of marketing actually works.
  static String get marketingTopic => '${appBrand}_marketing';

  /// The app's language as the backend stores it ('ar' | 'en').
  static String get _lang {
    try {
      return sl<LocaleCubit>().state.languageCode == 'en' ? 'en' : 'ar';
    } catch (_) {
      return 'ar';
    }
  }

  /// Backend 37: every broadcast is sent in Arabic to its topic and in
  /// English to the topic's '_en' twin; a device sits in exactly one.
  static String get _topicSuffix => _lang == 'en' ? '_en' : '';
  static String get _otherSuffix => _lang == 'en' ? '' : '_en';

  /// The broadcast topics in the app's language — 'all' + this brand, or
  /// their '_en' twins — leaving the other language's (a language switch)
  /// and the OTHER brand's: dev/debug installs that once ran with the other
  /// brand's entry point stay subscribed forever unless unsubscribed, and a
  /// 'toyota' broadcast would land in such a Lexus install (and vice versa).
  /// "TargetAll" broadcasts publish to 'all' — the OLD app never subscribed,
  /// so they reached nobody; subscribing fixes send-to-all.
  static Future<void> _applyBroadcastTopics() async {
    final m = FirebaseMessaging.instance;
    final otherBrand = appBrand == 'lexus' ? 'toyota' : 'lexus';
    try {
      await m.subscribeToTopic('all$_topicSuffix');
      await m.subscribeToTopic('$appBrand$_topicSuffix');
      await m.unsubscribeFromTopic('all$_otherSuffix');
      await m.unsubscribeFromTopic('$appBrand$_otherSuffix');
      await m.unsubscribeFromTopic(otherBrand);
      await m.unsubscribeFromTopic('${otherBrand}_en');
    } catch (_) {}
  }

  /// iOS: has the user never been asked? Android 13+: are notifications
  /// still off and we never showed our primer?
  static Future<bool> permissionUndetermined() async {
    if (!_ready) return false;
    try {
      if (Platform.isIOS) {
        final s = await FirebaseMessaging.instance.getNotificationSettings();
        return s.authorizationStatus == AuthorizationStatus.notDetermined;
      }
      final enabled = await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      return enabled == false;
    } catch (_) {
      return false;
    }
  }

  /// Notifications currently allowed by the OS for this app.
  static Future<bool> systemAllowed() async {
    if (!_ready) return true;
    try {
      if (Platform.isIOS) {
        final s = await FirebaseMessaging.instance.getNotificationSettings();
        return s.authorizationStatus == AuthorizationStatus.authorized ||
            s.authorizationStatus == AuthorizationStatus.provisional;
      }
      return await _local
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// The system prompt — only after our own primer explained why.
  static Future<bool> requestPermission() async {
    try {
      // Android 13+: firebase_messaging already asks for POST_NOTIFICATIONS
      // here. A second request (flutter_local_notifications) showed the
      // system dialog AGAIN right after a «Don't allow», and a second denial
      // is permanent — so it is asked exactly once.
      final settings = await FirebaseMessaging.instance.requestPermission();
      _perm = settings.authorizationStatus.name;
      _diag('permission', _perm);
      await syncToken();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  /// Topics follow Settings → Notifications; the per-user categories are
  /// sent to the backend, which must skip a category the user switched off.
  static Future<void> applyPreferences() async {
    if (!_ready) return;
    final prefs = sl<AppPreferences>().state;
    final m = FirebaseMessaging.instance;
    try {
      // Offers & news in the app's language: '<brand>_marketing' (Arabic)
      // or '<brand>_marketing_en' — never both (backend 37).
      final mine = '$marketingTopic$_topicSuffix';
      final other = '$marketingTopic$_otherSuffix';
      if (prefs.isOn(NotificationCategory.marketing)) {
        await m.subscribeToTopic(mine);
        await m.unsubscribeFromTopic(other);
      } else {
        await m.unsubscribeFromTopic(mine);
        await m.unsubscribeFromTopic(other);
      }
    } catch (_) {}
    final user = sl<AuthBloc>().state.user;
    if (user == null) return;
    sl<ApiClient>()
        .put<dynamic>(
          ApiPaths.notificationPrefs,
          body: {
            'userId': user.userId,
            'brand': appBrand,
            'categories': {
              for (final c in NotificationCategory.values)
                c.name: prefs.isOn(c),
            },
          },
        )
        .ignore();
  }

  static bool _ready = false;

  /// The reminders the customer asked for («ذكّرني قبل انتهاء العرض»,
  /// car paperwork): scheduled on this phone (LocalReminders), so they
  /// must alert — not the low-importance marketing channel.
  static const remindersChannel = AndroidNotificationChannel(
    'reminders',
    'Your reminders',
    description: 'Reminders you asked for: offers ending, car documents',
    importance: Importance.high,
  );

  static Future<void>? _localOnce;

  /// The local-notifications plugin, initialised once and independently of
  /// Firebase: a phone whose Firebase start failed still gets the
  /// reminders it scheduled (LocalReminders) and the workshop progress
  /// notification. Never prompts for permission.
  static Future<void> ensureLocal() => _localOnce ??= _initLocal().catchError(
    (Object e, StackTrace st) {
      _localOnce = null; // a later call may retry
      return Future<void>.error(e, st);
    },
  );

  static Future<void> _initLocal() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    await _local.initialize(
      const InitializationSettings(
        // A white silhouette of the brand emblem (android/app/src/<flavor>/
        // res/drawable/ic_stat_brand.xml). The launcher icon is an opaque
        // square: Android draws small icons from alpha only, so it showed
        // as a blank tile (and an adaptive mipmap icon can fail to post on
        // Android 8.0).
        android: AndroidInitializationSettings('ic_stat_brand'),
        // Never prompt at launch: the primer after sign-in asks, with
        // a reason (AppLockGate → requestPermission).
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      // Notification tapped while running → deep-link (payload = route).
      onDidReceiveNotificationResponse: (resp) => _navigateTo(resp.payload),
    );
    // Cold start from a LOCAL notification (a reminder, the workshop
    // progress notification, or a push shown in the foreground) — the
    // callback above only fires while the app is running. Same deep link as
    // the iOS Live Activity (hjapp://open/tracking → /tracking).
    try {
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _navigateTo(launch!.notificationResponse?.payload);
      }
    } catch (_) {}
    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(_channel);
    await android?.createNotificationChannel(remindersChannel);
    for (final ch in _categoryChannels.values) {
      await android?.createNotificationChannel(ch);
    }
  }

  /// Notification permission as last reported by the OS (for diagnostics).
  static String _perm = 'unknown';

  /// Push-registration diagnostics → GET /api/user/token/diag?stage=…
  /// Every step of registration reports here so a phone that "doesn't get
  /// notifications" shows WHY in the server request log (IIS logs the query
  /// even before the backend endpoint is deployed). Fire-and-forget; never
  /// throws, never blocks.
  static void _diag(String stage, [Object? detail]) {
    try {
      final user = sl<AuthBloc>().state.user;
      final d = (detail ?? '').toString().replaceAll(RegExp(r'\s+'), ' ');
      sl<ApiClient>()
          .get<dynamic>(
            ApiPaths.fcmTokenDiag,
            query: {
              'stage': stage,
              'platform': Platform.isIOS ? 'ios' : 'android',
              'brand': appBrand,
              'perm': _perm,
              'userId': user?.userId ?? 0,
              if (d.isNotEmpty)
                'detail': d.length > 160 ? d.substring(0, 160) : d,
            },
          )
          .ignore(); // drop the result and any error
    } catch (_) {}
  }

  // App-lifetime listeners, kept so a second [init] can't stack copies
  // (each would sync the token / open a tapped push twice) and so
  // [disposeListeners] can stop them.
  static final List<StreamSubscription<Object?>> _subs = [];
  static Future<void>? _initOnce;

  /// Sets up push once; later calls return the same future.
  static Future<void> init() => _initOnce ??= _init();

  /// Stops the app-lifetime listeners (tests / teardown).
  @visibleForTesting
  static Future<void> disposeListeners() async {
    final subs = List.of(_subs);
    _subs.clear();
    _initOnce = null;
    for (final s in subs) {
      await s.cancel();
    }
  }

  static Future<void> _init() async {
    // dart:io Platform checks below throw on the web (preview builds).
    if (kIsWeb) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('FCM init skipped: $e');
      _diag('firebase_init_failed', e);
      _initOnce = null; // nothing was set up: a later init may retry
      return;
    }
    _diag('init_ok');

    // ── Token registration FIRST, independent of everything below. ──
    // It used to run only after the permission dialogs, topic subscriptions
    // and getInitialMessage had all completed: a permission prompt the user
    // hadn't answered yet, or any earlier failure, meant the device signed in
    // but NEVER sent its token — so the backend could not reach that phone.
    _ready = true;
    _subs.add(
      sl<AuthBloc>().stream.listen((state) {
        // Signed out → detach THIS device from the account so it stops
        // receiving that user's personal pushes (other devices keep theirs).
        if (state.user == null && _registeredUserId != null) {
          _unregister();
        } else {
          syncToken();
        }
      }),
    );
    _subs.add(
      FirebaseMessaging.instance.onTokenRefresh.listen((_) => syncToken()),
    );
    // Self-heal: re-register every time the app comes back to the
    // foreground, so a token rotated while the app was closed (reinstall,
    // Play-services refresh) or a failed earlier sync never leaves this
    // device unreachable for the signed-in user.
    // (The binding keeps the listener registered for the app's lifetime.)
    AppLifecycleListener(onResume: syncToken);
    syncToken(); // not awaited — never blocks the steps below

    try {
      await ensureLocal();

      // Read the current permission without asking. Users who already
      // granted it keep working; new users get the primer after sign-in.
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      _perm = settings.authorizationStatus.name; // authorized | denied | …
      _diag('permission', _perm);

      await _applyBroadcastTopics();
      await applyPreferences();
      // Language switch: move to that language's topics and tell the
      // server, so the next push arrives in the new language.
      _subs.add(
        sl<LocaleCubit>().stream
            .map((l) => l.languageCode)
            .distinct()
            .listen((_) async {
          await _applyBroadcastTopics();
          await applyPreferences();
          syncToken();
        }),
      );

      _subs.add(FirebaseMessaging.onMessage.listen(_onMessage));
      FirebaseMessaging.onBackgroundMessage(_backgroundHandler);
      // Background/terminated arrivals: the SYSTEM tray showed them; when the
      // user TAPS one, store it into the in-app inbox AND deep-link to the
      // screen the dashboard chose (data['route']).
      _subs.add(FirebaseMessaging.onMessageOpenedApp.listen(_handleOpen));
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) await _handleOpen(initial);

      // Permission is settled now — on iOS the APNs token (needed for an FCM
      // token) only exists after it, so sync once more.
      await syncToken();
    } catch (e) {
      debugPrint('FCM setup step failed: $e');
      _diag('setup_failed', e);
    }
  }

  /// Inbox-only: the tray already displayed this one (background arrival).
  static Future<void> _storeOnly(RemoteMessage m) =>
      sl<NotificationsCubit>().add(AppNotification.fromMessage(m));

  /// User TAPPED a tray notification (background/terminated) → store it in the
  /// inbox, then deep-link to the screen the dashboard chose. data['route']
  /// carries a go_router PATH (e.g. '/offers', '/maintenance', '/tracking').
  static Future<void> _handleOpen(RemoteMessage m) async {
    await _storeOnly(m);
    _navigateTo(resolveRoute(m.data));
  }

  /// The go_router path a push opens. Current backends send it ready-made in
  /// data['route'] ('/models?slug=…', '/offers?slug=…', '/tracking?kind=…&ref=…').
  /// Older payloads carried a NAME instead of a path — mapped here so those
  /// taps still land on the right screen:
  ///   new_car                              → `/models?slug=<slug>`
  ///   orders_tracking / maintenance_tracking → `/tracking?kind=<kind>&ref=<refNo|orderId>`
  static String? resolveRoute(Map<String, dynamic> data) {
    final route = data['route']?.toString().trim() ?? '';
    if (route.startsWith('/')) return route;
    // Recall: the car's recall sheet (vin + recallId on the payload).
    if (isRecallPush(data)) {
      return RecallLink.location(
        vin: data['vin']?.toString(),
        recallId: (data['recallId'] ?? data['id'])?.toString(),
      );
    }
    String q(String k) =>
        Uri.encodeQueryComponent(data[k]?.toString().trim() ?? '');
    switch (route) {
      case 'new_car':
        final slug = q('slug');
        return slug.isEmpty ? '/models' : '/models?slug=$slug';
      case 'orders_tracking':
        final kind = q('kind'), ref = q('refNo');
        return '/tracking?kind=$kind&ref=$ref';
      case 'maintenance_tracking':
        return '/tracking?kind=maintenance&ref=${q('orderId')}';
      case 'offer':
        return '/offers';
    }
    // No route at all: the push `type` still says where it belongs, so a
    // stage change or a bill waiting opens the order, not nothing.
    return routeForType(data);
  }

  /// The screen a route-less push of this `type` opens: a workshop stage /
  /// job card → its live order (by work order no. when sent), an invoice
  /// or payment → «طلباتي», a finance update → the finance requests.
  /// Null for anything else (informational).
  @visibleForTesting
  static String? routeForType(Map<String, dynamic> data) =>
      OrderPresenter.routeForPushType(data);

  /// Opens an inbox item's target screen (same handling as a push tap).
  static void openRoute(String? route) => _navigateTo(route);

  /// Navigate to a notification's target screen. Only app PATHS (leading '/')
  /// are followed; any other value (or none) just leaves the app on its normal
  /// start screen. Deferred to after the first frame so the router + shell are
  /// mounted even on a cold start (getInitialMessage).
  static const _allowedRoots = {
    '/home',
    '/models',
    '/offers',
    '/online-store',
    '/finance',
    '/parts',
    '/protection',
    '/maintenance',
    '/news',
    '/used-cars',
    '/contact',
    '/finance-requests',
    '/tracking',
    '/cart',
    '/favorites',
    '/store',
    '/profile',
    '/settings',
    '/coupons',
    '/notifications',
    // After-sales pushes (r31_aftersales): garage, complaint replies,
    // order updates, booking reminders.
    '/garage',
    '/complaints',
    '/orders',
    '/booking',
  };

  /// Whether a push / inbox [path] may be opened (an allowed screen or a
  /// sub-page of one).
  @visibleForTesting
  static bool isAllowedDeepLink(String path) =>
      _allowedRoots.contains(path) ||
      _allowedRoots.any((r) => r != '/home' && path.startsWith('$r/'));

  static void _navigateTo(String? route) {
    if (route == null || !route.startsWith('/')) return;
    final root = Uri.tryParse(route)?.path ?? '';
    // Sub-pages of an allowed screen (the live workshop page
    // /tracking/<ref>, /maintenance/packages) open too.
    if (!isAllowedDeepLink(root)) return;
    final path = route; // non-null, captured for the deferred closure
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final router = sl<GoRouter>();
        // An allowed root this build has no screen for yet (e.g. /garage
        // before its route ships) stays put instead of the error page.
        if (router.configuration.findMatch(Uri.parse(path)).isEmpty) return;
        router.go(path);
      } catch (_) {
        /* unknown/guarded route — ignore, app stays where it is */
      }
    });
  }

  static Future<void> _onMessage(RemoteMessage m) async {
    final category = categoryOf(m.data);
    if ((m.data['type'] ?? '') == 'workshop_stage_changed') {
      HomeSurfaces.onStagePush(m.data).ignore();
    }
    // Switched off in Settings: keep it out of the tray (the backend should
    // not have sent it; this covers older servers).
    // A recall arrived: re-ask so the car's tag shows without a restart.
    if (isRecallPush(m.data)) unawaited(RecallsController.instance.refresh());
    if (mutedBySettings(m.data, sl<AppPreferences>().state.isOn)) return;
    final channel = _categoryChannels[category] ?? _channel;
    final n = AppNotification.fromMessage(m);
    await sl<NotificationsCubit>().add(n);
    final lang = sl<LocaleCubit>().state.languageCode;
    await _local.show(
      n.id.hashCode,
      n.title(lang),
      n.body(lang),
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: channel.importance == Importance.high
              ? Priority.high
              : Priority.defaultPriority,
          // Long Arabic bodies wrap instead of being cut after one line.
          styleInformation: BigTextStyleInformation(n.body(lang)),
        ),
        iOS: DarwinNotificationDetails(
          interruptionLevel:
              category == NotificationCategory.service ||
                  category == NotificationCategory.payments
              ? InterruptionLevel.timeSensitive
              : InterruptionLevel.active,
        ),
      ),
      payload: n.route, // so tapping the foreground notification deep-links too
    );
  }

  /// The account this device's token is currently registered to (null = none).
  static int? _registeredUserId;

  /// Registers THIS device's token for the signed-in user. The backend keeps
  /// one row per device (App_UserDevices, unique per token), so every device
  /// the user signs in on receives their pushes — not only the last one.
  static Future<void> syncToken() {
    // One sync at a time — sign-in, resume and token-refresh can fire
    // together. A request arriving mid-sync (e.g. sign-in while the startup
    // sync is retrying) queues exactly one more pass, so it's never lost.
    if (_syncing != null) {
      _syncAgain = true;
      return _syncing!;
    }
    return _syncing = _syncLoop();
  }

  static Future<void>? _syncing;
  static bool _syncAgain = false;

  static Future<void> _syncLoop() async {
    try {
      do {
        _syncAgain = false;
        await _syncOnce();
      } while (_syncAgain);
    } finally {
      _syncing = null;
    }
  }

  /// Fetches the FCM token with retries: right after install/sign-in it can be
  /// null or throw briefly (Play services warming up; on iOS the APNs token
  /// arrives a moment after the permission prompt). A single silent failure
  /// used to leave the phone unregistered until the next sign-in.
  static Future<String?> _fetchToken() async {
    Object? lastError;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        if (Platform.isIOS &&
            await FirebaseMessaging.instance.getAPNSToken() == null) {
          throw StateError('APNs token not available yet');
        }
        // Bounded: a phone with broken Google services can hang here forever.
        final token = await FirebaseMessaging.instance.getToken().timeout(
          const Duration(seconds: 20),
        );
        if (token != null && token.isNotEmpty) return token;
      } catch (e) {
        lastError = e;
        debugPrint('FCM getToken attempt ${attempt + 1} failed: $e');
      }
      await Future<void>.delayed(Duration(seconds: 2 * (attempt + 1)));
    }
    _diag('token_unavailable', lastError ?? 'getToken returned null');
    return null;
  }

  static Future<void> _syncOnce() async {
    if (!_ready) return;
    final user = sl<AuthBloc>().state.user;
    if (user == null || user.userId <= 0) return;
    try {
      // getToken() returns this phone's FCM token — Firebase CREATES one if the
      // install has none yet (fresh install / just updated / token rotated).
      final token = await _fetchToken();
      if (token == null) return;
      // Still the same signed-in user after the retries?
      if (sl<AuthBloc>().state.user?.userId != user.userId) return;

      // Check first: is THIS phone's token already registered for this user
      // and this app? If yes there is nothing to do; if not (new phone,
      // reinstall, app update with a new token, token owned by another
      // account or registered by the other brand app) register it below.
      if (await _isRegistered(user.userId, token)) {
        _registeredUserId = user.userId;
        _diag('token_ok');
        return;
      }

      await sl<ApiClient>().post<Map<String, dynamic>>(
        ApiPaths.fcmToken,
        // brand routes brand-specific pushes (a Toyota car's updates must
        // reach the Toyota app, not Lexus) — App_UserDevices.Brand.
        body: {
          'userId': user.userId,
          'token': token,
          'brand': appBrand,
          'platform': Platform.isIOS ? 'ios' : 'android',
          // The push tray text + broadcast topics follow it (backend 37).
          'lang': _lang,
        },
      );
      _registeredUserId = user.userId;
      _diag('registered');
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
      _diag('register_failed', e);
    }
  }

  /// POST /api/user/token/status → {registered, brand}. True only when the
  /// server already has this exact token for this user AND this brand's app.
  /// Any failure (e.g. an older backend without the endpoint) returns false,
  /// so the caller simply registers — registration is idempotent.
  static Future<bool> _isRegistered(int userId, String token) async {
    try {
      final res = await sl<ApiClient>().post<Map<String, dynamic>>(
        ApiPaths.fcmTokenStatus,
        body: {
          'userId': userId,
          'token': token,
          'brand': appBrand,
          'platform': Platform.isIOS ? 'ios' : 'android',
          // A registered device's language is kept current here (37).
          'lang': _lang,
        },
      );
      final data = res.data ?? const {};
      return data['registered'] == true &&
          (data['brand']?.toString() ?? '') == appBrand;
    } catch (_) {
      return false;
    }
  }

  /// Entry check (welcome "Hello `<name>` — Get started" swipe): make sure the
  /// phone the signed-in user is opening the app on has a live FCM token
  /// registered on the server; create + register one if not.
  static Future<void> ensureDeviceRegistered() => syncToken();

  /// Sign-out: remove this device's token from the account it was registered
  /// to. Brand topics ('all' / 'toyota' / 'lexus') stay subscribed, so the
  /// device still gets general broadcasts as a guest.
  static Future<void> _unregister() async {
    final userId = _registeredUserId;
    _registeredUserId = null;
    if (!_ready || userId == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await sl<ApiClient>().post<Map<String, dynamic>>(
        ApiPaths.fcmTokenUnregister,
        body: {'userId': userId, 'token': token},
      );
    } catch (e) {
      debugPrint('FCM token unregister failed: $e');
    }
  }
}

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {
  // Data-only messages in background are shown by the system tray via the
  // notification block the backend includes; nothing to do here.
}

/* ───────────────────────── Inbox sheet ───────────────────────── */

/// One row of the SERVER inbox (dbo.siteUserNotifications): broadcast rows
/// (ToAll=1) + rows addressed to this Web_UserID, served paged by
/// /api/app/account/notifications-feed.
final class ServerNotification {
  const ServerNotification({
    required this.id,
    this.titleAr,
    this.titleEn,
    this.contentAr,
    this.contentEn,
    this.type,
    this.date,
    this.targetRoute,
  });

  final int id;
  final String? titleAr;
  final String? titleEn;
  final String? contentAr;
  final String? contentEn;
  final String? type;
  final DateTime? date;

  /// App path this item opens on tap ('/models?slug=…', '/offers?slug=…',
  /// '/tracking?kind=…&ref=…'); null/blank = informational only.
  final String? targetRoute;
  bool get tappable => (targetRoute ?? '').trim().startsWith('/');

  /// Whether this row belongs in [brand]'s app. The server rows carry no
  /// brand, so a row that names ONLY the other brand («تويوتا هايلوكس…» in
  /// the Lexus app) is hidden; rows naming this brand, both, or neither
  /// (offers, greetings) stay.
  bool fitsBrand(String brand) {
    final text = [
      titleAr,
      titleEn,
      contentAr,
      contentEn,
    ].whereType<String>().join(' ').toLowerCase();
    bool names(List<String> words) => words.any(text.contains);
    const toyota = ['تويوتا', 'toyota'];
    const lexus = ['لكزس', 'lexus'];
    final own = brand == 'lexus' ? lexus : toyota;
    final other = brand == 'lexus' ? toyota : lexus;
    return names(own) || !names(other);
  }

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String body(String lang) =>
      (lang == 'ar' ? contentAr : contentEn) ?? contentEn ?? contentAr ?? '';

  factory ServerNotification.fromJson(Map<String, dynamic> j) =>
      ServerNotification(
        id: int.tryParse('${j['notifyId'] ?? 0}') ?? 0,
        titleAr: j['titleAr']?.toString(),
        titleEn: j['titleEn']?.toString(),
        contentAr: j['contentAr']?.toString(),
        contentEn: j['contentEn']?.toString(),
        type: j['alertType']?.toString(),
        date: DateTime.tryParse('${j['createdDate'] ?? ''}'),
        targetRoute: j['targetRoute']?.toString(),
      );

  /// Filter bucket (mockup chips): 1 service, 2 payments, 3 orders,
  /// 4 offers, 0 other — keyword-matched on the type / English title.
  int get category {
    final t = '${type ?? ''} $titleEn ${targetRoute ?? ''}'.toLowerCase();
    if (t.contains('recall')) return 1;
    if (t.contains('offer') || t.contains('coupon')) return 4;
    if (t.contains('pay') || t.contains('invoice') || t.contains('sadad')) {
      return 2;
    }
    if (t.contains('order') || t.contains('finance') || t.contains('kind=')) {
      return 3;
    }
    if (t.contains('service') ||
        t.contains('appointment') ||
        t.contains('agreement') ||
        t.contains('repair') ||
        t.contains('today')) {
      return 1;
    }
    return 0;
  }

  /// Icon by the ops NotificationType (service update / appointment /
  /// agreement / offer …) — keyword-matched so new types degrade gracefully.
  Object get icon => switch (kind) {
    NotificationKind.offer => HjGlyph.offer,
    NotificationKind.decision => Icons.description_outlined,
    NotificationKind.reply => HjIcons.chat,
    NotificationKind.rating => Icons.star_border_rounded,
    NotificationKind.appointment => Icons.calendar_today_outlined,
    NotificationKind.received => Icons.check_rounded,
    // The tile draws the service glyph (build_circle) for a car status;
    // car glyphs are not used app-wide, so the fallback is the plain bell.
    NotificationKind.car => Icons.notifications_none_rounded,
    NotificationKind.other => Icons.notifications_none_rounded,
  };

  /// Mockup Notifications row glyph family: document (a decision), car (a
  /// status update), check (car received), bubble (a reply to feedback),
  /// calendar (a booking), star (rate the visit), tag (an offer).
  NotificationKind get kind {
    final t = '${type ?? ''} $titleEn'.toLowerCase();
    if (t.contains('offer') || t.contains('coupon')) {
      return NotificationKind.offer;
    }
    if (t.contains('agreement') || t.contains('repair')) {
      return NotificationKind.decision;
    }
    if (t.contains('complaint') ||
        t.contains('feedback') ||
        t.contains('reply')) {
      return NotificationKind.reply;
    }
    if (t.contains('evaluation') ||
        t.contains('rating') ||
        t.contains('survey')) {
      return NotificationKind.rating;
    }
    if (t.contains('today') ||
        t.contains('appointment') ||
        t.contains('booking')) {
      return NotificationKind.appointment;
    }
    if (t.contains('received') || t.contains('check-in')) {
      return NotificationKind.received;
    }
    if (t.contains('service')) return NotificationKind.car;
    return NotificationKind.other;
  }
}

/// Row glyph families of the notification inbox (see
/// [ServerNotification.kind]).
enum NotificationKind {
  offer,
  decision,
  reply,
  rating,
  appointment,
  received,
  car,
  other,
}

void showNotificationsSheet(BuildContext context) {
  // Opening the inbox reads nothing: rows mark themselves as viewed
  // (_NotificationsViewState / _ViewedOnShow).
  // Board Notifications: a full page — back, centred «التنبيهات», the
  // notification-settings button — not a sheet.
  // A shell route (not a bare Navigator push): it hides the floating tab
  // bar like every pushed sub-page, and its settings button stacks above it.
  sl<GoRouter>().push(Routes.notifications);
}

/// The inbox page for the `/notifications` route.
/// Wide windows: list + detail (presentation/notifications_wide.dart).
Widget notificationsPage() =>
    const NotificationsMasterDetail(master: _NotificationsPage());

final class _NotificationsPage extends StatelessWidget {
  const _NotificationsPage();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: BackHeader(
              title: t.notifTitle,
              // Board Notifications: the gear sits in the same white disc
              // as the back button (surface, hairline, soft shadow).
              trailing: Builder(
                builder: (context) {
                  final scheme = Theme.of(context).colorScheme;
                  return Tooltip(
                    message: t.notifSettingsA11y,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppPalette.of(context).shadow,
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Material(
                        color: scheme.surface,
                        shape: CircleBorder(
                          side: BorderSide(
                            width: 0.5,
                            color: AppPalette.of(context).softEdge,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => sl<GoRouter>().push(Routes.settings),
                          child: Semantics(
                            button: true,
                            label: t.notifSettingsA11y,
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Icons.settings_outlined,
                                size: IconSizes.m,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Expanded(child: _NotificationsView()),
        ],
      ),
    );
  }
}

final class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

final class _NotificationsViewState extends State<_NotificationsView> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final List<ServerNotification> _items = [];
  int _page = 0;
  bool _loading = false;
  bool _exhausted = false;
  bool _firstLoadDone = false;

  /// The last page failed: first page → error + retry; later page → retry row.
  bool _failed = false;
  int _filter = 0; // 0 = all, else ServerNotification.category

  @override
  void initState() {
    super.initState();
    // Also reached straight from a deep link / push (/notifications).
    sl<NotificationsCubit>().beginVisit();
    _loadMore();
    // Infinite scroll: fetch the next page as the user nears the bottom —
    // history can be long, so it is never loaded in one shot.
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400 && !_failed) _loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Row [n] came into view: mark it, and clear the badge once no new row
  /// is left unviewed (new rows are the newest, so they load first).
  Future<void> _viewed(ServerNotification n) async {
    final c = sl<NotificationsCubit>();
    await c.markViewed('${n.id}', date: n.date);
    final now = DateTime.now();
    final left = _items.any(
      (x) =>
          !c.wasViewed('${x.id}') &&
          notificationIsUnread(x.date, c.previousVisit, now),
    );
    if (!left) await c.clearBadge();
  }

  /// The retry button / row: the same page again.
  void _retry() {
    setState(() => _failed = false);
    _loadMore();
  }

  /// Pull-to-refresh: the inbox from its first page.
  Future<void> _refresh() async {
    if (_loading) return;
    setState(() {
      _items.clear();
      _page = 0;
      _exhausted = false;
      _failed = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _exhausted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final userId = sl<AuthBloc>().state.user?.userId ?? 0;
    try {
      final res = await sl<ApiClient>().get<List<dynamic>>(
        '/api/app/account/notifications-feed',
        query: {'userId': userId, 'page': _page, 'pageSize': _pageSize},
      );
      final fetched = (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ServerNotification.fromJson)
          .where((n) => n.title('ar').isNotEmpty || n.body('ar').isNotEmpty)
          .toList();
      // The shared inbox carries both brands' broadcasts and the rows have no
      // brand field: keep this app's own and the generic ones.
      // Duplicates are dropped by id; see [newFeedRows].
      final rows = newFeedRows(
        _items,
        fetched.where((n) => n.fitsBrand(appBrand)),
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(rows);
        _page += 1;
        _exhausted = fetched.length < _pageSize;
        _loading = false;
        _firstLoadDone = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
        _firstLoadDone = true;
      });
    }
  }

  /// «قرأتها كلها»: every row read now; the dots clear on this visit.
  Future<void> _markAllRead() async {
    final cubit = sl<NotificationsCubit>();
    await cubit.markAllRead();
    cubit.beginVisit();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<LocaleCubit>().state.languageCode;

    // Mockup Notifications: filter chips, then plain rows grouped under
    // «اليوم» / «هذا الأسبوع» / «أقدم» with hairline dividers.
    final filters = [
      t.notifFilterAll,
      t.notifFilterService,
      t.notifFilterPayments,
      t.notifFilterOrders,
      t.notifFilterOffers,
    ];
    final shown = _filter == 0
        ? _items
        : _items.where((n) => n.category == _filter).toList();
    // A filter that empties the loaded page keeps paging in the background
    // (no scroll would trigger it) until something matches or we run out.
    if (shown.isEmpty &&
        _firstLoadDone &&
        !_loading &&
        !_exhausted &&
        !_failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMore();
      });
    }
    // Wide inbox: the detail pane follows the shown rows.
    NotificationsSelection.maybeOf(context)?.publish(
      shown,
      ready: _firstLoadDone && (shown.isNotEmpty || _exhausted),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int bucket(DateTime? d) {
      if (d == null) return 2;
      final day = DateTime(d.year, d.month, d.day);
      if (!day.isBefore(today)) return 0;
      if (today.difference(day).inDays < 7) return 1;
      return 2;
    }

    final cubit = sl<NotificationsCubit>();
    final unreadCount = _items
        .where((n) => cubit.isUnread('${n.id}', n.date, now))
        .length;
    // Board AS_Notifs: «3 غير مقروءة · تُقرأ حين تفتح صفحتها» and the ink
    // «قرأتها كلها» (explicit action only); it scrolls with the rows.
    final Widget? unreadRow = unreadCount == 0
        ? null
        : Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            context.rs(20),
            0,
            context.rs(8),
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.notifUnreadLine(unreadCount),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _markAllRead,
                child: Text(t.notifMarkAllRead, softWrap: false),
              ),
            ],
          ),
        );
    final bucketTitles = [t.notifToday, t.notifThisWeek, t.notifEarlier];
    // Phone: each notification is its own rounded card, 10 pt apart, under
    // its day group. Wide inbox (list + detail): flat rows with hairlines.
    final cards = NotificationsSelection.maybeOf(context) == null;
    final rows = <Widget>[?unreadRow];
    var last = -1;
    for (final (i, n) in shown.indexed) {
      final b = bucket(n.date);
      if (b != last) {
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(cards ? 20 : 16),
              context.rs(last < 0 ? 12 : 20),
              context.rs(16),
              context.rs(8),
            ),
            child: Semantics(
              container: true,
              header: true,
              child: Text(
                bucketTitles[b],
                style: TextStyle(
                  fontSize: context.rf(12.5),
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
        last = b;
      } else {
        rows.add(
          cards
              ? SizedBox(height: context.rs(10))
              : ColoredBox(
                  color: scheme.surface,
                  child: Divider(height: 1, color: scheme.outlineVariant),
                ),
        );
      }
      // Marked viewed once the row is laid out in the viewport (the list
      // builds rows lazily, cacheExtent 0) — not when the list opens.
      final tile = ViewedOnShow(
        onShown: () => _viewed(n),
        child: _NotificationTile(n: n, lang: lang, scheme: scheme),
      );
      rows.add(
        StaggerIn(
          index: i,
          child: cards
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
                  child: tile,
                )
              : tile,
        ),
      );
    }

    // The kinds as the side navigation's CONTEXT group (System_Nav
    // compact_rail(ctx=bell)): the same filter, one tap from the rail.
    const kindIcons = <Object>[
      Icons.notifications_none_rounded,
      HjGlyph.tool,
      Icons.receipt_long_outlined,
      Icons.format_list_bulleted_rounded,
      HjGlyph.offer,
    ];
    return ProvideNavContext(
      group: NavContextGroup(
        title: t.navCtxNotifKinds,
        icon: Icons.tune_rounded,
        selected: _filter,
        items: [
          for (final (i, label) in filters.indexed)
            NavContextItem(
              label: label,
              icon: kindIcons[i],
              onTap: () {
                if (mounted) setState(() => _filter = i);
              },
            ),
        ],
      ),
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // The chips sit just under the top bar.
              SizedBox(height: context.rs(8)),
              NotificationChipsRow(
                padding: EdgeInsets.symmetric(horizontal: context.rs(16)),
                children: [
                  for (final (i, label) in filters.indexed)
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: context.rs(8)),
                      child: Semantics(
                        container: true,
                        button: true,
                        selected: _filter == i,
                        child: Material(
                          color: _filter == i
                              ? scheme.onSurface
                              : scheme.surface,
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: _filter == i
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                            ),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => setState(() => _filter = i),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 36),
                              alignment: Alignment.center,
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rs(16),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.label),
                                  fontWeight: _filter == i
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _filter == i
                                      ? scheme.surface
                                      : scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: context.rs(8)),
              Expanded(
                child: !_firstLoadDone
                    ? const Center(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(strokeWidth: 2.6),
                        ),
                      )
                    : _failed && _items.isEmpty
                    ? AppErrorState(
                        title: t.notifLoadFailed,
                        retryLabel: t.stateRetry,
                        onRetry: _retry,
                        compact: true,
                      )
                    : shown.isEmpty && _exhausted
                    ? AppEmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: _items.isEmpty
                            ? t.notifEmpty
                            : t.notifFilterEmpty,
                        // A filter emptied the list: one tap back to all.
                        actionLabel: _items.isEmpty ? null : t.stateShowAll,
                        onAction: _items.isEmpty
                            ? null
                            : () => setState(() => _filter = 0),
                        compact: true,
                      )
                    // First page staggers in once; paging / scrolling
                    // never replays it.
                    : StaggerScope(
                        child: RefreshIndicator(
                          onRefresh: _refresh,
                          child: ListView(
                            controller: _scroll,
                            physics: const AlwaysScrollableScrollPhysics(),
                            // Rows below the fold are not built (so not
                            // "viewed") until scrolled to.
                            cacheExtent: 0,
                            padding: EdgeInsets.only(bottom: context.rs(24)),
                            children: [
                              ...rows,
                              if (_failed)
                                LoadMoreRetryRow(
                                  label: t.stateLoadMoreFailed,
                                  onRetry: _retry,
                                )
                              else if (!_exhausted)
                                Padding(
                                  padding: EdgeInsets.all(context.rs(14)),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calls [onShown] once, the first time this row is really on screen
/// (NAV_AUDIT #16: a notification is read when it is viewed, never when
/// the inbox merely opens): at least half of it (or 40 pt) inside its
/// scroll view's viewport and inside the window, its tab visible
/// (TickerMode) and its route the top one. A row below the fold is
/// checked again as its list scrolls. Every entry point (the inbox page,
/// the wide list, the profile sheet) marks rows through this.
final class ViewedOnShow extends StatefulWidget {
  const ViewedOnShow({super.key, required this.onShown, required this.child});

  final VoidCallback onShown;
  final Widget child;

  @override
  State<ViewedOnShow> createState() => _ViewedOnShowState();
}

final class _ViewedOnShowState extends State<ViewedOnShow> {
  bool _done = false;
  bool _pending = false;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-checked when the tab comes back on screen or the route on top
    // of this one closes.
    TickerMode.of(context);
    ModalRoute.of(context);
    final p = Scrollable.maybeOf(context)?.position;
    if (!identical(p, _position)) {
      _position?.removeListener(_schedule);
      _position = p;
      if (!_done) p?.addListener(_schedule);
    }
    _schedule();
  }

  /// Checks after the next layout (a scroll moves the rows only then).
  void _schedule() {
    if (_done || _pending) return;
    _pending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pending = false;
      _check();
    });
  }

  void _check() {
    if (_done || !mounted) return;
    if (!isVisible(context)) return;
    _done = true;
    _position?.removeListener(_schedule);
    widget.onShown();
  }

  /// Whether the widget at [context] is on screen enough to count as read.
  static bool isVisible(BuildContext context) {
    if (!TickerMode.of(context)) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var visible = Offset.zero & MediaQuery.sizeOf(context);
    final scrollable = Scrollable.maybeOf(context);
    final port = scrollable?.context.findRenderObject();
    if (port is RenderBox && port.attached && port.hasSize) {
      visible = visible.intersect(port.localToGlobal(Offset.zero) & port.size);
    }
    final shown = rect.intersect(visible);
    if (shown.width <= 0 || shown.height <= 0) return false;
    final need = rect.height / 2 < 40 ? rect.height / 2 : 40.0;
    return shown.height >= need;
  }

  @override
  void dispose() {
    _position?.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The rows of a freshly fetched feed page that are not already listed.
/// A row is a duplicate when its server id is already shown. The inbox
/// also stores the same broadcast twice under two ids (identical title and
/// text, written moments apart), so identical text within [window] of a
/// listed row is dropped too — but two genuine pushes with the same words
/// on different visits («سيارتك جاهزة») both stay.
List<ServerNotification> newFeedRows(
  Iterable<ServerNotification> have,
  Iterable<ServerNotification> page, {
  Duration window = const Duration(minutes: 10),
}) {
  final listed = [...have];
  final ids = {for (final n in listed) if (n.id > 0) n.id};
  final out = <ServerNotification>[];
  for (final n in page) {
    // id 0 = the row carried no id: only the text check applies.
    if (n.id > 0 && !ids.add(n.id)) continue;
    final twin = listed.any(
      (x) =>
          x.titleAr == n.titleAr &&
          x.contentAr == n.contentAr &&
          x.date != null &&
          n.date != null &&
          x.date!.difference(n.date!).abs() <= window,
    );
    if (twin) continue;
    listed.add(n);
    out.add(n);
  }
  return out;
}

/// A row is unread (brand dot) when it arrived after the previous visit to
/// the inbox; before the first visit, when it is under a day old.
bool notificationIsUnread(
  DateTime? date,
  DateTime? previousVisit,
  DateTime now,
) {
  if (date == null) return false;
  if (previousVisit != null) return date.isAfter(previousVisit);
  return now.difference(date) < const Duration(hours: 24);
}

final class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.n,
    required this.lang,
    required this.scheme,
  });

  final ServerNotification n;
  final String lang;
  final ColorScheme scheme;

  /// Mockup: clock time today, weekday this week, date before that.
  String _when(DateTime? d, String lang) {
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final String out;
    if (!day.isBefore(today)) {
      out = formatDate(d, DatePatterns.jm, lang);
    } else if (today.difference(day).inDays < 7) {
      out = formatDate(d, DatePatterns.weekday, lang);
    } else {
      out = formatDate(d, DatePatterns.dayMonth, lang);
    }
    return latinDigits(out);
  }

  @override
  Widget build(BuildContext context) {
    final recent = sl<NotificationsCubit>().isUnread(
      '${n.id}',
      n.date,
      DateTime.now(),
    );
    final kind = inboxKindOfServer(n);
    final tile = Padding(
      padding: EdgeInsets.all(context.rs(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The kind glyph on a soft round tile (brand-tinted when new); a
          // fresh item also carries a brand dot on it and a bold title, so
          // "new" never relies on colour alone.
          SizedBox.square(
            dimension: 40,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: recent
                        ? scheme.primary.withValues(alpha: 0.12)
                        : scheme.surfaceContainerHighest,
                  ),
                  child: InboxKindIcon(
                    kind: kind,
                    size: 20,
                    color: recent ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                if (recent)
                  PositionedDirectional(
                    top: 0,
                    end: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: context.rs(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Semantics(
                        container: true,
                        // Server copy may carry «﷼»: drawn with the app's
                        // glyph.
                        child: RiyalText(
                          n.title(lang),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            height: 1.35,
                            fontWeight: recent
                                ? FontWeight.w800
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: context.rs(8)),
                    Padding(
                      padding: EdgeInsets.only(top: context.rs(2)),
                      child: Semantics(
                        container: true,
                        child: Text(
                          _when(n.date, lang),
                          style: TextStyle(
                            fontSize: context.rf(11.5),
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (n.body(lang).isNotEmpty) ...[
                  SizedBox(height: context.rs(4)),
                  Semantics(
                    container: true,
                    child: RiyalText(
                      n.body(lang),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.rf(12.5),
                        height: 1.45,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                // Board Notifications: the row's action («راجع البند»,
                // «تتبع السيارة», «عرض العرض»…) when it has a target.
                NotificationRowAction(n: n),
              ],
            ),
          ),
        ],
      ),
    );
    // Wide inbox: the row selects itself; the detail pane opens it.
    final selection = NotificationsSelection.maybeOf(context);
    if (selection != null) return selection.row(context, n, tile);
    // Phone: a rounded card on the page.
    final card = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    if (!n.tappable) {
      return Material(
        color: scheme.surface,
        shape: card,
        clipBehavior: Clip.antiAlias,
        child: tile,
      );
    }
    // Tap → close the inbox and open the item (new car / offer / order).
    // The row stays one button, its lines readable one by one.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Pressable(
        child: Material(
          color: scheme.surface,
          shape: card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              sl<NotificationsCubit>().markViewed('${n.id}', date: n.date);
              Navigator.of(context).maybePop();
              PushService.openRoute(n.targetRoute!.trim());
            },
            child: tile,
          ),
        ),
      ),
    );
  }
}
