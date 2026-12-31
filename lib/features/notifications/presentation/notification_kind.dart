import '../../account/domain/order_presentation.dart'
    show OrderRoutes, OrderType;
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

import '../../../app/router/routes.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/config/feature_switches.dart';
import '../../account/bloc/recalls_controller.dart' show RecallLink;
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../shared/widgets/svg_path.dart';
import '../../../shared/icons/hj_icons.dart';

/// What an inbox row is about — picks the row glyph (mockup Notifications:
/// document, car, check, bubble, calendar, star, tag…) and its action.
enum InboxKind {
  /// Usage profiles (flag off): season start, track day, certificate
  /// ready, technician suggestion (tent glyph) → the season booking.
  season,

  /// A workshop item awaiting the customer's decision (doc glyph).
  approval,

  /// The car's workshop status changed (car glyph).
  carStatus,

  /// The branch received the car (check glyph).
  carReceived,

  /// The branch replied to a complaint / feedback (chat bubble).
  feedbackReply,

  /// A booking was confirmed / is today (calendar).
  booking,

  /// Rate the visit (star).
  rating,

  /// An offer / discount / coupon (tag).
  offer,

  /// An invoice or payment (card).
  payment,

  /// A new model / launch / «available now» news (megaphone).
  launch,

  /// Eid, Ramadan, national-day greetings (crescent).
  greeting,

  /// A safety recall / service campaign on the user's car (warning
  /// triangle; FeatureFlags.recalls). Opens the car's recall sheet.
  recall,

  /// Anything else (bell).
  general,
}

/// Classifies one inbox row. [type] is the server's `alertType` (an ops
/// keyword such as `repair agreement`, or a bare number on broadcasts);
/// [texts] are the row's titles and bodies in every language; [route] its
/// `targetRoute`.
///
/// A specific type wins; generic types (`service`, `order`, numbers) fall
/// through to the text, so a broadcast «خصم 20%…» is an offer and
/// «كيف كانت زيارتك؟» sent as `service` is a rating.
InboxKind inboxKindOf({
  String? type,
  Iterable<String?> texts = const [],
  String? route,
}) {
  final t = (type ?? '').toLowerCase().trim();
  final r = (route ?? '').toLowerCase();
  if (r.contains('decide=')) return InboxKind.approval;
  // Before the generic words: «إصلاح مجاني» must not read as a repair
  // decision, `vehicle_recall` not as a car status.
  if (t.contains('recall') || r.startsWith(RecallLink.path)) {
    return InboxKind.recall;
  }
  final byType = _byType(t);
  if (byType != null) return byType;
  final text = texts.whereType<String>().join(' \n ').toLowerCase();
  final byText = _byText(text);
  if (byText != null) return byText;
  // Weak types: only now that the text said nothing more specific.
  if (t.contains('service') ||
      t.contains('workshop') ||
      t.contains('vehicle') ||
      t.contains('tracking') ||
      r.startsWith(Routes.tracking)) {
    return InboxKind.carStatus;
  }
  if (r.startsWith(Routes.offers) || r.startsWith(Routes.coupons)) {
    return InboxKind.offer;
  }
  if (r.startsWith(Routes.models)) return InboxKind.launch;
  return InboxKind.general;
}

InboxKind? _byType(String t) {
  if (t.isEmpty) return null;
  bool has(List<String> words) => words.any(t.contains);
  if (has(['agreement', 'repair', 'decision', 'approval', 'extra_item'])) {
    return InboxKind.approval;
  }
  if (has(['received', 'check-in', 'checkin', 'check_in'])) {
    return InboxKind.carReceived;
  }
  if (has(['complaint', 'feedback', 'reply', 'ticket'])) {
    return InboxKind.feedbackReply;
  }
  if (has(['evaluation', 'rating', 'survey', 'rate'])) return InboxKind.rating;
  if (FeatureFlags.usageProfiles &&
      has(['season', 'usage_profile', 'track_day', 'certificate'])) {
    return InboxKind.season;
  }
  if (has(['appointment', 'booking'])) return InboxKind.booking;
  if (has(['invoice', 'payment', 'sadad', 'pay'])) return InboxKind.payment;
  if (has(['offer', 'coupon', 'discount', 'promo'])) return InboxKind.offer;
  if (has(['new_car', 'new_model', 'launch', 'news'])) return InboxKind.launch;
  if (has(['greeting', 'eid', 'ramadan', 'occasion'])) {
    return InboxKind.greeting;
  }
  return null;
}

