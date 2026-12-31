import '../../../../shared/widgets/segment_style.dart';
import '../../../../core/theme/app_palette.dart' show AppPalette, MediaInk;
import '../../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/analytics/analytics.dart';
import '../../../../core/design/tokens.dart' hide Motion;
import '../../../../core/utils/motion.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/data/car_benefits.dart';
import '../../../../shared/data/lowest_monthly.dart';
import '../../../../shared/layout/fold_layout.dart' show FoldPanes;
import '../../../../shared/motion/car_hero.dart' show precacheCarImage;
import '../../../../shared/motion/haptic_theme.dart';
import '../../../../shared/motion/motion_tokens.dart';
import '../../../../shared/navigation/sheet_routes.dart';
import '../../../../shared/payments/pay_methods_screen.dart';
import '../../../../shared/payments/pay_models.dart';
import '../../../../shared/payments/pay_widgets.dart' show PayLogos;
import '../../../../shared/widgets/app_media.dart';
import '../../../../shared/widgets/car_benefits.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../../shared/widgets/image_gallery_viewer.dart';
import '../../../../shared/widgets/price_pair.dart';
import '../../../../shared/widgets/price_text.dart';
import '../../../home/domain/home_models.dart';
import '../../../online_store/presentation/widgets/online_specs_view.dart'
    show SpecStatsRow;
import '../../../online_store/domain/online_specs.dart' show exteriorSwatchArgb;
import '../../../online_store/presentation/widgets/paint_swatch.dart';
import '../../../settings/bloc/theme_cubit.dart';
import 'car_real_viewer.dart';
import '../../../../shared/icons/hj_icons.dart';
import '../../../../shared/widgets/hj_car_icon.dart' show iconGlyph;
import '../../../../shared/remote/pack_decor.dart';

export 'car_real_viewer.dart' show CarRealSet, carRealColorOf;

/// THE car page — one journey for an online stock car (car_sheet.dart) and
/// a catalogue model (model_sheet.dart). Sections always come in the
/// mockup order (OnlineCar_Full / ModelDetail_Stock / ModelDetail):
///
///  1. gallery stage, the colour swatches attached under it
///  2. benefits strip (only when an offer gives one)
///  3. real photos of this exact stock car (online cars only)
///  4. name + subtitle (+ «عن الموديل»)
///  5. trim chips, each with its lowest monthly
///  6. price block: cash incl. VAT + «أو من … /شهريًا · أقل قسط بين N بنوك»
///  7. availability
///  8. «مزايا تشملها هذه السيارة»
///  9. specs (collapsible)
///
/// and a sticky bottom bar (price + monthly + the primary action). Absent
/// sections leave no gap.
enum CarPageSection {
  gallery,
  realPhotos,
  title,
  // The inline offer line under the name (spec OFFER_NOTICE `.ofn-i`).
  benefitStrip,
  trims,
  price,
  // The headline specs under the price (owner: specs were buried).
  keySpecs,
  availability,
  benefits,
  // Owner b35: the model's highlights (feature cards) and its photo
  // gallery as their own carousels, before the full specs.
  highlights,
  photos,
  specs,
  // The inline finance calculator (boards OnlineCar / ModelDetail_Stock
  // `.cfg-fin`): after the full specs.
  finance,
}

/// Test / anchor key of a section.
ValueKey<String> carPageSectionKey(CarPageSection s) =>
    ValueKey('car-page-${s.name}');

/// Sections that sit in the start pane of an open foldable (the car, its
/// colours, name, trims and price); the rest go beyond the hinge.
const _startPane = {
  // Boards Fold_ / iPad_ / Duo_Half_Book_OnlineCar: the car and its photos
  // in one pane; name, trims, price, offers and specs in the other.
  CarPageSection.gallery,
  CarPageSection.realPhotos,
};

final class CarPage extends StatelessWidget {
  const CarPage({
    super.key,
    required this.gallery,
    this.swatches,
    this.benefitStrip,
    this.realPhotos,
    required this.title,
    this.trims,
    required this.price,
    this.keySpecs,
    this.availability,
    this.benefits,
    this.highlights,
    this.photos,
    this.specs,
    this.finance,
    this.after = const [],
    required this.bar,
    this.twoPane = false,
  });

  /// The photo stage (usually a [CarGalleryStage]).
  final Widget gallery;

  /// The colour bar attached under the stage (a [CarSwatchBar]).
  final Widget? swatches;
  final Widget? benefitStrip;
  final Widget? realPhotos;
  final Widget title;
  final Widget? trims;
  final Widget price;

  /// The headline specs strip ([CarKeySpecs]) right under the price.
  final Widget? keySpecs;
  final Widget? availability;
  final Widget? benefits;

  /// «المزايا» carousel ([CarHighlightsRail]).
  final Widget? highlights;

  /// «الصور» — the model gallery ([CarPhotosRail]).
  final Widget? photos;
  final Widget? specs;

  /// The inline finance calculator ([CarFinanceCard]) after the specs.
  final Widget? finance;

  /// Anything after the specs (kept short; most pages pass nothing).
  final List<Widget> after;

  /// The sticky bottom bar (a [CarStickyBar]).
  final Widget bar;

  /// An open foldable: the car in the start pane, the rest beside it.
  final bool twoPane;

  /// The sections present, in the one order.
  List<(CarPageSection, Widget)> get sections => [
    (
      CarPageSection.gallery,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [gallery, ?swatches],
      ),
    ),
    if (realPhotos != null) (CarPageSection.realPhotos, realPhotos!),
    (CarPageSection.title, title),
    if (benefitStrip != null) (CarPageSection.benefitStrip, benefitStrip!),
    if (trims != null) (CarPageSection.trims, trims!),
    (CarPageSection.price, price),
    if (keySpecs != null) (CarPageSection.keySpecs, keySpecs!),
    if (availability != null) (CarPageSection.availability, availability!),
    if (benefits != null) (CarPageSection.benefits, benefits!),
    if (highlights != null) (CarPageSection.highlights, highlights!),
    if (photos != null) (CarPageSection.photos, photos!),
    if (specs != null) (CarPageSection.specs, specs!),
    if (finance != null) (CarPageSection.finance, finance!),
  ];

  @override
  Widget build(BuildContext context) {
    final gap = context.rs(Space.l);
    // Sections stack 12 pt apart (long-page budget ≤ 2 screens); the
    // gutter stays 16.
    final vgap = context.rs(Space.m);
    Widget section(CarPageSection s, Widget child) {
      // The stage and the strip run edge to edge; the rest sits in the
      // page gutter.
      final bleed = s == CarPageSection.gallery;
      return KeyedSubtree(
        key: carPageSectionKey(s),
        child: Padding(
          padding: bleed
              ? EdgeInsets.zero
              // The offer line sits 8pt under the name (board `.ofn-i`).
              : s == CarPageSection.benefitStrip
              ? EdgeInsets.fromLTRB(gap, context.rs(8), gap, 0)
              : EdgeInsets.fromLTRB(gap, vgap, gap, 0),
          child: child,
        ),
      );
    }

    List<Widget> build(Iterable<(CarPageSection, Widget)> list) => [
      for (final (s, w) in list) section(s, w),
    ];

    final all = sections;
    final tail = [
      for (final w in after)
        Padding(padding: EdgeInsets.fromLTRB(gap, vgap, gap, 0), child: w),
      SizedBox(height: context.rs(Space.l)),
    ];
    if (twoPane) {
      return FoldPanes(
        start: ListView(
          padding: EdgeInsets.zero,
          children: [
            ...build(all.where((e) => _startPane.contains(e.$1))),
            SizedBox(height: context.rs(Space.xxl)),
          ],
        ),
        end: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
                children: [
                  ...build(all.where((e) => !_startPane.contains(e.$1))),
                  ...tail,
                ],
              ),
            ),
            bar,
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [...build(all), ...tail],
          ),
        ),
        bar,
      ],
    );
  }
}

/* ─────────────────────────── gallery stage ─────────────────────────── */

