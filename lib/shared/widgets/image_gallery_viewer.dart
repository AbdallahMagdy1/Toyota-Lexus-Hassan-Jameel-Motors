import '../layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/motion.dart';
import '../../l10n/app_localizations.dart';
import 'app_media.dart';
import '../../core/design/tokens.dart';

/// One photo of the full-screen viewer, with an optional caption (a grade
/// or a colour name) and a colour swatch image shown beside it.
final class GalleryImage {
  const GalleryImage({
    required this.url,
    this.caption,
    this.swatchUrl,
    this.heroTag,
  });

  final String url;
  final String? caption;
  final String? swatchUrl;

  /// The tapped image's Hero tag: the viewer page flies from it (no
  /// flight under reduced motion — the route then has no duration).
  final String? heroTag;
}

/// Test keys of the viewer.
const galleryViewerKey = ValueKey('gallery-viewer');
const galleryViewerCloseKey = ValueKey('gallery-viewer-close');
ValueKey<String> galleryViewerThumbKey(int i) =>
    ValueKey('gallery-viewer-thumb-$i');

/// Full-screen photo studio: swipe between [images], pinch or double-tap
/// to zoom (pan while zoomed; swiping pages is paused until zoomed out),
/// «3 / 12» counter, caption + swatch, a thumbnail strip to jump, and a
/// downward fling (not zoomed) or the close button to leave.
Future<void> showImageGalleryViewer(
  BuildContext context, {
  required List<GalleryImage> images,
  int initialIndex = 0,
}) {
  if (images.isEmpty) return Future.value();
  final reduce = context.reduceMotion;
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: MediaInk.scrim,
      transitionDuration: Duration(milliseconds: reduce ? 0 : 220),
      reverseTransitionDuration: Duration(milliseconds: reduce ? 0 : 180),
      pageBuilder: (_, _, _) => _GalleryViewer(
        images: images,
        initialIndex: initialIndex.clamp(0, images.length - 1),
      ),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    ),
  );
}

final class _GalleryViewer extends StatefulWidget {
  const _GalleryViewer({required this.images, required this.initialIndex});

  final List<GalleryImage> images;
  final int initialIndex;

  @override
  State<_GalleryViewer> createState() => _GalleryViewerState();
}

