import '../../../core/design/data_colors.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/router/routes.dart' show appBack;
import '../../../core/design/tokens.dart' show IconSizes, Space, TypeScale;
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/motion.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/layout/text_lines.dart' show ButtonText, TextLines, WordSafeText;
import '../../../shared/car_picker/car_catalog.dart' show catalogKey;
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../domain/protection_models.dart';
import '../../../shared/icons/hj_icons.dart';
import 'tier_badge.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/motion/stagger_in.dart';
import '../domain/protection_zones.dart';
import '../../../shared/widgets/condensed_list.dart';
import '../domain/package_services.dart';
import 'tint_screen.dart';
import 'widgets/top_down_car.dart';
import '../../../core/theme/app_palette.dart';

/// Derived, display-only facts about one package.
final class PackageFacts {
  PackageFacts(this.package)
    : zones = zonesForPackage(package),
      stated = statedPartCount(package),
      warranty = warrantyYears(package);

  final ProtectionPackage package;
  final Set<CarZone> zones;
  final int? stated;
  final int? warranty;

  bool get fullBody => isFullBody(zones);
  int get parts => stated ?? zones.length;
}

/// Board ProtectionCompare «الفروقات»: only what differs between the
/// packages (all from their own descriptions) — glass every package covers
/// as one «في كل الباقات» row, the protected-part count per package
/// («الفضية 6 أجزاء · الذهبية 9 · البلاتينية كامل الهيكل»), the zones only
/// some packages cover (paired as the board pairs them, widest coverage
/// first), then the warranties when they differ. [names] are the short
/// package names, in [facts] order.
List<(String, String)> protectionDiffRows(
  AppLocalizations t,
  List<PackageFacts> facts,
  List<String> names,
) {
  final n = facts.length;
  final ar = t.localeName == 'ar';
  List<int> by(CarZone z) => [
    for (final (i, f) in facts.indexed)
      if (f.zones.contains(z)) i,
  ];
  bool same(List<int> a, List<int> b) =>
      a.length == b.length && a.every(b.contains);
  String who(List<int> idx) {
    if (idx.length == n) return t.protInAllPackages;
    final xs = [for (final i in idx) names[i]];
    if (xs.length == 1) return t.protOnlyPackage(xs.first);
    return t.protAndPackages(xs.sublist(0, xs.length - 1).join('، '), xs.last);
  }

  String short(CarZone z) => switch (z) {
    CarZone.bumper => t.protZoneShortBumper,
    CarZone.handles => t.protZoneShortHandles,
    CarZone.sides => t.protZoneShortSides,
    _ => zoneLabel(t, z),
  };
  String join(List<String> xs) {
    if (ar || xs.length == 1) return xs.join(' و');
    return '${xs.sublist(0, xs.length - 1).join(', ')} and ${xs.last}';
  }

  final rows = <(String, String)>[];
  if (n < 2) return rows;
  if (kGlassZones.every((z) => by(z).length == n)) {
    // ProtectionCompare board: «تظليل حراري لكل الزجاج» (the glass is the
    // tint every package shares).
    rows.add((t.protDiffAllGlassTint, t.protInAllPackages));
  }
  final cover = [for (final f in facts) f.fullBody ? -1 : f.parts];
  if (cover.toSet().length > 1) {
    // The unit is spelled once («الفضية 6 أجزاء · الذهبية 9»).
    final parts = <String>[];
    var unit = false;
    for (final (i, f) in facts.indexed) {
      if (f.fullBody) {
        parts.add('${names[i]} ${t.protFullBody}');
      } else if (!unit) {
        unit = true;
        parts.add(t.protDiffParts(names[i], '${f.parts}'));
      } else {
        parts.add('${names[i]} ${f.parts}');
      }
    }
    rows.add((t.protDiffFront, parts.join(' · ')));
  }
  const groups = [
    [CarZone.bumper, CarZone.hood, CarZone.mirrors],
    [CarZone.windshield, CarZone.sideWindows, CarZone.rearGlass],
    [CarZone.handles, CarZone.sides],
    [CarZone.wheels],
    [CarZone.roof, CarZone.trunk],
  ];
  final partial = <(List<int>, String)>[];
  for (final g in groups) {
    final buckets = <(List<int>, List<CarZone>)>[];
    for (final z in g) {
      final c = by(z);
      if (c.isEmpty || c.length == n) continue;
      final b = buckets.where((b) => same(b.$1, c)).firstOrNull;
      if (b == null) {
        buckets.add((c, [z]));
      } else {
        b.$2.add(z);
      }
    }
    for (final (c, zs) in buckets) {
      partial.add((
        c,
        zs.length == kGlassZones.length && kGlassZones.containsAll(zs)
            ? t.protZoneAllGlass
            : join([for (final z in zs) short(z)]),
      ));
    }
  }
  for (var k = n - 1; k > 0; k--) {
    for (final (c, label) in partial) {
      if (c.length == k) rows.add((label, who(c)));
    }
  }
  final years = [for (final f in facts) f.warranty];
  if (years.every((y) => y != null) && years.toSet().length > 1) {
    rows.add((
      t.protSpecWarranty,
      // Board: «سنتان · 5 سنوات · 7 سنوات» (the row label says «الضمان»).
      [
        for (final y in years) y == 2 ? t.protYearsTwo : t.protSpecYears(y!),
      ].join(' · '),
    ));
  }
  return rows;
}

/// Packages are "tint" when their lines only touch glass.
bool isTintService(ProtectionPackage p) {
  final z = zonesForPackage(p);
  return p.tier == 0 && z.isNotEmpty && kGlassZones.containsAll(z);
}

/// Board copy: «ضمان 5 سنوات», with the Arabic dual «ضمان سنتان» for 2.
String warrantyText(AppLocalizations t, int years) =>
    years == 2 ? t.protWarrantyTwo : t.protWarrantyYears(years);

/// "تحمي N أجزاء" or "كامل الهيكل".
String coverageLabel(AppLocalizations t, PackageFacts f) =>
    f.fullBody ? t.protFullBody : t.protCoversParts(f.parts);

/// Data rule for «اختر مستوى الحماية»: a package is a protection level
/// when the catalogue tiers it (`tier > 0`), or, in an untiered catalogue,
/// when its description names protected car parts (mapped zones, a stated
/// part count, or the full body) and it is not glass-only tint. Anything
/// else in the catalogue (floor mats, rust-proofing, ceramic…) protects no
/// part of the car, so it is an add-on, never a «0 أجزاء محمية» tier.
/// A package whose name states a grade («الباقة الأساسية», «Silver
/// Package») is a level too, even untiered (`tier` 0).
bool isProtectionLevel(ProtectionPackage p, {required bool tiered}) {
  // Floor mats and other cabin accessories are never a protection level,
  // even when the catalogue gives them a tier (Lexus ES: «ارضيات جلد
  // (دايموند)» came back as the only tier, «0 أجزاء محمية»).
  if (isCabinAccessory(p)) return false;
  if (p.tier <= 0 && protectionGradeOf(p) != null) return !isTintService(p);
  if (tiered) return p.tier > 0;
  return !isTintService(p) && hasCoverage(PackageFacts(p));
}

