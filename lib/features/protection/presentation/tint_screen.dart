import '../../../core/design/data_colors.dart';
import '../../../core/theme/app_palette.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/utils/motion.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../domain/protection_models.dart';
import '../domain/protection_zones.dart';
import 'protection_packages_view.dart'
    show ProtWideHeader, ProtectionPackagesView, StickyBarOverlay, StickyPriceBar;
import 'widgets/top_down_car.dart';
import '../../../shared/layout/text_lines.dart' show TextLines;

/// Preview shades (visible-light transmission %, overlay opacity). A
/// visual preview only: the catalogue has no per-shade data, so prices
/// come from the tint service and heat-rejection bars stay hidden.
/// Six grades, lightest → darkest: (code, approx. VLT %, overlay).
/// Code '' = «شفاف» (clear). Percentages are approximate.
const List<(String, int, double)> kTintShades = [
  ('', 75, 0.15),
  ('00', 50, 0.45),
  ('01', 35, 0.6),
  ('02', 20, 0.75),
  ('03', 3, 0.9),
  ('04', 1, 0.95),
];

/// Sticky-bar title, board «التظليل الحراري · 35%». The percentage is
/// wrapped in a left-to-right isolate: after Arabic text the bidi rules
/// would otherwise move «%» to the left («%35»).
String tintBarTitle(String title, int pct) => '$title · ${tintPct(pct)}';

/// «35%» that keeps its order inside Arabic text (LRI … PDI).
String tintPct(int pct) => '\u2066$pct%\u2069';

/// Heat tint: a road scene through the windshield with a draggable
/// before/after split, glass swatches, and window toggles that light the
/// top-down car. Two panes when wide.
final class TintScreen extends StatefulWidget {
  const TintScreen({
    super.key,
    required this.services,
    required this.onBook,
    this.vehicleLabel,
  });

  final List<ProtectionPackage> services;
  final void Function(ProtectionPackage) onBook;
  final String? vehicleLabel;

  @override
  State<TintScreen> createState() => _TintScreenState();
}

final class _TintScreenState extends State<TintScreen> {
  int? _shade; // no default grade: the customer must pick one
  double _split = 0.5;
  bool _rear = true;
  bool _front = true;
  bool _strip = false;

  Set<String> get _lit => {
    if (_rear) ...[CarShape.swr, CarShape.rear],
    if (_front) CarShape.swf,
    if (_strip) CarShape.wstrip,
  };