/// The photo stage: page 0 is [stage] (keeps the card→page Hero and the
/// colour crossfade); the other [photos] follow as swipeable pages. Under
/// the photo a strip of small rounded thumbnails (the current one ringed)
/// jumps straight to any photo, and a «view all» chip with the count opens
/// the grid of every photo, sectioned by [groups] (one label per photo,
/// null = no group). A tap on the photo opens the zoomable viewer. Round
/// buttons ([top]) float over it. Car photos are never cropped (AppMedia
/// carHero: contain) and sit on the stage, never on a white box.
final class CarGalleryStage extends StatefulWidget {
  const CarGalleryStage({
    super.key,
    required this.photos,
    required this.stage,
    required this.height,
    this.groups,
    this.top,
    this.topInset = 0,
    this.morePhotos = const [],
  });

  /// Every photo URL in order; [photos] first is what [stage] shows.
  final List<String> photos;

  /// Photos that are not on the strip (owner b35: the strip follows the
  /// chosen colour) but belong in «عرض كل الصور» — the model gallery.
  final List<GalleryImage> morePhotos;

  /// The group label of each photo («الخارج», «الداخل», «الألوان» …) when
  /// the data types it; null or shorter than [photos] → «كل الصور».
  final List<String?>? groups;
  final Widget stage;
  final double height;
  final Widget? top;

  /// Status-bar inset (a full page runs the stage under it).
  final double topInset;

  @override
  State<CarGalleryStage> createState() => _CarGalleryStageState();
}

/// Test keys of the gallery.
const carGalleryAllKey = ValueKey('car-gallery-all');
ValueKey<String> carGalleryThumbKey(int i) => ValueKey('car-gallery-thumb-$i');
const carGalleryPagesKey = ValueKey('car-gallery-pages');

final class _CarGalleryStageState extends State<CarGalleryStage> {
  late final PageController _pages = PageController();
  final _thumbs = ScrollController();
  int _page = 0;

  static const double _thumbW = 56, _thumbH = 40, _thumbGap = 6;

