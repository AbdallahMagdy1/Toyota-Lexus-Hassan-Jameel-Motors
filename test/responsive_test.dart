import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hj_mobile/core/theme/app_brand.dart';
import 'package:hj_mobile/core/theme/theme_factory.dart';
import 'package:hj_mobile/core/utils/responsive.dart';
import 'package:hj_mobile/shared/widgets/side_safe_area.dart';

/// Viewports the scale model is tuned against (logical points).
const iphoneSe = Size(375, 667);
const android360 = Size(360, 640);
const iphone16 = Size(393, 852);
const proMax = Size(440, 956);
const duoFolded = Size(466, 678);
const duoUnfolded = Size(626, 890);
const ipad = Size(820, 1180);

void main() {
  group('uiScaleFor', () {
    test('the design viewport is 1:1', () {
      expect(uiScaleFor(kDesignSize), 1);
      expect(uiScaleFor(iphone16), closeTo(1, 0.01));
    });

    test('short screens shrink, not only narrow ones', () {
      expect(uiScaleFor(iphoneSe), lessThan(0.9));
      expect(uiScaleFor(android360), lessThan(0.9));
      // Wider than the design but much shorter: must NOT grow (it used to
      // hit the 1.08 ceiling and overflow the first screen).
      expect(uiScaleFor(duoFolded), lessThan(0.92));
    });

    test('rotation never changes the scale', () {
      for (final s in [iphoneSe, iphone16, duoFolded, duoUnfolded]) {
        expect(uiScaleFor(s.flipped), uiScaleFor(s));
      }
    });

    test('large screens are capped', () {
      expect(uiScaleFor(proMax), closeTo(1.08, 0.005));
      expect(uiScaleFor(ipad), 1.08);
      expect(uiScaleFor(duoUnfolded), inInclusiveRange(1, 1.08));
    });

    test('an empty (not yet laid out) window is 1', () {
      expect(uiScaleFor(Size.zero), 1);
    });
  });

  group('fonts', () {
    test('type shrinks a little less than the boxes', () {
      final ui = uiScaleFor(iphoneSe);
      final font = fontScaleFor(iphoneSe);
      expect(font, lessThan(1));
      expect(font, greaterThan(ui));
    });

    test('never shrinks text below the legibility floor', () {
      expect(scaleFontSize(11, 0.85), kMinFontSize);
      // Already-small design sizes stay as drawn.
      expect(scaleFontSize(9.5, 0.85), 9.5);
      // Headings shrink proportionally.
      expect(scaleFontSize(28, 0.9), closeTo(25.2, 0.001));
      // Growing has no floor to apply.
      expect(scaleFontSize(10, 1.05), closeTo(10.5, 0.001));
    });

    test('small-screen detection', () {
      expect(isSmallScreen(iphoneSe), isTrue);
      expect(isSmallScreen(android360), isTrue);
      expect(isSmallScreen(duoFolded), isTrue);
      expect(isSmallScreen(iphone16), isFalse);
      expect(isSmallScreen(duoUnfolded), isFalse);
    });
  });

  group('ThemeFactory', () {
    final brand = kFallbackBrands['toyota']!;

    test('resolve is memoized per brand, brightness and scale', () {
      final a = ThemeFactory.resolve(brand, Brightness.light, fontScale: 0.9);
      final b = ThemeFactory.resolve(brand, Brightness.light, fontScale: 0.9);
      final c = ThemeFactory.resolve(brand, Brightness.dark, fontScale: 0.9);
      expect(identical(a, b), isTrue);
      expect(identical(a, c), isFalse);
    });

    test('font scale reaches Material text', () {
      final full = ThemeFactory.build(brand, Brightness.light);
      final small = ThemeFactory.build(brand, Brightness.light, fontScale: 0.9);
      expect(small.textTheme.titleLarge!.fontSize,
          lessThan(full.textTheme.titleLarge!.fontSize!));
      final button = small.filledButtonTheme.style!.textStyle!.resolve({})!;
      expect(button.fontSize, closeTo(15 * 0.9, 0.001));
      expect(small.textTheme.titleLarge!.fontFamily, kAppFontFamily);
    });
  });

  group('SideSafeArea', () {
    Widget host(EdgeInsets padding, Widget child,
            {List<DisplayFeature> features = const []}) =>
        MediaQuery(
          data: MediaQueryData(
            size: duoFolded,
            padding: padding,
            viewPadding: padding,
            displayFeatures: features,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SideSafeArea(color: Colors.white, child: child),
          ),
        );

    testWidgets('pages measure the usable width, not the strip',
        (tester) async {
      late MediaQueryData seen;
      await tester.pumpWidget(host(
        const EdgeInsets.only(right: 40, top: 20),
        Builder(builder: (context) {
          seen = MediaQuery.of(context);
          return const SizedBox.expand();
        }),
        features: [
          const DisplayFeature(
            bounds: Rect.fromLTWH(200, 0, 10, 678),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.unknown,
          ),
        ],
      ));
      expect(seen.size, const Size(426, 678));
      expect(seen.padding.right, 0);
      expect(seen.padding.top, 20);
      expect(seen.displayFeatures.single.bounds.left, 200);
    });

    testWidgets('left insets shift display features', (tester) async {
      late MediaQueryData seen;
      await tester.pumpWidget(host(
        const EdgeInsets.only(left: 30),
        Builder(builder: (context) {
          seen = MediaQuery.of(context);
          return const SizedBox.expand();
        }),
        features: [
          const DisplayFeature(
            bounds: Rect.fromLTWH(200, 0, 10, 678),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.unknown,
          ),
        ],
      ));
      expect(seen.displayFeatures.single.bounds.left, 170);
    });

    testWidgets('gaining or losing insets keeps page state', (tester) async {
      final key = GlobalKey<_CounterState>();
      await tester.pumpWidget(host(EdgeInsets.zero, _Counter(key: key)));
      final before = key.currentState;
      await tester.pumpWidget(
          host(const EdgeInsets.only(right: 40), _Counter(key: key)));
      expect(identical(key.currentState, before), isTrue);
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
