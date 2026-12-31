import 'dart:async' show unawaited;
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import '../../../core/design/tokens.dart'
    show Corners, IconSizes, ReadableWidth, TypeScale;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart' show AppPalette;
import '../../../shared/widgets/segment_style.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/utils/in_flight.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/layout/text_lines.dart' show TextLines, WordSafeText, expandedUnless;
import '../../../shared/widgets/brand_logo.dart' show BrandLoader;
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/availability_calendar.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/widgets/condensed_list.dart' show CollapsibleSection;
import '../../../shared/navigation/sheet_routes.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../coupons/domain/coupon_models.dart';
import '../../guest_home/presentation/guest_home_view.dart'
    show showLoginPrompt;
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../data/protection_repository.dart';
import '../domain/protection_models.dart';
import '../domain/protection_zones.dart';
import 'protection_packages_view.dart'
    show
        PackageFacts,
        StickyBarOverlay,
        StickyPriceBar,
        coverageLabel,
        hasCoverage,
        protectionMetalOf,
        warrantyText;
import 'package_services_view.dart';
import 'tier_badge.dart';
import '../domain/package_services.dart';
import 'widgets/top_down_car.dart';
import '../../../shared/payments/pay_models.dart';
import '../../../shared/payments/pay_widgets.dart';
import '../../../shared/payments/payment_callbacks.dart';
import '../../../core/analytics/analytics.dart';
import '../../../core/telemetry/crash_reporter.dart';
import '../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../shared/remote/sensitive_flow.dart';

/// Package detail — the website's /maintenance/protection/[id]: tier badge,
/// price breakdown (total ÷ 1.15 → base + VAT), and the description parsed
/// into check-list sections, then "Reserve & pay" (website payment cycle in
/// a WebView).
void showProtectionDetailSheet(
  BuildContext context, {
  required ProtectionPackage package,
  String? vehicleLabel,
  String? vin,
  String? carName,
}) {
  // Board ProtectionDetail: the hero image runs to the top of the screen.
  showHeroBottomSheet<void>(
    context,
    heightFactor: 1.0,
    builder: (_) => _DetailSheet(
      package: package,
      vehicleLabel: vehicleLabel,
      vin: vin,
      carName: carName,
    ),
  );
}

/// ProtectionDetail board: «الباقة الذهبية · ES 2024» / «على ES 2024» —
/// the car without the « · ABC 12••» plate the booking rows carry.
String? _noPlate(String? car) => car?.split(' · \u2066').first;

final class _DetailSheet extends StatelessWidget {
  const _DetailSheet({
    required this.package,
    this.vehicleLabel,
    this.vin,
    this.carName,
  });

  /// Display-only car name («كامري 2024 · ABC 12••»); [vehicleLabel] stays
  /// the catalog model that lands in the order note.
  final String? carName;

  final ProtectionPackage package;
  final String? vehicleLabel;
  final String? vin;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final price = package.price ?? 0;
    final base = price / 1.15;
    final vat = price - base;
    final services = parsePackageServices(package.description(lang));
    final facts = PackageFacts(package);
    final name = package.name(lang).trim();
    final zones = [
      for (final z in CarZone.values)
        if (facts.zones.contains(z)) z,
    ];

