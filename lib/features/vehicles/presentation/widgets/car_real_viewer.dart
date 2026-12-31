import '../../../../shared/layout/text_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_brand.dart';
import '../../../../core/theme/theme_factory.dart';
import '../../../settings/bloc/theme_cubit.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/share/platform_share.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../shared/widgets/copyable_value.dart';
import '../../../home/domain/home_models.dart' show CarColor;
import '../../../online_store/presentation/widgets/paint_swatch.dart';

/// One set of real photos of a stock car: one chassis ([sn]) in one
/// colour ([color], from the car's swatches by colorId; null when the
/// colour is not among them).
typedef CarRealSet = ({String? sn, CarColor? color, List<String> images});

/// The exterior colour alone («WHITE PEARL/BLACK» → «White Pearl»).
String carRealColorName(CarColor? c, String lang) {
  if (c == null) return '';
  final n = c.name(lang).trim();
  final i = n.indexOf('/');
  return (i > 0 ? n.substring(0, i) : n).trim();
}

/// The car's swatch for a feed colorId: the exact «ext/int» id, else the
/// same exterior code.
CarColor? carRealColorOf(String? colorId, List<CarColor> swatches) {
  final id = (colorId ?? '').trim().toLowerCase();
  if (id.isEmpty) return null;
  for (final c in swatches) {
    if ((c.colorId ?? '').trim().toLowerCase() == id) return c;
  }
  final ext = id.split('/').first;
  for (final c in swatches) {
    if (c.exteriorCode.trim().toLowerCase() == ext) return c;
  }
  return null;
}

/// OnlineCar_RealViewer: the real photos of one stock car full screen, in
/// the page's own theme. «صور السيارة الفعلية · 2 / 6» on top (close at the
/// start, share at the end), the zoomable photo, the car + colour and the
/// copyable stock number under it, and the thumbnail strip. When the
/// product has several chassis / colour sets, a switcher sits above the
/// photo ([sets], this car's own first).
Future<void> showCarRealPhotosViewer(
  BuildContext context, {
  required List<CarRealSet> sets,
  required String carLabel,
  int initialSet = 0,
  int initialIndex = 0,
}) {
  final usable = [
    for (final s in sets)
      if (s.images.isNotEmpty) s,
  ];
  if (usable.isEmpty) return Future.value();
  final reduce = context.reduceMotion;
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: Duration(milliseconds: reduce ? 0 : 220),
      reverseTransitionDuration: Duration(milliseconds: reduce ? 0 : 180),
      pageBuilder: (_, _, _) => CarRealPhotosViewer(
        sets: usable,
        carLabel: carLabel,
        initialSet: initialSet.clamp(0, usable.length - 1),
        initialIndex: initialIndex,
      ),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    ),
  );
}

final class CarRealPhotosViewer extends StatefulWidget {
  const CarRealPhotosViewer({
    super.key,
    required this.sets,
    required this.carLabel,
    this.initialSet = 0,
    this.initialIndex = 0,
  });

  final List<CarRealSet> sets;

  /// «كامري هايبرد 2025 · E 2.5».
  final String carLabel;
  final int initialSet;
  final int initialIndex;

  @override
  State<CarRealPhotosViewer> createState() => _CarRealPhotosViewerState();
}

final class _CarRealPhotosViewerState extends State<CarRealPhotosViewer> {
  late int _set = widget.initialSet;
  late int _index = widget.initialIndex.clamp(
    0,
    widget.sets[_set].images.length - 1,
  );
  late PageController _pages = PageController(initialPage: _index);
  final _thumbs = ScrollController();
  bool _zoomed = false;

  static const _thumb = 64.0, _gap = 8.0;

  CarRealSet get _current => widget.sets[_set];

