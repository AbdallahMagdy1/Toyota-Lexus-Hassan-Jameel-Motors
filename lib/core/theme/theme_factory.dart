import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;

import '../../shared/motion/motion_tokens.dart';
import '../utils/responsive.dart';
import '../design/tokens.dart' show TypeScale;
import 'app_brand.dart';
import 'app_palette.dart';

/// The website's brand typeface (public/fonts/nextFont), bundled as
/// assets/fonts/UniversNextArabic-*.ttf. One family covers Latin AND
/// Arabic, so en/ar render in the same voice without a per-locale swap.
const kAppFontFamily = 'UniversNextArabic';

/// Dark sheets (hj.css `.dark .sheet`: rgba(31,35,42,.94) over --bg).
/// Light sheets keep the page colour (`.phone:not(.dark) .sheet`).
const kDarkSheetSurface = Color(0xFF1D2128);

/// Mockup dark `--line` (rgba(255,255,255,.12), ≈ #3A3D43 on --surface):
/// row dividers inside a group and the rule above a sticky footer. The
/// dark outline token (#23252B) stays for card edges, where the board has
/// none; on a dark card it would be invisible as a divider.
const kDarkLine = Color(0x1FFFFFFF);

/// Settings group rule in dark mode: the board's white 10% line.
const kDarkHairline10 = Color.from(alpha: 0.10, red: 1, green: 1, blue: 1);

/// Mockup `--line-strong`: an unselected radio ring / field edge.
Color lineStrongOf(ColorScheme scheme) => scheme.brightness == Brightness.dark
    ? const Color(0x6BFFFFFF)
    : const Color(0xFF7D8390);

/// Brand colour used as TEXT / small icons (links, the lit tab label, prices
/// in the brand tone). Light: the brand itself. Dark (DARK_AUDIT
/// «brand ink»): the brand lightened just enough to read ≥ 4.5:1 on every
/// dark surface — fills (buttons, pills, badges) keep the brand colour.
Color brandInkOf(ColorScheme scheme) {
  if (scheme.brightness != Brightness.dark) return scheme.primary;
  double ratio(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
  }
  final surfaces = [
    scheme.surface,
    scheme.surfaceContainerHighest,
    kDarkSheetSurface,
  ];
  var c = scheme.primary;
  for (var t = 0.0; t <= 1.0; t += 0.02) {
    c = Color.lerp(scheme.primary, Colors.white, t)!;
    if (surfaces.every((s) => ratio(c, s) >= 4.5)) break;
  }
  return c;
}

/// A destructive action's label («حذف الحساب»). Light: the brand ink the
/// boards draw it in (Toyota red, Lexus ink). Dark: the error-on-surface
/// token ([ColorScheme.error], ≥ 4.5:1 on every dark surface in both
/// brands) — the brand red on the dark #1F232A card read about 3.4:1.
Color destructiveInkOf(ColorScheme scheme) =>
    scheme.brightness == Brightness.dark ? scheme.error : scheme.primary;

/// Dark home hero foot (Dark_Main: the panel under the car is #16181A,
/// so the page's #0B0C0D sheet shows its rounded top edge against it).
const kDarkHeroFoot = Color(0xFF16181A);

/// The hairline between list rows / above a sticky footer: [kDarkLine] in
/// dark, the scheme's outlineVariant in light.
Color hairlineOf(ColorScheme scheme) =>
    scheme.brightness == Brightness.dark ? kDarkLine : scheme.outlineVariant;

/// Builds the app-wide ThemeData from an [AppBrand] + brightness — the
/// mobile equivalent of globals.css mapping --color-brand-* per mode.
abstract final class ThemeFactory {
  static final _cache = <(AppBrand, Brightness, double, bool), ThemeData>{};

  /// [build], memoized — the app root asks again on every window resize
  /// (fold / unfold, rotation, iPad windowing), and handing MaterialApp the
  /// same instance skips a theme animation and a full-tree rebuild.
  static ThemeData resolve(
    AppBrand brand,
    Brightness brightness, {
    double fontScale = 1,
    bool highContrast = false,
  }) {
    // Two decimals is finer than any visible step.
    final scale = (fontScale * 100).round() / 100;
    final key = (brand, brightness, scale, highContrast);
    final hit = _cache[key];
    if (hit != null) return hit;
    if (_cache.length >= 16) _cache.clear();
    return _cache[key] = build(
      brand,
      brightness,
      fontScale: scale,
      highContrast: highContrast,
    );
  }