/// Floor mats / cabin accessories sold through the same catalogue. They
/// protect no exterior part, so they stay out of «الحماية والتظليل».
///
/// Judged on the NAME only: every tiered package lists «تلبيس الدواسات» /
/// «Floor mats protection» among its free services, and matching the
/// description dropped all the tiers (Toyota and Lexus alike).
bool isCabinAccessory(ProtectionPackage p) {
  final text = [p.nameAr, p.nameEn].whereType<String>().join(' ').toLowerCase();
  return RegExp(
    r'[اأإ]رضي(ات|ة)|دع[اّ]س|دواس|floor ?mat|car ?mat\b',
  ).hasMatch(text);
}

/// True for anything that protects or tints part of the car: a tier, a
/// package naming protected parts, or glass tint. Floor mats, rust-proofing
/// and the like are false (catalogue extras, not «الحماية والتظليل»).
bool protectsCar(ProtectionPackage p) =>
    !isCabinAccessory(p) &&
    (p.tier > 0 ||
        protectionGradeOf(p) != null ||
        isTintService(p) ||
        hasCoverage(PackageFacts(p)));

/// Grade words in package NAMES → rank, lowest first. Keys are
/// [catalogKey]-folded (case, diacritics, أ/إ/آ → ا, ة → ه, ى → ي), the
/// article «ال» dropped before the lookup.
const Map<String, int> _kGradeWords = {
  // Basic / standard.
  'اساس': 1, 'اساسي': 1, 'اساسيه': 1, 'قياسي': 1, 'قياسيه': 1,
  'ستاندرد': 1, 'BASIC': 1, 'STANDARD': 1,
  // Bronze: none in the catalogue yet; ranked under silver, not after
  // diamond, should one appear.
  'برونز': 2, 'برونزي': 2, 'برونزيه': 2, 'BRONZE': 2,
  'فضي': 3, 'فضيه': 3, 'فضه': 3, 'سيلفر': 3, 'سلفر': 3, 'SILVER': 3,
  'ذهب': 4, 'ذهبي': 4, 'ذهبيه': 4, 'جولد': 4, 'قولد': 4, 'GOLD': 4,
  'GOLDEN': 4,
  'بلاتين': 5, 'بلاتيني': 5, 'بلاتينيه': 5, 'بلاتينيوم': 5,
  'بلاتينوم': 5, 'PLATINUM': 5, 'PLATINIUM': 5,
  'ماس': 6, 'ماسي': 6, 'ماسيه': 6, 'دايموند': 6, 'دياموند': 6,
  'ديموند': 6, 'DIAMOND': 6,
};

/// The grade a package's NAME states — basic 1 < bronze 2 < silver 3 <
/// gold 4 < platinum 5 < diamond 6 — Arabic name first, or null when
/// neither name has one. Whole words only («ماسحات» is not «ماس»).
int? protectionGradeOf(ProtectionPackage p) {
  for (final name in [p.nameAr, p.nameEn]) {
    final words = (name ?? '').split(RegExp(r'[\s\-_/\\()\[\]+&,.،:|]+'));
    for (final raw in words) {
      final w = catalogKey(raw);
      if (w.isEmpty) continue;
      final g =
          _kGradeWords[w] ??
          _kGradeWords[w.replaceFirst(RegExp('^(?:[وبفك]?ال|لل)'), '')];
      if (g != null) return g;
    }
  }
  return null;
}

/// The metal a package's [TierBadge] shows: the grade its NAME states
/// («الباقة الذهبية» → gold), else its API tier on the same scale as
/// [compareProtection] (1 silver → 4 diamond), else null (steel check).
int? protectionMetalOf(ProtectionPackage p) =>
    protectionGradeOf(p) ?? (p.tier > 0 ? (2 + p.tier).clamp(1, 6) : null);

/// Unpriced (null or 0 → «تواصل لمعرفة السعر») sorts after every price.
double _sortPrice(ProtectionPackage p) {
  final v = p.price;
  return v == null || v <= 0 ? double.infinity : v;
}

/// Cheapest first, unpriced last — so a «يبدأ من» card (tint, PPF) never
/// leads with «تواصل لمعرفة السعر» while a priced package exists.
int compareByPriceUnpricedLast(ProtectionPackage a, ProtectionPackage b) =>
    _sortPrice(a).compareTo(_sortPrice(b));

/// Level sequence, lowest grade first (أساسية → فضية → ذهبية → بلاتينية
/// → ماسية), the same on the store rail, the protection page, the compare
/// page and the home block:
/// 1. the grade the NAME states ([protectionGradeOf]) wins, so reversed or
///    zero API tiers never lead with the diamond;
/// 2. else the API tier on the same scale (1 silver → 4 diamond); a level
///    with neither follows the graded ones;
/// 3. ties: the API tier ascending (untiered last), then price ascending
///    (unpriced last); [sortProtectionLevels] then keeps the API order.
///    Price alone put the diamond (3,449) before the platinum (4,599).
int compareProtection(ProtectionPackage a, ProtectionPackage b) {
  const none = 1 << 20;
  int grade(ProtectionPackage p) =>
      protectionGradeOf(p) ?? (p.tier > 0 ? 2 + p.tier : none);
  int tier(ProtectionPackage p) => p.tier > 0 ? p.tier : none;
  var c = grade(a).compareTo(grade(b));
  if (c != 0) return c;
  c = tier(a).compareTo(tier(b));
  if (c != 0) return c;
  return _sortPrice(a).compareTo(_sortPrice(b));
}

/// Add-on sequence: the API tier, then price (unpriced last). Names are
/// not graded here: «ارضيات جلد (دايموند)» is a mat line, not a level.
int _compareAddon(ProtectionPackage a, ProtectionPackage b) {
  final t = a.tier.compareTo(b.tier);
  if (t != 0) return t;
  return _sortPrice(a).compareTo(_sortPrice(b));
}

/// [xs] in [by] order; ties keep the API's own order.
List<ProtectionPackage> _ordered(
  Iterable<ProtectionPackage> xs, [
  int Function(ProtectionPackage, ProtectionPackage) by = compareProtection,
]) {
  final list = xs.indexed.toList()
    ..sort((a, b) {
      final c = by(a.$2, b.$2);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, p) in list) p];
}

/// [xs] in level order ([compareProtection]), basic first; ties keep the
/// API's own order.
List<ProtectionPackage> sortProtectionLevels(Iterable<ProtectionPackage> xs) =>
    _ordered(xs);

/// The levels of [all] (see [isProtectionLevel]), basic first
/// ([compareProtection]).
List<ProtectionPackage> protectionLevelsOf(List<ProtectionPackage> all) {
  final tiered = all.any((p) => p.tier > 0 && !isCabinAccessory(p));
  return _ordered(all.where((p) => isProtectionLevel(p, tiered: tiered)));
}

