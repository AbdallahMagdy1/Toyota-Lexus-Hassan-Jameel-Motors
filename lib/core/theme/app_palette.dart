import 'package:flutter/material.dart';

/// Colour tokens the ColorScheme has no slot for (backlog r31 #77), one
/// value per theme. Feature code reads `AppPalette.of(context).x` instead
/// of writing `isDark ? Color(0x…) : Colors.…` itself; both themes are
/// defined here side by side.
@immutable
final class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.hairline,
    required this.softEdge,
    required this.shadow,
    required this.glassFill,
    required this.glassInk,
    required this.pressedTint,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.onStatus,
    required this.systemFill,
    required this.selectedInk,
    required this.photoStageTop,
    required this.photoStageBottom,
    required this.grabber,
    required this.sliderThumb,
    required this.link,
  });

  /// A 1 px rule on a bar / sheet edge (mockup --line).
  final Color hairline;

  /// The faint 0.5 px edge of a floating pill (tab bar).
  final Color softEdge;

  /// Drop shadow under a floating bar or card.
  final Color shadow;

  /// Frosted floating chrome (the Duo / tabletop button row).
  final Color glassFill;

  /// Ink on [glassFill].
  final Color glassInk;

  /// The grey ring behind an active tab icon (board `.tab` 0x24787880).
  final Color pressedTint;

  /// Status: done / paid / in stock (icons, chips, ≥ 3:1 on the surface).
  final Color success;

  /// Status: needs attention / pending.
  final Color warning;

  /// Status fill / icon for a failure (text uses `colorScheme.error`).
  final Color danger;

  /// Status: neutral information.
  final Color info;

  /// Ink on a solid [success] / [warning] / [danger] / [info] fill.
  final Color onStatus;

  /// iOS system fill: segmented-control tracks, skeleton blocks, quiet chips.
  final Color systemFill;

  /// Ink on a selected (inverted) chip: the page colour.
  final Color selectedInk;

  /// The light photo stage behind car cut-outs (graphite in dark).
  final Color photoStageTop;
  final Color photoStageBottom;

  /// A sheet's grab handle (iOS 36×5 pill).
  final Color grabber;

  /// A slider / switch thumb (white in both themes, like iOS).
  final Color sliderThumb;

  /// Links and secondary text actions («عرض الكل», «التفاصيل», «عرض
  /// الفاتورة», «عن الموديل ›»): ink, bold (boards `.link`; visual comfort —
  /// the brand stays on the one primary action, active states and status).
  final Color link;

  static const light = AppPalette(
    hairline: Color(0x1F000000),
    softEdge: Color(0x0F000000),
    shadow: Color(0x14000000),
    glassFill: Color(0xDBFFFFFF),
    glassInk: Color(0xFF1B1D21),
    pressedTint: Color(0x24787880),
    success: Color(0xFF18A957),
    warning: Color(0xFFB47D12),
    danger: Color(0xFFE5484D),
    info: Color(0xFF2F6FB0),
    onStatus: Color(0xFFFFFFFF),
    systemFill: Color(0x1F767680),
    selectedInk: Color(0xFFFFFFFF),
    photoStageTop: Color(0xFFEDEEF1),
    photoStageBottom: Color(0xFFE2E4E8),
    grabber: Color(0x4D3C3C43),
    sliderThumb: Color(0xFFFFFFFF),
    link: Color(0xFF13161B),
  );

  static const dark = AppPalette(
    hairline: Color(0x24FFFFFF),
    softEdge: Color(0x14FFFFFF),
    shadow: Color(0x59000000),
    glassFill: Color(0xDB2A2C2F),
    glassInk: Color(0xFFE6E2DA),
    pressedTint: Color(0x24787880),
    success: Color(0xFF3DD68C),
    warning: Color(0xFFE0A93B),
    danger: Color(0xFFFF6B78),
    info: Color(0xFF8DB9DA),
    onStatus: Color(0xFF13161B),
    systemFill: Color(0x3D767680),
    selectedInk: Color(0xFF0B0C0D),
    // Boards `.dark --stage` #24272C: the transparent car sits directly on
    // it (never a light box, never dimmed).
    photoStageTop: Color(0xFF24272C),
    photoStageBottom: Color(0xFF17191C),
    grabber: Color(0x4DEBEBF5),
    sliderThumb: Color(0xFFFFFFFF),
    link: Color(0xFFF2F3F5),
  );

  static AppPalette forBrightness(Brightness b) =>
      b == Brightness.dark ? dark : light;

  /// The theme's palette (a bare test theme falls back by brightness).
  static AppPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppPalette>() ?? forBrightness(theme.brightness);
  }

  @override
  AppPalette copyWith({
    Color? hairline,
    Color? softEdge,
    Color? shadow,
    Color? glassFill,
    Color? glassInk,
    Color? pressedTint,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? onStatus,
    Color? systemFill,
    Color? selectedInk,
    Color? photoStageTop,
    Color? photoStageBottom,
    Color? grabber,
    Color? sliderThumb,
    Color? link,
  }) => AppPalette(
    hairline: hairline ?? this.hairline,
    softEdge: softEdge ?? this.softEdge,
    shadow: shadow ?? this.shadow,
    glassFill: glassFill ?? this.glassFill,
    glassInk: glassInk ?? this.glassInk,
    pressedTint: pressedTint ?? this.pressedTint,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    info: info ?? this.info,
    onStatus: onStatus ?? this.onStatus,
    systemFill: systemFill ?? this.systemFill,
    selectedInk: selectedInk ?? this.selectedInk,
    photoStageTop: photoStageTop ?? this.photoStageTop,
    photoStageBottom: photoStageBottom ?? this.photoStageBottom,
    grabber: grabber ?? this.grabber,
    sliderThumb: sliderThumb ?? this.sliderThumb,
    link: link ?? this.link,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      hairline: l(hairline, other.hairline),
      softEdge: l(softEdge, other.softEdge),
      shadow: l(shadow, other.shadow),
      glassFill: l(glassFill, other.glassFill),
      glassInk: l(glassInk, other.glassInk),
      pressedTint: l(pressedTint, other.pressedTint),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      onStatus: l(onStatus, other.onStatus),
      systemFill: l(systemFill, other.systemFill),
      selectedInk: l(selectedInk, other.selectedInk),
      photoStageTop: l(photoStageTop, other.photoStageTop),
      photoStageBottom: l(photoStageBottom, other.photoStageBottom),
      grabber: l(grabber, other.grabber),
      sliderThumb: l(sliderThumb, other.sliderThumb),
      link: l(link, other.link),
    );
  }
}