  @override
  void didUpdateWidget(CarGalleryStage old) {
    super.didUpdateWidget(old);
    // A new colour / trim brings a new photo set: back to its first photo.
    if (old.photos.isNotEmpty &&
        widget.photos.isNotEmpty &&
        old.photos.first != widget.photos.first &&
        _page != 0) {
      _page = 0;
      if (_pages.hasClients) _pages.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  String? _groupOf(int i) {
    final g = widget.groups;
    return g == null || i >= g.length ? null : g[i];
  }

  List<GalleryImage> get _images => [
    for (final (i, u) in widget.photos.indexed)
      GalleryImage(
        url: u,
        caption: _groupOf(i),
        heroTag: i == 0 ? null : 'car-photo-$u',
      ),
  ];

  void _open(int i) =>
      showImageGalleryViewer(context, images: _images, initialIndex: i);

  /// The photos either side of [i] start decoding now (no blank page on
  /// the next swipe).
  void _warm(int i) {
    final w = MediaQuery.sizeOf(context).width.clamp(0, 900).toDouble();
    for (final j in [i - 1, i + 1]) {
      if (j > 0 && j < widget.photos.length) {
        precacheCarImage(context, widget.photos[j], w);
      }
    }
  }

  void _jump(int i) {
    final d = context.motion(MotionTheme.of(context).base);
    if (d == Duration.zero) {
      _pages.jumpToPage(i);
    } else {
      _pages.animateToPage(
        i,
        duration: d,
        curve: MotionTheme.of(context).standard,
      );
    }
  }

  void _revealThumb() {
    if (!_thumbs.hasClients || !_thumbs.position.hasContentDimensions) return;
    final p = _thumbs.position;
    final target =
        (_page * (_thumbW + _thumbGap) - (p.viewportDimension - _thumbW) / 2)
            .clamp(p.minScrollExtent, p.maxScrollExtent);
    final d = context.motion(const Duration(milliseconds: 220));
    d == Duration.zero
        ? _thumbs.jumpTo(target)
        : _thumbs.animateTo(target, duration: d, curve: Curves.easeOut);
  }

  String _photoLabel(AppLocalizations t, int i) {
    final g = (_groupOf(i) ?? '').trim();
    final n = t.galPhotoOf(i + 1, widget.photos.length);
    return g.isEmpty ? n : '$n — $g';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final photos = widget.photos;
    final width = MediaQuery.sizeOf(context).width.clamp(0, 900).toDouble();
    final count = photos.length;
    final body = count <= 1
        ? Semantics(
            button: count == 1,
            label: count == 1 ? _photoLabel(t, 0) : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: count == 1 ? () => _open(0) : null,
              child: widget.stage,
            ),
          )
        : PageView.builder(
            key: carGalleryPagesKey,
            controller: _pages,
            itemCount: count,
            onPageChanged: (i) {
              setState(() => _page = i);
              _warm(i);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _revealThumb();
              });
            },
            itemBuilder: (context, i) => Semantics(
              button: true,
              label: _photoLabel(t, i),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _open(i),
                child: i == 0
                    ? widget.stage
                    : Hero(
                        tag: 'car-photo-${photos[i]}',
                        child: AppMedia(
                          kind: MediaKind.carHero,
                          url: photos[i],
                          decodeWidth: width,
                        ),
                      ),
              ),
            ),
          );
    final band = context.rs(Space.s) + TapTarget.min + context.rs(Space.s);
    return SizedBox(
      height:
          widget.height +
          widget.topInset +
          (count > 1 ? context.rs(Space.s) : 0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Occasion pack: the stage backdrop behind the transparent car
          // (no pack: nothing is drawn).
          const PackSlotFill(slot: 'stage', opacity: .9),
          // CAR_CARD_SPEC (car stage): one 8:3 photo box, fit 82 % of the
          // stage width, capped by the free height, centred between the
          // controls row and the thumbnail band — never under a control.
          LayoutBuilder(
            builder: (context, box) {
              final r = carStagePhotoRect(
                box.biggest,
                top:
                    widget.topInset +
                    (widget.top == null
                        ? context.rs(Space.l)
                        : context.rs(Space.s) +
                              TapTarget.min +
                              context.rs(Space.s)),
                bottom: count > 1 ? band : context.rs(Space.l),
              );
              return Stack(
                children: [
                  Positioned.fromRect(
                    rect: Rect.fromLTWH(
                      r.left - r.width * 0.2,
                      r.bottom - context.rs(Space.s + Space.xxs),
                      r.width * 1.4,
                      context.rs(Space.l),
                    ),
                    child: const CarStageShadow(),
                  ),
                  Positioned.fromRect(
                    key: const ValueKey('car-stage-photo'),
                    rect: r,
                    child: body,
                  ),
                ],
              );
            },
          ),
          if (count > 1)
            PositionedDirectional(
              bottom: context.rs(Space.s),
              start: 0,
              end: 0,
              height: TapTarget.min,
              // Ink for the thumbs even on a stage outside a Material.
              child: Material(
                type: MaterialType.transparency,
                child: Row(
                  key: const ValueKey('car-photo-count'),
                  children: [
                    Expanded(
                      child: ListView.separated(
                        key: const ValueKey('car-gallery-thumbs'),
                        controller: _thumbs,
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsetsDirectional.only(
                          start: context.rs(Space.l),
                          end: context.rs(Space.s),
                        ),
                        itemCount: count,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: _thumbGap),
                        itemBuilder: (context, i) {
                          final on = i == _page;
                          return Semantics(
                            button: true,
                            selected: on,
                            label: _photoLabel(t, i),
                            child: InkWell(
                              key: carGalleryThumbKey(i),
                              borderRadius: Corners.thumb,
                              onTap: () => _jump(i),
                              child: SizedBox(
                                width: _thumbW,
                                height: TapTarget.min,
                                child: Center(
                                  child: AnimatedContainer(
                                    duration: context.motion(
                                      const Duration(milliseconds: 150),
                                    ),
                                    width: _thumbW,
                                    height: _thumbH,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      borderRadius: Corners.thumb,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: pageStageColors(context),
                                      ),
                                      border: Border.all(
                                        width: on ? 2 : 1,
                                        color: on
                                            ? scheme.onSurface
                                            : scheme.outlineVariant,
                                      ),
                                    ),
                                    child: ExcludeSemantics(
                                      child: AppMedia(
                                        kind: MediaKind.carHero,
                                        url: photos[i],
                                        // Small decode: a thumb, not a photo.
                                        decodeWidth: _thumbW * 2,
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
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: context.rs(Space.l),
                      ),
                      child: Semantics(
                        button: true,
                        label: t.galViewAll(count + widget.morePhotos.length),
                        child: ExcludeSemantics(
                          child: Material(
                            color: scheme.surface.withValues(alpha: 0.9),
                            shape: StadiumBorder(
                              side: BorderSide(color: scheme.outlineVariant),
                            ),
                            child: InkWell(
                              key: carGalleryAllKey,
                              customBorder: const StadiumBorder(),
                              onTap: () => showCarPhotoGrid(
                                context,
                                images: [..._images, ...widget.morePhotos],
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: TapTarget.min,
                                  minHeight: TapTarget.min,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.rs(Space.m),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      iconGlyph(
                                        HjGlyph.grid,
                                        size: IconSizes.s,
                                        color: scheme.onSurface,
                                      ),
                                      SizedBox(width: context.rs(Space.xs)),
                                      Text(
                                        '${count + widget.morePhotos.length}',
                                        style: TextStyle(
                                          fontSize: context.rf(TypeScale.small),
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.top != null)
            PositionedDirectional(
              top: widget.topInset + context.rs(Space.s),
              start: context.rs(Space.m),
              end: context.rs(Space.m),
              child: widget.top!,
            ),
        ],
      ),
    );
  }
}

/// The group of a gallery photo from the type the data sends: exterior /
/// interior / details named in Arabic or English; another type as sent;
/// none → null (no group is invented).
///
/// Any other type is a trim code («E», «E HEV»): with [modelName] it reads
/// as the model + trim display name («كامري E»), never the bare code.
String? galleryGroupLabel(
  AppLocalizations t,
  String? type, {
  String? modelName,
}) {
  final k = (type ?? '').trim().toLowerCase();
  if (k.isEmpty) return null;
  if (RegExp(r'inner|interior|inside|داخل').hasMatch(k)) {
    return t.galGroupInterior;
  }
  if (RegExp(r'outer|exterior|outside|خارج').hasMatch(k)) {
    return t.galGroupExterior;
  }
  if (RegExp(r'detail|feature|تفاصيل').hasMatch(k)) return t.galGroupDetails;
  if (RegExp(r'colou?r|لون|ألوان').hasMatch(k)) return t.galColorsTab;
  final model = (modelName ?? '').trim();
  final trim = type!.trim();
  if (model.isEmpty || trim.toLowerCase().contains(model.toLowerCase())) {
    return trim;
  }
  return '$model $trim';
}

/* ─────────────────────────── «كل الصور» grid ─────────────────────────── */

const carPhotoGridKey = ValueKey('car-photo-grid');
ValueKey<String> carPhotoGridTileKey(int i) => ValueKey('car-photo-grid-$i');

/// «عرض كل الصور»: every photo in a full-screen grid, sectioned by group
/// (one «كل الصور» section when the data types none). 2 columns on a
/// phone, 3 from 600 pt, 4 from 900. A tap opens the viewer on that photo.
Future<void> showCarPhotoGrid(
  BuildContext context, {
  required List<GalleryImage> images,
}) => Navigator.of(
  context,
  rootNavigator: true,
).push<void>(MaterialPageRoute(builder: (_) => CarPhotoGrid(images: images)));

final class CarPhotoGrid extends StatelessWidget {
  const CarPhotoGrid({super.key = carPhotoGridKey, required this.images});

  final List<GalleryImage> images;

  /// (label, [global index]) per section, in first-seen order.
  static List<(String?, List<int>)> sectionsOf(List<GalleryImage> images) {
    final out = <(String?, List<int>)>[];
    for (final (i, g) in images.indexed) {
      final label = (g.caption ?? '').trim().isEmpty ? null : g.caption!.trim();
      final at = out.indexWhere((s) => s.$1 == label);
      if (at < 0) {
        out.add((label, [i]));
      } else {
        out[at].$2.add(i);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final w = MediaQuery.sizeOf(context).width;
    // Owner 11-09 (no long pages): a tighter grid — 3 on a phone (2 at 320
    // or large text), 4 from 600, 6 from 900.
    final cols = w >= 900
        ? 6
        : w >= 600
        ? 4
        : (w < 340 || context.largeText)
        ? 2
        : 3;
    final sections = sectionsOf(images);
    final gap = context.rs(Space.s);
    final single = sections.length == 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${t.galAllPhotos} (${images.length})',
          style: TextStyle(
            fontSize: context.rf(TypeScale.title),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          for (final (label, idx) in sections) ...[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                context.rs(Space.l),
                context.rs(Space.l),
                context.rs(Space.l),
                context.rs(Space.s),
              ),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    '${single || label == null ? t.galAllPhotos : label} (${idx.length})',
                    key: ValueKey('car-photo-grid-section-${label ?? 'all'}'),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.bodyLarge),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(Space.l)),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: gap,
                  crossAxisSpacing: gap,
                  childAspectRatio: 4 / 3,
                ),
                delegate: SliverChildBuilderDelegate(childCount: idx.length, (
                  context,
                  k,
                ) {
                  final i = idx[k];
                  final g = images[i];
                  final n = t.galPhotoOf(i + 1, images.length);
                  return Semantics(
                    button: true,
                    label: label == null ? n : '$n — $label',
                    child: InkWell(
                      key: carPhotoGridTileKey(i),
                      borderRadius: Corners.media,
                      onTap: () => showImageGalleryViewer(
                        context,
                        images: images,
                        initialIndex: i,
                      ),
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: Corners.media,
                          border: Border.all(color: scheme.outlineVariant),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: pageStageColors(context),
                          ),
                        ),
                        child: ExcludeSemantics(
                          child: _maybeHero(
                            g.heroTag,
                            AppMedia(
                              kind: MediaKind.carHero,
                              url: g.url,
                              decodeWidth: w / cols,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
          SliverToBoxAdapter(child: SizedBox(height: context.rs(Space.xxl))),
        ],
      ),
    );
  }
}

Widget _maybeHero(String? tag, Widget child) =>
    tag == null ? child : Hero(tag: tag, child: child);

/// The car photos' box aspect (the transparent PNGs are 1200 × 450).
const double kCarStageAspect = 8 / 3;

/// THE home-hero rule (owner: «حجمها صغّرته بزيادة»): on every home layout
/// the car's 8:3 box takes 92 % of the width it is given — the hero's
/// dominant element — and the title, plate / km line, chevron, chips and
/// dots live in bands above or below it, never over it.
const double kHeroCarWidthFactor = 0.92;

/// The height a car band needs so the hero rule's car fits [width].
double heroCarBand(double width) =>
    width * kHeroCarWidthFactor / kCarStageAspect;

/// The car photo's box on a stage of [size] with [top] taken by the
/// controls row and [bottom] by the counter: an 8:3 box, [widthFactor] of
/// the width (82 % on the car page, [kHeroCarWidthFactor] on the homes),
/// capped by the free height, centred in the free band (CAR_CARD_SPEC).
Rect carStagePhotoRect(
  Size size, {
  required double top,
  required double bottom,
  double widthFactor = 0.82,
}) {
  final freeTop = top;
  final freeH = (size.height - top - bottom).clamp(0.0, double.infinity);
  final w = (size.width * widthFactor).clamp(0.0, freeH * kCarStageAspect);
  final h = w / kCarStageAspect;
  final left = (size.width - w) / 2;
  final t = freeTop + (freeH - h) / 2;
  return Rect.fromLTWH(left, t, w, h);
}

/// The one car stage outside the car page (home hero, tracking header):
/// the photo in the 8:3 box of [carStagePhotoRect] between the [top] and
/// [bottom] bands reserved for text and dots, over a contact shadow.
final class CarStageBox extends StatelessWidget {
  const CarStageBox({
    super.key,
    required this.photo,
    this.top = 0,
    this.bottom = 0,
    this.widthFactor = kHeroCarWidthFactor,
    this.shadow = true,
  });

  final Widget photo;
  final double top;
  final double bottom;

  /// The ground shadow under the car. Off when there is no photo: under the
  /// «صورة الموديل غير متاحة» placeholder it read as a stray dot.
  final bool shadow;

  /// Share of the width the 8:3 box takes (the home-hero rule by default).
  final double widthFactor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final r = carStagePhotoRect(
        box.biggest,
        top: top,
        bottom: bottom,
        widthFactor: widthFactor,
      );
      return Stack(
        children: [
          if (shadow)
            Positioned.fromRect(
              rect: Rect.fromLTWH(
                r.left - r.width * 0.2,
                r.bottom - context.rs(Space.s + Space.xxs),
                r.width * 1.4,
                context.rs(Space.l),
              ),
              child: const CarStageShadow(),
            ),
          Positioned.fromRect(
            key: const ValueKey('car-stage-box-photo'),
            rect: r,
            child: photo,
          ),
        ],
      );
    },
  );
}

/// Soft contact shadow under a stage car (light .22 / dark .55).
final class CarStageShadow extends StatelessWidget {
  const CarStageShadow({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              MediaInk.scrim.withValues(alpha: dark ? 0.55 : 0.22),
              MediaInk.scrim.withValues(alpha: 0),
            ],
            // A radial gradient's radius follows the box's SHORTEST side, so
            // on this wide, 16-pt-tall box it painted a small round dot under
            // the middle of the car. Stretched to the box: a flat ellipse.
            transform: const _StretchToBox(),
          ),
        ),
      ),
    );
  }
}

/// Scales a radial gradient horizontally to its box's aspect ratio, so the
/// circle becomes an ellipse that fills the box.
final class _StretchToBox extends GradientTransform {
  const _StretchToBox();

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    if (bounds.height <= 0 || bounds.width <= bounds.height) return null;
    final c = bounds.center;
    return Matrix4.translationValues(c.dx, c.dy, 0)
      ..multiply(Matrix4.diagonal3Values(bounds.width / bounds.height, 1, 1))
      ..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0));
  }
}

/// Round 44-pt surface button over the stage (back / share / heart).
final class CarStageButton extends StatelessWidget {
  const CarStageButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
    this.selected,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;

  /// Toggle state for screen readers (null → plain button).
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      toggled: selected,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: scheme.surface,
          fixedSize: const Size(TapTarget.min, TapTarget.min),
          minimumSize: const Size(TapTarget.min, TapTarget.min),
        ),
        icon: AnimatedSwitcher(
          duration: context.motion(const Duration(milliseconds: 150)),
          child: Icon(
            icon,
            key: ValueKey(icon),
            size: IconSizes.m,
            color: iconColor ?? scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// The stage photo crossfading with the colour (MOTION_V49 #11): keyed
/// by [url]; never cropped.
final class CarStagePhoto extends StatelessWidget {
  const CarStagePhoto({super.key, required this.url, this.altUrl});

  final String? url;

  /// The other language's photo, tried when [url] is missing or fails.
  final String? altUrl;

  @override
  Widget build(BuildContext context) {
    final m = MotionTheme.of(context);
    return AnimatedSwitcher(
      duration: m.base,
      switchInCurve: m.standard,
      switchOutCurve: m.standard,
      layoutBuilder: (cur, prev) =>
          Stack(fit: StackFit.expand, children: [...prev, ?cur]),
      child: AppMedia(
        key: ValueKey(url),
        kind: MediaKind.carHero,
        url: url,
        altUrl: altUrl,
        decodeWidth: MediaQuery.sizeOf(context).width.clamp(0, 900).toDouble(),
      ),
    );
  }
}

/* ─────────────────────────── colour swatches ─────────────────────────── */

/// Keys for tests: the bar, its colour name, its rail and swatch [i].
const carSwatchBarKey = ValueKey('car-swatch-bar');
const carSwatchNameKey = ValueKey('car-swatch-name');
const carSwatchRailKey = ValueKey('car-swatch-rail');
ValueKey<String> carSwatchKey(int i) => ValueKey('car-swatch-$i');

/// The colour picker attached under the stage, on two lines so nothing
/// ever shares a row with the swatches:
///  1. the selected colour's name in full (wraps, never cut) and the
///     caption («6 ألوان» / «ضمن السعر») as a quiet meta after it;
///  2. a horizontal rail of lacquered swatches (44-pt targets) that runs
///     edge to edge, fades only at an edge that has more to scroll, and
///     keeps the selected swatch in view. The selected one carries an ink
///     ring with a gap and a check (never colour alone).
final class CarSwatchBar extends StatelessWidget {
  const CarSwatchBar({
    super.key = carSwatchBarKey,
    required this.colors,
    required this.selected,
    required this.onSelect,
    required this.caption,
    required this.lang,
  });

  final List<CarColor> colors;
  final int selected;
  final ValueChanged<int> onSelect;
  final String caption;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sel = colors.isEmpty
        ? null
        : colors[selected.clamp(0, colors.length - 1)];
    final gutter = context.rs(Space.l);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          top: context.rs(Space.m),
          bottom: context.rs(Space.s),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: context.rs(Space.s),
                runSpacing: context.rs(Space.xxs),
                children: [
                  if (sel != null)
                    Text(
                      carColorName(sel, lang),
                      key: carSwatchNameKey,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  Padding(
                    // Sits on the name's baseline.
                    padding: EdgeInsets.only(bottom: context.rs(Space.xxs)),
                    child: Text(
                      caption,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (sel != null && carInteriorName(sel, lang).isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(bottom: context.rs(Space.xxs)),
                      child: Text(
                        AppLocalizations.of(
                          context,
                        ).cpInterior(carInteriorName(sel, lang)),
                        key: const ValueKey('car-swatch-interior'),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.rs(Space.s)),
            _SwatchRail(
              colors: colors,
              selected: selected,
              onSelect: onSelect,
              lang: lang,
              gutter: gutter,
            ),
          ],
        ),
      ),
    );
  }
}

/// The exterior colour alone, readable («WHITE PEARL/BLACK» → «White
/// Pearl», «PLATINUM WHITE PEARL MC.» → «Platinum White Pearl»; Arabic
/// and mixed-case names stay as sent).
String carColorName(CarColor c, String lang) {
  final n = c.name(lang).trim();
  final i = n.indexOf('/');
  // The ERP's paint-finish codes («… MC.» mica, «… ME.» metallic) are
  // not part of the name a customer reads.
  final ext = (i > 0 ? n.substring(0, i) : n).trim().replaceFirst(
    RegExp(r'\s+(mc|me)\.?$', caseSensitive: false),
    '',
  );
  if (ext != ext.toUpperCase() || !RegExp('[A-Z]').hasMatch(ext)) return ext;
  return ext
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');
}

/// The interior after «/» in an «exterior/interior» name («WHITE
/// PEARL/BLACK» → «Black»), '' when the name has none.
String carInteriorName(CarColor c, String lang) {
  final n = c.name(lang).trim();
  final i = n.indexOf('/');
  if (i < 0) return '';
  final inner = n.substring(i + 1).trim();
  if (inner.isEmpty) return '';
  if (inner != inner.toUpperCase() || !RegExp('[A-Z]').hasMatch(inner)) {
    return inner;
  }
  return inner
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');
}

final class _SwatchRail extends StatefulWidget {
  const _SwatchRail({
    required this.colors,
    required this.selected,
    required this.onSelect,
    required this.lang,
    required this.gutter,
  });

  final List<CarColor> colors;
  final int selected;
  final ValueChanged<int> onSelect;
  final String lang;
  final double gutter;

  @override
  State<_SwatchRail> createState() => _SwatchRailState();
}

final class _SwatchRailState extends State<_SwatchRail> {
  final _scroll = ScrollController();

  /// Content hidden before / after the viewport (drives the edge fades).
  bool _before = false, _after = false;

  static const double _target = TapTarget.min;

  double get _gap => context.rs(Space.s);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_measure);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reveal(animate: false);
      _measure();
    });
  }

  @override
  void didUpdateWidget(_SwatchRail old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected ||
        old.colors.length != widget.colors.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal(animate: true);
      });
    }
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_measure)
      ..dispose();
    super.dispose();
  }

  void _measure() {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    final p = _scroll.position;
    final before = p.extentBefore > 0.5, after = p.extentAfter > 0.5;
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
  }

  /// Scrolls so the selected swatch is fully in view (centred when the
  /// rail overflows); instant under reduced motion.
  void _reveal({required bool animate}) {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    final p = _scroll.position;
    final i = widget.selected.clamp(0, widget.colors.length - 1);
    final start = widget.gutter + i * (_target + _gap);
    final want = (start - (p.viewportDimension - _target) / 2).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    final visible =
        start - p.pixels >= widget.gutter * 0.5 &&
        start + _target - p.pixels <= p.viewportDimension - widget.gutter * 0.5;
    if (visible || (want - p.pixels).abs() < 0.5) return;
    final d = context.motion(MotionTheme.of(context).base);
    if (!animate || d == Duration.zero) {
      _scroll.jumpTo(want);
    } else {
      _scroll.animateTo(
        want,
        duration: d,
        curve: MotionTheme.of(context).standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Visual left / right fades: the scroll start is on the right in RTL.
    final fadeLeft = rtl ? _after : _before;
    final fadeRight = rtl ? _before : _after;
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _measure();
        });
        return false;
      },
      child: ListView.separated(
        key: carSwatchRailKey,
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.symmetric(horizontal: widget.gutter),
        itemCount: widget.colors.length,
        separatorBuilder: (_, _) => SizedBox(width: _gap),
        itemBuilder: (context, i) => _Swatch(
          key: carSwatchKey(i),
          color: widget.colors[i],
          label: carColorName(widget.colors[i], widget.lang),
          selected: i == widget.selected,
          onTap: () {
            if (i != widget.selected) {
              HapticTheme.fire(MotionEvent.paintSwatch);
            }
            widget.onSelect(i);
          },
        ),
      ),
    );
    final fadeW = widget.gutter * 2;
    return SizedBox(
      height: _target,
      child: !fadeLeft && !fadeRight
          ? list
          : LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth <= 0 ? 1.0 : box.maxWidth;
                final f = (fadeW / w).clamp(0.0, 0.3);
                return ShaderMask(
                  key: const ValueKey('car-swatch-fade'),
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => LinearGradient(
                    colors: [
                      MediaInk.scrim.withValues(alpha: fadeLeft ? 0 : 1),
                      MediaInk.scrim,
                      MediaInk.scrim,
                      MediaInk.scrim.withValues(alpha: fadeRight ? 0 : 1),
                    ],
                    stops: [0, f, 1 - f, 1],
                  ).createShader(r),
                  child: list,
                );
              },
            ),
    );
  }
}

