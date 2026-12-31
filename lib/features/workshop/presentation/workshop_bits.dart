import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hj_mobile/shared/layout/text_lines.dart' show WordFit;

import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/motion/live_dot.dart';
import '../../../shared/widgets/time_pills.dart' show twelveHour;
import '../../home/presentation/widgets/home_bits.dart'
    show PriceText, formatPrice, riyalSpan, softCardDecoration;
import '../domain/workshop_decision_models.dart';
import '../../account/domain/order_presentation.dart';
import '../../../shared/widgets/chat_bubble_icon.dart';
import '../../../core/design/tokens.dart';

/// Mockup --brand-ink: the brand colour tuned for small text on surfaces
/// (darker in light mode, lighter in dark) so captions keep 4.5:1.
Color brandInk(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return Color.lerp(
    scheme.primary,
    scheme.onSurface,
    dark ? .25 : .17,
  )!;
}

/// Mockup type scale (t-title / t-head / t-body / t-label / t-cap).
abstract final class WsType {
  static TextStyle title(BuildContext c) =>
      TextStyle(fontSize: c.rf(TypeScale.display), height: 1.35, fontWeight: FontWeight.w700);
  static TextStyle head(BuildContext c) =>
      TextStyle(fontSize: c.rf(TypeScale.title), height: 1.45, fontWeight: FontWeight.w700);
  static TextStyle body(BuildContext c, {bool bold = false}) => TextStyle(
    fontSize: c.rf(TypeScale.bodyLarge),
    height: 1.65,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
  );
  static TextStyle label(BuildContext c, {bool bold = false}) => TextStyle(
    fontSize: c.rf(TypeScale.label),
    height: 1.5,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
  );
  static TextStyle cap(BuildContext c) => TextStyle(
    fontSize: c.rf(TypeScale.small),
    height: 1.5,
    color: Theme.of(c).colorScheme.onSurfaceVariant,
  );
}

/// White mockup card (radius 20, padding 16 unless given).
final class WsCard extends StatelessWidget {
  const WsCard({
    super.key,
    required this.child,
    this.padding,
    this.outline,
    this.outlineWidth = 2,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Inset ring (the brand ring of «بانتظار قرارك»).
  final Color? outline;
  final double outlineWidth;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = softCardDecoration(context, radius: 20);
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      // Borders are painted on top (like the board's inset ring) so they
      // never change the card's size.
      decoration: base.copyWith(color: color ?? base.color, border: null),
      foregroundDecoration: BoxDecoration(
        borderRadius: base.borderRadius,
        border: outline != null
            ? Border.all(color: outline!, width: outlineWidth)
            : base.border,
      ),
      child: child,
    );
  }
}

/// The five-segment workshop bar: done = ink, current = brand, rest = line.
final class StageSegments extends StatelessWidget {
  const StageSegments({super.key, required this.current, this.count = 5});

  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${current + 1} / $count',
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: Corners.pill,
                  color: i < current
                      ? scheme.onSurface
                      : i == current
                      ? scheme.primary
                      : scheme.outlineVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «● مباشر» — live dot + label in brand ink.
final class LivePill extends StatelessWidget {
  const LivePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Board AS_Track: an ink pill (page colour text + dot), both brands.
    final fg = Theme.of(context).scaffoldBackgroundColor;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.onSurface,
        borderRadius: Corners.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveDot(size: 7, color: fg),
          const SizedBox(width: 5),
          WsText(
            label,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// A riyal amount in the mockup's weight (number + glyph, LTR).
Widget wsAmount(
  BuildContext context,
  double amount, {
  double size = 13,
  Color? color,
  bool strike = false,
  bool regular = false,
}) => regular
    ? _regularAmount(context, amount, size: size, color: color, strike: strike)
    : strike
    ? Stack(
        alignment: Alignment.center,
        children: [
          PriceText(
            price: amount,
            currency: '',
            contactForPrice: '',
            fontSize: context.rf(size),
            color: color,
          ),
          Positioned.fill(
            child: Center(child: Container(height: 1, color: color)),
          ),
        ],
      )
    : PriceText(
        price: amount,
        currency: '',
        contactForPrice: '',
        fontSize: context.rf(size),
        color: color,
      );

/// Regular-weight amount for list rows (the board's «بنود أمر العمل»
/// values are not bold); a declined line is struck through.
Widget _regularAmount(
  BuildContext context,
  double amount, {
  required double size,
  Color? color,
  bool strike = false,
}) {
  final fs = context.rf(size);
  final ink = color ?? Theme.of(context).colorScheme.onSurface;
  return Text.rich(
    TextSpan(
      children: [
        riyalSpan(fontSize: fs, color: ink),
        TextSpan(
          text: formatPrice(amount),
          style: TextStyle(
            fontSize: fs,
            fontWeight: FontWeight.w400,
            color: ink,
            decoration: strike ? TextDecoration.lineThrough : null,
            decorationColor: ink,
          ),
        ),
      ],
    ),
    textDirection: TextDirection.ltr,
  );
}

/// Filled (brand) or outlined (surface) mockup button — 52 tall, or 44
/// for the small variant. Label grows with text scale (no fixed height).
final class WsButton extends StatelessWidget {
  const WsButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.primary = true,
    this.small = false,
    this.expand = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool primary;
  final bool small;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final h = small ? 44.0 : 52.0;
    final style = (primary ? FilledButton.styleFrom : OutlinedButton.styleFrom)(
      minimumSize: Size(expand ? double.infinity : 44, h),
      padding: EdgeInsets.symmetric(horizontal: small ? 16 : 20),
      shape: RoundedRectangleBorder(borderRadius: Corners.control),
      backgroundColor: primary ? scheme.primary : scheme.surface,
      foregroundColor: primary ? scheme.onPrimary : scheme.onSurface,
      // The stronger outline: outlineVariant all but vanished in dark mode.
      side: primary ? null : BorderSide(color: scheme.outline),
      textStyle: TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: context.rf(small ? 15 : 17),
        fontWeight: FontWeight.w700,
      ),
    );
    return primary
        ? FilledButton(style: style, onPressed: onPressed, child: child)
        : OutlinedButton(style: style, onPressed: onPressed, child: child);
  }
}

/// Round 44pt icon button on --surface2 with a tooltip (screen readers).
final class WsIconButton extends StatelessWidget {
  const WsIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: scheme.surfaceContainerHighest,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 44,
              height: 44,
              child: HjIcon(icon, size: 22, color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text + riyal amount in one label ("وافق · ⃁ 320"): the localized
/// message is split around the amount placeholder.
Widget wsLabelWithAmount(
  BuildContext context,
  String Function(String) msg,
  double amount, {
  required double size,
  Color? color,
}) {
  const mark = '\u0000';
  final parts = msg(mark).split(mark);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (parts.first.isNotEmpty)
        Flexible(
          child: WsText(parts.first, style: TextStyle(color: color)),
        ),
      PriceText(
        price: amount,
        currency: '',
        contactForPrice: '',
        fontSize: size,
        color: color,
      ),
      if (parts.length > 1 && parts[1].isNotEmpty)
        Flexible(
          child: WsText(parts[1], style: TextStyle(color: color)),
        ),
    ],
  );
}

/// «بنود أمر العمل»: agreed lines, then decided extra items, then the VAT
/// row when the server sends it (TrackSheet / TrackApproved / Rejected).
final class OrderLinesCard extends StatelessWidget {
  const OrderLinesCard({
    super.key,
    required this.data,
    required this.lang,
    this.showDecided = true,
    this.emphasiseStatus = false,
  });