  /// With the windshield strip → the full-glass service; otherwise the
  /// "all glass except the front" one when the catalogue has it.
  ProtectionPackage? get _service {
    if (widget.services.isEmpty) return null;
    bool except(ProtectionPackage p) => normalizeArabic(
      '${p.nameAr ?? ''} ${p.nameEn ?? ''}',
    ).contains(RegExp('عدا|except'));
    final want = widget.services.where((p) => except(p) != _strip);
    return want.firstOrNull ?? widget.services.first;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final svc = _service;
    final sel = _shade == null ? null : kTintShades[_shade!];
    final pct = sel?.$2;

    final scene = _SceneSplit(
      shade: sel?.$3 ?? 0.0,
      pct: pct,
      split: _split,
      onSplit: (v) => setState(() => _split = v),
    );
    final swatches = _Swatches(
      selected: _shade,
      onSelect: (i) => setState(() => _shade = i),
    );
    final windows = _WindowsCard(
      rear: _rear,
      front: _front,
      strip: _strip,
      lit: _lit,
      onRear: (v) => setState(() => _rear = v),
      onFront: (v) => setState(() => _front = v),
      onStrip: (v) => setState(() => _strip = v),
    );
    final bar = svc == null
        ? null
        : StickyPriceBar(
            title: (pct == null ? t.protTintTitle : tintBarTitle(t.protTintTitle, pct)),
            subtitle: t.protTaxTint,
            price: svc.price,
            cta: t.protPickInstallTime,
            onPressed: () => widget.onBook(svc),
          );
    final note = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        svc == null ? t.protTintNoService : t.protTintPreviewNote,
        style: TextStyle(
          fontSize: context.rf(11.5),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, outer) {
          final wideHeader =
              outer.maxWidth >= ProtectionPackagesView.kProtFoldWidth;
          final ipadHeader =
              outer.maxWidth >= ProtectionPackagesView.kProtIpadWidth;
          return Column(
            children: [
              SafeArea(
                bottom: false,
                child: wideHeader
                    ? ProtWideHeader(
                        title: t.protTintTitle,
                        subtitle: ipadHeader ? t.protTintSub : null,
                      )
                    : BackHeader(title: t.protTintTitle),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final wide =
                        c.maxWidth >= ProtectionPackagesView.kProtFoldWidth;
                    final ipad =
                        c.maxWidth >= ProtectionPackagesView.kProtIpadWidth;
                    if (!wide) {
                      // Board `.sticky`: the bar floats over the list.
                      return StickyBarOverlay(
                        bar: bar,
                        builder: (context, clearance) => ListView(
                              padding: EdgeInsets.fromLTRB(
                                  16, 6, 16, 16 + clearance),
                              children: [
                                if (widget.vehicleLabel != null) ...[
                                  _CarLine(label: widget.vehicleLabel!),
                                  const SizedBox(height: 6),
                                ],
                                AspectRatio(
                                  aspectRatio: 358 / 232,
                                  child: scene,
                                ),
                                const SizedBox(height: 16),
                                swatches,
                                note,
                                const SizedBox(height: 16),
                                // Board: «النوافذ» + «اختر ما تريد تظليله».
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Semantics(
                                          header: true,
                                          child: Text(
                                            t.protTintWindowsTitle,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // 2× text: the hint wraps instead of
                                      // pushing the row past the edge.
                                      Flexible(
                                        child: Text(
                                          t.protTintWindowsSub,
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                windows,
                              ],
                            ),
                      );
                    }
                    return Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        16,
                        4,
                        16,
                        MediaQuery.paddingOf(context).bottom + 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ListView(
                              children: [
                                // Board iPad_Tint: the preview starts at the
                                // top (no car line); Fold keeps it.
                                if (widget.vehicleLabel != null && !ipad)
                                  _CarLine(label: widget.vehicleLabel!),
                                AspectRatio(
                                  aspectRatio: 462 / 400,
                                  child: scene,
                                ),
                                const SizedBox(height: 16),
                                swatches,
                                note,
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: ipad ? 400 : (c.maxWidth - 16) / 2,
                            child: Column(
                              children: [
                                Expanded(child: ListView(children: [windows])),
                                if (svc != null) ...[
                                  const SizedBox(height: 12),
                                  StickyPriceBar(
                                    title: (pct == null ? t.protTintTitle : tintBarTitle(t.protTintTitle, pct)),
                                    subtitle: t.protTaxTint,
                                    price: svc.price,
                                    cta: t.protPickInstallTime,
                                    onPressed: () => widget.onBook(svc),
                                    card: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

final class _CarLine extends StatelessWidget {
  const _CarLine({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // «تغيير» returns to the protection page, where the car is picked.
    final change = TextButton(
      onPressed: () => Navigator.of(context).maybePop(),
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: AppPalette.of(context).link,
      ),
      child: Text(
        t.mbChange,
        style: TextStyle(fontSize: context.rf(13), fontWeight: FontWeight.w700),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${t.protForYourCar} ',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              style: TextStyle(fontSize: context.rf(13)),
            ),
          ),
          change,
        ],
      ),
    );
  }
}

/// Road scene with the tinted side clipped at [split] (start side tinted).
final class _SceneSplit extends StatelessWidget {
  const _SceneSplit({
    required this.shade,
    required this.pct,
    required this.split,
    required this.onSplit,
  });

  final double shade;
  final int? pct;
  final double split;
  final ValueChanged<double> onSplit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dur = context.motion(const Duration(milliseconds: 260));
    // Board «35% مع التظليل»: the isolate keeps «35%» whole after Arabic.
    final p = pct;
    final withPct = p == null
        ? t.protTintChoose
        : t.protTintWith(p).replaceFirst('$p%', tintPct(p));
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        // Tinted part covers the visual LEFT; in RTL the handle position is
        // measured from the left too so the drag follows the finger.
        final x = w * split;
        void drag(double dx) => onSplit((dx / w).clamp(0.0, 1.0));
        return ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: CustomPaint(painter: _RoadPainter(tint: 0)),
              ),
              // The tinted copy covers the visual LEFT up to the divider.
              // It is Positioned (a plain child of an expand Stack is forced
              // to full width) and painted at the scene's full size: an
              // unsized CustomPaint here collapsed to 0pt high, so no tint
              // showed and its mirror nub was drawn again at mid-height.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: x,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minWidth: w,
                    maxWidth: w,
                    minHeight: h,
                    maxHeight: h,
                    child: ExcludeSemantics(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: shade),
                        duration: dur,
                        builder: (_, a, _) => CustomPaint(
                          size: Size(w, h),
                          painter: _RoadPainter(tint: a),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Labels.
              // Board: the pills sit 34pt down, 14pt in.
              PositionedDirectional(
                top: 34,
                start: 14,
                child: _Pill(
                  text: rtl ? t.protTintWithout : withPct,
                  dark: !rtl,
                ),
              ),
              // Large text: the second pill drops to the photo's foot, so
              // the two never overlap mid-photo.
              PositionedDirectional(
                top: context.largeText ? null : 34,
                bottom: context.largeText ? 14 : null,
                end: 14,
                child: _Pill(
                  text: rtl ? withPct : t.protTintWithout,
                  dark: rtl,
                ),
              ),
              // Divider line + handle.
              Positioned(
                left: x - 1,
                top: 0,
                bottom: 0,
                child: Container(width: 2, color: MediaInk.onMedia),
              ),
              Positioned(
                left: x - 24,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Semantics(
                    slider: true,
                    label: t.protTintSplit,
                    value: '${(split * 100).round()}%',
                    increasedValue:
                        '${((split + .1).clamp(0, 1) * 100).round()}%',
                    decreasedValue:
                        '${((split - .1).clamp(0, 1) * 100).round()}%',
                    onIncrease: () => onSplit((split + .1).clamp(0.0, 1.0)),
                    onDecrease: () => onSplit((split - .1).clamp(0.0, 1.0)),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (d) => drag(x + d.delta.dx),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: MediaInk.onMedia,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: MediaInk.scrim.withValues(alpha: 0.25),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          // Board handle: «‹|›».
                          // LTR so the auto-mirroring chevrons keep «‹|›».
                          child: const Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.chevron_left_rounded,
                                  size: 16, color: MediaInk.inkOnLightChip),
                              SizedBox(
                                width: 1.5,
                                height: 14,
                                child: ColoredBox(color: MediaInk.inkOnLightChip),
                              ),
                              Icon(Icons.chevron_right_rounded,
                                  size: 16, color: MediaInk.inkOnLightChip),
                            ],
                          ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Board: no buttons on the scene. Single-tap alternative to
              // dragging (WCAG 2.5.7): tap anywhere to move the divider
              // there; screen readers adjust the slider above.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTapUp: (d) => drag(d.localPosition.dx),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.dark});
  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: dark
          ? MediaInk.scrim.withValues(alpha: 0.55)
          : MediaInk.onMedia.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: dark ? MediaInk.onMedia : MediaInk.inkOnLightChip,
      ),
    ),
  );
}

/// Painted view through the windshield: sky + sun, desert, road, dash,
/// A-pillars. [tint] darkens the glass (0 = none).
final class _RoadPainter extends CustomPainter {
  _RoadPainter({required this.tint});
  final double tint;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final horizon = h * 0.52;
    // Sky.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, horizon),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, horizon), DataColors.sky),
    );
    // Sun.
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.2),
      h * 0.36,
      Paint()
        ..shader = ui.Gradient.radial(Offset(w * 0.78, h * 0.2), h * 0.36, DataColors.sunGlow),
    );
    // Desert.
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, w, h - horizon),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, h), DataColors.sand),
    );
    // Road.
    final road = Path()
      ..moveTo(w * 0.47, horizon)
      ..lineTo(w * 0.53, horizon)
      ..lineTo(w * 0.92, h)
      ..lineTo(w * 0.08, h)
      ..close();
    canvas.drawPath(road, Paint()..color = DataColors.road);
    final dash = Paint()..color = DataColors.roadDash;
    for (var i = 0; i < 6; i++) {
      final t0 = i / 6, t1 = t0 + 0.06;
      final y0 = horizon + (h - horizon) * t0 * t0;
      final y1 = horizon + (h - horizon) * t1 * t1;
      final hw0 = 0.5 + 3 * t0, hw1 = 0.5 + 3 * t1;
      canvas.drawPath(
        Path()
          ..moveTo(w / 2 - hw0, y0)
          ..lineTo(w / 2 + hw0, y0)
          ..lineTo(w / 2 + hw1, y1)
          ..lineTo(w / 2 - hw1, y1)
          ..close(),
        dash,
      );
    }
    // Tinted glass.
    if (tint > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = DataColors.filmShade.withValues(alpha: tint * 0.85),
      );
    }
    // Dashboard + A-pillars (not tinted: they are inside the car).
    final dashPaint = Paint()..color = DataColors.filmFrame;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.86)
        ..quadraticBezierTo(w / 2, h * 0.70, w, h * 0.86)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      dashPaint,
    );
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.04, 0)
          ..lineTo(0, h * 0.86)
          ..close(),
        dashPaint,
      )
      ..drawPath(
        Path()
          ..moveTo(w, 0)
          ..lineTo(w * 0.96, 0)
          ..lineTo(w, h * 0.86)
          ..close(),
        dashPaint,
      );
    // Mirror nub at top centre.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w / 2, 10), width: 60, height: 18),
        const Radius.circular(9),
      ),
      dashPaint,
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.tint != tint;
}