  /// [fontScale] (see fontScaleFor) sizes the Material text — buttons,
  /// fields, chips, list tiles, dialogs — like `context.rf` sizes ours, so
  /// small phones don't mix shrunken page text with full-size controls.
  ///
  /// [highContrast] (iOS Increase Contrast / Android high-contrast text,
  /// via MaterialApp.highContrastTheme): muted ink moves close to the main
  /// ink and hairlines become the strong line, so labels, hints and card
  /// edges stay legible for low-vision users.
  static ThemeData build(
    AppBrand brand,
    Brightness brightness, {
    double fontScale = 1,
    bool highContrast = false,
  }) {
    double fs(double v) => scaleFontSize(v, fontScale);
    final isDark = brightness == Brightness.dark;
    final brandColor = brand.colorFor(brightness);
    final onBrand = brand.foregroundFor(brightness);
    final scale = brand.scaleFor(brightness);

    // Reference-kit tokens: airy cool wash behind pure-white surfaces in
    // light mode (elevation via soft shadows, not hairline borders); dark
    // mode keeps subtle borders since shadows read poorly on near-black.
    // Mockup tokens (--bg / --surface / --surface2 / --ink2 / --line).
    // Dark (hj.css `.dark`, both brands): cool navy surfaces — --bg
    // #0B0C0D, --surface #1F232A, --surface2 #2A2D31.
    final background = isDark ? const Color(0xFF0B0C0D) : const Color(0xFFF4F5F7);
    final surface = isDark ? const Color(0xFF1F232A) : Colors.white;
    final onSurface = isDark
        ? const Color(0xFFF2F3F5)
        : const Color(0xFF13161B);
    // Muted label/hint gray — MUST contrast the surface in both modes
    // (this once shipped as white-in-light, making every field label and
    // hint invisible on light backgrounds).
    // Mockup --line-strong / --err / --ink3 for the form fields.
    final lineStrong =
        isDark ? const Color(0x6BFFFFFF) : const Color(0xFF7D8390);
    final muted = highContrast
        ? (isDark ? const Color(0xFFE2DFDA) : const Color(0xFF3A404B))
        : (isDark ? const Color(0xFFB4B0A8) : const Color(0xFF5F6673));
    final border = highContrast
        ? lineStrong
        : (isDark ? const Color(0xFF23252B) : const Color(0xFFE8ECF2));
    final errInk = isDark ? const Color(0xFFFF6B78) : const Color(0xFFD7263D);
    // Placeholder ink: ≥ 4.5:1 on the white field (#8B919C was 3.2:1).
    final placeholder =
        isDark ? const Color(0xFF8C8984) : const Color(0xFF6B7280);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: brandColor,
      onPrimary: onBrand,
      secondary: scale[isDark ? 400 : 600] ?? brandColor,
      onSecondary: onBrand,
      // Error TEXT is the text users most need to read: board --err
      // #D7263D (5:1 on white) / #FF6B78 (5.7:1 on the dark surface),
      // not #E5484D (3.9:1). onError keeps ≥ 4.5:1 on it in both modes.
      error: errInk,
      onError: isDark ? const Color(0xFF13161B) : Colors.white,
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: muted,
      surfaceContainerHighest: isDark
          ? const Color(0xFF2A2D31)
          : const Color(0xFFF2F3F5),
      // Control boundaries (fields, outlined chips) need 3:1 on the dark
      // page; hairlines stay subtle (outlineVariant).
      outline: isDark && !highContrast ? const Color(0xFF6E7178) : border,
      outlineVariant: border,
    );

