import '../../core/design/data_colors.dart';
import 'package:flutter/material.dart';

import '../../core/config/feature_switches.dart';
import '../../core/platform/haptics.dart';
import '../../core/utils/responsive.dart';
import '../../features/home/presentation/widgets/home_bits.dart'
    show formatPrice, riyalSpan, softCardDecoration;
import '../../l10n/app_localizations.dart';
import '../layout/text_lines.dart'
    show TextLines, ButtonText, WordSafeText, expandedUnless, widestWordWidth;
import '../motion/check_draw.dart';
import '../motion/haptic_theme.dart';
import '../motion/motion_tokens.dart';
import 'pay_models.dart';
import 'saved_card.dart';
import '../widgets/app_media.dart';
import '../../core/design/tokens.dart';
import '../widgets/segment_style.dart';

/* ───────────────────────────── badges ───────────────────────────── */

/// One official payment-brand badge (38×24). Decorative for assistive tech:
/// the row text already names the method.
final class PayLogo extends StatelessWidget {
  const PayLogo(this.brand, {super.key, this.muted = false});

  final PayBrand brand;

  /// Unavailable rows show their badges greyed out.
  final bool muted;

  static const _grey = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    // MediaKind.payLogo: every badge the same 38 × 24 box, contained.
    final img = SizedBox(
      width: 38,
      height: 24,
      child: AppMedia.image(
        kind: MediaKind.payLogo,
        image: AssetImage(brand.asset),
        decodeWidth: 38,
      ),
    );
    if (!muted) return img;
    return Opacity(
      opacity: 0.55,
      child: ColorFiltered(colorFilter: _grey, child: img),
    );
  }
}

/// Row of badges (logical order: they stay in the brand order in RTL too).
final class PayLogos extends StatelessWidget {
  const PayLogos(
    this.brands, {
    super.key,
    this.muted = false,
    this.wrap = false,
  });

  final List<PayBrand> brands;
  final bool muted;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final items = [for (final b in brands) PayLogo(b, muted: muted)];
    if (wrap) return Wrap(spacing: 6, runSpacing: 6, children: items);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          items[i],
        ],
      ],
    );
  }
}

/* ───────────────────────────── text bits ───────────────────────────── */