  final WorkshopDecisions data;
  final String lang;

  /// Result states list approved/declined extras inside the order.
  final bool showDecided;

  /// TrackSheet colours the status words (done = ink2 bold, now = brand).
  final bool emphasiseStatus;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    Widget row({
      required String name,
      required String status,
      Color? statusColor,
      bool statusBold = false,
      required Widget amount,
      bool strike = false,
    }) => Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: WsText(
              name,
              style: WsType.label(context).copyWith(
                color: strike ? muted : null,
                decoration: strike ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          WsText(
            status,
            style: WsType.cap(context).copyWith(
              color: statusColor,
              fontWeight: statusBold ? FontWeight.w700 : null,
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: emphasiseStatus ? 64 : 72),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: amount,
            ),
          ),
        ],
      ),
    );

    Widget money(double? v, {bool strike = false}) => (v ?? 0) <= 0
        ? WsText(t.wsdFree, style: WsType.label(context))
        : wsAmount(
            context,
            v!,
            color: strike ? muted : scheme.onSurface,
            strike: strike,
            regular: true,
          );

    final decided = showDecided
        ? data.items.where((i) => i.decision != ItemDecision.pending)
        : const <AdditionalItem>[];

    return WsCard(
      padding: EdgeInsets.fromLTRB(14, 4, 14, emphasiseStatus ? 6 : 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: emphasiseStatus ? 8 : 10),
            child: WsText(
              t.wsdLinesTitle,
              style: WsType.label(context, bold: true),
            ),
          ),
          for (final l in data.lines)
            row(
              name: l.name(lang),
              status: switch (l.status) {
                LineStatus.done => t.wsdLineDone,
                LineStatus.now => t.trlNow,
                LineStatus.pending => '',
              },
              statusBold: emphasiseStatus,
              statusColor: emphasiseStatus && l.status == LineStatus.now
                  ? brandInk(context)
                  : null,
              amount: money(l.amount),
            ),
          for (final i in decided)
            row(
              name: i.name(lang),
              status: i.decision == ItemDecision.approved
                  ? t.wsdLineApproved
                  : t.wsdLineRejected,
              amount: money(
                i.amount,
                strike: i.decision == ItemDecision.rejected,
              ),
              strike: i.decision == ItemDecision.rejected,
            ),
          if (showDecided && (data.vatDue ?? 0) > 0)
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: WsText(t.wsdVatLine, style: WsType.cap(context)),
                  ),
                  wsAmount(context, data.vatDue!, size: 12, color: muted),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom inset of the mockup's sticky bars: the home-indicator area, or
/// the board's 34 when the platform reports none.
double wsBottomInset(BuildContext context) =>
    math.max(MediaQuery.viewPaddingOf(context).bottom, 30);

/// "4:30 م" — local 12-hour clock time.
String wsClock(DateTime d, String lang) {
  final l = d.toLocal();
  return twelveHour(
      '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}',
      lang);
}

/// The five ERP stages (Open → InProcess → Under Test → Ready to Release →
/// SentForPayment) in the board's words.
List<String> wsStageLabels(AppLocalizations t) =>
    orderTrackLabels(t, kWorkOrderTrack, StageVocabulary.tracking);

/// A Text with its own semantics node, so each label is announced (and
/// found) separately instead of being merged into the card's node.
final class WsText extends StatelessWidget {
  const WsText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.textDirection,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) => Align(
        // Hug the text (inside an Expanded too), so its box — and the
        // semantics rect — is the text, not the whole free width.
        alignment: textAlign == TextAlign.center
            ? Alignment.center
            : AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: Semantics(
          container: true,
          // A word never breaks inside itself (stepper labels in 51 pt
          // columns at 2× split «الفحص النها/ئي»).
          child: WordFit(
            data: data,
            style: style,
            child: Text(
              data,
              style: style,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: overflow,
              textDirection: textDirection,
            ),
          ),
        ),
      );
}