/// Words split on anything that is not a letter, digit or Arabic mark, so
/// «عيد» never matches inside «سعيد» / «مواعيد» and «عرض» not inside
/// «معرض».
Set<String> _words(String s) =>
    s.split(RegExp(r'[^0-9a-z؀-ۿ%٪]+')).where((w) => w.isNotEmpty).toSet();

InboxKind? _byText(String s) {
  if (s.trim().isEmpty) return null;
  final words = _words(s);
  bool has(List<String> parts) => parts.any(s.contains);
  bool word(List<String> ws) => ws.any(words.contains);

  if (has(['استدعاء', 'حملة الاستدعاء', 'safety recall']) ||
      word(['recall'])) {
    return InboxKind.recall;
  }

  if (has([
    'بانتظار قرارك',
    'بانتظار موافقتك',
    'بند إضافي',
    'بند اضافي',
    'awaiting your decision',
    'needs your approval',
    'extra item',
  ])) {
    return InboxKind.approval;
  }
  if (has(['استلمنا سيارتك', 'تم استلام سيارتك', 'we received your car'])) {
    return InboxKind.carReceived;
  }
  if (has(['ملاحظتك', 'شكواك', 'replied to your', 'your feedback']) ||
      word(['ردّ', 'رد', 'تذكرة', 'ticket'])) {
    return InboxKind.feedbackReply;
  }
  if (has(['كيف كانت زيارتك', 'قيّم', 'قيم زيارت', 'تقييم', 'rate your']) ||
      word(['قيم'])) {
    return InboxKind.rating;
  }
  if (has(['فاتورة', 'فاتورتك', 'سداد', 'رابط الدفع', 'تم الدفع', 'invoice']) ||
      word(['payment', 'paid', 'الدفع', 'دفع'])) {
    return InboxKind.payment;
  }
  if (has(['تأكيد حجز', 'حجزك', 'موعدك', 'موعد صيانتك', 'your booking']) ||
      word(['appointment', 'booking', 'حجز', 'موعد'])) {
    return InboxKind.booking;
  }
  if (has(['سيارتك في', 'سيارتك جاهزة', 'الفحص', 'حالة صيانتك', 'ورشة']) ||
      has(['your car is', 'service update', 'ready for pickup'])) {
    return InboxKind.carStatus;
  }
  if (s.contains('%') ||
      s.contains('٪') ||
      has(['خصم', 'تخفيض', 'قسيمة', 'كوبون', 'discount', 'coupon']) ||
      word([
        'عرض',
        'العرض',
        'عروض',
        'العروض',
        'بعرض',
        'وعرض',
        'لعرض',
        'offer',
        'offers',
        'sale',
      ])) {
    return InboxKind.offer;
  }
  if (has([
    'متوفرة الآن',
    'متوفر الآن',
    'متوفرة الان',
    'إطلاق',
    'اطلاق',
    'الجديدة كليًا',
    'الجديدة كليا',
    'now available',
    'available now',
    'all-new',
    'launch',
  ])) {
    return InboxKind.launch;
  }
  if (has(['رمضان', 'كل عام وأنتم', 'كل عام وانتم', 'تهنئة', 'اليوم الوطني']) ||
      has(['يوم التأسيس', 'ramadan', 'national day', 'season\'s greetings']) ||
      word(['عيد', 'العيد', 'بالعيد', 'عيدكم', 'عيدك', 'للعيد', 'eid'])) {
    return InboxKind.greeting;
  }
  return null;
}