    final radius = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      // MOTION_V49 #1: per-brand rhythm, read via MotionTheme.of(context).
      extensions: [
        MotionTheme.forBrand(brand.key),
        AppPalette.forBrightness(brightness),
      ],
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      // Platform slide + iOS swipe-back, timed by MOTION_V49
      // `duration.emphasized` (Toyota 380 / Lexus 450 ms) instead of 500 ms.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(
            MotionTheme.forBrand(brand.key),
          ),
          TargetPlatform.iOS: AppPageTransitionsBuilder(
            MotionTheme.forBrand(brand.key),
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: true,
      ),
      // NOTE: the family MUST be applied here, not only via
      // ThemeData(fontFamily:). The material2021 geometry styles are
      // `inherit: false`, and TextStyle.merge returns a non-inheriting
      // `other` wholesale — so a bare ThemeData.fontFamily is silently
      // dropped for every style in this text theme.
      fontFamily: kAppFontFamily,
      textTheme: _scaleText(
        Typography.material2021(platform: TargetPlatform.iOS)
            .englishLike
            .apply(
              fontFamily: kAppFontFamily,
              bodyColor: onSurface,
              displayColor: onSurface,
            ),
        fs,
      ),
      // NOTE: minimumSize must have a BOUNDED width here. Size.fromHeight
      // sets minWidth = ∞, which explodes ("BoxConstraints forces an
      // infinite width") for any themed button placed in a Row/unbounded
      // context. Full-width buttons opt in per-call via Size.fromHeight or
      // a stretched Column — never via the global theme.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brandColor,
          foregroundColor: onBrand,
          minimumSize: const Size(64, 50),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: TextStyle(fontFamily: kAppFontFamily, fontSize: fs(TypeScale.button), fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size(64, 50),
          backgroundColor: surface,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: radius),
          // The button role, like the filled button (it was 13: a secondary
          // beside a primary read a size smaller — owner 11-02).
          textStyle: TextStyle(fontFamily: kAppFontFamily, fontSize: fs(TypeScale.button), fontWeight: FontWeight.w600),
        ),
      ),
      // Links and secondary text actions are ink (AppPalette.link; boards
      // `.link`): brand red stays on the one primary CTA and active states.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: onSurface,
          textStyle: const TextStyle(
            fontFamily: kAppFontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        // Hints wrap (up to 3 lines) instead of ending in «…» at large
        // text: TextField falls back to maxLines (1) without this.
        hintMaxLines: 3,
        filled: true,
        fillColor: surface,
        // Height comes from a 52pt floor plus the text's own line, never
        // from a fixed box: at large text the field grows instead of
        // clipping the value or the hint.
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        constraints: const BoxConstraints(minHeight: 52),
        errorMaxLines: 3,
        // Mockup `.input`: 1px --line-strong outline on every field
        // (#7D8390 light / white 42% dark, 3:1 against the surface).
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: lineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: lineStrong),
        ),
        // Focus is ink, not brand red: Toyota red and the error red were
        // indistinguishable, so a focused field looked like an error.
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: onSurface, width: 2),
        ),
        // Mockup `.input.err`: a 1px --err ring (#D7263D / #FF6B78);
        // focused it keeps the 2px focus weight.
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: errInk),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: errInk, width: 2),
        ),
        // Icons keep their idle grey in the error state (the ring and
        // the message carry it); M3 would tint them red.
        prefixIconColor: muted,
        suffixIconColor: muted,
        // Placeholders are --ink3, lighter than a value.
        hintStyle: TextStyle(
            fontFamily: kAppFontFamily, color: placeholder, fontSize: fs(15)),
        labelStyle: TextStyle(fontFamily: kAppFontFamily, color: muted),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? kDarkLine : border,
        thickness: 1,
      ),
      // Mockup segmented control: grey track, white selected thumb, no
      // outlines.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? surface : border),
          foregroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? onSurface : muted),
          side: WidgetStateProperty.all(BorderSide(color: border, width: 3)),
          textStyle: WidgetStateProperty.all(
              TextStyle(
                  fontFamily: kAppFontFamily,
                  fontSize: fs(13),
                  fontWeight: FontWeight.w700)),
          shape: WidgetStateProperty.all(const StadiumBorder()),
        ),
      ),
      // iOS-like switch: brand when on, a visible grey track when off.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? brandColor
                : (isDark ? const Color(0xFF3A3D42) : const Color(0xFFD5D9E0))),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      // Reference-kit chips: stadium pills, no outline — selected fills with
      // the brand color, unselected sits on the surface. Applies app-wide
      // (ChoiceChip/FilterChip) without touching call sites.
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        // Mockup: selected chip = ink fill (not brand), others on surface
        // with a hairline.
        backgroundColor: surface,
        side: BorderSide(color: border),
        selectedColor: onSurface,
        // Selected chips are ink-filled, so their label must flip to the
        // page colour (a plain ink label vanished on the ink fill).
        labelStyle: TextStyle(
          fontFamily: kAppFontFamily,
          color: WidgetStateColor.resolveWith((st) =>
              st.contains(WidgetState.selected) ? background : onSurface),
          fontSize: fs(12.5),
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: kAppFontFamily,
          color: background,
          fontSize: fs(12.5),
          fontWeight: FontWeight.w700,
        ),
        checkmarkColor: background,
        iconTheme: IconThemeData(color: onSurface, size: 16),
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF1F2127)
            : const Color(0xFF1C1D21),
        contentTextStyle: TextStyle(
            fontFamily: kAppFontFamily, color: Colors.white, fontSize: fs(14.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Every [TextTheme] size through [fs] (TextTheme.apply's fontSizeFactor
  /// has no legibility floor).
  static TextTheme _scaleText(TextTheme t, double Function(double) fs) {
    TextStyle? s(TextStyle? style) {
      final size = style?.fontSize;
      return size == null ? style : style!.copyWith(fontSize: fs(size));
    }

    return t.copyWith(
      displayLarge: s(t.displayLarge),
      displayMedium: s(t.displayMedium),
      displaySmall: s(t.displaySmall),
      headlineLarge: s(t.headlineLarge),
      headlineMedium: s(t.headlineMedium),
      headlineSmall: s(t.headlineSmall),
      titleLarge: s(t.titleLarge),
      titleMedium: s(t.titleMedium),
      titleSmall: s(t.titleSmall),
      // TextField's default style: even leading keeps tall Arabic glyphs
      // (and their marks) centred inside the field's line box.
      bodyLarge: s(t.bodyLarge)?.copyWith(
        leadingDistribution: TextLeadingDistribution.even,
      ),
      bodyMedium: s(t.bodyMedium),
      bodySmall: s(t.bodySmall),
      labelLarge: s(t.labelLarge),
      labelMedium: s(t.labelMedium),
      labelSmall: s(t.labelSmall),
    );
  }
}

/// The app's Navigator page transition: the Cupertino slide (with its edge
/// swipe-back) on the brand's MOTION_V49 timing. Reduced motion: the page
/// appears at once.
final class AppPageTransitionsBuilder extends CupertinoPageTransitionsBuilder {
  const AppPageTransitionsBuilder(this.motion);

  final MotionTheme motion;

  @override
  Duration get transitionDuration => motion.emphasized;

  @override
  Duration get reverseTransitionDuration => motion.base;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final slide = super.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
    // Backlog #74: on Android 14+ the system back gesture drives this
    // same slide (the page follows the finger, the one below peeks in),
    // instead of the custom transition swallowing the preview.
    if (Theme.of(context).platform != TargetPlatform.android) return slide;
    return PredictiveBackDriver(route: route, child: slide);
  }
}

/// Feeds Android's predictive back gesture (PredictiveBackEvent) into
/// [route]'s own transition, as the framework's
/// PredictiveBackPageTransitionsBuilder does for its built-in look: on a
/// gesture (never a button press) over the current, poppable route the
/// route's controller follows the gesture; release past the system's
/// threshold commits (pops), otherwise it settles back.
final class PredictiveBackDriver extends StatefulWidget {
  const PredictiveBackDriver({
    super.key,
    required this.route,
    required this.child,
  });

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<PredictiveBackDriver> createState() => _PredictiveBackDriverState();
}

final class _PredictiveBackDriverState extends State<PredictiveBackDriver>
    with WidgetsBindingObserver {
  bool _active = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    final route = widget.route;
    if (backEvent.isButtonEvent || !route.isCurrent || !route.popGestureEnabled) {
      return false;
    }
    _active = true;
    route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_active) return;
    widget.route.handleUpdateBackGestureProgress(
      progress: 1 - backEvent.progress,
    );
  }

  @override
  void handleCancelBackGesture() {
    if (!_active) return;
    _active = false;
    widget.route.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    if (!_active) return;
    _active = false;
    widget.route.handleCommitBackGesture();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