/// Add-ons: neither a level nor tint (tint has its own entry). Saving
/// bundles first, then single services, each in sequence.
List<ProtectionPackage> protectionAddonsOf(List<ProtectionPackage> all) {
  final tiered = all.any((p) => p.tier > 0 && !isCabinAccessory(p));
  final rest = all.where(
    (p) => !isProtectionLevel(p, tiered: tiered) && !isTintService(p),
  );
  return [
    ..._ordered(rest.where(isSavingBundle), _compareAddon),
    ..._ordered(rest.where((p) => !isSavingBundle(p)), _compareAddon),
  ];
}

/// A saving bundle («باقات توفيرية»): a tiered package, or a catalogue row
/// that combines services («حماية كامل اجزاء السيارة + تظليل»).
bool isSavingBundle(ProtectionPackage p) {
  if (isCabinAccessory(p)) return false;
  if (p.tier > 0) return true;
  final n = '${p.nameAr ?? ''} ${p.nameEn ?? ''}'.toLowerCase();
  return n.contains('+') || n.contains('باقة') || n.contains('package');
}

/// Add-ons that are saving bundles («باقات توفيرية»), in sequence.
List<ProtectionPackage> protectionBundleAddonsOf(List<ProtectionPackage> all) =>
    protectionAddonsOf(all).where(isSavingBundle).toList();

/// Add-ons that are single services («خدمات فردية»): rust-proofing,
/// ceramic, front PPF, floor mats…
List<ProtectionPackage> protectionSingleAddonsOf(List<ProtectionPackage> all) =>
    protectionAddonsOf(all).where((p) => !isSavingBundle(p)).toList();

/// False when the description names no protected parts (rust-proofing,
/// ceramic…) — «تحمي 0 أجزاء» is then hidden rather than shown.
bool hasCoverage(PackageFacts f) => f.fullBody || f.parts > 0;

/// The redesigned protection body: lit top-down car hero, tier cards, a
/// compare sheet, a tint entry and the sticky book bar. Two panes when wide.
final class ProtectionPackagesView extends StatefulWidget {
  const ProtectionPackagesView({
    super.key,
    required this.services,
    required this.onBook,
    this.header,
    this.carLine,
    this.vehicleLabel,
  });

  final List<ProtectionPackage> services;
  final void Function(ProtectionPackage) onBook;
  final Widget? header;

  /// «لسيارتك … · تغيير» — sits at the top of the coverage hero (mockup).
  final Widget? carLine;
  final String? vehicleLabel;

  /// Content width from which the iPad layout (hero | 400 tier pane) is
  /// used; between [kProtFoldWidth] and this, two equal panes (Fold).
  static const double kProtIpadWidth = 840;
  static const double kProtFoldWidth = 640;

  @override
  State<ProtectionPackagesView> createState() => _ProtectionPackagesViewState();
}

final class _ProtectionPackagesViewState extends State<ProtectionPackagesView> {
  late List<PackageFacts> _facts = _tiersOf(widget.services);
  late List<ProtectionPackage> _addons = _addonsOf(widget.services);
  List<ProtectionPackage> get _bundles =>
      _addons.where(isSavingBundle).toList();
  List<ProtectionPackage> get _singles =>
      _addons.where((p) => !isSavingBundle(p)).toList();
  int _selected = 0;

  /// Measured height of the floating book bar (phone layout).
  double _barHeight = 140;

  /// «اختر مستوى الحماية» lists the protection levels only, cheapest
  /// first (board: silver → gold → platinum); see [isProtectionLevel].
  static List<PackageFacts> _tiersOf(List<ProtectionPackage> all) =>
      protectionLevelsOf(all).map(PackageFacts.new).toList();

  /// Extras (rust-proofing, ceramic, floor mats…) for «إضافات».
  static List<ProtectionPackage> _addonsOf(List<ProtectionPackage> all) =>
      protectionAddonsOf(all);

  @override
  void initState() {
    super.initState();
    // Lead with the middle tier when there are tiers (the mockup's gold).
    final tiered = [
      for (final (i, f) in _facts.indexed)
        if (f.package.tier > 0) i,
    ];
    if (tiered.length >= 3) _selected = tiered[1];
  }

  @override
  void didUpdateWidget(ProtectionPackagesView old) {
    super.didUpdateWidget(old);
    if (old.services != widget.services) {
      _facts = _tiersOf(widget.services);
      _addons = _addonsOf(widget.services);
      _selected = _facts.isEmpty ? 0 : _selected.clamp(0, _facts.length - 1);
    }
  }

  List<ProtectionPackage> get _tintServices =>
      widget.services.where(isTintService).toList();

  void _select(int i) => setState(() => _selected = i);