final class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onSelect});
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final names = [
      t.protTintClear,
      t.protTintLight,
      t.protTintMedium,
      t.protTintDark,
      t.protTintVeryDark,
      t.protTintDarkest,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                t.protTintDarkness,
                style: TextStyle(
                  fontSize: context.rf(16),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${t.protTintVltNote} · ${t.protTintApproxNote}',
              style: TextStyle(
                fontSize: context.rf(11),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (i, (code, pct, a)) in kTintShades.indexed)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Semantics(
                    selected: i == selected,
                    inMutuallyExclusiveGroup: true,
                    button: true,
                    label: '${code.isEmpty ? names[i] : '$code ${names[i]}'} ≈$pct%',
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onSelect(i),
                      child: Column(
                        children: [
                          // Board `.gls`: a 64pt photo-like swatch (sky →
                          // sand → road) under the shade's darkness, with a
                          // 2pt outline 2pt off when selected.
                          Container(
                            height: 72,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: i == selected
                                    ? scheme.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: DataColors.sceneBands,
                                        stops: [0, .46, .50, .64, .645, 1],
                                      ),
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: DataColors.filmShade.withValues(alpha: a),
                                      ),
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: DataColors.glassGlare,
                                            stops: [0, .38, .70, 1],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (i == selected)
                                  // Board: the check sits at the
                                  // top end corner.
                                  PositionedDirectional(
                                    top: 4,
                                    end: 4,
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: scheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: scheme.onPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            code.isEmpty ? names[i] : code,
                            style: TextStyle(
                              fontSize: context.rf(15),
                              fontWeight: FontWeight.w800,
                              color: i == selected
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            code.isEmpty ? '≈$pct%' : '${names[i]} · ≈$pct%',
                            style: TextStyle(
                              fontSize: context.rf(11),
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

final class _WindowsCard extends StatelessWidget {
  const _WindowsCard({
    required this.rear,
    required this.front,
    required this.strip,
    required this.lit,
    required this.onRear,
    required this.onFront,
    required this.onStrip,
  });

  final bool rear;
  final bool front;
  final bool strip;
  final Set<String> lit;
  final ValueChanged<bool> onRear;
  final ValueChanged<bool> onFront;
  final ValueChanged<bool> onStrip;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rows = [
      (t.protTintRear, t.protTintRearSub, rear, onRear),
      (t.protTintFrontSides, t.protTintFrontSidesSub, front, onFront),
      (t.protTintWindshield, t.protTintWindshieldSub, strip, onStrip),
    ];
    final on = [
      for (final r in rows)
        if (r.$3) r.$1,
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Board: the car leads (start side), the switches follow.
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TopDownCar(
                  lit: lit,
                  height: 176,
                  tint: true,
                  semanticLabel: '${t.protTintSelected} ${on.join('، ')}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    for (final (title, sub, v, cb) in rows)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: v,
                        onChanged: cb,
                        title: Text(
                          title,
                          style: TextStyle(
                            fontSize: context.rf(13.5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          sub,
                          style: TextStyle(fontSize: context.rf(11)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                t.protTintSelected,
                style: TextStyle(
                  fontSize: context.rf(12),
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final s in on)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s,
                    style: TextStyle(
                      fontSize: context.rf(11),
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          CarLegend(onLabel: t.protTintShaded, offLabel: t.protTintNone),
        ],
      ),
    );
  }
}