/// The board-style action a row of [kind] offers.
enum InboxActionKind {
  /// «راجع البند» — a workshop item awaiting a decision.
  reviewItem,

  /// «تتبع السيارة».
  trackCar,

  /// «عرض الحجز».
  viewBooking,

  /// «عرض العرض».
  viewOffer,

  /// «عرض الفاتورة».
  viewInvoice,

  /// «عرض الرد».
  viewReply,

  /// «قيّم الزيارة».
  rateVisit,

  /// «اكتشفها».
  viewModel,

  /// «احجز الإصلاح المجاني» — opens the car's recall sheet, whose CTA is
  /// the booking.
  bookRecall,
}

/// An action: what it says and the app path it opens.
@immutable
final class InboxAction {
  const InboxAction(this.kind, this.route);

  final InboxActionKind kind;
  final String route;

  /// The urgent one (a decision) is the filled brand button; the others
  /// are outlined so a list of offers / statuses is not a wall of red.
  bool get primary =>
      kind == InboxActionKind.reviewItem || kind == InboxActionKind.bookRecall;

  @override
  bool operator ==(Object other) =>
      other is InboxAction && other.kind == kind && other.route == route;

  @override
  int get hashCode => Object.hash(kind, route);

  @override
  String toString() => 'InboxAction($kind, $route)';
}

/// The action for a row of [kind] whose server target is [targetRoute], or
/// null when it has nowhere to go. Only app paths are used: the row's own
/// `targetRoute`, else an existing screen for that kind (offers → the
/// offers list, launches → models, car / booking → the maintenance
/// tracking hub, invoices / payments → «طلباتي», whose open orders carry
/// the amount and «ادفع الآن»). Approvals need their `decide=` route and
/// [decisionsEnabled] (FeatureFlags.workshopDecisions); replies and
/// ratings only act on a server target.
InboxAction? inboxActionOf(
  InboxKind kind,
  String? targetRoute, {
  required bool decisionsEnabled,
}) {
  final target = (targetRoute ?? '').trim();
  final own = target.startsWith('/') ? target : null;
  // Order rows open the order's hub (the presenter's routes).
  final trackingHub = OrderRoutes.hub(OrderType.workOrder.trackingKind);
  InboxAction? act(InboxActionKind k, String? fallback) {
    final r = own ?? fallback;
    return r == null ? null : InboxAction(k, r);
  }

  return switch (kind) {
    InboxKind.approval =>
      decisionsEnabled && own != null && own.contains('decide=')
          ? InboxAction(InboxActionKind.reviewItem, own)
          : null,
    InboxKind.carStatus => act(InboxActionKind.trackCar, trackingHub),
    InboxKind.carReceived => act(InboxActionKind.trackCar, trackingHub),
    InboxKind.booking => act(InboxActionKind.viewBooking, trackingHub),
    // Every seasonal notification opens something useful (USAGE_SPEC §5).
    InboxKind.season => act(InboxActionKind.viewBooking, trackingHub),
    InboxKind.offer => act(InboxActionKind.viewOffer, Routes.offers),
    InboxKind.launch => act(InboxActionKind.viewModel, Routes.models),
    // A bill waiting is never a dead row: without its own target it opens
    // «طلباتي · الحالية», where the order shows what is due and pays.
    InboxKind.payment => act(InboxActionKind.viewInvoice, OrderRoutes.tracking),
    InboxKind.feedbackReply => act(InboxActionKind.viewReply, null),
    InboxKind.rating => act(InboxActionKind.rateVisit, null),
    // Straight to the booking for the row's car (no vin → the first car
    // with an open recall). Nothing while FeatureFlags.recalls is off.
    InboxKind.recall =>
      FeatureSwitches.recalls
          ? InboxAction(InboxActionKind.bookRecall, recallBookRoute(own))
          : null,
    InboxKind.greeting || InboxKind.general => null,
  };
}