final class _GalleryViewerState extends State<_GalleryViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late final ScrollController _thumbs = ScrollController();
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  static const _thumbSize = 56.0, _thumbGap = 8.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revealThumb(false);
      _warm(_index);
    });
  }

  /// The neighbours of [i] start decoding now (no blank page on a swipe).
  void _warm(int i) {
    for (final j in [i - 1, i + 1]) {
      if (j < 0 || j >= widget.images.length) continue;
      final provider = mediaProvider(
        widget.images[j].url,
        decodePx: mediaDecodePx(
          context,
          1200 / MediaQuery.devicePixelRatioOf(context),
        ),
      );
      if (provider != null) {
        precacheImage(provider, context, onError: (_, _) {});
      }
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  void _revealThumb(bool animate) {
    if (!_thumbs.hasClients) return;
    final pos = _thumbs.position;
    final target =
        (_index * (_thumbSize + _thumbGap) -
                (pos.viewportDimension - _thumbSize) / 2)
            .clamp(0.0, pos.maxScrollExtent);
    animate && !context.reduceMotion
        ? _thumbs.animateTo(
            target,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          )
        : _thumbs.jumpTo(target);
  }

  /// «صورة 3 من 23 — الداخل» (the group when the data types it).
  String _label(AppLocalizations t, int i) {
    final n = t.galPhotoOf(i + 1, widget.images.length);
    final c = (widget.images[i].caption ?? '').trim();
    return c.isEmpty ? n : '$n — $c';
  }

  void _goTo(int i) {
    context.reduceMotion
        ? _pages.jumpToPage(i)
        : _pages.animateToPage(
            i,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final images = widget.images;
    final current = images[_index];
    final caption = (current.caption ?? '').trim();
    const ink = MediaInk.onMedia;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        key: galleryViewerKey,
        color: MediaInk.scrim,
        child: SafeArea(
          child: Column(
            children: [
              // Board CarGallery: the close button at the start,
              // «صورة 4 من 8» at the end.
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      key: galleryViewerCloseKey,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      // ≥ 44-pt target.
                      constraints: const BoxConstraints(
                        minWidth: TapTarget.min,
                        minHeight: TapTarget.min,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded, color: ink),
                    ),
                    const Spacer(),
                    Flexible(
                      flex: 8,
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          t.galPhotoOf(_index + 1, images.length),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            color: ink,
                            fontSize: TypeScale.body,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GestureDetector(
                  // A downward fling closes the viewer (not while zoomed).
                  onVerticalDragEnd: _zoomed
                      ? null
                      : (d) {
                          if ((d.primaryVelocity ?? 0) > 700) {
                            Navigator.of(context).maybePop();
                          }
                        },
                  child: PageView.builder(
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
                      _revealThumb(true);
                      _warm(i);
                    },
                    itemBuilder: (_, i) => _ZoomablePhoto(
                      url: images[i].url,
                      heroTag: images[i].heroTag,
                      semanticLabel: _label(t, i),
                      onZoomChanged: (z) {
                        if (z != _zoomed && i == _index) {
                          setState(() => _zoomed = z);
                        }
                      },
                    ),
                  ),
                ),
              ),
              // Caption (+ swatch) and the hint.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if ((current.swatchUrl ?? '').isNotEmpty) ...[
                      ClipOval(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: AppMedia(
                            kind: MediaKind.swatch,
                            url: current.swatchUrl,
                            decodeWidth: 40,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        caption.isNotEmpty ? caption : t.galZoomHint,
                        maxLines: context.lines(1),
                        overflow: context.clip,
                        style: TextStyle(
                          color: caption.isNotEmpty
                              ? ink
                              : ink.withValues(alpha: 0.6),
                          fontSize: caption.isNotEmpty ? 15 : 12.5,
                          fontWeight: caption.isNotEmpty
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Thumbnail strip.
              if (images.length > 1)
                SizedBox(
                  height: _thumbSize + 16,
                  child: ListView.separated(
                    controller: _thumbs,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: images.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: _thumbGap),
                    itemBuilder: (_, i) {
                      final on = i == _index;
                      return Semantics(
                        button: true,
                        selected: on,
                        label: _label(t, i),
                        child: InkWell(
                          key: galleryViewerThumbKey(i),
                          onTap: () => _goTo(i),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 150),
                            opacity: on ? 1 : 0.5,
                            child: Container(
                              width: _thumbSize,
                              height: _thumbSize,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                borderRadius: Corners.thumb,
                                border: Border.all(
                                  color: on ? ink : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: ExcludeSemantics(
                                child: AppMedia(
                                  kind: MediaKind.carPhoto,
                                  url: images[i].url,
                                  decodeWidth: 120,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One page: pinch to zoom (1–4x), double-tap to zoom 2.5x at the tapped
/// point or back out; panning only while zoomed so the page swipe works.
final class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.url,
    required this.onZoomChanged,
    this.semanticLabel,
    this.heroTag,
  });

  final String url;
  final String? heroTag;
  final String? semanticLabel;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

final class _ZoomablePhotoState extends State<_ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final AnimationController _anim =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
      )..addListener(() {
        final a = _tween;
        if (a != null) _transform.value = a.evaluate(_curve);
      });
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _anim,
    curve: Curves.easeOutCubic,
  );
  Matrix4Tween? _tween;
  Offset _tapAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransform);
    // Create the (lazy) controller now: first touched in dispose() it
    // would look up TickerMode on a deactivated element and throw.
    _curve.curve;
  }

  @override
  void dispose() {
    _transform
      ..removeListener(_onTransform)
      ..dispose();
    _curve.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _onTransform() {
    final z = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (z != _zoomed) {
      setState(() => _zoomed = z);
      widget.onZoomChanged(z);
    }
  }

  void _toggleZoom() {
    final Matrix4 to;
    if (_zoomed) {
      to = Matrix4.identity();
    } else {
      const s = 2.5;
      final p = _tapAt;
      to = Matrix4.identity()
        ..translateByDouble(-p.dx * (s - 1), -p.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
    if (context.reduceMotion) {
      _transform.value = to;
      return;
    }
    _tween = Matrix4Tween(begin: _transform.value, end: to);
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        panEnabled: _zoomed,
        clipBehavior: Clip.none,
        child: SizedBox.expand(
          child: Semantics(
            image: true,
            label: widget.semanticLabel,
            child: widget.heroTag == null
                ? AppMedia(
                    kind: MediaKind.viewer,
                    url: widget.url,
                    decodeWidth: 1200,
                  )
                : Hero(
                    tag: widget.heroTag!,
                    child: AppMedia(
                      kind: MediaKind.viewer,
                      url: widget.url,
                      decodeWidth: 1200,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
