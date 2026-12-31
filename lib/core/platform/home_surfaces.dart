import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui' show Color, Locale;

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';

import '../../features/account/domain/account_models.dart';
import '../../features/account/domain/order_presentation.dart';
import '../../features/settings/bloc/locale_cubit.dart';
import '../../features/settings/data/app_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../constants/api_paths.dart';
import '../di/injector.dart';
import '../network/api_client.dart';
import 'haptics.dart';

/// Everything the app shows OUTSIDE itself, fed from one snapshot of the
/// registered home (car, next service, live work order, next booking):
///
///  * Home-screen + Lock Screen + StandBy widgets (iOS WidgetKit) — the
///    small one is also what CarPlay shows on iOS 26.
///  * Android home-screen widgets (AppWidgetProvider).
///  * A Live Activity while the car is in the workshop (Lock Screen,
///    Dynamic Island, CarPlay, Apple Watch Smart Stack) — on Android the
///    same thing is an ongoing progress notification.
///
/// All text is localised HERE (AppLocalizations), so Swift and Kotlin only
/// lay out strings they are given and never carry their own translations.
abstract final class HomeSurfaces {
  static const _snapshotKey = 'hj_snapshot';
  static const _liveChannel = MethodChannel('hj/live_activity');

  static const _iosWidgets = ['HJCarStatusWidget', 'HJServiceProgressWidget'];
  static const _androidWidgets = [
    'com.hassanjameel.hj_mobile.widgets.CarStatusWidgetProvider',
    'com.hassanjameel.hj_mobile.widgets.ServiceProgressWidgetProvider',
  ];

  /// Android ongoing notification id for the workshop progress.
  static const _androidLiveId = 7301;
  static const _androidLiveChannel = AndroidNotificationChannel(
    'service_live',
    'Car in the workshop',
    description: 'Live progress while your car is being serviced',
    importance: Importance.low, // silent updates, no sound per stage
  );

  static bool get _supported => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  /// App Group shared with the widget extension (one per store app).
  static String get appGroupId => appBrand == 'lexus'
      ? 'group.com.hassanjameel.lexus'
      : 'group.com.hassanjameel.toyotamotors';

  static String? _liveOrderId;
  static int? _liveStage;