/// The inbox action's path for a recall row whose target is [own]: the
/// same link with `book=1` (straight to the booking).
String recallBookRoute(String? own) {
  final u = own == null ? null : Uri.tryParse(own);
  if (u == null || u.path != RecallLink.path) {
    return RecallLink.location(book: true);
  }
  final l = RecallLink.fromUri(u);
  return RecallLink.location(vin: l.vin, recallId: l.recallId, book: true);
}

/// The row glyph for [kind], drawn like the board's 24×24 line icons
/// (stroke 1.8, round caps): the app's sedan for car rows, the round chat
/// bubble for replies. Decorative — the row's text carries the meaning.
final class InboxKindIcon extends StatelessWidget {
  const InboxKindIcon({super.key, required this.kind, this.size, this.color});

  final InboxKind kind;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    switch (kind) {
      case InboxKind.carStatus:
        return HjGlyphIcon(HjGlyph.tool, size: s, color: c);
      case InboxKind.feedbackReply:
        return ChatBubbleIcon(size: s, color: c);
      case InboxKind.recall:
        return HjGlyphIcon(HjGlyph.alertTriangle, size: s, color: c);
      default:
        return ExcludeSemantics(
          child: SizedBox.square(
            dimension: s,
            child: CustomPaint(painter: InboxGlyphPainter(kind, c)),
          ),
        );
    }
  }
}

/// Paints the line glyphs of [InboxKindIcon] from the board's SVG paths.
final class InboxGlyphPainter extends CustomPainter {
  const InboxGlyphPainter(this.kind, this.color);

  final InboxKind kind;
  final Color color;

  /// The glyph outline in the 24×24 design box (public for tests).
  static Path outline(InboxKind kind) => switch (kind) {
    // Board: file-text.
    InboxKind.approval => svgPath('M7 3h7l5 5v13H7z M14 3v5h5M10 13h6M10 17h6'),
    // Board: check.
    InboxKind.carReceived => svgPath('m5 12 5 5 9-10'),
    // Board: calendar (rect 3,5 18×16 rx 3).
    InboxKind.booking =>
      Path()
        ..addRRect(RRect.fromLTRBR(3, 5, 21, 21, const Radius.circular(3)))
        ..addPath(svgPath('M3 10h18M8 3v4M16 3v4'), Offset.zero),
    // Board: star.
    InboxKind.rating => svgPath(
      'm12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z',
    ),
    // Board: tag.
    InboxKind.offer => svgPath(
      'M20 12 12 20 4 12V4h8z',
    )..addOval(Rect.fromCircle(center: const Offset(8.5, 8.5), radius: 1.5)),
    // Lucide credit-card.
    InboxKind.payment =>
      Path()
        ..addRRect(RRect.fromLTRBR(2, 5, 22, 19, const Radius.circular(2)))
        ..addPath(svgPath('M2 10h20M6 15h4'), Offset.zero),
    // Tabler tent (usage profiles).
    InboxKind.season => svgPath('M11 14l4 6h6l-9 -16l-9 16h6l4 -6'),
    // Lucide megaphone.
    InboxKind.launch => svgPath(
      'm3 11 18-5v12L3 14v-3z M11.6 16.8a3 3 0 1 1-5.8-1.6',
    ),
    // Warning triangle (the app draws the Material glyph; kept for tests).
    InboxKind.recall => svgPath('M12 3 2 20h20z M12 9v5 M12 17h.01'),
    // Lucide moon (a crescent).
    InboxKind.greeting => svgPath('M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9z'),
    // Lucide bell (also the fallback for the app-drawn car / bubble).
    InboxKind.carStatus ||
    InboxKind.feedbackReply ||
    InboxKind.general => svgPath(
      'M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9 M10.3 21a1.94 1.94 0 0 0 3.4 0',
    ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      outline(kind),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant InboxGlyphPainter old) =>
      old.kind != kind || old.color != color;
}