    Widget card({required Widget child}) => Container(
      padding: EdgeInsets.all(context.rs(14)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
    TextStyle h(double size) =>
        TextStyle(fontSize: context.rf(size), fontWeight: FontWeight.w800);

    // Board tiles: thickness · warranty · install time when the API sends
    // them; otherwise the parts count and the warranty.
    final rich = package.thickness != null || package.install(lang) != null;
    final tiles = [
      if (rich && package.thickness != null)
        (
          Icons.layers_outlined,
          '\u2066${package.thickness!}\u2069',
          t.protSpecThickness,
        ),
      if (!rich && facts.parts > 0)
        (Icons.layers_outlined, coverageLabel(t, facts), t.protSpecParts),
      if (facts.warranty != null)
        (
          HjGlyph.shieldCheck,
          t.protSpecYears(facts.warranty!),
          t.protSpecWarranty,
        ),
      if (rich && package.install(lang) != null)
        (Icons.schedule_outlined, package.install(lang)!, t.protSpecInstall),
    ];

    final bar = StickyPriceBar(
      title: name,
      subtitle: [
        t.trlVatIncluded,
        if (facts.warranty != null) warrantyText(t, facts.warranty!),
      ].join(' · '),
      price: package.price,
      cta: t.protPickInstallTime,
      onPressed: () {
        if (sl<AuthBloc>().state.status != AuthStatus.authenticated) {
          showLoginPrompt(context);
          return;
        }
        _showPaySheet(
          context,
          package,
          vehicleLabel: vehicleLabel,
          vin: vin,
          carName: carName,
        );
      },
    );
    return Material(
      color: scheme.surfaceContainerLowest,
      // Board `.sticky`: the price bar floats over the scrolling panel.
      child: StickyBarOverlay(
        bar: bar,
        builder: (context, clearance) => ListView(
          padding: EdgeInsets.only(bottom: clearance),
          children: [
            _GlossHero(
              title: [name, ?_noPlate(carName ?? vehicleLabel)].join(' · '),
              grade: protectionMetalOf(package),
            ),
            // Board: the content panel's rounded top overlaps the hero.
            Transform.translate(
              offset: const Offset(0, -_kPanelOverlap),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    context.rs(16),
                    context.rs(16),
                    context.rs(16),
                  ),
                  // iPad: the panel keeps a readable line length.
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: ReadableWidth.text,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // One semantics node per block (title, summary, tiles,
                          // coverage card, timeline…), so screen readers step
                          // through the panel instead of reading it as one.
                          for (final w in <Widget>[
                            // Board: the package headline («طلاء سيارتك كما خرج
                            // من المصنع») + summary when the API sends them.
                            Text(package.headline(lang) ?? name, style: h(22)),
                            if (package.summary(lang) != null) ...[
                              SizedBox(height: context.rs(4)),
                              Text(
                                package.summary(lang)!,
                                style: TextStyle(
                                  fontSize: context.rf(13),
                                  height: 1.6,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (tiles.isNotEmpty) ...[
                              SizedBox(height: context.rs(14)),
                              Row(
                                children: [
                                  for (final (i, (icon, v, label))
                                      in tiles.indexed) ...[
                                    if (i > 0) SizedBox(width: context.rs(10)),
                                    Expanded(
                                      child: card(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: scheme.primary
                                                    .withValues(alpha: 0.10),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: iconGlyph(
                                                icon,
                                                size: 18,
                                                color: scheme.primary,
                                              ),
                                            ),
                                            SizedBox(height: context.rs(10)),
                                            Text(v, style: h(17)),
                                            Text(
                                              label,
                                              style: TextStyle(
                                                fontSize: context.rf(11),
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                            if (zones.isNotEmpty) ...[
                              SizedBox(height: context.rs(14)),
                              card(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Board: the car leads (start side).
                                    TopDownCar(
                                      lit: shapesForZones(facts.zones),
                                      height: 170,
                                      semanticLabel: t.protCarProtects(
                                        name,
                                        zonesText(t, facts.zones),
                                      ),
                                    ),
                                    SizedBox(width: context.rs(10)),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if ((carName ?? vehicleLabel) != null)
                                            Text(
                                              t.protOnCar(
                                                _noPlate(
                                                  carName ?? vehicleLabel,
                                                )!,
                                              ),
                                              style: h(15),
                                            ),
                                          Text(
                                            coverageLabel(t, facts),
                                            style: TextStyle(
                                              fontSize: context.rf(11.5),
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                          SizedBox(height: context.rs(8)),
                                          LayoutBuilder(
                                            // Board: two even columns.
                                            builder: (context, c) => Wrap(
                                              runSpacing: 6,
                                              children: [
                                                for (final z in zones)
                                                  SizedBox(
                                                    width: c.maxWidth / 2,
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.check_rounded,
                                                          size: 14,
                                                          color: scheme.primary,
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            zoneLabel(t, z),
                                                            style: TextStyle(
                                                              fontSize: context
                                                                  .rf(13),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(height: context.rs(8)),
                                          const CarLegend(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Installation-day timeline.
                            SizedBox(height: context.rs(18)),
                            // Owner 11-09 (long pages): the install-day
                            // steps are secondary — one row, open on tap.
                            CollapsibleSection(
                              title: t.protDayTitle,
                              meta: t.specsRowCount(4),
                              titleStyle: h(16),
                              child: card(
                                child: Column(
                                  children: [
                                    for (final (i, step) in [
                                      t.protDayStep1,
                                      t.protDayStep2,
                                      t.protDayStep3,
                                      t.protDayStep4,
                                    ].indexed)
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Column(
                                              children: [
                                                Container(
                                                  width: 24,
                                                  height: 24,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: scheme.primary,
                                                  ),
                                                  child: Text(
                                                    '${i + 1}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: scheme.onPrimary,
                                                    ),
                                                  ),
                                                ),
                                                if (i < 3)
                                                  Expanded(
                                                    child: Container(
                                                      width: 2,
                                                      color: scheme.primary
                                                          .withValues(
                                                            alpha: 0.25,
                                                          ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            SizedBox(width: context.rs(10)),
                                            Expanded(
                                              child: Padding(
                                                padding: EdgeInsets.only(
                                                  top: 2,
                                                  bottom: i < 3
                                                      ? context.rs(14)
                                                      : 0,
                                                ),
                                                child: Text(
                                                  step,
                                                  style: TextStyle(
                                                    fontSize: context.rf(13),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),

                            if (facts.warranty != null) ...[
                              SizedBox(height: context.rs(14)),
                              card(
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.workspace_premium_outlined,
                                      size: 30,
                                      color: scheme.primary,
                                    ),
                                    SizedBox(width: context.rs(12)),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t.protWarrantyCardTitle,
                                            style: h(14),
                                          ),
                                          SizedBox(height: context.rs(2)),
                                          Text(
                                            t.protWarrantyCardBody(
                                              facts.warranty!,
                                            ),
                                            style: TextStyle(
                                              fontSize: context.rf(12),
                                              height: 1.5,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Price breakdown: base + VAT(15%) (the total is in the footer).
                            SizedBox(height: context.rs(14)),
                            Container(
                              padding: EdgeInsets.all(context.rs(14)),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: scheme.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                children: [
                                  // Owner 11-09: the total is in the sticky
                                  // footer — the card keeps the breakdown.
                                  for (final (label, v) in [
                                    (t.protBasePrice, base),
                                    (t.protVat, vat),
                                  ])
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: context.rf(11),
                                              color: scheme.onSurface
                                                  .withValues(alpha: 0.6),
                                            ),
                                          ),
                                        ),
                                        PriceText(
                                          price: double.parse(
                                            v.toStringAsFixed(2),
                                          ),
                                          currency: '',
                                          contactForPrice: '',
                                          fontSize: context.rf(12),
                                          color: scheme.onSurface,
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),

                            // The server description as services (own titles,
                            // parts as chips, long lists collapsed).
                            if (services.isNotEmpty) ...[
                              SizedBox(height: context.rs(18)),
                              Semantics(
                                header: true,
                                child: Text(t.protAllIncluded, style: h(16)),
                              ),
                              SizedBox(height: context.rs(10)),
                              PackageServicesView(services: services),
                            ],
                          ])
                            Semantics(container: true, child: w),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Board ProtectionDetail hero: the light stage (surface tone) with the
/// shield and one caption — «مع الطبقة: الماء ينزلق والخدوش الخفيفة
/// تختفي» after a brand dot — then the tier pips and the package · car
/// line at its foot, under the content panel's rounded top.
/// How far the rounded content panel rides up over the hero.
const double _kPanelOverlap = 24;

final class _GlossHero extends StatelessWidget {
  const _GlossHero({required this.title, required this.grade});
  final String title;

  /// The package's metal ([protectionMetalOf]).
  final int? grade;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // r35: a Column, not fixed positions — at 2× text the caption and the
    // package · car line grow the hero instead of overlapping.
    return Stack(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 300 + _kPanelOverlap),
          child: ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.paddingOf(context).top + 64,
                16,
                20 + _kPanelOverlap,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: HjGlyphIcon(
                      HjGlyph.shieldCheck,
                      size: 56,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            t.protHeroWith,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: TypeScale.small,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      TierBadge(grade: grade, size: 26),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: TypeScale.label,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: MediaQuery.paddingOf(context).top + 10,
          start: 8,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            style: IconButton.styleFrom(
              backgroundColor: scheme.surface,
              foregroundColor: scheme.onSurface,
              minimumSize: const Size.square(44),
            ),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
        ),
      ],
    );
  }
}

/* ═════════════════ Reserve & pay (website payment cycle) ═════════════════ */

void _showPaySheet(
  BuildContext context,
  ProtectionPackage package, {
  String? vehicleLabel,
  String? vin,
  String? carName,
}) {
  // Board ProtectionBooking: a full page («موعد التركيب»), then the
  // existing payment form on the same page.
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: BlocProvider(
          create: (_) => _PayCubit(
            ProtectionRepository(sl<ApiClient>()),
            package: package,
            vin: vin,
            vehicleLabel: vehicleLabel,
            carName: carName,
          ),
          child: const _PayView(),
        ),
      ),
    ),
  );
}

/// [failed]: the gateway said the payment did not go through.
/// [startFailed]: the payment never started (no gateway opened, nothing
/// charged) — it used to show «لم يكتمل الدفع», which reads like a charge.
/// [pending]: the customer paid but the confirmation did not come back in
/// time — never shown as a failure (they might pay twice), like the
/// website's callback page.
enum _PayPhase {
  form,
  busy,
  sadad,
  success,
  failed,
  startFailed,

  /// The ERP refused the order: the package's material (PPF film) is out of
  /// stock at the branch — server answer `out_of_stock`. Nothing charged.
  outOfStock,
  pending,
}

/// Website GLASS_OPTIONS — per-glass tinting rows (id, ar, en).
const List<(String, String, String)> _kGlassOptions = [
  ('windshield', 'زجاج أمامي', 'Windshield'),
  ('rear', 'زجاج خلفي', 'Rear glass'),
  ('frontSide', 'زجاج جانبي أمامي', 'Front side'),
  ('rearSide', 'زجاج جانبي خلفي', 'Rear side'),
];

/// No default grade: the customer must pick one. Only the windshield is
/// pre-set — locked at '0' (no tint) without medical approval.
const Map<String, String> _kLockedGlassGrades = {'windshield': '0'};

/// Six grades, lightest → darkest: (stored/note value, code, ar, en,
/// approx. light transmission %). 'clear' is written to the note as
/// «شفاف» / "Clear". Percentages are approximate.
const List<(String, String, String, String, int)> _kGradeChoices = [
  ('clear', '', 'شفاف', 'Clear', 75),
  ('0', '00', 'فاتح', 'Light', 50),
  ('0.1', '01', 'متوسط', 'Medium', 35),
  ('0.2', '02', 'داكن', 'Dark', 20),
  ('0.3', '03', 'داكن جدًا', 'Very dark', 3),
  ('0.4', '04', 'الأغمق', 'Darkest', 1),
];

/// The order-note value of a stored grade.
String _gradeNote(String g, String lang) =>
    g == 'clear' ? (lang == 'ar' ? 'شفاف' : 'Clear') : g;

final class _PayState extends Equatable {
  const _PayState({
    this.phase = _PayPhase.form,
    this.branches = const [],
    this.branchId,
    this.date,
    this.hours = const [],
    this.hoursLoading = false,
    this.hoursFailed = false,
    this.branchesFailed = false,
    this.hour,
    this.provider = 'myfatoorah',
    this.fullCar = true,
    this.fullGrade,
    this.glassGrades = _kLockedGlassGrades,
    this.sadadNumber,
    this.orderId,
    this.error = false,
    this.couponCode,
    this.couponResult,
    this.couponBusy = false,
    this.paySel,
    this.scheduled = false,
  });

  final _PayPhase phase;
  final List<MaintBranch> branches;
  final String? branchId;
  final DateTime? date;
  final List<String> hours;
  final bool hoursLoading;

  /// The hours request failed (not "the day is full") → retry row.
  final bool hoursFailed;

  /// The branch list could not load (r31 #28): the branch row retries.
  final bool branchesFailed;
  final String? hour;
  final String provider; // myfatoorah | tabby | tamara
  final bool fullCar;
  final String? fullGrade; // null until picked; see _kGradeChoices
  final Map<String, String> glassGrades; // per-glass mode grades
  final String? sadadNumber;

  /// The booking number the payment answered (Prot_Done «رقم الحجز»).
  final String? orderId;
  final bool error;

  /// Applied coupon (server-validated). The discount is server-computed;
  /// this state only carries the verdict for display + pay-time forwarding.
  final String? couponCode;
  final CouponResult? couponResult;
  final bool couponBusy;

  /// The method picked in the shared picker (null = platform default).
  final PaySelection? paySel;

  /// Board ProtectionBooking: branch, day and time confirmed («أكّد الحجز»);
  /// the payment form follows.
  final bool scheduled;

  _PayState copyWith({
    _PayPhase? phase,
    List<MaintBranch>? branches,
    String? Function()? branchId,
    DateTime? Function()? date,
    List<String>? hours,
    bool? hoursLoading,
    bool? hoursFailed,
    bool? branchesFailed,
    String? Function()? hour,
    String? provider,
    bool? fullCar,
    String? fullGrade,
    Map<String, String>? glassGrades,
    String? Function()? sadadNumber,
    String? Function()? orderId,
    bool? error,
    String? Function()? couponCode,
    CouponResult? Function()? couponResult,
    bool? couponBusy,
    PaySelection? paySel,
    bool? scheduled,
  }) => _PayState(
    phase: phase ?? this.phase,
    branches: branches ?? this.branches,
    branchId: branchId == null ? this.branchId : branchId(),
    date: date == null ? this.date : date(),
    hours: hours ?? this.hours,
    hoursLoading: hoursLoading ?? this.hoursLoading,
    hoursFailed: hoursFailed ?? this.hoursFailed,
    branchesFailed: branchesFailed ?? this.branchesFailed,
    hour: hour == null ? this.hour : hour(),
    provider: provider ?? this.provider,
    fullCar: fullCar ?? this.fullCar,
    fullGrade: fullGrade ?? this.fullGrade,
    glassGrades: glassGrades ?? this.glassGrades,
    sadadNumber: sadadNumber == null ? this.sadadNumber : sadadNumber(),
    orderId: orderId == null ? this.orderId : orderId(),
    error: error ?? this.error,
    couponCode: couponCode == null ? this.couponCode : couponCode(),
    couponResult: couponResult == null ? this.couponResult : couponResult(),
    couponBusy: couponBusy ?? this.couponBusy,
    paySel: paySel ?? this.paySel,
    scheduled: scheduled ?? this.scheduled,
  );

  @override
  List<Object?> get props => [
    phase,
    branches,
    branchId,
    date,
    hours,
    hoursLoading,
    hoursFailed,
    branchesFailed,
    hour,
    provider,
    fullCar,
    fullGrade,
    glassGrades,
    sadadNumber,
    orderId,
    error,
    couponCode,
    couponResult,
    couponBusy,
    paySel,
    scheduled,
  ];
}

final class _PayCubit extends Cubit<_PayState> {
  _PayCubit(
    this._repo, {
    required this.package,
    String? vin,
    this.vehicleLabel,
    this.carName,
  }) : _vin = (vin ?? '').trim().isEmpty ? null : vin!.trim(),
       // A garage car's VIN is never questioned (the ERP's own value);
       // only a car with none asks for one on the payment step.
       needsVin = (vin ?? '').trim().isEmpty,
       super(const _PayState()) {
    _load();
  }

  final ProtectionRepository _repo;
  final ProtectionPackage package;
  final String? vehicleLabel;

  /// The car's VIN (chassis no.). REQUIRED by the payment SP: it finds or
  /// creates the protection sales order through the car's VIN, and with
  /// none the order header is never created and the SP fails («Cannot
  /// insert NULL into SalesOrderTrans.SalesOrderID», 2026-11-07). The
  /// garage car's VIN when the packages were picked for one; else typed on
  /// the payment step ([needsVin]).
  String? _vin;
  String? get vin => _vin;

  /// No garage VIN: the payment step asks for it.
  final bool needsVin;

  /// A 17-character VIN (letters and digits). Deliberately not stricter
  /// than that: a garage VIN as the ERP stores it must never be refused.
  static bool isVin(String? v) =>
      RegExp(r'^[A-Z0-9]{17}$').hasMatch((v ?? '').trim().toUpperCase());

  /// The VIN the order goes out with is acceptable: the garage car's
  /// own, or a typed 17-character one.
  bool get vinOk => needsVin ? isVin(_vin) : (_vin ?? '').isNotEmpty;

  void setVin(String v) {
    final t = v.trim().toUpperCase();
    _vin = t.isEmpty ? null : t;
  }

  /// Display-only car name for the booking card.
  final String? carName;

  /// «أكّد الحجز»: needs a branch, a day and a time.
  void confirmSchedule() {
    final ok =
        (state.branchId ?? '').isNotEmpty &&
        state.date != null &&
        (state.hour ?? '').isNotEmpty;
    emit(state.copyWith(scheduled: ok, error: !ok));
  }

  void editSchedule() => emit(state.copyWith(scheduled: false, error: false));

  /// Dashboard mig 1134: sent with the days / hours, as the website's
  /// protection page: installs follow the other services' last booking
  /// hour («ساعات العمل والحجز»).
  String get hoursService => ProtectionRepository.hoursServiceFor(package);

  bool get isTinting {
    final txt =
        '${package.nameEn} ${package.nameAr} '
                '${package.descriptionEn} ${package.descriptionAr}'
            .toLowerCase();
    return txt.contains('tint') ||
        txt.contains('shad') ||
        txt.contains('تظليل');
  }

  Future<void> _load() async {
    final List<MaintBranch> branches;
    try {
      branches = await _repo.branches(strict: true);
    } on LoadFailure {
      if (!isClosed) emit(state.copyWith(branchesFailed: true));
      return;
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        branches: branches,
        branchesFailed: false,
        branchId: () => branches.firstOrNull?.id,
      ),
    );
  }

  /// «إعادة المحاولة» for the branch list (r31 #28).
  Future<void> reloadBranches() => _load();

  void selectBranch(String? id) => emit(state.copyWith(branchId: () => id));
  void selectHour(String? h) => emit(state.copyWith(hour: () => h));
  void selectProvider(String p) => emit(state.copyWith(provider: p));

  PaySelection get paySel =>
      state.paySel ??
      PaySelection.initial(
        PayContext.service,
        ios: payIsApple,
        blocked: const {PayMethod.sadad},
      );

  /// Shared picker → the existing payType: Apple Pay, card and STC Pay all
  /// settle through MyFatoorah; BNPL through the chosen provider.
  void selectPay(PaySelection s) => emit(
    state.copyWith(
      paySel: s,
      provider: switch (s.method) {
        PayMethod.bnpl => s.provider == BnplProvider.tabby ? 'tabby' : 'tamara',
        _ => 'myfatoorah',
      },
    ),
  );
  void setFullCar(bool v) => emit(state.copyWith(fullCar: v));
  void setGrade(String g) => emit(state.copyWith(fullGrade: g));
  void setGlassGrade(String id, String g) {
    if (_kLockedGlassGrades.containsKey(id)) return; // windshield stays 0
    emit(state.copyWith(glassGrades: {...state.glassGrades, id: g}));
  }

  Future<void> selectDate(DateTime d) async {
    emit(
      state.copyWith(
        date: () => d,
        hour: () => null,
        hoursLoading: true,
        hoursFailed: false,
      ),
    );
    try {
      final hours = await _repo.hours(d, service: hoursService);
      // Day A's late answer must not paint over day B's slots.
      if (isClosed || state.date != d) return;
      emit(state.copyWith(hours: hours, hoursLoading: false));
    } on LoadFailure {
      if (isClosed || state.date != d) return;
      emit(
        state.copyWith(hours: const [], hoursLoading: false, hoursFailed: true),
      );
    }
  }

  /// Server-validated coupon for THIS package. Network failures /
  /// unavailable codes resolve to the quiet invalid result — never blocking.
  Future<void> applyCoupon(String raw) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty || state.couponBusy) return;
    emit(state.copyWith(couponBusy: true, couponResult: () => null));
    final lang = sl<LocaleCubit>().state.languageCode;
    final res = await _repo.validateCoupon(
      code: code,
      lang: lang,
      // The sheet knows the package + VIN/label only — no carCategory here.
      items: [
        (
          productId: package.id ?? '',
          price: package.price ?? 0,
          carCategory: null,
        ),
      ],
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        couponBusy: false,
        couponResult: () => res,
        couponCode: () => code,
      ),
    );
  }

  void clearCoupon() =>
      emit(state.copyWith(couponResult: () => null, couponCode: () => null));

  /// Display-only discount: min(server discountAmount, package price).
  double get couponDiscount {
    final res = state.couponResult;
    if (res == null || !res.valid) return 0;
    return res.discountAmount.clamp(0.0, package.price ?? 0).toDouble();
  }

  /// The website's buildNote(): tinting + VIN + slot + branch + vehicle,
  /// packed into the note the SP stores on the order.
  String _note(String lang) {
    final branch = state.branches
        .where((b) => b.id == state.branchId)
        .firstOrNull
        ?.name(lang);
    final lines = <String>[
      // Website buildNote parity: one full-car line, or one line per glass.
      if (isTinting && state.fullCar)
        'Full car shading degree: ${_gradeNote(state.fullGrade ?? '', lang)}'
      else if (isTinting)
        for (final (id, ar, en) in _kGlassOptions)
          '${lang == 'ar' ? ar : en}: '
              '${_gradeNote(state.glassGrades[id] ?? '', lang)}',
      if ((vin ?? '').isNotEmpty) 'VIN: $vin',
      if (state.date != null)
        'Date: ${state.date!.toIso8601String().substring(0, 10)} ${state.hour ?? ''}',
      if (branch != null) 'Branch: $branch',
      if (vehicleLabel != null) 'Vehicle: $vehicleLabel',
      'Source: MobileApp',
    ];
    return lines.join('\n');
  }

  /// Whether every tinted glass has a grade (no defaults: pay is blocked).
  bool get tintGradesOk =>
      !isTinting ||
      (state.fullCar
          ? state.fullGrade != null
          : _kGlassOptions.every((o) => state.glassGrades[o.$1] != null));

  /// One tap = one order + payment session ([InFlightLock]).
  final InFlightLock _submitLock = InFlightLock();

  Future<void> submit(BuildContext context, String lang) =>
      _submitLock.run(() => _submitOnce(context, lang));

  Future<void> _submitOnce(BuildContext context, String lang) async {
    final user = sl<AuthBloc>().state.user;
    final ok =
        state.branchId != null &&
        state.date != null &&
        (state.hour ?? '').isNotEmpty &&
        // Never call the SP without a VIN: it cannot create the order.
        vinOk &&
        tintGradesOk;
    if (!ok) {
      emit(state.copyWith(error: true));
      return;
    }
    emit(state.copyWith(phase: _PayPhase.busy, error: false));
    try {
      // Same contract as the website: backend creates the order + session.
      final callback = PaymentCallbacks.of(lang).protection;
      final res = await sl<ApiClient>().post<Map<String, dynamic>>(
        '/api/app/payment/apply',
        body: {
          'payType': state.provider,
          'serviceList': package.id,
          'userId': user?.custId ?? '${user?.userId ?? ''}',
          'vin': vin,
          'note': _note(lang),
          'callbackUrl': callback,
          // Forward the code ONLY when the validate verdict was valid==true;
          // the backend recomputes the discount server-side.
          if ((state.couponResult?.valid ?? false) &&
              (state.couponCode ?? '').isNotEmpty)
            'couponCode': state.couponCode,
        },
        // The SP creates the order AND the gateway invoice (~10 s measured):
        // the default 20 s receive timeout is too tight. Never retried — a
        // retry could create a second invoice (website: no timeout at all).
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      if (isClosed) return;
      final j = res.data ?? const {};
      final url = (j['urlPaytabs'] ?? '').toString();
      final sadad = (j['sadadNumber'] ?? '').toString();
      // URL/Sadad win over messageError — legacy SPs put a success string in
      // MessageError even on success (website behavior).
      if (sadad.isNotEmpty && sadad != 'null') {
        emit(state.copyWith(phase: _PayPhase.sadad, sadadNumber: () => sadad));
      } else if (url.isNotEmpty && url != 'null') {
        if (!context.mounted) return;
        // true = confirmed, false = not paid / closed, null = paid but the
        // confirmation did not come back in time (pending).
        final paid = await Navigator.of(context, rootNavigator: true)
            .push<bool?>(
              MaterialPageRoute(
                builder: (_) => _GatewayPage(
                  url: url,
                  callbackPrefix: callback,
                  provider: state.provider,
                  orderId: j['orderId']?.toString(),
                ),
              ),
            );
        if (isClosed) return;
        emit(
          state.copyWith(
            phase: switch (paid) {
              true => _PayPhase.success,
              null => _PayPhase.pending,
              false => _PayPhase.form,
            },
            orderId: () => j['orderId']?.toString(),
          ),
        );
      } else if ((j['status'] ?? '') == 'success') {
        emit(
          state.copyWith(
            phase: _PayPhase.success,
            orderId: () => j['orderId']?.toString(),
          ),
        );
      } else {
        // No gateway URL, no SADAD bill, no success: nothing was charged.
        // The customer sees the generic payStartFailed; the server's reason
        // (MyFatoorah's, via the SP) goes to the crash/analytics log.
        reportPayStartFailure(status: res.statusCode, body: j);
        final reason = '${j['messageError'] ?? j['MessageError'] ?? ''}';
        emit(state.copyWith(
          phase: reason == 'out_of_stock'
              ? _PayPhase.outOfStock
              : _PayPhase.startFailed,
        ));
      }
    } on DioException catch (e) {
      // The order / invoice could not be created (server error, timeout,
      // offline): the gateway never opened, so nothing was charged.
      reportPayStartFailure(
        status: e.response?.statusCode,
        body: e.response?.data,
        dioType: e.type.name,
      );
      if (!isClosed) emit(state.copyWith(phase: _PayPhase.startFailed));
    }
  }
}

final class _PayView extends StatelessWidget {
  const _PayView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_PayCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    if (state.phase == _PayPhase.success) {
      // Board Prot_Done: the booking number and what was booked.
      return SingleChildScrollView(
        child: _Result(
          icon: Icons.check_circle_rounded,
          color: scheme.primary,
          text: t.paySuccess,
          copyValue: state.orderId,
          copyLabel: t.cpyBookingRef,
          details: Padding(
            padding: const EdgeInsets.only(top: 18),
            child: _BookingSummary(cubit: cubit, lang: lang, editable: false),
          ),
        ),
      );
    }
    if (state.phase == _PayPhase.failed) {
      return _Result(
        icon: Icons.error_outline_rounded,
        color: scheme.error,
        text: t.payFailed,
      );
    }
    if (state.phase == _PayPhase.startFailed) {
      return _Result(
        icon: Icons.error_outline_rounded,
        color: scheme.error,
        text: t.payStartFailed,
      );
    }
    if (state.phase == _PayPhase.outOfStock) {
      return _Result(
        icon: Icons.inventory_2_outlined,
        color: scheme.error,
        text: t.payOutOfStock,
      );
    }
    if (state.phase == _PayPhase.pending) {
      // Money likely taken, confirmation not readable yet — never a failure.
      return _Result(
        icon: Icons.schedule_rounded,
        color: scheme.primary,
        text: t.payPending,
        copyValue: state.orderId,
        copyLabel: t.cpyBookingRef,
      );
    }
    if (state.phase == _PayPhase.sadad) {
      return _Result(
        icon: Icons.pin_outlined,
        color: scheme.primary,
        text: t.paySadad,
        // The SADAD bill number, copyable (owner R9: every reference).
        copyValue: state.sadadNumber,
        copyLabel: t.cpySadadNo,
      );
    }

    if (!state.scheduled) return const _ScheduleStep();

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: BackHeader(title: t.protPayTitle, onBack: cubit.editSchedule),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Board Prot_Pay: «حجزك» — what was picked on the
                  // booking step (package, car, day and time, branch), with
                  // «تعديل» back to that step.
                  _BookingSummary(cubit: cubit, lang: lang),

                  // No garage car picked (a model was chosen by hand): the
                  // payment SP needs the car's VIN to create the order.
                  if (cubit.needsVin) ...[
                    const SizedBox(height: 14),
                    _VinField(cubit: cubit, showError: state.error),
                  ],

                  // Branch, day and time were picked on the booking step.
                  if (cubit.isTinting) ...[
                    const SizedBox(height: 14),
                    Text(
                      t.payTinting,
                      style: TextStyle(
                        fontSize: context.rf(12.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Website toggle: full-car grade OR one grade per glass.
                    Builder(
                      builder: (context) {
                        final isAr =
                            sl<LocaleCubit>().state.languageCode == 'ar';
                        String tr(String ar, String en) => isAr ? ar : en;
                        Widget gradeRow(
                          String label,
                          String? current,
                          void Function(String)? onPick,
                        ) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: context.rf(11.5),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (onPick == null)
                                    Text(
                                      tr(
                                        '0 (بدون تظليل إلا بموافقة طبية)',
                                        '0 (no tint without medical approval)',
                                      ),
                                      style: TextStyle(
                                        fontSize: context.rf(10.5),
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    )
                                  else if (current == null && state.error)
                                    Text(
                                      t.protTintChoose,
                                      style: TextStyle(
                                        fontSize: context.rf(10.5),
                                        fontWeight: FontWeight.w700,
                                        color: scheme.error,
                                      ),
                                    ),
                                ],
                              ),
                              if (onPick != null) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final (g, code, ar, en, pct)
                                        in _kGradeChoices)
                                      SegmentOption(
                                        label: code.isEmpty
                                            ? '${tr(ar, en)} · ≈$pct%'
                                            : '$code ${tr(ar, en)} · ≈$pct%',
                                        fontSize: context.rf(11),
                                        hPadding: 8,
                                        selected: current == g,
                                        onTrack: false,
                                        radius: Corners.pill,
                                        onTap: () => onPick(g),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              children: [
                                SegmentOption(
                                  label: tr('كامل السيارة', 'Full car'),
                                  selected: state.fullCar,
                                  onTrack: false,
                                  radius: Corners.pill,
                                  onTap: () => cubit.setFullCar(true),
                                ),
                                SegmentOption(
                                  label: tr('كل زجاج على حدة', 'Per glass'),
                                  selected: !state.fullCar,
                                  onTrack: false,
                                  radius: Corners.pill,
                                  onTap: () => cubit.setFullCar(false),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (state.fullCar)
                              gradeRow(
                                tr('كامل زجاج السيارة', 'Full car glass'),
                                state.fullGrade,
                                cubit.setGrade,
                              )
                            else
                              for (final (id, ar, en) in _kGlassOptions)
                                gradeRow(
                                  tr(ar, en),
                                  state.glassGrades[id],
                                  _kLockedGlassGrades.containsKey(id)
                                      ? null
                                      : (g) => cubit.setGlassGrade(id, g),
                                ),
                            const SizedBox(height: 4),
                            Text(
                              tr(
                                'الدرجات المتاحة: شفاف، 00، 01، 02، 03، 04 (من الأفتح إلى الأغمق). لا يُسمح بتظليل النوافذ الأمامية أو الزجاج الأمامي إلا بموافقة طبية. النسب تقريبية وقد تختلف حسب نوع الفيلم.',
                                'Available grades: Clear, 00, 01, 02, 03, 04 (lightest to darkest). Front windows / windshield require medical approval. Percentages are approximate and vary by film type.',
                              ),
                              style: TextStyle(
                                fontSize: context.rf(10),
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 14),
                  // Coupon FIRST (above the payment methods) — server-validated;
                  // discount displayed only, forwarded at pay time when valid.
                  const _CouponBox(),
                  const SizedBox(height: 14),
                  PayMethodsSection(
                    payContext: PayContext.service,
                    total:
                        (((cubit.package.price ?? 0) - cubit.couponDiscount)
                                .clamp(0.0, double.infinity))
                            .toDouble(),
                    selection: cubit.paySel,
                    enabled: state.phase != _PayPhase.busy,
                    // This order type has no SADAD path on the backend today.
                    blocked: {PayMethod.sadad: t.pmWhyNoPath},
                    onChanged: cubit.selectPay,
                  ),
                  const SizedBox(height: 12),
                  if (state.error)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        t.formCheckFields,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.error,
                          fontSize: context.rf(12),
                        ),
                      ),
                    ),
                  Builder(
                    builder: (context) {
                      final green = Theme.of(context).colorScheme.onSurface;
                      final price = cubit.package.price ?? 0;
                      final discount = cubit.couponDiscount;
                      final total = (price - discount)
                          .clamp(0.0, double.infinity)
                          .toDouble();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (discount > 0) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  t.pcSubtotal,
                                  style: TextStyle(
                                    fontSize: context.rf(12),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                PriceText(
                                  price: price,
                                  currency: '',
                                  contactForPrice: '',
                                  fontSize: context.rf(12),
                                  color: scheme.onSurface,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  t.cpnCouponDiscount,
                                  style: TextStyle(
                                    fontSize: context.rf(12),
                                    fontWeight: FontWeight.w600,
                                    color: green,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  textDirection: TextDirection.ltr,
                                  children: [
                                    Text(
                                      '−',
                                      style: TextStyle(
                                        fontSize: context.rf(12),
                                        fontWeight: FontWeight.w700,
                                        color: green,
                                      ),
                                    ),
                                    PriceText(
                                      price: discount,
                                      currency: '',
                                      contactForPrice: '',
                                      fontSize: context.rf(12),
                                      color: green,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Divider(
                              height: context.rs(16),
                              color: scheme.outline.withValues(alpha: 0.35),
                            ),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // The label gives way to the price (never
                              // cut): long labels wrap at large text.
                              Flexible(
                                child: Text(
                                  t.protTotal,
                                  style: TextStyle(
                                    fontSize: context.rf(13),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              PriceText(
                                price: total,
                                currency: '',
                                contactForPrice: '',
                                fontSize: context.rf(17),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  PayCta(
                    total:
                        (((cubit.package.price ?? 0) - cubit.couponDiscount)
                                .clamp(0.0, double.infinity))
                            .toDouble(),
                    selection: cubit.paySel,
                    busy: state.phase == _PayPhase.busy,
                    showHeader: false,
                    onPay: () =>
                        context.read<_PayCubit>().submit(context, lang),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Coupon input — the parts-cart pattern: pill TextField + Apply button with
/// an inline spinner; once valid, a green pill with the code + Remove.
final class _CouponBox extends StatefulWidget {
  const _CouponBox();

  @override
  State<_CouponBox> createState() => _CouponBoxState();
}

final class _CouponBoxState extends State<_CouponBox> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.watch<_PayCubit>();
    final state = cubit.state;
    final res = state.couponResult;
    final green = Theme.of(context).colorScheme.onSurface;

    if (res != null && res.valid) {
      return Container(
        padding: EdgeInsetsDirectional.fromSTEB(
          context.rs(14),
          context.rs(6),
          context.rs(6),
          context.rs(6),
        ),
        decoration: BoxDecoration(
          color: green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: green.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, size: 18, color: green),
            SizedBox(width: context.rs(8)),
            Expanded(
              child: Text(
                state.couponCode ?? '',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: context.rf(12.5),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: green,
                ),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: green,
                minimumSize: const Size(44, 36),
                textStyle: TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: context.rf(11.5),
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: cubit.clearCoupon,
              child: Text(t.cpnRemove),
            ),
          ],
        ),
      );
    }

    // reason == 'unavailable' / network failure → quietly invalid: no red.
    final invalid = res != null && !res.valid && !res.unavailable;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _code,
            textDirection: TextDirection.ltr,
            inputFormatters: [
              TextInputFormatter.withFunction(
                (o, n) => n.copyWith(text: n.text.toUpperCase()),
              ),
            ],
            decoration: InputDecoration(
              hintText: t.pcCoupon,
              hintStyle: TextStyle(
                fontSize: context.rf(11.5),
                color: scheme.onSurfaceVariant,
              ),
              prefixIcon: const Icon(Icons.sell_outlined, size: 17),
              isDense: true,
              errorText: invalid
                  ? ((res.message ?? '').isNotEmpty
                        ? res.message
                        : t.pcCouponInvalid)
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          ),
        ),
        SizedBox(width: context.rs(8)),
        FilledButton(
          style: FilledButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: context.rs(18),
              vertical: context.rs(11),
            ),
          ),
          onPressed: state.couponBusy
              ? null
              : () => cubit.applyCoupon(_code.text),
          child: state.couponBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(t.pcApply),
        ),
      ],
    );
  }
}

/// «رقم الهيكل (VIN)»: 17 characters, upper-case, LTR. Shown only when the
/// packages were not picked for a garage car.
final class _VinField extends StatelessWidget {
  const _VinField({required this.cubit, required this.showError});

  final _PayCubit cubit;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return TextFormField(
      initialValue: cubit.vin ?? '',
      textDirection: TextDirection.ltr,
      textCapitalization: TextCapitalization.characters,
      autocorrect: false,
      maxLength: 17,
      inputFormatters: [
        TextInputFormatter.withFunction(
          (o, n) => n.copyWith(
            text: n.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ''),
          ),
        ),
      ],
      onChanged: cubit.setVin,
      decoration: InputDecoration(
        labelText: t.protVinLabel,
        helperText: t.protVinHelper,
        errorText: showError && !_PayCubit.isVin(cubit.vin)
            ? t.protVinError
            : null,
        prefixIcon: Icon(
          Icons.pin_outlined,
          size: 18,
          color: scheme.onSurfaceVariant,
        ),
        border: const OutlineInputBorder(borderRadius: Corners.media),
        isDense: true,
      ),
    );
  }
}

final class _Result extends StatelessWidget {
  const _Result({
    required this.icon,
    required this.color,
    required this.text,
    this.copyValue,
    this.copyLabel,
    this.details,
  });

  final IconData icon;
  final Color color;
  final String text;

  /// An identifier under the text (SADAD number) with its copy button.
  final String? copyValue;
  final String? copyLabel;

  /// Shown above the button (Prot_Done: the booking summary).
  final Widget? details;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icon, size: 52, color: color),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          if ((copyValue ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            CopyableValue(
              label: copyLabel ?? t.cpyReference,
              value: copyValue!.trim(),
              showLabel: false,
              // SADAD numbers read in fours; a booking number as sent.
              grouping: RegExp(r'^\d+$').hasMatch(copyValue!.trim())
                  ? CopyGrouping.fours
                  : CopyGrouping.none,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: TypeScale.title,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          ?details,
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.commonDone),
          ),
        ],
      ),
    );
  }
}

/// Full-screen gateway WebView. When the gateway redirects to the callback
/// URL, the app verifies with /status/{provider} and pops with the result —
/// exactly the website's /payment/callback page, app-side.
final class _GatewayPage extends StatefulWidget {
  const _GatewayPage({
    required this.url,
    required this.callbackPrefix,
    required this.provider,
    this.orderId,
  });

  final String url;
  final String callbackPrefix;
  final String provider;
  final String? orderId;

  @override
  State<_GatewayPage> createState() => _GatewayPageState();
}

/// The gateway route's back handling. Android back and iOS swipe-back would
/// otherwise pop `null`, which the payment step reads as «paid, pending».
/// Leaving by hand is a cancel: the route pops `false`. While the callback
/// is being verified ([verifying]) back is held, so the verdict decides.
@visibleForTesting
final class GatewayBackGuard extends StatelessWidget {
  const GatewayBackGuard({
    required this.verifying,
    required this.child,
    super.key,
  });

  final bool verifying;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<bool?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop || verifying) return;
      Navigator.of(context).pop(false);
    },
    child: child,
  );
}

final class _GatewayPageState extends State<_GatewayPage> {
  late final WebViewController _controller;

  /// The callback came back and /status is being asked: back is held and
  /// a spinner covers the page until the verdict pops the route.
  bool _verifying = false;

  String get callbackPrefix => widget.callbackPrefix;
  String get provider => widget.provider;
  String? get orderId => widget.orderId;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (request.url.startsWith(callbackPrefix) ||
                PaymentCallbacks.matches(
                  request.url,
                  PaymentCallbacks.protectionPath,
                )) {
              unawaited(_verify(request.url));
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Android back / iOS swipe-back would pop null, which reads as
    // «payment pending». Leaving the gateway by hand is a cancel (false);
    // while the confirmation is being verified, back is held.
    return GatewayBackGuard(
      verifying: _verifying,
      child: Material(
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: _verifying
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Text(
                      t.payGatewayTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              Expanded(
                child: _verifying
                    ? const BrandLoader()
                    : SensitiveFlowScope(
                        child: WebViewWidget(controller: _controller),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The return URL's parameters, read like the website's callback page
  /// (readCallbackParams): names case-INSENSITIVE — the payment SPs append
  /// `?Id=<SalesOrderGUID>&PaymentMethod=…`, MyFatoorah adds `paymentId`; the
  /// app read only a lowercase `id`, so the confirmation went out with no
  /// order and a paid order showed as failed — and every extra «?» is a
  /// separator (an SP appending its own query to ours gives two).
  static Map<String, String> callbackParams(String url) =>
      PaymentCallbacks.params(url);

  Future<void> _verify(String callbackUrl) async {
    if (_verifying) return;
    setState(() => _verifying = true);
    final p = callbackParams(callbackUrl);
    final method = (p['paymentmethod'] ?? '').toLowerCase();
    final via = const {'myfatoorah', 'tabby', 'tamara'}.contains(method)
        ? method
        : provider;
    try {
      final res = await sl<ApiClient>().post<Map<String, dynamic>>(
        '/api/app/payment/status/$via',
        body: {
          'salesOrderGuid': p['id'] ?? p['salesorderguid'] ?? p['guid'],
          'orderId':
              p['orderid'] ??
              p['order_id'] ??
              p['payment_id'] ??
              p['paymentid'] ??
              orderId,
          'jobCardGuid': p['jobcardguid'] ?? p['jobcardid'],
        },
        // The status SP checks the gateway AND posts the payment into the
        // ERP: ~16 s measured in production, over the default 20 s budget
        // on a slow network.
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      );
      final ok =
          (res.data?['status'] ?? '').toString().toLowerCase() == 'success';
      if (mounted) Navigator.of(context).pop(ok);
    } on DioException {
      // The customer came back from the gateway but the confirmation never
      // answered: NOT a rejected payment (null = pending), so they are not
      // told to pay again for money that may already be taken.
      if (mounted) Navigator.of(context).pop(null);
    }
  }
}

/// Board ProtectionDetail_Book: package summary, branch, the day strip with
/// per-day capacity, time chips and «أكّد الحجز · price». The payment form
/// (existing website cycle) follows on the same page.
final class _ScheduleStep extends StatelessWidget {
  const _ScheduleStep();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_PayCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final package = cubit.package;
    final facts = PackageFacts(package);
    final branch = state.branches
        .where((b) => b.id == state.branchId)
        .firstOrNull;
    final caption = [
      if (hasCoverage(facts)) coverageLabel(t, facts),
      if (facts.warranty != null) warrantyText(t, facts.warranty!),
    ].join(' · ');
    // Owner rule: links are ink, never brand red.
    final link = AppPalette.of(context).link;

    Future<void> pickBranch() async {
      // r31 #28: the list failed to load — retry instead of an empty sheet.
      if (state.branches.isEmpty && state.branchesFailed) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(t.stateErrorTitle),
            action: SnackBarAction(
              label: t.stateRetry,
              onPressed: cubit.reloadBranches,
            ),
          ),
        );
        unawaited(cubit.reloadBranches());
        return;
      }
      final id = await showAppModalSheet<String>(
        context,
        backgroundColor: scheme.surface,
        builder: (sheet) => SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              const Center(child: SheetHandle()),
              for (final b in state.branches)
                ListTile(
                  minTileHeight: 52,
                  title: Text(b.name(lang)),
                  trailing: b.id == state.branchId
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(b.id),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
      if (id != null) cubit.selectBranch(id);
    }

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.protScheduleTitle)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              // Package card.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: softCardDecoration(context),
                // Large text: the car's top view above the package lines,
                // which then take the card's width (beside it the name ran
                // in a narrow column).
                child: Flex(
                  direction:
                      context.largeText ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: context.largeText
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    // Board ProtectionBooking: the top view sits straight
                    // on the white card (no grey tile).
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: TopDownCar(
                        lit: shapesForZones(facts.zones),
                        height: 112,
                        semanticLabel: package.name(lang),
                      ),
                    ),
                    const SizedBox(width: 14, height: 4),
                    expandedUnless(
                      context.largeText,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TierBadge(
                                grade: protectionMetalOf(package),
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  package.name(lang).trim(),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.65,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (caption.isNotEmpty)
                            Text(
                              caption,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if ((cubit.carName ?? cubit.vehicleLabel ?? '')
                              .isNotEmpty)
                            Text(
                              (cubit.carName ?? cubit.vehicleLabel)!,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: PriceText(
                                    price: package.price,
                                    currency: '',
                                    contactForPrice: t.homeContactForPrice,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  foregroundColor: link,
                                  textStyle: const TextStyle(
                                    fontFamily: kAppFontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                // Back to the packages: this page, then
                                // the detail sheet under it.
                                onPressed: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.maybePop();
                                },
                                child: Text(t.protChangePackage),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Branch row.
              Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: state.branches.isEmpty ? null : pickBranch,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.protBranch,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (branch != null)
                                  Text(
                                    branch.name(lang),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            t.mbChange,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: link,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Board ProtectionDetail_Book (owner 11-03): the day strip of
              // the service booking (AS_Book_Days) — the same
              // /available-days cycle the month grid read; the first open
              // day comes picked so its times show at once. The request
              // (date + hour + branch) is unchanged.
              AvailabilityDayStrip(
                selected: state.date,
                service: cubit.hoursService,
                onPicked: cubit.selectDate,
              ),
              const SizedBox(height: 14),
              Semantics(
                header: true,
                child: Text(
                  t.protTimeTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (state.hoursLoading)
                const Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                )
              else if (state.hours.isNotEmpty)
                TimePills(
                  hours: state.hours,
                  selected: state.hour,
                  onSelect: cubit.selectHour,
                )
              else if (state.hoursFailed && state.date != null)
                HoursLoadFailed(
                  message: t.hoursLoadFailed,
                  retryLabel: t.stateRetry,
                  onRetry: () => cubit.selectDate(state.date!),
                )
              else
                Text(
                  state.date == null ? t.protPickDate : t.protNoHours,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (state.error) ...[
                const SizedBox(height: 10),
                Text(
                  t.formCheckFields,
                  style: TextStyle(color: scheme.error, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        // Sticky «أكّد الحجز · price».
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.86),
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 34),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              // Large text: the amount on its own line above a one-line
              // CTA (the CTA never wraps — «أكّد الحجز · ﷼ 2,816» split).
              child: context.largeText
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PriceText(
                          price: (package.price ?? 0).roundToDouble(),
                          currency: t.currency,
                          contactForPrice: '',
                          fontSize: context.rf(TypeScale.title),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: const RoundedRectangleBorder(
                              borderRadius: Corners.control,
                            ),
                          ),
                          onPressed: cubit.confirmSchedule,
                          child: WordSafeText(t.protConfirmSchedule),
                        ),
                      ],
                    )
                  : FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: cubit.confirmSchedule,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${t.protConfirmSchedule} · '),
                      riyalSpan(fontSize: 17, color: scheme.onPrimary),
                      TextSpan(
                        text: formatPrice((package.price ?? 0).roundToDouble()),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Board Prot_Pay «حجزك»: the package, the car, the picked day and time and
/// the branch, as chosen on the booking step; «تعديل» returns to it.
final class _BookingSummary extends StatelessWidget {
  const _BookingSummary({
    required this.cubit,
    required this.lang,
    this.editable = true,
  });

  final _PayCubit cubit;
  final String lang;

  /// «تعديل» back to the booking step (off once paid).
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = cubit.state;
    final branch = state.branches
        .where((b) => b.id == state.branchId)
        .firstOrNull;
    final car = cubit.carName ?? cubit.vehicleLabel;
    final when = [
      if (state.date != null)
        formatDate(state.date!, DatePatterns.weekdayDayMonth, lang),
      if ((state.hour ?? '').isNotEmpty) twelveHour(state.hour!, lang),
    ].join(' · ');
    final rows = <(String, String)>[
      (t.protSumPackage, cubit.package.name(lang)),
      if ((car ?? '').isNotEmpty) (t.protSumCar, car!),
      if (when.isNotEmpty) (t.protSumWhen, when),
      if (branch != null) (t.protBranch, branch.name(lang)),
    ];
    final label = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    final value = TextStyle(
      fontSize: context.rf(TypeScale.body),
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: softCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.event_outlined,
                size: IconSizes.m,
                color: scheme.onSurface,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(t.protYourBooking, style: value),
                ),
              ),
              if (editable)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: scheme.onSurface,
                  ),
                  onPressed: cubit.editSchedule,
                  child: Text(t.protSumEdit),
                )
              else
                const SizedBox(height: 44),
            ],
          ),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(k, style: label),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(v, textAlign: TextAlign.end, style: value),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Why a protection payment could not start — the server's reason without
/// PII, for the crash / analytics log (the customer sees payStartFailed).
@visibleForTesting
String payStartFailureReason({int? status, Object? body, String? dioType}) {
  String msg = '';
  if (body is Map) {
    for (final k in const [
      'messageError',
      'MessageError',
      'message',
      'Message',
      'error',
      'Error_messages',
      'title',
      'detail',
    ]) {
      final v = body[k];
      if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
        msg = '$v'.trim();
        break;
      }
    }
  } else if (body is String) {
    msg = body.trim();
  }
  // No PII: long digit runs (phones, IDs, cards) and e-mails are masked,
  // and the text is capped.
  msg = msg
      .replaceAll(RegExp(r'\d{6,}'), '#')
      .replaceAll(RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+'), '@')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (msg.length > 200) msg = msg.substring(0, 200);
  return [
    'status=${status ?? '-'}',
    if (dioType != null) 'dio=$dioType',
    if (msg.isNotEmpty) 'server=$msg' else 'server=(no gateway url)',
  ].join(' ');
}

void reportPayStartFailure({int? status, Object? body, String? dioType}) {
  final reason = payStartFailureReason(
    status: status,
    body: body,
    dioType: dioType,
  );
  CrashReporter.recordNonFatal(
    StateError('protection payment did not start: $reason'),
    reason: 'protection_pay_start',
  );
  Analytics.track('protection_pay_start_failed', {'reason': reason});
}