  @override
  void dispose() {
    _pages.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  void _selectSet(int i) {
    if (i == _set) return;
    final old = _pages;
    setState(() {
      _set = i;
      _index = 0;
      _zoomed = false;
      _pages = PageController();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.dispose();
      if (_thumbs.hasClients) _thumbs.jumpTo(0);
    });
  }

  void _goTo(int i) => context.reduceMotion
      ? _pages.jumpToPage(i)
      : _pages.animateToPage(
          i,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );

  void _revealThumb() {
    if (!_thumbs.hasClients) return;
    final pos = _thumbs.position;
    final target =
        (_index * (_thumb + _gap) - (pos.viewportDimension - _thumb) / 2).clamp(
          0.0,
          pos.maxScrollExtent,
        );
    context.reduceMotion
        ? _thumbs.jumpTo(target)
        : _thumbs.animateTo(
            target,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
  }

  @override
  Widget build(BuildContext context) {
    // Owner rule: full-screen photo viewers stay dark in light mode too
    // (black page, white controls) — the brand's own dark theme.
    if (Theme.of(context).brightness == Brightness.dark) return _page(context);
    AppBrand? brand;
    try {
      brand = context.read<ThemeCubit>().state.brand;
    } catch (_) {
      brand = null;
    }
    if (brand == null) return _page(context);
    return Theme(
      data: ThemeFactory.resolve(brand, Brightness.dark),
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final images = _current.images;
    final sn = (_current.sn ?? '').trim();
    final colour = carRealColorName(_current.color, lang);
    final muted = scheme.onSurfaceVariant;
    final name = [
      widget.carLabel.trim(),
      colour,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Material(
      // Board OnlineCar_RealViewer: the page grey, the photo on its own
      // rounded stage card.
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Close · «صور السيارة الفعلية · 2 / 6» · share.
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.rs(Space.xs)),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('car-real-viewer-close'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    constraints: const BoxConstraints(
                      minWidth: TapTarget.min,
                      minHeight: TapTarget.min,
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: IconSizes.m,
                      color: scheme.onSurface,
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        t.cpRealViewerTitle(_index + 1, images.length),
                        key: const ValueKey('car-real-viewer-title'),
                        textAlign: TextAlign.center,
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Builder(
                    builder: (button) => IconButton(
                      tooltip: t.modelShare,
                      constraints: const BoxConstraints(
                        minWidth: TapTarget.min,
                        minHeight: TapTarget.min,
                      ),
                      onPressed: () =>
                          shareLink(button, title: name, url: images[_index]),
                      icon: Icon(
                        Icons.ios_share_rounded,
                        size: IconSizes.m,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.sets.length > 1)
              _SetSwitcher(
                sets: widget.sets,
                selected: _set,
                lang: lang,
                onSelect: _selectSet,
              ),
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: context.rs(Space.xs)),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: Corners.card,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: GestureDetector(
                // A downward fling closes (not while zoomed).
                onVerticalDragEnd: _zoomed
                    ? null
                    : (d) {
                        if ((d.primaryVelocity ?? 0) > 700) {
                          Navigator.of(context).maybePop();
                        }
                      },
                child: PageView.builder(
                  key: ValueKey('car-real-pages-$_set'),
                  controller: _pages,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: images.length,
                  onPageChanged: (i) {
                    setState(() {
                      _index = i;
                      _zoomed = false;
                    });
                    _revealThumb();
                  },
                  itemBuilder: (_, i) => _ZoomPhoto(
                    url: images[i],
                    label: t.cpRealPhotoN(i + 1, images.length),
                    onZoom: (z) {
                      if (i == _index && z != _zoomed) {
                        setState(() => _zoomed = z);
                      }
                    },
                  ),
                ),
              ),
              ),
            ),
            // The car + colour, then «صورة فعلية لهذه السيارة · رقم المخزون».
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(Space.l),
                context.rs(Space.m),
                context.rs(Space.l),
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name.isNotEmpty)
                    Text(
                      name,
                      maxLines: context.lines(2),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: context.rs(Space.xs),
                    children: [
                      Text(
                        '${t.cpRealViewerNote} ·',
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: muted,
                        ),
                      ),
                      if (sn.isNotEmpty) ...[
                        CopyableValue(
                          key: const ValueKey('car-real-viewer-sn'),
                          label: t.cpStockNumber,
                          value: sn,
                          leading: t.cpStockNumber,
                          showLabel: false,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                          ),
                        ),
                        Text(
                          '·',
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.small),
                            color: muted,
                          ),
                        ),
                      ],
                      Text(
                        t.galZoomHint,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (images.length > 1)
              SizedBox(
                height: _thumb + context.rs(Space.l) * 2,
                child: ListView.separated(
                  key: ValueKey('car-real-thumbs-$_set'),
                  controller: _thumbs,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.all(context.rs(Space.l)),
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: _gap),
                  itemBuilder: (_, i) {
                    final on = i == _index;
                    return Semantics(
                      button: true,
                      selected: on,
                      label: t.cpRealPhotoN(i + 1, images.length),
                      child: GestureDetector(
                        onTap: () => _goTo(i),
                        child: AnimatedContainer(
                          duration: context.motion(
                            const Duration(milliseconds: 150),
                          ),
                          width: _thumb,
                          height: _thumb,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: Corners.control,
                            border: Border.all(
                              color: on
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                              width: on ? 2 : 1,
                            ),
                          ),
                          child: AppMedia(
                            kind: MediaKind.carGallery,
                            url: images[i],
                            decodeWidth: _thumb * 2,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              SizedBox(height: context.rs(Space.l)),
          ],
        ),
      ),
    );
  }
}

/// The chassis / colour switcher: one 44-pt chip per set (swatch, colour
/// name, the stock number's last digits), this car's own first.
final class _SetSwitcher extends StatelessWidget {
  const _SetSwitcher({
    required this.sets,
    required this.selected,
    required this.lang,
    required this.onSelect,
  });

  final List<CarRealSet> sets;
  final int selected;
  final String lang;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    String label(int i) {
      final s = sets[i];
      final colour = carRealColorName(s.color, lang);
      final sn = (s.sn ?? '').trim();
      final tail = sn.length > 5 ? '…${sn.substring(sn.length - 5)}' : sn;
      final parts = [if (colour.isNotEmpty) colour, if (tail.isNotEmpty) tail];
      return parts.isEmpty ? t.cpRealSetN(i + 1) : parts.join(' · ');
    }

    return Semantics(
      container: true,
      label: t.cpRealSetsLabel,
      child: SizedBox(
        height: TapTarget.min + context.rs(Space.s),
        child: ListView.separated(
          key: const ValueKey('car-real-sets'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(Space.l),
            vertical: context.rs(Space.xs),
          ),
          itemCount: sets.length,
          separatorBuilder: (_, _) => SizedBox(width: context.rs(Space.s)),
          itemBuilder: (context, i) {
            final on = i == selected;
            final c = sets[i].color;
            return Semantics(
              button: true,
              selected: on,
              child: Material(
                color: on ? scheme.onSurface : scheme.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: on ? scheme.onSurface : scheme.outlineVariant,
                  ),
                ),
                child: InkWell(
                  key: ValueKey('car-real-set-$i'),
                  customBorder: const StadiumBorder(),
                  onTap: () => onSelect(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: TapTarget.min),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(Space.m),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (c != null) ...[
                            ExcludeSemantics(
                              child: PaintSwatch(color: c, size: 18),
                            ),
                            SizedBox(width: context.rs(Space.xs + 2)),
                          ],
                          Text(
                            label(i),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700,
                              color: on ? scheme.surface : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One page: pinch (1–4x) or double-tap (2.5x / back) to zoom; panning
/// only while zoomed so the page swipe keeps working. Never cropped.
final class _ZoomPhoto extends StatefulWidget {
  const _ZoomPhoto({
    required this.url,
    required this.label,
    required this.onZoom,
  });

  final String url;
  final String label;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPhoto> createState() => _ZoomPhotoState();
}

final class _ZoomPhotoState extends State<_ZoomPhoto> {
  final _transform = TransformationController();
  Offset _tapAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransform);
  }

  @override
  void dispose() {
    _transform
      ..removeListener(_onTransform)
      ..dispose();
    super.dispose();
  }

  void _onTransform() {
    final z = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (z == _zoomed) return;
    setState(() => _zoomed = z);
    widget.onZoom(z);
  }

  void _toggle() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    const s = 2.5;
    _transform.value = Matrix4.identity()
      ..translateByDouble(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (d) => _tapAt = d.localPosition,
    onDoubleTap: _toggle,
    child: InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 4,
      panEnabled: _zoomed,
      child: SizedBox.expand(
        child: Semantics(
          image: true,
          label: widget.label,
          child: AppMedia(
            kind: MediaKind.viewer,
            url: widget.url,
            decodeWidth: 1200,
          ),
        ),
      ),
    ),
  );
}