/// One swatch: a 44-pt target; the paint disc (32) inside; selected → an
/// ink ring 2 pt wide with a 3 pt gap and a check over the paint.
final class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final CarColor color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const double _disc = 32, _ring = 2, _gap = 3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final argb =
        paintTwoTone(color.nameEn)?.body ?? exteriorSwatchArgb(color.nameEn);
    // The check reads on the paint: dark ink on light paints, white on dark.
    final light = argb == null
        ? scheme.brightness == Brightness.light
        : Color(argb).computeLuminance() > 0.45;
    final d = context.motion(const Duration(milliseconds: 160));
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      child: InkResponse(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: TapTarget.min,
          child: Center(
            child: AnimatedContainer(
              duration: d,
              curve: Curves.easeOutCubic,
              width: _disc + 2 * (_ring + _gap),
              height: _disc + 2 * (_ring + _gap),
              padding: const EdgeInsets.all(_gap),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: _ring,
                  color: selected ? scheme.onSurface : Colors.transparent,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PaintSwatch(color: color, size: _disc),
                  AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: d,
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.check_rounded,
                        key: selected
                            ? const ValueKey('car-swatch-check')
                            : null,
                        size: IconSizes.s,
                        color: light
                            ? MediaInk.inkOnLightChip
                            : MediaInk.onMedia,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ─────────────────────────── benefits strip ─────────────────────────── */

/// The page's benefit strip (OnlineCar_Benefits board): the strongest
/// live benefit + «+N», edge to edge under the stage. Nothing when no
/// offer gives one (OnlineCar_NoBenefits_Full: no gap).
final class CarPageBenefitStrip extends StatefulWidget {
  const CarPageBenefitStrip({
    super.key,
    this.type,
    this.groupId,
    this.brandId,
    this.year,
    this.benefits,
    this.lexus,
  });

  final String? type;
  final String? groupId;
  final String? brandId;

  /// The car's model year (the offer map's year range).
  final String? year;

  /// Overrides (tests / callers that already know).
  final List<CarBenefit>? benefits;
  final bool? lexus;

  @override
  State<CarPageBenefitStrip> createState() => _CarPageBenefitStripState();
}

final class _CarPageBenefitStripState extends State<CarPageBenefitStrip> {
  List<CarBenefit> _benefits = const [];
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _benefits = widget.benefits ?? const [];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || widget.benefits != null) return;
    _started = true;
    try {
      loadCarBenefits(
            brandKey: context.read<ThemeCubit>().state.brandKey,
            type: widget.type,
            groupId: widget.groupId,
            brandId: widget.brandId,
            year: widget.year,
          )
          .then((b) {
            if (mounted && b.isNotEmpty) setState(() => _benefits = b);
          })
          .catchError((Object _) {});
    } catch (_) {
      // No ThemeCubit / injector: no strip.
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final live = [
      for (final b in _benefits)
        if (b.offer.isLiveAt(now)) b,
    ];
    if (live.isEmpty) return const SizedBox.shrink();
    // Spec OFFER_NOTICE `.ofn-i`: the inline line under the name.
    return OfferNotice(benefits: live, inline: true);
  }
}

/* ─────────────────────────── real photos ─────────────────────────── */

/// «صور الموديل · 8 | صور السيارة الفعلية · 6» (OnlineCar_Real board):
/// the photos of THIS stock car beside the model photos. No real photos
/// yet → the OnlineCar_RealEmpty card (never a stand-in photo). The stock
/// number under the tiles is copyable. A real tile opens the
/// OnlineCar_RealViewer (with a chassis / colour switcher when [sets] has
/// more than one).
final class CarRealPhotosSection extends StatefulWidget {
  const CarRealPhotosSection({
    super.key,
    required this.real,
    required this.model,
    this.stockNumber,
    this.sets = const [],
    this.carLabel = '',
  });

  /// Real photos of this exact car (its chassis set, else the shared one).
  final List<String> real;

  /// Every real-photo set of the product, this car's own first; empty →
  /// one set of [real].
  final List<CarRealSet> sets;

  /// The viewer's car line («كامري هايبرد 2025 · E 2.5»).
  final String carLabel;

  /// The model photos (the stage's gallery).
  final List<String> model;

  /// The stock number (SN / VIN) the real photos belong to.
  final String? stockNumber;

  @override
  State<CarRealPhotosSection> createState() => _CarRealPhotosSectionState();
}

final class _CarRealPhotosSectionState extends State<CarRealPhotosSection> {
  /// Real photos first (the board opens on them, empty or not).
  bool _real = true;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final real = widget.real;
    final shown = _real ? real : widget.model;
    final sn = (widget.stockNumber ?? '').trim();

    void open(int i) {
      if (!_real) {
        showImageGalleryViewer(
          context,
          images: [for (final u in shown) GalleryImage(url: u)],
          initialIndex: i,
        );
        return;
      }
      final sets = widget.sets.isEmpty
          ? <CarRealSet>[(sn: widget.stockNumber, color: null, images: real)]
          : widget.sets;
      showCarRealPhotosViewer(
        context,
        sets: sets,
        carLabel: widget.carLabel,
        initialIndex: i,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The shared segmented control (raised thumb + check + bold,
        // `selected`); stacks when a label would wrap in its half.
        // RTL: the real photos sit at the reading end, like the board.
        SegmentTrack(
          labels: [
            t.cpModelPhotos(widget.model.length),
            real.isEmpty ? t.cpRealPhotos : t.cpRealPhotosCount(real.length),
          ],
          optionKeys: const [
            ValueKey('car-model-photos-tab'),
            ValueKey('car-real-photos-tab'),
          ],
          selected: _real ? 1 : 0,
          radius: Corners.pill,
          optionRadius: Corners.pill,
          fontSize: context.rf(TypeScale.small),
          hPadding: 8,
          onSelected: (i) => setState(() => _real = i == 1),
        ),
        SizedBox(height: context.rs(Space.m)),
        if (_real && real.isEmpty)
          const CarRealPhotosEmpty()
        else ...[
          SizedBox(
            height: context.rs(76),
            child: ListView.separated(
              key: ValueKey(_real ? 'car-real-tiles' : 'car-model-tiles'),
              scrollDirection: Axis.horizontal,
              itemCount: shown.length,
              separatorBuilder: (_, _) => SizedBox(width: context.rs(Space.s)),
              itemBuilder: (context, i) => Semantics(
                button: true,
                label: t.cpRealPhotoN(i + 1, shown.length),
                child: GestureDetector(
                  onTap: () => open(i),
                  child: ClipRRect(
                    borderRadius: Corners.control,
                    child: Container(
                      width: context.rs(96),
                      // Dark: the gallery photos carry their own light
                      // studio background — they sit on a light rounded
                      // card so it reads as intended, not as grey boxes.
                      color: scheme.brightness == Brightness.dark
                          ? MediaInk.heroLightCenter
                          : scheme.surfaceContainerHighest,
                      child: AppMedia(
                        kind: _real ? MediaKind.carGallery : MediaKind.carThumb,
                        url: shown[i],
                        decodeWidth: 96,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_real && sn.isNotEmpty) ...[
            SizedBox(height: context.rs(Space.s)),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: context.rs(Space.xs),
              children: [
                Text(
                  '${t.cpRealCaption} ·',
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                CopyableValue(
                  key: const ValueKey('car-stock-number'),
                  label: t.cpStockNumber,
                  value: sn,
                  leading: t.cpStockNumber,
                  showLabel: false,
                  style: TextStyle(fontSize: context.rf(TypeScale.small)),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

/// OnlineCar_RealEmpty: «ستتوفر صور السيارة قريبًا» — no stand-in photo.
final class CarRealPhotosEmpty extends StatelessWidget {
  const CarRealPhotosEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('car-real-photos-empty'),
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.tile,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: IconSizes.l,
            color: scheme.onSurface,
          ),
          SizedBox(height: context.rs(Space.s)),
          Text(
            t.cpRealEmptyTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(TypeScale.bodyLarge),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: context.rs(Space.xs)),
          Text(
            t.cpRealEmptyBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/* ─────────────────────────── title ─────────────────────────── */

/// Name (+ subtitle) with an optional trailing link («عن الموديل»).
final class CarPageTitle extends StatelessWidget {
  const CarPageTitle({
    super.key,
    required this.name,
    this.subtitle = '',
    this.trailing,
  });

  final String name;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Large text: the link goes under the name, which keeps the full width
    // («لاندكروزر» at 2× beside «عن الموديل» had to shrink).
    final large = context.largeText;
    return Flex(
      direction: large ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment:
          large ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        expandedUnless(
          large,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                // Wraps at spaces only (a long name at 2× text scales
                // down to fit instead of breaking mid-word).
                child: WordSafeText(
                  name,
                  maxLines: context.lines(2),
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.hero),
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: context.lines(1),
                  overflow: context.clip,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.small),
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// A trailing text link with a forward chevron («عن الموديل ‹»).
final class CarPageLink extends StatelessWidget {
  const CarPageLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppPalette.of(context).link,
        minimumSize: const Size(TapTarget.min, TapTarget.min),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              fontWeight: FontWeight.w700,
            ),
          ),
          // Forward chevron: mirrors to «‹» in RTL.
          const Icon(Icons.chevron_right_rounded, size: IconSizes.s),
        ],
      ),
    );
  }
}

/// «عن الموديل» as a sheet: the model's description (moved here from the
/// shortened car page, never lost) and, when the catalogue model is
/// known, [onOpenModel] («كل تفاصيل الموديل»: its full page).
Future<void> showCarAboutSheet(
  BuildContext context, {
  required String name,
  required String description,
  VoidCallback? onOpenModel,
}) {
  final t = AppLocalizations.of(context);
  return showAppModalSheet<void>(
    context,
    builder: (sheet) {
      final scheme = Theme.of(sheet).colorScheme;
      final text = description.trim();
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              sheet.rs(Space.xl),
              sheet.rs(Space.xs),
              sheet.rs(Space.xl),
              sheet.rs(Space.xl),
            ),
            child: Column(
              key: const ValueKey('car-about-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                Semantics(
                  header: true,
                  child: Text(
                    t.carAboutModel,
                    style: TextStyle(
                      fontSize: sheet.rf(TypeScale.title),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (name.trim().isNotEmpty)
                  Text(
                    name.trim(),
                    style: TextStyle(
                      fontSize: sheet.rf(TypeScale.small),
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                SizedBox(height: sheet.rs(Space.m)),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      text.isEmpty ? t.cpAboutEmpty : text,
                      style: TextStyle(
                        fontSize: sheet.rf(TypeScale.body),
                        height: 1.7,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                if (onOpenModel != null) ...[
                  SizedBox(height: sheet.rs(Space.l)),
                  OutlinedButton(
                    key: const ValueKey('car-about-open-model'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(TapTarget.min),
                      shape: const RoundedRectangleBorder(
                        borderRadius: Corners.control,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheet).pop();
                      onOpenModel();
                    },
                    child: Text(t.cpAboutOpenModel),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

/* ─────────────────────────── trims ─────────────────────────── */

/// One trim chip: its short name and its own price (5b4bd5b: an online
/// unit shows its price everywhere); no price → its lowest monthly when a
/// bank lists it, else «السعر عند الطلب».
typedef CarTrimChoice = ({
  String label,
  double? price,
  FinanceCarKey? finance,
  bool selected,
  VoidCallback onTap,
});

final class CarTrimChips extends StatelessWidget {
  const CarTrimChips({super.key, required this.trims});

  final List<CarTrimChoice> trims;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(
      fontSize: context.rf(TypeScale.bodyLarge),
      fontWeight: FontWeight.w800,
    );
    final hPad = context.rs(Space.m + 2);
    return LayoutBuilder(
      builder: (context, box) {
        // A chip never wraps and is never cut: when one label (long server
        // trim name, 2–3× text, 320 pt) would not fit the row on one line,
        // the trims stack as full-width rows instead of a scrolling strip.
        final scaler = MediaQuery.textScalerOf(context);
        final dir = Directionality.of(context);
        bool fits(String s) {
          final tp = TextPainter(
            text: TextSpan(
              text: s,
              style: DefaultTextStyle.of(context).style.merge(labelStyle),
            ),
            textDirection: dir,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final ok = tp.width + hPad * 2 + 4 <= box.maxWidth;
          tp.dispose();
          return ok;
        }

        // Large text sizes stack too: a peeking chip cut by the screen
        // edge read as clipped (ts2 at 320).
        final stacked =
            box.maxWidth.isFinite &&
            (context.largeText || trims.any((c) => !fits(c.label)));
        return _chips(context, scheme, labelStyle, hPad, stacked: stacked);
      },
    );
  }

  Widget _chips(
    BuildContext context,
    ColorScheme scheme,
    TextStyle labelStyle,
    double hPad, {
    required bool stacked,
  }) {
    return LowestMonthlyBuilder(
      builder: (context, service) => stacked
          ? Column(
              key: const ValueKey('car-trim-chips'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, c) in trims.indexed) ...[
                  if (i > 0) SizedBox(height: context.rs(Space.s)),
                  _chip(
                    context,
                    scheme,
                    labelStyle,
                    hPad,
                    c,
                    service,
                    stacked: true,
                  ),
                ],
              ],
            )
          : SingleChildScrollView(
              key: const ValueKey('car-trim-chips'),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              // Owner b35: the first chip was clipped (its 2-pt selected edge and
              // its price line): room on every side inside the scroll view.
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(Space.xxs),
                vertical: context.rs(Space.xxs),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, c) in trims.indexed) ...[
                    if (i > 0) SizedBox(width: context.rs(Space.s + 2)),
                    _chip(
                      context,
                      scheme,
                      labelStyle,
                      hPad,
                      c,
                      service,
                      stacked: false,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _chip(
    BuildContext context,
    ColorScheme scheme,
    TextStyle labelStyle,
    double hPad,
    CarTrimChoice c,
    LowestMonthly? service, {
    required bool stacked,
  }) {
    return Semantics(
      button: true,
      selected: c.selected,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.tile,
          side: BorderSide(
            color: c.selected ? scheme.onSurface : scheme.outlineVariant,
            width: c.selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const RoundedRectangleBorder(
            borderRadius: Corners.tile,
          ),
          onTap: c.onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: context.rs(112),
              minHeight: TapTarget.min,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: hPad,
                vertical: context.rs(Space.s + 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c.label,
                    // Rows (stacked) may wrap the name; a chip
                    // is one line and sized to it.
                    maxLines: stacked ? null : 1,
                    softWrap: stacked,
                    style: labelStyle,
                  ),
                  _TrimFigure(
                    price: c.price,
                    monthly: c.finance == null || (c.price ?? 0) <= 0
                        ? null
                        : service
                              ?.of(
                                c.finance!.price == null
                                    ? c.finance!.withPrice(c.price)
                                    : c.finance!,
                              )
                              ?.monthly,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _TrimFigure extends StatelessWidget {
  const _TrimFigure({required this.price, required this.monthly});

  final double? price;
  final double? monthly;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final m = monthly;
    if (m == null || (price ?? 0) > 0) {
      return PriceText(
        price: (price ?? 0) > 0 ? price : null,
        currency: t.currency,
        contactForPrice: t.modelPriceOnRequest,
        fontSize: context.rf(TypeScale.small),
        color: scheme.onSurfaceVariant,
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        PriceText(
          price: m.roundToDouble(),
          currency: t.currency,
          contactForPrice: '',
          fontSize: context.rf(TypeScale.label),
          color: scheme.onSurface,
        ),
        Text(
          t.carCardPerMonth,
          style: TextStyle(
            fontSize: context.rf(TypeScale.caption),
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/* ─────────────────────────── price block ─────────────────────────── */

/// Cash incl. VAT on the start side; «أو من ﷼ X/شهريًا» + «أقل قسط بين N
/// بنوك» (LowestMonthly; tap → how it's made) and «احسب قسطك» (the
/// finance calculator for this car) on the end side; under both, a
/// compact row of the accepted payment methods ([payMethods]; tap → the
/// payment methods page). No price → «السعر عند الطلب» + [onRequestNote].
final class CarPriceBlock extends StatelessWidget {
  const CarPriceBlock({
    super.key,
    required this.price,
    this.finance,
    this.lowest,
    this.showFrom = false,
    this.onRequestNote,
    this.payMethods = true,
    this.financeIt = false,
    this.downPayment,
    this.reservationDeposit,
    this.monthlyRow = true,
  });

  /// The «أو من … /شهريًا» row and its links under the cash price. The car
  /// pages (boards OnlineCar / ModelDetail_Stock) pass false: their monthly
  /// lives in the inline calculator ([CarFinanceCard]) and the sticky bar.
  final bool monthlyRow;

  /// The online unit's `miniDownPayment` («دفعة أولى تبدأ من …») when the
  /// data sends one above 0.

  /// The accepted-payment-methods trust row under the prices.
  final bool payMethods;

  /// The finance minimum down payment (miniDownPayment): «أقل دفعة أولى
  /// للتمويل». Only where finance is meant.
  final double? downPayment;

  /// The online purchase's reservation deposit, from reservation-settings
  /// (the amount the purchase wizard charges): «عربون الحجز».
  final double? reservationDeposit;

  /// «موّلها» under «احسب قسطك» (the model page, backlog r31 #19): opens
  /// the finance application for this car, preselected with the
  /// LowestMonthly bank, term and price.
  final bool financeIt;

  /// Cash price incl. VAT; null / 0 → on request.
  final double? price;
  final FinanceCarKey? finance;

  /// Precomputed LowestMonthly (the online car cross-checks the API's
  /// bank offers first); null → resolved here.
  final LowestMonthlyResult? lowest;

  /// «يبدأ من» (a model's cheapest trim).
  final bool showFrom;
  final String? onRequestNote;

  @override
  Widget build(BuildContext context) {
    if ((price ?? 0) <= 0) return _onRequest(context);
    final Widget figures = lowest != null || finance == null
        ? _build(context, lowest)
        : LowestMonthlyBuilder(
            builder: (context, s) => _build(
              context,
              s?.of(
                finance!.price == null ? finance!.withPrice(price) : finance!,
              ),
            ),
          );
    if (!payMethods) return figures;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        figures,
        SizedBox(height: context.rs(Space.s)),
        const CarPayTrustRow(),
      ],
    );
  }

  Widget _onRequest(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.modelPriceOnRequest,
          style: TextStyle(
            fontSize: context.rf(TypeScale.headline),
            fontWeight: FontWeight.w800,
          ),
        ),
        if ((onRequestNote ?? '').isNotEmpty) ...[
          SizedBox(height: context.rs(Space.xs)),
          Text(
            onRequestNote!,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _build(BuildContext context, LowestMonthlyResult? r) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final cash = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showFrom)
            Text(
              t.storeFrom,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: muted,
              ),
            ),
          PriceText(
            price: price,
            currency: t.currency,
            contactForPrice: t.homeContactForPrice,
            fontSize: context.rf(TypeScale.priceLarge),
            color: scheme.onSurface,
          ),
          // Board OnlineCar: «شامل الضريبة 15% واللوحات».
          Text(
            t.carVatPlates,
            // The meta role (12), one size with the rest of the page meta.
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              height: 1.4,
              color: muted,
            ),
          ),
          if ((reservationDeposit ?? 0) > 0)
            Text.rich(
              key: const ValueKey('car-reservation-deposit'),
              TextSpan(
                children: [
                  TextSpan(text: '${t.cpReservationDeposit} '),
                  riyalSpan(
                    fontSize: context.rf(TypeScale.small),
                    color: muted,
                  ),
                  TextSpan(text: formatPrice(reservationDeposit!)),
                ],
              ),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: muted,
              ),
            ),
          if ((downPayment ?? 0) > 0)
            Text.rich(
              key: const ValueKey('car-down-payment'),
              TextSpan(
                children: [
                  TextSpan(text: '${t.cpDownPaymentFrom} '),
                  riyalSpan(
                    fontSize: context.rf(TypeScale.small),
                    color: muted,
                  ),
                  TextSpan(text: formatPrice(downPayment!)),
                ],
              ),
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                color: muted,
              ),
            ),
        ],
      ),
    );
    if (r == null || !monthlyRow) return cash;
    final accent = scheme.primary;
    // Links are ink (owner rule): brand red stays on the price figure.
    final link = AppPalette.of(context).link;
    final monthly = Semantics(
      button: true,
      child: InkWell(
        key: const ValueKey('car-price-monthly'),
        borderRadius: Corners.control,
        onTap: () => showLowestMonthlyInfo(context, r),
        child: Padding(
          padding: EdgeInsets.all(context.rs(Space.xs)),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 3,
                  children: [
                    Text(
                      t.carCardOrFrom,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: muted,
                      ),
                    ),
                    PriceText(
                      price: r.monthly.roundToDouble(),
                      currency: t.currency,
                      contactForPrice: '',
                      fontSize: context.rf(TypeScale.priceLarge),
                      color: accent,
                    ),
                    Text(
                      t.carCardPerMonth,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: muted,
                      ),
                    ),
                  ],
                ),
                if (r.bankCount > 1)
                  Text(
                    t.lmLowestAmong(r.bankCount),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      color: muted,
                    ),
                  )
                else
                  Text(
                    t.lmWithBank(
                      r.bank.name(Localizations.localeOf(context).languageCode),
                    ),
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.caption),
                      color: muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    // «احسب قسطك»: the finance calculator for this car, prefilled with
    // the lowest monthly's bank and term.
    final calc = Semantics(
      button: true,
      child: InkWell(
        key: const ValueKey('car-price-calc'),
        borderRadius: Corners.control,
        onTap: () {
          Analytics.track('finance_calc_open', {
            'source': financeIt ? 'model' : 'car',
            'term': r.term,
          });
          openLowestMonthlyCalc(context, r);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TapTarget.min),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.rs(Space.xs)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calculate_outlined, size: IconSizes.s, color: link),
                SizedBox(width: context.rs(Space.xs)),
                // Narrow price columns (Duo inner): the label wraps instead
                // of overflowing the row.
                Flexible(
                  child: Text(
                    t.fhCalcTitle,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.label),
                      fontWeight: FontWeight.w800,
                      color: link,
                    ),
                  ),
                ),
                // Forward chevron: mirrors in RTL.
                Icon(
                  Icons.chevron_right_rounded,
                  size: IconSizes.s,
                  color: link,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // Board OnlineCar / ModelDetail_Stock: one column — the cash price,
    // «شامل الضريبة 15% واللوحات» and the down payment; the monthly and
    // its ink links («احسب قسطك», «موّلها») follow on their own row.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        cash,
        SizedBox(height: context.rs(Space.s)),
        Align(alignment: AlignmentDirectional.centerStart, child: monthly),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            calc,
            if (financeIt)
              Semantics(
                button: true,
                child: InkWell(
                  key: const ValueKey('car-price-finance-it'),
                  borderRadius: Corners.control,
                  onTap: () {
                    Analytics.track('finance_apply_open', {
                      'source': 'model',
                      'term': r.term,
                    });
                    openFinanceLeadFor(context, r);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: TapTarget.min),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(Space.xs),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_outlined,
                            size: IconSizes.s,
                            color: link,
                          ),
                          SizedBox(width: context.rs(Space.xs)),
                          Flexible(
                            child: Text(
                              t.finApply,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                fontWeight: FontWeight.w800,
                                color: link,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: IconSizes.s,
                            color: link,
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

/// The compact trust row under the price: «طرق الدفع المتاحة» and the
/// accepted payment brands for a car (the existing pay-method logos);
/// tap → the payment methods page.
final class CarPayTrustRow extends StatelessWidget {
  const CarPayTrustRow({super.key, this.ios});

  /// Apple Pay shown (tests); null → the platform.
  final bool? ios;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: t.pmStripTitle,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('car-pay-trust'),
        borderRadius: Corners.control,
        onTap: () => PayMethodsScreen.openOverSheet(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TapTarget.min),
          child: Builder(
            builder: (context) {
              final icon = HjGlyphIcon(
                HjGlyph.shieldCheck,
                size: IconSizes.s,
                color: scheme.onSurfaceVariant,
              );
              final title = Text(
                t.pmStripTitle,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  color: scheme.onSurfaceVariant,
                ),
              );
              final logos = SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: PayLogos(
                  payStripBrands(PayContext.car, ios: ios ?? payIsApple),
                ),
              );
              final chevron = Icon(
                Icons.chevron_right_rounded,
                size: IconSizes.s,
                color: scheme.onSurfaceVariant,
              );
              // Large text: the title wraps on its own line, the logos
              // under it (never pushed out of the row).
              if (context.largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        icon,
                        SizedBox(width: context.rs(Space.xs)),
                        Expanded(child: title),
                        chevron,
                      ],
                    ),
                    SizedBox(height: context.rs(Space.xs)),
                    logos,
                  ],
                );
              }
              return Row(
                children: [
                  icon,
                  SizedBox(width: context.rs(Space.xs)),
                  title,
                  SizedBox(width: context.rs(Space.s)),
                  Expanded(child: logos),
                  chevron,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/* ─────────────────────────── availability ─────────────────────────── */

/// «✓ متوفر أونلاين: 3 سيارات» (tap → the online list when given), or a
/// muted line («غير متاحة أونلاين حاليًا»).
final class CarAvailabilityLine extends StatelessWidget {
  const CarAvailabilityLine({
    super.key,
    required this.text,
    this.available = true,
    this.onTap,
  });

  final String text;
  final bool available;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: onTap == null ? 0 : TapTarget.min),
      child: Row(
        children: [
          iconGlyph(
            available ? Icons.check_rounded : HjGlyph.store,
            size: IconSizes.s,
            color: available ? scheme.primary : scheme.onSurfaceVariant,
          ),
          SizedBox(width: context.rs(Space.s)),
          Expanded(
            child: Text(
              text,
              // The meta role (12), bold.
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                fontWeight: FontWeight.w700,
                color: available ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              size: IconSizes.m,
              color: scheme.onSurfaceVariant,
            ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/* ─────────────────────────── specs ─────────────────────────── */

/// «المواصفات» as a collapsible section: closed, its header carries the
/// key figures in one line; open, the stat tiles + «المواصفات الكاملة».
final class CarSpecsSection extends StatefulWidget {
  const CarSpecsSection({
    super.key,
    required this.stats,
    this.onFullSpecs,
    this.initiallyExpanded = false,
  });

  /// (value, label) pairs.
  final List<(String, String)> stats;
  final VoidCallback? onFullSpecs;
  final bool initiallyExpanded;

  @override
  State<CarSpecsSection> createState() => _CarSpecsSectionState();
}

final class _CarSpecsSectionState extends State<CarSpecsSection> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final summary = [
      for (final s in widget.stats.take(3)) '${s.$1} ${s.$2}',
    ].join(' · ');
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.tile,
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              key: const ValueKey('car-specs-toggle'),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ControlHeights.listRow,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(Space.l),
                    vertical: context.rs(Space.s),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.tabSpecs,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.subtitle),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (!_open && summary.isNotEmpty)
                              Text(
                                summary,
                                maxLines: context.lines(1),
                                overflow: context.clip,
                                style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: context.motion(
                          const Duration(milliseconds: 220),
                        ),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: IconSizes.l,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: context.motion(const Duration(milliseconds: 220)),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.rs(Space.m),
                      0,
                      context.rs(Space.m),
                      context.rs(Space.s),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SpecStatsRow(stats: widget.stats),
                        if (widget.onFullSpecs != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: CarPageLink(
                              label: t.csFullSpecs,
                              onTap: widget.onFullSpecs!,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/* ─────────────────────────── sticky bar ─────────────────────────── */

/// The sticky bottom bar: the price and its monthly (LowestMonthly) at
/// the start, the primary action at the end (+ an optional companion).
final class CarStickyBar extends StatelessWidget {
  const CarStickyBar({
    super.key,
    required this.price,
    this.finance,
    this.lowest,
    this.onRequestNote,
    required this.ctaLabel,
    required this.onCta,
    this.companion,
  });

  final double? price;
  final FinanceCarKey? finance;
  final LowestMonthlyResult? lowest;

  /// Under «السعر عند الطلب» when there is no price.
  final String? onRequestNote;
  final String ctaLabel;
  final VoidCallback? onCta;

  /// A square companion beside the CTA (the cart).
  final Widget? companion;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final hasPrice = (price ?? 0) > 0;
    Widget figures(LowestMonthlyResult? r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasPrice)
          PriceText(
            price: price,
            currency: t.currency,
            contactForPrice: '',
            fontSize: context.rf(TypeScale.headline),
            color: scheme.onSurface,
          )
        else
          Text(
            t.modelPriceOnRequest,
            style: TextStyle(
              fontSize: context.rf(TypeScale.bodyLarge),
              fontWeight: FontWeight.w800,
            ),
          ),
        if (r != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 2,
            children: [
              PriceText(
                price: r.monthly.roundToDouble(),
                currency: t.currency,
                contactForPrice: '',
                fontSize: context.rf(TypeScale.bodyLarge),
                color: scheme.primary,
              ),
              Text(
                t.carCardPerMonth,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.caption),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          )
        else if (!hasPrice && (onRequestNote ?? '').isNotEmpty)
          Text(
            onRequestNote!,
            maxLines: context.lines(1),
            overflow: context.clip,
            style: TextStyle(
              fontSize: context.rf(TypeScale.caption),
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    final left = !hasPrice || lowest != null || finance == null
        ? figures(hasPrice ? lowest : null)
        : LowestMonthlyBuilder(
            builder: (context, s) => figures(
              s?.of(
                finance!.price == null ? finance!.withPrice(price) : finance!,
              ),
            ),
          );
    return DecoratedBox(
      key: const ValueKey('car-sticky-bar'),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.rs(Space.l),
            context.rs(Space.m),
            context.rs(Space.l),
            context.rs(Space.m),
          ),
          // r31 #40: at large text the CTA takes its own full-width row
          // under the price instead of squeezing it.
          child: Builder(
            builder: (context) {
              final big = MediaQuery.textScalerOf(context).scale(10) > 13;
              final cta = FilledButton(
                onPressed: onCta,
                style: FilledButton.styleFrom(
                  minimumSize: Size(
                    big ? 0 : context.rs(140),
                    context.rs(ControlHeights.button),
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: Corners.control,
                  ),
                ),
                child: Text(
                  ctaLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.bodyLarge),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );
              final actions = [
                if (big) Expanded(child: cta) else cta,
                if (companion != null) ...[
                  SizedBox(width: context.rs(Space.s + 2)),
                  companion!,
                ],
              ];
              if (big) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    left,
                    SizedBox(height: context.rs(Space.s)),
                    Row(children: actions),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: left),
                  SizedBox(width: context.rs(Space.m)),
                  ...actions,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