  void _openCompare() {
    final tiered = [
      for (final (i, f) in _facts.indexed)
        if (f.package.tier > 0) i,
    ];
    final idx = tiered.length >= 2
        ? tiered
        : [for (var i = 0; i < _facts.length; i++) i];
    // Board ProtectionCompare: a full page (top bar, car line, columns,
    // legend, «الفروقات», sticky price bar), not a sheet.
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) => Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: _CompareSheet(
            facts: [for (final i in idx) _facts[i]],
            selected: idx.indexOf(_selected),
            carLine: widget.carLine,
            onSelect: (k) => _select(idx[k]),
            onBook: () {
              Navigator.of(pageContext).pop();
              widget.onBook(_facts[_selected].package);
            },
          ),
        ),
      ),
    );
  }

  void _openTint() {
    Navigator.of(
      context,
      // Phone: the tint page over the tab bar (board Tint, its own
      // CTA); wide: inside the shell beside the side nav (iPad_Tint).
      rootNavigator: MediaQuery.sizeOf(context).width < 600,
    ).push(
      MaterialPageRoute<void>(
        builder: (_) => TintScreen(
          services: _tintServices,
          vehicleLabel: widget.vehicleLabel,
          onBook: widget.onBook,
        ),
      ),
    );
  }

  /// No protection level for this car (e.g. only floor mats): say so, and
  /// still offer the tint entry and the add-ons that do exist.
  Widget _noLevels(BuildContext context) {
    final pad = context.rs(16);
    return ListView(
      padding: EdgeInsets.only(
        bottom: context.rs(24) + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        ?widget.header,
        if (widget.carLine != null)
          Padding(
            padding: EdgeInsets.fromLTRB(pad, context.rs(8), pad, 0),
            child: widget.carLine,
          ),
        Padding(
          padding: EdgeInsets.all(context.rs(36)),
          child: Center(
            child: Text(
              AppLocalizations.of(context).protNoPackages,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (_tintServices.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: _TintEntry(onTap: _openTint),
          ),
        if (_bundles.isNotEmpty)
          _AddonList(
            title: AppLocalizations.of(context).protSavingBundles,
            addons: _bundles,
            inset: 16,
            onOpen: widget.onBook,
          ),
        if (_singles.isNotEmpty)
          _AddonList(
            title: AppLocalizations.of(context).protSingleServices,
            addons: _singles,
            inset: 16,
            onOpen: widget.onBook,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_facts.isEmpty) return _noLevels(context);
    final selected = _facts[_selected];
    return LayoutBuilder(
      builder: (context, c) {
        final ipad = c.maxWidth >= ProtectionPackagesView.kProtIpadWidth;
        final wide = c.maxWidth >= ProtectionPackagesView.kProtFoldWidth;
        final tintEntry = _tintServices.isEmpty
            ? null
            : _TintEntry(onTap: _openTint);
        final tiers = _TierList(
          facts: _facts,
          selected: _selected,
          onSelect: _select,
          onCompare: _facts.length > 1 ? _openCompare : null,
          onDetails: (f) => widget.onBook(f.package),
          inset: wide ? 0 : 16,
        );
        void book() => widget.onBook(selected.package);

        if (!wide) {
          // Phone (mockup Protection): hero → tiers → tint row → VAT
          // note, the sticky CTA flush on the bottom safe area.
          final pad = context.rs(16);
          // Board `.sticky`: the bar floats over the list (translucent +
          // blur), and the list scrolls clear of it via bottom padding
          // equal to the bar's measured height.
          return Stack(
            children: [
              Positioned.fill(
                child: ListView(
                  padding: EdgeInsets.only(
                    bottom: _barHeight + context.rs(Space.s),
                  ),
                  children: [
                    ?widget.header,
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad, context.rs(10), pad, 0),
                      child: _CoverageHero(
                        facts: selected,
                        carLine: widget.carLine,
                      ),
                    ),
                    tiers,
                    if (tintEntry != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(pad, 0, pad, 0),
                        child: tintEntry,
                      ),
                    if (_bundles.isNotEmpty)
                      _AddonList(
                        title: AppLocalizations.of(context).protSavingBundles,
                        addons: _bundles,
                        inset: 16,
                        onOpen: widget.onBook,
                      ),
                    if (_singles.isNotEmpty)
                      _AddonList(
                        title: AppLocalizations.of(context).protSingleServices,
                        addons: _singles,
                        inset: 16,
                        onOpen: widget.onBook,
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad + 4,
                        context.rs(Space.s),
                        pad + 4,
                        0,
                      ),
                      child: const _VatNote(),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: _SizeReporter(
                  onHeight: (h) {
                    if ((h - _barHeight).abs() > 0.5) {
                      setState(() => _barHeight = h);
                    }
                  },
                  child: _BookBar(facts: selected, onBook: book),
                ),
              ),
            ],
          );
        }

        // Start pane: the coverage hero filling the height (+ tint row).
        final heroPane = CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                top: ipad ? 0 : 8,
                // iPad: the foot gap lives inside the filled column (below),
                // or the tint row would end flush on the screen edge.
                bottom: ipad ? 0 : 24,
              ),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  children: [
                    ?widget.header,
                    if (ipad)
                      Expanded(
                        child: _CoverageHero(
                          facts: selected,
                          carLine: widget.carLine,
                          tall: true,
                        ),
                      )
                    else
                      // Fold_Protection: a 560 hero card with the tint
                      // row right under it (not stretched to the foot).
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 560),
                          child: _CoverageHero(
                            facts: selected,
                            carLine: widget.carLine,
                            tall: true,
                          ),
                        ),
                      ),
                    // The tint row sits under the hero on iPad and Fold
                    // alike: in the iPad tier column it was cut off by the
                    // price card (iPad_Protection); here the hero flexes.
                    // iPad_Protection has no tint row (the store's «التظليل
                    // الحراري» card opens the tint page); Fold keeps it.
                    if (tintEntry != null && !ipad) ...[
                      const SizedBox(height: 16),
                      tintEntry,
                    ],
                    if (ipad)
                      SizedBox(
                        height: 16 + MediaQuery.paddingOf(context).bottom,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );

        if (ipad) {
          // iPad_Protection: hero | 400px tier column, price card at the
          // bottom of the tier column.
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: heroPane),
                const SizedBox(width: 20),
                SizedBox(
                  width: 400,
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.only(bottom: 8),
                          children: [
                            tiers,
                            if (_bundles.isNotEmpty)
                              _AddonList(
                                title: AppLocalizations.of(
                                  context,
                                ).protSavingBundles,
                                addons: _bundles,
                                inset: 0,
                                onOpen: widget.onBook,
                              ),
                            if (_singles.isNotEmpty)
                              _AddonList(
                                title: AppLocalizations.of(
                                  context,
                                ).protSingleServices,
                                addons: _singles,
                                inset: 0,
                                onOpen: widget.onBook,
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          top: 8,
                          bottom: 16 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: _BookBar(
                          facts: selected,
                          onBook: book,
                          card: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Fold_Protection: two equal panes split at the hinge; the end
        // pane's price bar sits flush on its bottom edge.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: heroPane,
              ),
            ),
            // Fold_Protection: two equal panes, no hinge line drawn.
            Expanded(
              child: StickyBarOverlay(
                bar: _BookBar(facts: selected, onBook: book),
                builder: (context, clearance) => ListView(
                  // Board Fold: the tier pane starts level with the
                  // title in the hero pane (below the status bar).
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.paddingOf(context).top + 26,
                    20,
                    clearance,
                  ),
                  children: [
                    tiers,
                    if (_bundles.isNotEmpty)
                      _AddonList(
                        title: AppLocalizations.of(context).protSavingBundles,
                        addons: _bundles,
                        inset: 0,
                        onOpen: widget.onBook,
                      ),
                    if (_singles.isNotEmpty)
                      _AddonList(
                        title: AppLocalizations.of(context).protSingleServices,
                        addons: _singles,
                        inset: 0,
                        onOpen: widget.onBook,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// «الأسعار شاملة ضريبة القيمة المضافة 15%…» under the phone list.
final class _VatNote extends StatelessWidget {
  const _VatNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context).protVatNote,
      style: TextStyle(
        fontSize: context.rf(11.5),
        height: 1.6,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Start-aligned back button + large title (+ subtitle) for wide panes.
final class ProtWideHeader extends StatelessWidget {
  const ProtWideHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Board iPad/Fold header: 16pt from the top, a 56pt row, 16pt to the
    // panes below.
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 16, 16, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Tooltip(
              message: MaterialLocalizations.of(context).backButtonTooltip,
              child: Material(
                color: scheme.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => appBack(context),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: context.rf(subtitle == null ? 22 : 24),
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: context.rf(12),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The lit car + "تغطية الباقة الذهبية · 9 أجزاء محمية" + zones + warranty.
final class _CoverageHero extends StatelessWidget {
  const _CoverageHero({required this.facts, this.carLine, this.tall = false});

  final PackageFacts facts;
  final Widget? carLine;

  /// Fills the pane height (iPad / Fold) with a bigger car and number.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final name = facts.package.name(lang).trim();
    final zones = zonesText(t, facts.zones);
    final notCovered = zonesText(
      t,
      CarZone.values.where((z) => !facts.zones.contains(z)).toSet(),
    );
    final label = [
      t.protCarProtects(name, zones.isEmpty ? '-' : zones),
      if (notCovered.isNotEmpty) t.protCarNotCovered(notCovered),
    ].join('. ');

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t.protCoverageOf(name),
          style: TextStyle(
            fontSize: context.rf(12.5),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.rs(6)),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          children: [
            Text(
              '${facts.fullBody ? facts.zones.length : facts.parts}',
              style: TextStyle(
                fontSize: context.rf(tall ? 64 : 54),
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                facts.fullBody ? t.protFullBody : t.protPartsProtected,
                style: TextStyle(
                  fontSize: context.rf(13),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (zones.isNotEmpty) ...[
          SizedBox(height: context.rs(10)),
          Text(
            zonesSummary(t, facts.zones),
            style: TextStyle(
              fontSize: context.rf(12),
              height: 1.7,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        if (facts.warranty != null) ...[
          SizedBox(height: context.rs(8)),
          // Board `.pill.brand` (polish pass): plain 13px bold brand-ink
          // text, no capsule; the words carry the meaning, not the colour.
          Text(
            warrantyText(t, facts.warranty!),
            style: TextStyle(
              fontSize: context.rf(13),
              fontWeight: FontWeight.w700,
              color: protBrandInk(context),
            ),
          ),
        ],
        if (tall) ...[SizedBox(height: context.rs(14)), const CarLegend()],
      ],
    );
    final car = TopDownCar(
      lit: shapesForZones(facts.zones),
      // Board: a 240pt car on phones (not scaled up on wider phones).
      height: tall ? 440 : 240,
      semanticLabel: label,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        carLine == null ? context.rs(16) : context.rs(4),
        context.rs(16),
        context.rs(16),
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tall ? 28 : 24),
        border: Border.all(color: scheme.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scheme.surface, scheme.surfaceContainerHighest],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?carLine,
          if (tall)
            Expanded(
              child: Row(
                children: [
                  // Scrolls at large text sizes instead of overflowing the
                  // fixed-height iPad / Fold pane.
                  Expanded(
                    child: Center(child: SingleChildScrollView(child: info)),
                  ),
                  const SizedBox(width: 18),
                  // Scales down in short panes instead of overflowing.
                  Flexible(child: FittedBox(child: car)),
                ],
              ),
            )
          else if (MediaQuery.textScalerOf(context).scale(10) > 13)
            // Large text: the figures take the full width and the car sits
            // under them — never drawn over the big «9» and its caption.
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: context.rs(6)),
                info,
                SizedBox(height: context.rs(12)),
                Center(child: car),
                SizedBox(height: context.rs(12)),
                const CarLegend(),
              ],
            )
          else
            // Board: the text column is top-aligned (6pt under the car
            // line) with the legend pinned to its foot; the car fills the
            // other side.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: context.rs(6)),
                        info,
                        const Spacer(),
                        SizedBox(height: context.rs(12)),
                        const CarLegend(),
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(12)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                    child: car,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "التظليل الحراري وحده" row → the tint screen.
final class _TintEntry extends StatelessWidget {
  const _TintEntry({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(16),
            vertical: context.rs(12),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              HjGlyphIcon(
                HjGlyph.tint,
                color: scheme.primary,
                size: IconSizes.l,
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.protTintOnly,
                      style: TextStyle(
                        fontSize: context.rf(14),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: context.rs(2)),
                    Text(
                      t.protTintOnlySub,
                      style: TextStyle(
                        fontSize: context.rf(11.5),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
                textDirection: Directionality.of(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Header + selectable tier cards.
final class _TierList extends StatelessWidget {
  const _TierList({
    required this.facts,
    required this.selected,
    required this.onSelect,
    required this.onCompare,
    required this.onDetails,
    this.inset = 16,
  });

  final List<PackageFacts> facts;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback? onCompare;
  final void Function(PackageFacts) onDetails;

  /// Side padding; 0 inside an iPad / Fold pane that pads itself.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    return Column(
      children: [
        // Own semantics node: the heading row is not folded into the
        // hero above it.
        Semantics(
          container: true,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              context.rs(inset) + 4,
              context.rs(inset == 0 ? 6 : 18),
              inset == 0 ? 0 : context.rs(inset) - 8,
              context.rs(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      t.protChooseLevel,
                      style: TextStyle(
                        fontSize: context.rf(17),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (onCompare != null)
                  TextButton(
                    onPressed: onCompare,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      foregroundColor: AppPalette.of(context).link,
                    ),
                    child: Text(
                      t.protCompare,
                      style: TextStyle(
                        fontSize: context.rf(12.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final (i, f) in facts.indexed)
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.rs(inset),
              0,
              context.rs(inset),
              context.rs(10),
            ),
            child: TierCard(
              facts: f,
              level: i + 1,
              levels: math.max(4, facts.length),
              previous: i > 0 ? facts[i - 1] : null,
              lang: lang,
              selected: i == selected,
              onSelect: () => onSelect(i),
              onDetails: () => onDetails(f),
              // Staggered entrance (fadeIn + slideY .2, 80 ms apart).
            ).staggerIn(i),
          ),
      ],
    );
  }
}

/// Board Protection `.pips`: the package's grade as a row of small dots —
/// [level] filled of [levels] (filled first at the reading start), in the
/// text colour. The name beside it carries the grade for screen readers.
final class TierPips extends StatelessWidget {
  const TierPips({super.key, required this.level, this.levels = 4});

  final int level;
  final int levels;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < levels; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(
              key: ValueKey('pip-$i-${i < level ? 'on' : 'off'}'),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < level ? ink : null,
                border: i < level ? null : Border.all(color: ink, width: 1.25),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The API tier's metal shield (1 silver / 2 gold / 3 platinum / 4
/// diamond; 0 = steel check) — the same [TierBadge] as the package cards.
/// Prefer `TierBadge(grade: protectionMetalOf(p))` when the package is at
/// hand: its NAME states the grade more reliably than the API tier.
final class TierCoin extends StatelessWidget {
  const TierCoin({super.key, required this.tier, this.size = 30});
  final int tier;
  final double size;

  @override
  Widget build(BuildContext context) =>
      TierBadge(grade: tier > 0 ? (2 + tier).clamp(1, 6) : null, size: size);
}

/// Display form of a raw backend line: collapse spaces, no spaces just
/// inside brackets, no trailing « .», and the common «تضليل» typo fixed
/// («تضليل عازل حراري ( كامل زجاج ) السيارة .» → «تظليل عازل حراري (كامل
/// زجاج) السيارة»). Display only; the data is untouched.
String protDisplayLine(String raw) {
  var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  s = s
      .replaceAll(RegExp(r'\(\s+'), '(')
      .replaceAll(RegExp(r'\s+\)'), ')')
      .replaceAllMapped(RegExp(r'\s+([.،,:؛])'), (m) => m[1]!);
  s = s.replaceAll(RegExp(r'[\s.]+$'), '');
  s = s.replaceAll('تضليل', 'تظليل');
  return s;
}

/// A description line that introduces a list («… وتشمل ٩ اجزاء :»), not
/// an included item: never shown as a check row.
bool isListHeading(String line) {
  final t = line.trim();
  return t.endsWith(':') || t.endsWith('：');
}

/// Lines of [f] that the previous package does not have (max 3).
List<String> packageDifferences(
  PackageFacts f,
  PackageFacts? previous,
  String lang,
) {
  final mine = coverageLines(
    f.package.description(lang),
  ).where((l) => !isListHeading(l)).toList();
  if (previous == null) return mine.take(3).toList();
  final theirs = coverageLines(
    previous.package.description(lang),
  ).map(normalizeArabic).toSet();
  final diff = mine.where((l) => !theirs.contains(normalizeArabic(l))).toList();
  return (diff.isEmpty ? mine : diff).take(3).toList();
}

/// A selectable package card. Selected: brand border + filled check, and
/// it expands with up to 3 differences, the full list and the details link.
final class TierCard extends StatefulWidget {
  const TierCard({
    super.key,
    required this.facts,
    required this.lang,
    required this.selected,
    required this.onSelect,
    required this.onDetails,
    this.previous,
    this.level = 1,
    this.levels = 4,
  });

  final PackageFacts facts;
  final PackageFacts? previous;

  /// Board Protection `.pips`: this package's rank in the grade order
  /// (1 = the entry grade) out of [levels] dots.
  final int level;
  final int levels;
  final String lang;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onDetails;

  @override
  State<TierCard> createState() => _TierCardState();
}

final class _TierCardState extends State<TierCard> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final f = widget.facts;
    final selected = widget.selected;
    final dur = context.motion(const Duration(milliseconds: 220));
    // Mockup: «**تحمي 9 أجزاء** · ضمان 5 سنوات» — coverage in bold ink.
    final sub = TextSpan(
      children: [
        if (hasCoverage(f))
          TextSpan(
            text: coverageLabel(t, f),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        if (f.warranty != null)
          TextSpan(
            text:
                '${hasCoverage(f) ? ' · ' : ''}'
                '${warrantyText(t, f.warranty!)}',
          ),
      ],
    );
    final diffs = packageDifferences(f, widget.previous, widget.lang);
    final sections = parsePackageServices(f.package.description(widget.lang));

    final nameBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WordSafeText(
          f.package.name(widget.lang).trim(),
          style: TextStyle(
            fontSize: context.rf(16.5),
            fontWeight: FontWeight.w800,
          ),
        ),
        if (hasCoverage(f) || f.warranty != null) ...[
          SizedBox(height: context.rs(2)),
          Text.rich(
            sub,
            style: TextStyle(
              fontSize: context.rf(11.5),
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    final priceBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!selected)
          Text(
            t.protFrom,
            style: TextStyle(
              fontSize: context.rf(10.5),
              color: scheme.onSurfaceVariant,
            ),
          ),
        PriceText(
          price: wholeRiyal(f.package.price),
          currency: '',
          contactForPrice: t.homeContactForPrice,
          fontSize: context.rf(16),
        ),
      ],
    );
    final radio = AnimatedContainer(
      duration: dur,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.transparent,
        border: selected
            ? null
            : Border.all(color: scheme.onSurfaceVariant, width: 1.6),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 16, color: scheme.onPrimary)
          : null,
    );
    // The package's metal (gold shield for «الذهبية», …) — replaced the
    // grade dots, which read as decoration, not a grade (owner 2026-11-07).
    final badge =
        TierBadge(grade: protectionMetalOf(f.package), size: context.rs(38));
    // Large text: the name and coverage take the card's width; the price
    // and the radio go on a row under them (beside them the name broke
    // into letters in a fold pane at 2×).
    final stackedHead = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  badge,
                  SizedBox(width: context.rs(12)),
                  Expanded(child: nameBlock),
                ],
              ),
              SizedBox(height: context.rs(8)),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(child: priceBlock),
                  SizedBox(width: context.rs(10)),
                  radio,
                ],
              ),
            ],
          );
    final rowHead = Row(
            children: [
              badge,
              SizedBox(width: context.rs(12)),
              Expanded(child: nameBlock),
              SizedBox(width: context.rs(8)),
              // Capped width + scaleDown: below large text a long price
              // fits the column; at 1× it keeps its natural width.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: context.rs(120)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: priceBlock,
                ),
              ),
              SizedBox(width: context.rs(10)),
              radio,
            ],
          );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: context.rs(22), color: scheme.outlineVariant),
        for (final d in diffs) _CheckLine(text: d),
        if (sections.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() => _all = !_all),
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              textStyle: TextStyle(
                fontFamily: kAppFontFamily,
                fontSize: context.rf(12.5),
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: AnimatedRotation(
              turns: _all ? 0.5 : 0,
              duration: dur,
              child: const Icon(Icons.expand_more_rounded, size: 18),
            ),
            label: Text(t.protAllIncluded),
          ),
        AnimatedSize(
          duration: dur,
          alignment: AlignmentDirectional.topStart,
          child: !_all
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in sections) ...[
                      if (s.kind == ServiceKind.service)
                        _CheckLine(text: s.title)
                      else
                        Padding(
                          padding: EdgeInsets.only(
                            top: context.rs(6),
                            bottom: context.rs(4),
                          ),
                          child: Text(
                            s.title,
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.small),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (s.items.isNotEmpty)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: s.kind == ServiceKind.service
                                ? context.rs(23)
                                : 0,
                            bottom: context.rs(8),
                          ),
                          child: s.kind == ServiceKind.service
                              ? FitChips(items: s.items)
                              : CondensedRows(items: s.items),
                        ),
                    ],
                  ],
                ),
        ),
        Row(
          children: [
            Expanded(
              // Package cards (Protection / Fold_ / iPad_Protection):
              // «شامل الضريبة · التركيب في الفرع»; the sticky bar keeps
              // «… ركّب في يوم واحد».
              child: Text(
                t.protTaxBranchInstall,
                style: TextStyle(
                  fontSize: context.rf(11),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            // Flexible: at 200% text the button label wraps rather than
            // pushing the row 65px past the card.
            Flexible(
              child: TextButton(
                onPressed: widget.onDetails,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppPalette.of(context).link,
                  textStyle: TextStyle(
                    fontFamily: kAppFontFamily,
                    fontSize: context.rf(13),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: ButtonText(t.protPkgDetails, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ],
    );

    // Board `.tier`: radius 22, a soft resting shadow (lifted when
    // selected), a 2pt brand ring when selected and a metallic hairline
    // across the top edge in the tier's colour.
    final accent = switch (f.package.tier) {
      1 => DataColors.tierSilverSwatch,
      2 => DataColors.tierGoldSwatch,
      3 => DataColors.tierPlatinumSwatch,
      4 => DataColors.tierDiamondSwatch,
      _ => null,
    };
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: dur,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: selected ? kTierShadowSelected : kTierShadow,
        ),
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Stack(
              children: [
                if (accent != null)
                  PositionedDirectional(
                    top: 0,
                    start: 22,
                    end: 22,
                    child: ExcludeSemantics(
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(3),
                          ),
                          gradient: LinearGradient(
                            colors: [
                              accent.withValues(alpha: 0),
                              accent.withValues(alpha: 0.9),
                              accent.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      button: true,
                      child: InkWell(
                        // Cards stay white like the board (no grey hover wash).
                        hoverColor: Colors.transparent,
                        onTap: widget.onSelect,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            context.rs(14),
                            context.rs(14),
                            context.rs(14),
                            context.rs(14),
                          ),
                          // Large text or a narrow card (a fold pane in
                          // English): the price under the name, never a
                          // squeezed column of one word per line.
                          child: LayoutBuilder(
                            builder: (context, box) =>
                                context.largeText || box.maxWidth < 300
                                ? stackedHead
                                : rowHead,
                          ),
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: dur,
                      curve: Curves.easeOut,
                      alignment: AlignmentDirectional.topStart,
                      child: selected
                          ? Padding(
                              padding: EdgeInsets.fromLTRB(
                                context.rs(14),
                                0,
                                context.rs(14),
                                context.rs(4),
                              ),
                              child: body,
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _CheckLine extends StatelessWidget {
  const _CheckLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(7)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.check_rounded, size: 15, color: scheme.primary),
          ),
          SizedBox(width: context.rs(8)),
          Expanded(
            child: Text(
              protDisplayLine(text),
              style: TextStyle(
                fontSize: context.rf(12.5),
                height: 1.5,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky footer: picked package + whole-riyal price, then the CTA.
final class _BookBar extends StatelessWidget {
  const _BookBar({
    required this.facts,
    required this.onBook,
    this.card = false,
  });

  final PackageFacts facts;
  final VoidCallback onBook;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    return StickyPriceBar(
      title: facts.package.name(lang).trim(),
      subtitle: t.protTaxInstall,
      price: facts.package.price,
      cta: t.protPickInstallTime,
      onPressed: onBook,
      card: card,
    );
  }
}

/// Shared sticky price + CTA bar (protection, detail, tint).
final class StickyPriceBar extends StatelessWidget {
  const StickyPriceBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.cta,
    required this.onPressed,
    this.icon,
    this.card = false,
  });

  final String title;
  final String subtitle;
  final double? price;
  final String cta;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// iPad: a rounded card at the foot of the side column instead of an
  /// edge-to-edge bar (no bottom safe-area inset of its own).
  final bool card;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final button = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(16),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
          Flexible(child: Text(cta, textAlign: TextAlign.center)),
        ],
      ),
    );
    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Board: t-label bold title, t-cap muted line.
                  // Fold_Protection: a long package name wraps (2 lines
                  // max) instead of running into the price.
                  Text(
                    title,
                    // r31 #40: the package name wraps, never «…».
                    style: TextStyle(
                      fontSize: context.rf(13),
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: context.rf(12),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: context.rs(12)),
            // The exact price (halalas included, MoC) is wider than the
            // old rounded one: at 200% text it scales down to fit, like
            // the tier cards, instead of overflowing.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: PriceText(
                  price: wholeRiyal(price),
                  currency: '',
                  contactForPrice: t.homeContactForPrice,
                  fontSize: context.rf(19),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.rs(10)),
        SizedBox(width: double.infinity, child: button),
      ],
    );
    // Large text: price and CTA share one row (the name above, the tax /
    // warranty line under them) so the bar stays short and the page is
    // visible at rest (Dark_ProtectionDetail at 2× on 320).
    final priceText = PriceText(
      price: wholeRiyal(price),
      currency: '',
      contactForPrice: t.homeContactForPrice,
      fontSize: context.rf(TypeScale.bodyLarge),
    );
    final ctaPainter = TextPainter(
      text: TextSpan(
        text: cta,
        style: DefaultTextStyle.of(context).style.merge(
          TextStyle(
            fontSize: context.rf(TypeScale.subtitle),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final ctaWidth = ctaPainter.width;
    ctaPainter.dispose();
    final Widget compact = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WordSafeText(
          title,
          maxLines: 2,
          style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.rs(Space.xs)),
        // The CTA never wraps: beside the price only when its one-line
        // label fits half the bar, else the price above a full-width CTA.
        // Measured on the bar's own width (a fold pane's bar is half the
        // screen).
        LayoutBuilder(
          builder: (context, box) => ctaWidth + 48 <= box.maxWidth / 2
              ? Row(
                  children: [
                    Flexible(child: priceText),
                    SizedBox(width: context.rs(Space.s)),
                    Expanded(child: button),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    priceText,
                    SizedBox(height: context.rs(Space.xs)),
                    button,
                  ],
                ),
        ),
        WordSafeText(
          subtitle,
          style: TextStyle(
            fontSize: context.rf(TypeScale.small),
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final bar = Container(
      padding: card
          ? const EdgeInsets.all(16)
          : EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(12),
              context.rs(16),
              // Board `.sticky`: 34pt under the button — the home-indicator
              // area on iPhone; never less than that on inset-free screens.
              math.max(MediaQuery.paddingOf(context).bottom, context.rs(34)),
            ),
      decoration: card
          ? BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            )
          : BoxDecoration(
              // Board `.sticky`: 86% surface over a blur (see the
              // BackdropFilter wrapper below).
              color: scheme.surface.withValues(alpha: 0.86),
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
      // Large text: the bar never grows past 35% of the screen — its
      // content scrolls inside it, so the page above stays visible at rest
      // (Dark_ProtectionDetail at 2× on 320 hid the tiles).
      child: context.largeText
          ? ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.3,
              ),
              child: SingleChildScrollView(child: compact),
            )
          : content,
    );
    if (card) return bar;
    // Frosted bar (86% surface over a 20pt blur) with a short fade above
    // it, so the content scrolling underneath never looks cut off.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IgnorePointer(
          child: ExcludeSemantics(
            child: Container(
              height: context.rs(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.surface.withValues(alpha: 0),
                    scheme.surface.withValues(alpha: 0.5),
                  ],
                ),
              ),
            ),
          ),
        ),
        ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: bar,
          ),
        ),
      ],
    );
  }
}

/// Lays a [StickyPriceBar] OVER its scrolling body (board `.sticky`): the
/// content scrolls visibly, blurred, beneath the bar. [builder] gets the
/// bar's measured height so the scroll view ends clear of it (its last item
/// is always reachable above the bar).
final class StickyBarOverlay extends StatefulWidget {
  const StickyBarOverlay({super.key, required this.bar, required this.builder});

  /// Null: no bar, the body gets a zero clearance.
  final Widget? bar;
  final Widget Function(BuildContext context, double clearance) builder;

  @override
  State<StickyBarOverlay> createState() => _StickyBarOverlayState();
}

final class _StickyBarOverlayState extends State<StickyBarOverlay> {
  double _h = 0;

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    if (bar == null) return widget.builder(context, 0);
    return Stack(
      children: [
        Positioned.fill(child: widget.builder(context, _h + context.rs(16))),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          child: _SizeReporter(
            onHeight: (h) {
              if (mounted && (h - _h).abs() > 0.5) setState(() => _h = h);
            },
            child: bar,
          ),
        ),
      ],
    );
  }
}

/// «قارن الباقات» sheet: mini cars side by side.
final class _CompareSheet extends StatefulWidget {
  const _CompareSheet({
    required this.facts,
    required this.selected,
    required this.onSelect,
    required this.onBook,
    this.carLine,
  });

  final List<PackageFacts> facts;
  final int selected;
  final Widget? carLine;
  final ValueChanged<int> onSelect;
  final VoidCallback onBook;

  @override
  State<_CompareSheet> createState() => _CompareSheetState();
}

final class _CompareSheetState extends State<_CompareSheet> {
  late int _sel = widget.selected < 0 ? 0 : widget.selected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final f = widget.facts[_sel];
    final names = [for (final x in widget.facts) _shortName(x, lang)];
    // «الفروقات»: what actually differs between the packages.
    final diffs = protectionDiffRows(t, widget.facts, names);

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.protCompare)),
        Expanded(
          child: StickyBarOverlay(
            bar: StickyPriceBar(
              title: f.package.name(lang).trim(),
              subtitle: t.protTaxInstall,
              price: f.package.price,
              cta: t.protPickInstallTime,
              onPressed: widget.onBook,
            ),
            builder: (context, clearance) => ListView(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 24 + clearance),
              children: [
                if (widget.carLine != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: widget.carLine!,
                  ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, c) {
                    final n = widget.facts.length;
                    final colW = ((c.maxWidth - 8 * (n - 1)) / n).clamp(
                      108.0,
                      220.0,
                    );
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, x) in widget.facts.indexed) ...[
                              if (i > 0) const SizedBox(width: 8),
                              _CompareCol(
                                width: colW,
                                facts: x,
                                lang: lang,
                                title: names[i],
                                selected: i == _sel,
                                onTap: () {
                                  setState(() => _sel = i);
                                  widget.onSelect(i);
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Center(child: CarLegend()),
                if (diffs.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                    child: Semantics(
                      header: true,
                      child: Text(
                        t.protDiffs,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: softCardDecoration(context),
                    child: Column(
                      children: [
                        for (final (i, (label, value)) in diffs.indexed)
                          Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: i == 0
                                ? null
                                : BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                  ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * 0.5,
                                  ),
                                  child: Text(
                                    value,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Board columns say «الذهبية», not «الباقة الذهبية».
  static String _shortName(PackageFacts f, String lang) {
    final n = f.package.name(lang).trim();
    for (final prefix in const ['الباقة ', 'باقة ']) {
      if (n.startsWith(prefix) && n.length > prefix.length) {
        return n.substring(prefix.length);
      }
    }
    return n;
  }
}

final class _CompareCol extends StatelessWidget {
  const _CompareCol({
    required this.width,
    required this.facts,
    required this.lang,
    required this.selected,
    required this.onTap,
    this.title,
  });

  final double width;
  final String? title;
  final PackageFacts facts;
  final String lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final name = title ?? facts.package.name(lang).trim();
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          // Every card stays white like the board; only the border and
          // radio show the selection (no grey hover wash).
          hoverColor: Colors.transparent,
          onTap: onTap,
          child: Container(
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                // Board: coin centred, the radio mark in the top end corner.
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Center(
                      child: TierBadge(
                        grade: protectionMetalOf(facts.package),
                        size: 28,
                      ),
                    ),
                    PositionedDirectional(
                      top: -2,
                      end: 0,
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 22,
                        color: selected ? scheme.primary : scheme.outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                WordSafeText(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(14),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                TopDownCar(
                  lit: shapesForZones(facts.zones),
                  height: 150,
                  semanticLabel: t.protCarProtects(
                    name,
                    zonesText(t, facts.zones),
                  ),
                ),
                const SizedBox(height: 14),
                if (hasCoverage(facts))
                  Text(
                    coverageLabel(t, facts),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.5,
                      fontSize: context.rf(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (facts.warranty != null)
                  Text(
                    warrantyText(t, facts.warranty!),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.5,
                      fontSize: context.rf(12),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                const Spacer(),
                const SizedBox(height: 14),
                PriceText(
                  price: wholeRiyal(facts.package.price),
                  currency: '',
                  contactForPrice: t.homeContactForPrice,
                  fontSize: context.rf(15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «إضافات»: untiered extras (rust-proofing, ceramic…) kept out of the tier
/// list; each opens its detail sheet.
final class _AddonList extends StatelessWidget {
  const _AddonList({
    required this.title,
    required this.addons,
    required this.onOpen,
    this.inset = 16,
  });

  final String title;
  final List<ProtectionPackage> addons;
  final ValueChanged<ProtectionPackage> onOpen;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(inset),
        context.rs(14),
        context.rs(inset),
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.rf(17),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: kTierShadow,
            ),
            child: Column(
              children: [
                for (final (i, a) in addons.indexed)
                  Semantics(
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => onOpen(a),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: i == 0
                            ? null
                            : BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: scheme.outlineVariant),
                                ),
                              ),
                        child: Row(
                          children: [
                            const TierCoin(tier: 0, size: 30),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                a.name(lang),
                                style: TextStyle(
                                  fontSize: context.rf(15),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PriceText(
                              price: wholeRiyal(a.price),
                              currency: '',
                              contactForPrice: t.homeContactForPrice,
                              fontSize: context.rf(15),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              // Forward chevron: auto-mirrors to «‹» in RTL.
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Board `.tier` resting shadow.
const List<BoxShadow> kTierShadow = [
  BoxShadow(
    color: DataColors.tierShadowSoft,
    blurRadius: 2,
    offset: Offset(0, 1),
  ),
  BoxShadow(
    color: DataColors.tierShadowSoft,
    blurRadius: 18,
    offset: Offset(0, 6),
  ),
];

/// Board `.tier:has(:checked)` lifted shadow.
const List<BoxShadow> kTierShadowSelected = [
  BoxShadow(
    color: DataColors.tierShadowLifted,
    blurRadius: 24,
    offset: Offset(0, 8),
  ),
];

/// Reports its child's laid-out height after each layout (post-frame).
final class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) => renderObject.onHeight = onHeight;
}

final class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h != _last) {
      _last = h;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
    }
  }
}