  static Future<void> init() async {
    if (!_supported) return;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (e) {
      debugPrint('HomeWidget init skipped: $e');
    }
    if (Platform.isIOS) {
      // The Live Activity's APNs token: the backend uses it to move the
      // activity through the workshop stages while the app is closed.
      _liveChannel.setMethodCallHandler((call) async {
        if (call.method == 'pushToken') {
          final args = Map<String, dynamic>.from(call.arguments as Map);
          _postLiveToken(args['orderId']?.toString(), args['token']?.toString());
        }
      });
    } else {
      await FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_androidLiveChannel);
    }
  }

  /// Called whenever a fresh registered home arrives.
  static Future<void> sync(HomeState home) async {
    if (!_supported) return;
    final lang = sl<LocaleCubit>().state.languageCode;
    final t = lookupAppLocalizations(Locale(lang));
    final snapshot = _snapshot(home, t, lang);
    try {
      await HomeWidget.saveWidgetData<String>(_snapshotKey, jsonEncode(snapshot));
      await _reloadWidgets();
    } catch (e) {
      debugPrint('Widget sync failed: $e');
    }
    await _syncLive(home, t, lang);
  }

  /// Sign-out: widgets fall back to their "sign in" state, live surfaces end.
  static Future<void> clear() async {
    if (!_supported) return;
    try {
      await HomeWidget.saveWidgetData<String>(
          _snapshotKey, jsonEncode({'v': 1, 'signedIn': false}));
      await _reloadWidgets();
    } catch (_) {}
    await endLive();
  }

  /// Push with `type: workshop_stage_changed` while the app is open.
  static Future<void> onStagePush(Map<String, dynamic> data) async {
    final stage = int.tryParse('${data['stageIndex'] ?? ''}');
    if (stage == null || _liveOrderId == null) return;
    if (stage != _liveStage) Haptics.success();
  }

  static Future<void> _reloadWidgets() async {
    for (var i = 0; i < _iosWidgets.length; i++) {
      await HomeWidget.updateWidget(
        iOSName: _iosWidgets[i],
        qualifiedAndroidName: _androidWidgets[i],
      );
    }
  }

  /* ───────────────────────── Snapshot ───────────────────────── */

  static Map<String, dynamic> _snapshot(
      HomeState home, AppLocalizations t, String lang) {
    final pm = home.nextPm;
    final wo = home.workOrder;
    final booking = home.booking;
    // The live work order through the shared presenter (its own car,
    // phase, stage words, amount and masked plate).
    final order = wo == null ? null : OrderPresenter.homeWorkOrder(home, wo);
    // While a car is in the workshop the widget shows THAT car (or none),
    // never the active one: a customer with two cars must never see one
    // car's work order or invoice under the other car's name. With no
    // order, the garage's own pick (HomeState.widgetCar).
    final car = order != null ? order.car : home.widgetCar;

    double? progress;
    if (pm != null &&
        pm.lastPmkm != null &&
        pm.nextPmkm != null &&
        pm.currentOdometer != null &&
        pm.nextPmkm! > pm.lastPmkm!) {
      progress = ((pm.currentOdometer! - pm.lastPmkm!) /
              (pm.nextPmkm! - pm.lastPmkm!))
          .clamp(0.0, 1.0)
          .toDouble();
    }

    return {
      'v': 1,
      'signedIn': true,
      'brand': appBrand,
      'lang': lang,
      'rtl': lang == 'ar',
      'updatedAt': DateTime.now().toIso8601String(),
      'labels': {
        'nextService': t.wdNextService,
        'kmLeft': t.wdKmLeft,
        'overdue': t.wdOverdue,
        'needsReading': t.wdNeedsReading,
        'inWorkshop': t.wdInWorkshop,
        'readyToPay': t.wdReadyToPay,
        'book': t.wdBookService,
        'signIn': t.wdSignIn,
        'noCar': t.wdNoCar,
        'upcoming': t.wdUpcomingBooking,
      },
      if (car != null)
        'car': {
          'name': car.displayName(lang),
          'model': car.model(lang),
          'year': car.year,
          'plate': car.maskedPlate(lang),
        },
      if (pm != null)
        'service': {
          'status': pm.status, // ok | overdue | needs_reading | no_mapping
          'remainingKm': pm.remainingKM,
          'nextKm': pm.nextPmkm,
          'currentKm': pm.currentOdometer,
          'name': pm.nextServiceName(lang),
          'progress': progress,
        },
      if (wo != null && order != null)
        'workOrder': {
          'id': wo.orderId,
          'stageIndex': order.stageIndex,
          'stageCount': order.stageCount,
          // An unknown ERP status reads «قيد المعالجة», never a wrong stage.
          'stageTitle': order.title(t, StageVocabulary.widget),
          'stageTitles': order.trackLabels(t, StageVocabulary.widget),
          'payable': order.awaitingPayment,
          // What is owed as the server sent it (remaining, else the grand
          // total); never a «0».
          'remaining': order.amountDue,
          'plate': order.maskedPlate,
        },
      if (booking != null)
        'booking': {
          'date': booking.orderdate?.toIso8601String(),
          'time': booking.ordertime,
          'title': booking.descriptionAr == null && booking.descriptionEn == null
              ? null
              : (lang == 'ar'
                  ? booking.descriptionAr ?? booking.descriptionEn
                  : booking.descriptionEn ?? booking.descriptionAr),
        },
      'links': {
        'tracking': 'hjapp://open/tracking',
        'book': 'hjapp://open/maintenance',
        'home': 'hjapp://open/home',
        'signIn': 'hjapp://open/sign-in',
      },
    };
  }

  /* ───────────────────────── Live surfaces ───────────────────────── */

  static Future<void> _syncLive(
      HomeState home, AppLocalizations t, String lang) async {
    final wo = home.workOrder;
    final enabled = sl<AppPreferences>().state.liveActivities;
    // Paid: the Live Activity's job is done (it used to stay at the payment
    // stage until staff closed the card).
    if (!enabled || wo == null || wo.orderId == null || wo.isPaid) {
      await endLive();
      return;
    }
    // The work order's own car (VIN, else plate); never the active or first
    // garage car, which may be a different vehicle.
    final order = OrderPresenter.homeWorkOrder(home, wo);
    final car = order.car;
    final args = {
      'orderId': wo.orderId,
      'carName': car?.displayName(lang) ?? '',
      // The order's own plate, else its car's — always masked.
      'plate': order.plate(lang),
      'stageIndex': order.stageIndex,
      'stageCount': order.stageCount,
      'stageTitle': order.title(t, StageVocabulary.widget),
      'detail': order.awaitingPayment ? t.wdReadyToPay : t.wdInWorkshop,
      'payable': order.awaitingPayment,
      'deepLink': 'hjapp://open/tracking',
      'rtl': lang == 'ar',
    };
    final changed =
        _liveOrderId == wo.orderId && _liveStage != order.stageIndex;
    _liveOrderId = wo.orderId;
    _liveStage = order.stageIndex;
    if (changed) Haptics.success();

    try {
      if (Platform.isIOS) {
        await _liveChannel.invokeMethod<void>('startOrUpdate', args);
      } else {
        // Board AndroidWidgets: «كامري 2024 · الفحص النهائي» (model + year,
        // as the widgets show it); the display name when the model is empty.
        final model = car?.model(lang) ?? '';
        final carTitle = model.isEmpty
            ? args['carName'] as String
            : [model, car?.year ?? ''].where((p) => p.isNotEmpty).join(' ');
        await _showAndroidLive({...args, 'carTitle': carTitle}, t);
      }
    } catch (e) {
      debugPrint('Live surface failed: $e');
    }
  }

  static Future<void> endLive() async {
    if (!_supported) return;
    _liveOrderId = null;
    _liveStage = null;
    try {
      if (Platform.isIOS) {
        await _liveChannel.invokeMethod<void>('endAll');
      } else {
        await FlutterLocalNotificationsPlugin().cancel(_androidLiveId);
      }
    } catch (_) {}
  }

  static Future<void> _showAndroidLive(
      Map<String, Object?> a, AppLocalizations t) async {
    final count = a['stageCount'] as int;
    final index = a['stageIndex'] as int;
    final car = a['carTitle'] as String;
    final stage = a['stageTitle'] as String;
    // Board AndroidWidgets / iOS Live Activity: «كامري 2024 · الفحص النهائي»
    // over «المرحلة 3 من 5 · سيارتك في الورشة» (or «… · الفاتورة جاهزة
    // للدفع» once payable), the bar at 3/5.
    await FlutterLocalNotificationsPlugin().show(
      _androidLiveId,
      car.isEmpty ? stage : '$car · $stage',
      '${t.foldStageOf(index + 1, count)} · ${a['detail']}',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidLiveChannel.id,
          _androidLiveChannel.name,
          channelDescription: _androidLiveChannel.description,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          showProgress: true,
          maxProgress: count,
          progress: index + 1,
          category: AndroidNotificationCategory.progress,
          visibility: NotificationVisibility.public,
          subText: a['plate'] as String?,
          // Explicit, so it posts even if PushService never initialised
          // the plugin (Firebase init failed).
          icon: 'ic_stat_brand',
          // Toyota red / Lexus ink (Android lifts it for contrast on a dark
          // shade). Never red in the Lexus build.
          color: appBrand == 'lexus'
              ? const Color(0xFF111212)
              : const Color(0xFFEB0A1E),
        ),
      ),
      // Same screen as the Live Activity's hjapp://open/tracking.
      payload: '/tracking',
    );
  }

  static void _postLiveToken(String? orderId, String? token) {
    if (orderId == null || token == null) return;
    sl<ApiClient>()
        .post<dynamic>(ApiPaths.liveActivityToken, body: {
          'orderId': orderId,
          'token': token,
          'brand': appBrand,
        })
        .ignore();
  }
}