/// "⃁ 1,195" as spans: the riyal glyph + the number, kept LTR.
InlineSpan payAmountSpan(
  double amount, {
  required double fontSize,
  Color? color,
  FontWeight? weight,
}) {
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: Text.rich(
      TextSpan(
        children: [
          riyalSpan(fontSize: fontSize, color: color),
          TextSpan(
            text: formatPrice(amount),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: weight,
              fontStyle: FontStyle.normal,
              color: color,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      // The parent Text already scales; do not scale twice.
      textScaler: TextScaler.noScaling,
    ),
  );
}

/// Splits a localized "… {amount} …" message around the amount and puts
/// the riyal amount spans in its place.
TextSpan payMessageWithAmount(
  String Function(String) message,
  double amount, {
  required double fontSize,
  Color? color,
  FontWeight? weight,
}) {
  const mark = '\u0000';
  final parts = message(mark).split(mark);
  return TextSpan(
    children: [
      TextSpan(text: parts.first),
      if (parts.length > 1) ...[
        payAmountSpan(amount, fontSize: fontSize, color: color, weight: weight),
        TextSpan(text: parts.sublist(1).join()),
      ],
    ],
  );
}

String payMethodName(AppLocalizations t, PayMethod m) => switch (m) {
  PayMethod.applePay => t.pmApplePay,
  PayMethod.card => t.pmCard,
  PayMethod.stcPay => t.pmStcPay,
  PayMethod.bnpl => t.pmBnpl,
  PayMethod.sadad => t.pmSadad,
};

String payBlockReason(AppLocalizations t, PayBlock b) => switch (b) {
  PayBlock.deposit => t.pmWhyDeposit,
  PayBlock.car => t.pmWhyCar,
};

/// The CTA message for a selection, with `{amount}` left to the caller.
/// Apple Pay has no text CTA (Apple's black button replaces it).
String Function(String) payCtaMessage(AppLocalizations t, PaySelection s) =>
    switch (s.method) {
      PayMethod.card || PayMethod.applePay => t.pmCtaCard,
      PayMethod.stcPay => t.pmCtaStcPay,
      PayMethod.bnpl =>
        s.provider == BnplProvider.tabby ? t.pmCtaTabby : t.pmCtaTamara,
      PayMethod.sadad => t.pmCtaSadad,
    };

/* ───────────────────────────── method list ───────────────────────────── */

/// THE payment-method picker (mockup `pay_methods`): title + «دفع آمن عبر
/// ماي فاتورة», then Apple Pay (iOS) · card · STC Pay · BNPL · SADAD.
/// A method the [context] (or the caller, via [blocked]) rules out stays
/// visible, disabled, with «غير متاح هنا · reason».
final class PayMethodsSection extends StatelessWidget {
  const PayMethodsSection({
    super.key,
    required this.payContext,
    required this.total,
    required this.selection,
    required this.onChanged,
    this.blocked = const {},
    this.ios,
    this.title,
    this.enabled = true,
  });

  final PayContext payContext;

  /// Amount due; the BNPL subtitle shows a quarter of it.
  final double total;
  final PaySelection selection;
  final ValueChanged<PaySelection> onChanged;

  /// Methods this surface has no backend path for, with an honest reason.
  final Map<PayMethod, String> blocked;

  /// Overrides the platform check (tests, previews).
  final bool? ios;
  final String? title;

  /// False while a payment is in flight.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // FeatureFlags.savedPaymentCards: off → no request and the card row
    // keeps its generic caption (savedCard is always null).
    if (!FeatureSwitches.savedPaymentCards) return _section(context, null);
    SavedPayCards.ensureLoadedForSession();
    return ValueListenableBuilder<SavedPayCard?>(
      valueListenable: SavedPayCards.current,
      builder: (context, card, _) => _section(context, card),
    );
  }

  Widget _section(BuildContext context, SavedPayCard? savedCard) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rows = payRowsFor(ios: ios ?? payIsApple);
    final muted = scheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
          // Title at the start, «دفع آمن عبر ماي فاتورة» at the end of the
          // same row; the caption wraps within its share only at large text.
          // At large text the caption goes under the title instead of
          // squeezing it into one word per line.
          child: LayoutBuilder(builder: (context, box) {
            // Stacked at large text, or when the title and the caption
            // don't fit one line (Fold_Cart en: «Payment / method»).
            final titleStyle = TextStyle(
                fontSize: context.rf(18), fontWeight: FontWeight.w700);
            final capStyle = TextStyle(fontSize: context.rf(TypeScale.small));
            final stacked = context.largeText ||
                widestWordWidth(context,
                            (title ?? t.pmTitle).replaceAll(' ', '\u00A0'),
                            titleStyle) +
                        widestWordWidth(context,
                            t.pmSecure.replaceAll(' ', '\u00A0'), capStyle) +
                        12 + 18 >
                    box.maxWidth;
            return Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              expandedUnless(
                stacked,
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    title ?? t.pmTitle,
                    style: titleStyle,
                  ),
                ),
              ),
              const SizedBox(width: 12, height: 4),
              _flexibleUnless(
                stacked,
                Row(
                  mainAxisSize: stacked ? MainAxisSize.min : MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 14, color: muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        t.pmSecure,
                        style: TextStyle(fontSize: context.rf(TypeScale.small), color: muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          }),
        ),
        SizedBox(height: context.rs(8)),
        Semantics(
          container: true,
          label: t.pmTitle,
          child: Container(
            decoration: softCardDecoration(context, radius: 20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 16,
                      endIndent: 16,
                      color: scheme.outline,
                    ),
                  _PayRow(
                    method: rows[i],
                    total: total,
                    selection: selection,
                    enabled: enabled,
                    reason: _reasonFor(t, rows[i]),
                    onChanged: onChanged,
                    savedCard: savedCard,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// null = available here.
  String? _reasonFor(AppLocalizations t, PayMethod m) {
    final b = payContextBlock(payContext, m);
    if (b != null) return payBlockReason(t, b);
    return blocked[m];
  }
}

final class _PayRow extends StatelessWidget {
  const _PayRow({
    required this.method,
    required this.total,
    required this.selection,
    required this.enabled,
    required this.reason,
    required this.onChanged,
    this.savedCard,
  });

  /// The customer's saved card (FeatureFlags.savedPaymentCards); null
  /// keeps the generic card caption.
  final SavedPayCard? savedCard;

  final PayMethod method;
  final double total;
  final PaySelection selection;
  final bool enabled;
  final String? reason;
  final ValueChanged<PaySelection> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ok = reason == null;
    final on = ok && selection.method == method;
    final name = payMethodName(t, method);
    final capSize = context.rf(12.5);
    final capStyle = TextStyle(
      fontSize: capSize,
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );

    final InlineSpan sub = !ok
        ? TextSpan(text: '${t.pmUnavailable} · $reason')
        : switch (method) {
            PayMethod.applePay => TextSpan(text: t.pmApplePaySub),
            // FeatureFlags.savedPaymentCards: «محفوظة: مدى •••• 4821».
            PayMethod.card when savedCard != null => TextSpan(
              children: [
                TextSpan(text: t.pmSavedCard(savedCard!.brandName(t))),
                // The masked number keeps its own reading order in RTL.
                TextSpan(text: '\u2066•••• ${savedCard!.last4}\u2069'),
              ],
            ),
            PayMethod.card => TextSpan(text: t.pmCardSub),
            PayMethod.stcPay => TextSpan(text: t.pmStcPaySub),
            // No amount yet (empty order): the plain instalment line.
            PayMethod.bnpl when total <= 0 => TextSpan(text: t.pmHowBnpl),
            PayMethod.bnpl => payMessageWithAmount(
              t.pmBnplSub,
              (total / 4 * 100).roundToDouble() / 100,
              fontSize: capSize,
              color: scheme.onSurfaceVariant,
            ),
            PayMethod.sadad => TextSpan(text: t.pmSadadSub),
          };

    final radio = !ok
        ? const SizedBox(width: 22, height: 22)
        : on
        ? Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scheme.onPrimary,
                shape: BoxShape.circle,
              ),
            ),
          )
        : Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
          );

    void pick() {
      if (!ok || !enabled || on) return;
      Haptics.selection();
      onChanged(selection.copyWith(method: method));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: on,
          enabled: ok && enabled,
          button: true,
          child: InkWell(
            onTap: ok && enabled ? pick : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 14, 10),
                child: Row(
                  children: [
                    radio,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            // Boards: «.t-label» — 13pt bold.
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700,
                              color: ok
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text.rich(sub, style: capStyle),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PayLogos(payBrandsOf(method), muted: !ok),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (on && method == PayMethod.bnpl)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(50, 0, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (p, label) in [
                  (BnplProvider.tabby, t.pmTabbyChip),
                  (BnplProvider.tamara, t.pmTamaraChip),
                ])
                  // The shared choice chip (raised pill + check + bold).
                  SegmentOption(
                    label: label,
                    selected: selection.provider == p,
                    onTrack: false,
                    radius: Corners.pill,
                    onTap: !enabled
                        ? null
                        : () {
                            Haptics.selection();
                            onChanged(selection.copyWith(provider: p));
                          },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/* ───────────────────────────── CTA ───────────────────────────── */

/// Apple's «Pay with Apple Pay» button (PKPaymentButton look). Apple's
/// rule: the BLACK style on light backgrounds, the WHITE style on dark ones
/// — the black button vanished on the dark payment page (owner 2026-11-07).
final class ApplePayButton extends StatelessWidget {
  const ApplePayButton({super.key, required this.onPressed, this.busy = false});

  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Button fill and its ink: black/white on light, white/black on dark.
    final fill = dark ? DataColors.appleWhite : DataColors.appleBlack;
    final white = dark ? DataColors.appleBlack : DataColors.appleWhite;
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null && !busy,
      label: t.pmApplePayButtonLabel,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: Corners.control,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Center(
                child: busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: white,
                        ),
                      )
                    : Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${t.pmApplePayButton} ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const TextSpan(
                              text: 'Apple Pay',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: white,
                          fontSize: context.rf(TypeScale.title),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sticky-footer CTA (mockup `pay_cta`): the amount, then ONE button that
/// follows the chosen method — Apple's button, «أصدر رقم سداد بـ X», or
/// «ادفع X بالبطاقة / عبر STC Pay / مع تابي».
final class PayCta extends StatelessWidget {
  const PayCta({
    super.key,
    required this.total,
    required this.selection,
    required this.onPay,
    this.label,
    this.note,
    this.busy = false,
    this.showHeader = true,
    this.paid = false,
    this.failed = false,
    this.message,
  });

  final double total;
  final PaySelection selection;
  final VoidCallback? onPay;

  /// Overrides the method-specific button text (`{amount}` filled in) —
  /// the Invoice board's plain «ادفع X» before a method is opened.
  final String Function(String)? message;

  /// MOTION_V49 #15: set once the gateway confirmed — the label crossfades
  /// to a drawn check + «تم الدفع» and the receipt line fades in. Optional;
  /// callers that navigate away on success can leave it false.
  final bool paid;

  /// MOTION_V49 #15: set when the gateway declined (the `error` haptic;
  /// the caller shows the inline error). Optional.
  final bool failed;

  /// Header caption (default «الإجمالي شامل الضريبة»).
  final String? label;

  /// Optional second caption line (e.g. coupon savings).
  final Widget? note;
  final bool busy;
  final bool showHeader;

  static const buttonKey = ValueKey('pay-cta-button');

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fs = context.rf(16);

    final Widget button = selection.method == PayMethod.applePay
        ? ApplePayButton(key: buttonKey, onPressed: onPay, busy: busy)
        : PayButtonMotion(
            key: buttonKey,
            busy: busy,
            paid: paid,
            failed: failed,
            brand: payBrandsOf(selection.method).firstOrNull,
            onPressed: onPay,
            // Large text with the total shown above: the button keeps one
            // line by leaving the amount to the header (the same message,
            // amount out) — «ادفع 103.50 ﷼ بالبطاقة» wrapped at 2×.
            label: context.largeText && showHeader
                ? ButtonText(
                    (message ?? payCtaMessage(t, selection))('')
                        .replaceAll(RegExp(r'\s+'), ' ')
                        .trim(),
                    style: TextStyle(
                      fontSize: fs,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
                    ),
                  )
                : Text.rich(
              payMessageWithAmount(
                message ?? payCtaMessage(t, selection),
                total,
                fontSize: fs,
                color: scheme.onPrimary,
              ),
              textAlign: TextAlign.center,
              // The words take the on-brand colour too: unset, they fell
              // back to page ink — invisible on the Lexus black button
              // (only the amount showed, the rest a faded ghost).
              style: TextStyle(
                  fontSize: fs,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimary),
            ),
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          // Large text: the total under its label, both full size (side by
          // side the label shrank to fit beside the amount).
          Flex(
            direction: context.largeText ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: context.largeText
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              expandedUnless(
                context.largeText,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WordSafeText(
                      label ?? t.pmTotalVat,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (note case final Widget n) n,
                  ],
                ),
              ),
              Text.rich(
                // Board pay_cta: the amount is `.t-head` (17px bold).
                payAmountSpan(
                  total,
                  fontSize: context.rf(TypeScale.title),
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        button,
      ],
    );
  }
}

/* ───────────────────────────── strip ───────────────────────────── */

/// «طرق الدفع المتاحة» card shown BEFORE checkout (cart, invoice, car page):
/// the badges accepted in [payContext]; opens the payment-methods screen.
final class PayStrip extends StatelessWidget {
  const PayStrip({
    super.key,
    required this.payContext,
    required this.onTap,
    this.ios,
  });

  final PayContext payContext;
  final VoidCallback onTap;
  final bool? ios;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final bnplBlock = payContextBlock(payContext, PayMethod.bnpl);
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: softCardDecoration(context, radius: 20),
          child: InkWell(
            borderRadius: Corners.card,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.pmStripTitle,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                        textDirection: Directionality.of(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  PayLogos(
                    payStripBrands(payContext, ios: ios ?? payIsApple),
                    wrap: true,
                  ),
                  if (bnplBlock != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      t.pmStripBnplNote(payBlockReason(t, bnplBlock)),
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ─────────────────────────── pay button motion ─────────────────────────── */

/// The pay button's visible state (MOTION_V49 #15).
enum PayButtonPhase { idle, processing, success, failed }

/// MOTION_V49 #15 — the pay button (calm revision).
///
/// The button keeps its size and explains its state in place:
/// * press: a .98 dip (`quick`, `ease.standard`);
/// * processing ([busy]): the label crossfades (250 ms) to an 18 px spinner
///   plus «جارٍ الدفع»;
/// * success ([paid]): it crossfades to a drawn check plus «تم الدفع»
///   (check 250 ms), and a receipt line ([receipt], else the method's logo)
///   fades in with a 6 px rise. One `confirm` haptic on that commit frame;
/// * failure ([failed]): back to the label — the caller shows the inline
///   error — with one `error` haptic.
///
/// No light sweep, no morph to a circle, no badge pop. Reduced motion:
/// labels only («جارٍ الدفع», then «تم الدفع»), no spinner, no motion.
final class PayButtonMotion extends StatefulWidget {
  const PayButtonMotion({
    super.key,
    required this.busy,
    required this.paid,
    required this.label,
    required this.onPressed,
    this.brand,
    this.failed = false,
    this.receipt,
  });

  final bool busy;
  final bool paid;
  final Widget label;
  final VoidCallback? onPressed;
  final PayBrand? brand;

  /// Set when the gateway declined (fires the `error` haptic once).
  final bool failed;

  /// The receipt line shown under the button once [paid].
  final Widget? receipt;

  /// Content crossfade length (Toyota ms).
  static const crossfadeMs = 250;

  /// The resolved phase for a set of flags.
  static PayButtonPhase phaseOf({
    required bool busy,
    required bool paid,
    bool failed = false,
  }) => paid
      ? PayButtonPhase.success
      : busy
      ? PayButtonPhase.processing
      : failed
      ? PayButtonPhase.failed
      : PayButtonPhase.idle;

  @override
  State<PayButtonMotion> createState() => _PayButtonMotionState();
}

final class _PayButtonMotionState extends State<PayButtonMotion> {
  bool _pressed = false;

  PayButtonPhase get _phase => PayButtonMotion.phaseOf(
    busy: widget.busy,
    paid: widget.paid,
    failed: widget.failed,
  );

  @override
  void didUpdateWidget(PayButtonMotion old) {
    super.didUpdateWidget(old);
    // One haptic on the commit frame: confirm on success, error on decline.
    if (widget.paid && !old.paid) {
      HapticTheme.fire(MotionEvent.paySuccess);
    } else if (widget.failed && !old.failed && !widget.paid) {
      HapticTheme.fire(MotionEvent.payFailure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final m = MotionTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fs = context.rf(16);
    final onPrimary = scheme.onPrimary;
    final phase = _phase;
    final paid = phase == PayButtonPhase.success;
    final busy = phase == PayButtonPhase.processing;
    final enabled = widget.onPressed != null && !busy && !paid;
    final labelStyle = TextStyle(
      fontSize: fs,
      fontWeight: FontWeight.w700,
      color: onPrimary,
    );

    final Widget content = switch (phase) {
      PayButtonPhase.success => Row(
        key: const ValueKey('paid'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CheckDraw(
              color: onPrimary,
              size: 20,
              haptic: false,
              duration: m.ms(PayButtonMotion.crossfadeMs),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(t.mxPaid, style: labelStyle)),
        ],
      ),
      PayButtonPhase.processing => Row(
        key: const ValueKey('busy'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!m.reduced) ...[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: onPrimary,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(child: Text(t.mxPaying, style: labelStyle)),
        ],
      ),
      // Any caller label reads on-brand by default (never page ink).
      PayButtonPhase.idle || PayButtonPhase.failed => KeyedSubtree(
        key: const ValueKey('idle'),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: onPrimary),
          child: widget.label,
        ),
      ),
    };

    final button = AnimatedScale(
      scale: _pressed && enabled ? .98 : 1,
      duration: m.quick,
      curve: m.standard,
      child: ConstrainedBox(
        // Fixed size: the button never resizes between states.
        constraints: const BoxConstraints(minHeight: 52),
        child: Material(
          color: scheme.primary,
          borderRadius: Corners.media,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? widget.onPressed : null,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Center(
                widthFactor: 1,
                child: AnimatedSwitcher(
                  duration: m.ms(PayButtonMotion.crossfadeMs),
                  switchInCurve: m.standard,
                  switchOutCurve: m.standard,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.center,
                    children: [...previous, ?current],
                  ),
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final brand = widget.brand;
    final receipt =
        widget.receipt ??
        (brand == null ? null : ExcludeSemantics(child: PayLogo(brand)));
    return Semantics(
      button: true,
      enabled: enabled,
      liveRegion: busy || paid,
      label: paid ? t.mxPaid : (busy ? t.mxPaying : null),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          button,
          if (paid && receipt != null)
            // The receipt line fades in with a 6 px rise.
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: m.ms(PayButtonMotion.crossfadeMs),
              curve: m.decelerate,
              builder: (context, v, child) => Opacity(
                opacity: v.clamp(0, 1),
                child: Transform.translate(
                  offset: Offset(0, 6 * (1 - v)),
                  child: child,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(child: receipt),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _flexibleUnless(bool stacked, Widget child) =>
    stacked ? child : Flexible(child: child);