/// The brand's accent INK for small text / rings where `primary` is too
/// light (Toyota red #C40818 / #FF4D5E; Lexus ink #111212 / #EDE8DE),
/// both themes defined here.
Color brandAccentInk(ColorScheme scheme) {
  final dark = scheme.brightness == Brightness.dark;
  final p = scheme.primary;
  final toyota = p.r > p.g * 1.5 && p.r > 0.4;
  if (toyota) return dark ? const Color(0xFFFF4D5E) : const Color(0xFFC40818);
  return dark ? const Color(0xFFEDE8DE) : const Color(0xFF111212);
}

/// Whether [scheme] is the Toyota (red) brand.
bool isRedBrand(ColorScheme scheme) {
  final p = scheme.primary;
  return p.r > p.g * 1.5 && p.r > 0.4;
}

/// Fixed ink for the always-dark stages — photos and videos, the hero
/// over a car photo, the splash / «ما الجديد» stage — the same in light
/// and dark because the stage itself never changes with the theme.
abstract final class MediaInk {
  /// Text and icons on a photo or the dark stage.
  static const onMedia = Color(0xFFFFFFFF);

  /// Secondary text on the dark stage (72 %).
  static const onMediaMuted = Color(0xB8FFFFFF);

  /// A faint tile on the dark stage.
  static const tile = Color(0x14FFFFFF);

  /// Scrims and shadows over media (used with an alpha).
  static const scrim = Color(0xFF000000);

  /// The dark stage itself (mockup --bg dark).
  static const stage = Color(0xFF0B0C0D);

  /// The top of the stage's gradient.
  static const stageTop = Color(0xFF24272B);

  /// The lifted top of the home hero's gradient.
  static const heroTop = Color(0xFF2A2D31);

  /// Ink on a white button / chip placed on the stage.
  static const inkOnLightChip = Color(0xFF13161B);

  /// Panels on the stage (cards over the dark hero).
  static const panel = Color(0xFF17181C);
  static const panelHigh = Color(0xFF2A2C30);
  static const panelLow = Color(0xFF111418);

  /// Muted ink on the stage (60 % / 80 %).
  static const onMediaSoft = Color(0x99FFFFFF);
  static const onMediaStrong = Color(0xCCFFFFFF);

  /// The deep photo stage (dark media cards).
  static const photoDark = Color(0xFF15171A);

  /// Board Main (light): the home hero's light stage — radial
  /// #EBECF0 → #E3E4E8 centred low behind the car, ink text on top.
  static const heroLightCenter = Color(0xFFEBECF0);
  static const heroLightEdge = Color(0xFFE3E4E8);
}

/// Board Main / Dark_Main: the home hero follows the theme — a light stage
/// with ink in light mode, the dark stage with white ink in dark mode.
/// On the server's backdrop photo ([HeroOnImage]) it is never light: the
/// header goes on-image (white logos, text and icons) in both themes.
bool heroIsLight(BuildContext context) =>
    !HeroOnImage.of(context) &&
    Theme.of(context).brightness == Brightness.light;

/// Over the backdrop photo a soft shadow keeps the white name and car line
/// readable on any photo region the top scrim does not darken enough.
List<Shadow>? heroTextShadows(BuildContext context) => HeroOnImage.of(context)
    ? [Shadow(color: MediaInk.scrim.withValues(alpha: 0.55), blurRadius: 8)]
    : null;

/// Marks a home hero subtree as drawn over the backdrop photo.
final class HeroOnImage extends InheritedWidget {
  const HeroOnImage({super.key, required this.on, required super.child});

  final bool on;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeroOnImage>()?.on ?? false;

  @override
  bool updateShouldNotify(HeroOnImage old) => old.on != on;
}

/// Text and icons on the home hero (see [heroIsLight]).
Color heroInk(BuildContext context) => heroIsLight(context)
    ? Theme.of(context).colorScheme.onSurface
    : MediaInk.onMedia;
