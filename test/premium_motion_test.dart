import 'package:animated_theme_switcher/animated_theme_switcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hj_mobile/core/theme/theme_reveal.dart';
import 'package:hj_mobile/shared/motion/fly_to_cart.dart';
import 'package:hj_mobile/shared/motion/stagger_in.dart';

Widget _app(Widget home, {bool reduceMotion = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  home: home,
);

/// The entrance fade between [key]'s StaggerIn and the item (the route's
/// own transitions sit above the StaggerIn and are not counted).
Finder _entranceFade(Key key) => find.descendant(
  of: find.ancestor(of: find.byKey(key), matching: find.byType(StaggerIn)),
  matching: find.ancestor(
    of: find.byKey(key),
    matching: find.byType(FadeTransition),
  ),
);

double _opacityOf(WidgetTester tester, Key key) =>
    tester.widget<FadeTransition>(_entranceFade(key)).opacity.value;

void main() {
  group('StaggerIn', () {
    testWidgets('items fade in 80 ms apart by index, then stay put', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: ListView.builder(
              itemCount: 3,
              itemBuilder: (_, i) => StaggerIn(
                index: i,
                child: SizedBox(height: 50, key: ValueKey('item$i')),
              ),
            ),
          ),
        ),
      );
      expect(_opacityOf(tester, const ValueKey('item0')), 0);
      // Item 0 is mid-fade while item 2 (delay 160 ms) has not started
      // (the first pump lets the zero-delay start fire).
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_opacityOf(tester, const ValueKey('item0')), greaterThan(0));
      expect(_opacityOf(tester, const ValueKey('item2')), 0);
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        expect(_opacityOf(tester, ValueKey('item$i')), 1);
      }
      // A rebuild never replays the entrance.
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: ListView.builder(
              itemCount: 3,
              itemBuilder: (_, i) => StaggerIn(
                index: i,
                child: SizedBox(height: 50, key: ValueKey('item$i')),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));
      expect(_opacityOf(tester, const ValueKey('item0')), 1);
    });

    testWidgets('Reduce Motion shows items as they are', (tester) async {
      await tester.pumpWidget(
        _app(
          const StaggerIn(index: 2, child: SizedBox(key: ValueKey('x'))),
          reduceMotion: true,
        ),
      );
      expect(_entranceFade(const ValueKey('x')), findsNothing);
    });
  });

  group('FlyToCart', () {
    testWidgets('the photo flies in the overlay and the cart bounces', (
      tester,
    ) async {
      final target = GlobalKey<CartFlyTargetState>();
      late BuildContext button;
      await tester.pumpWidget(
        _app(
          Scaffold(
            appBar: AppBar(
              actions: [
                CartFlyTarget(
                  key: target,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ],
            ),
            body: FlyToCartScope(
              child: Column(
                children: [
                  const FlyToCartSource(
                    child: ColoredBox(
                      color: Colors.red,
                      child: SizedBox(width: 120, height: 90),
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      button = context;
                      return const SizedBox(width: 60, height: 40);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      FlyToCart.launch(button, kind: CartFlyKind.vehicles);
      await tester.pump(); // the painted frame → snapshot + overlay entry
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(RawImage), findsOneWidget);
      final scale = tester.widget<ScaleTransition>(
        find.descendant(
          of: find.byKey(target),
          matching: find.byType(ScaleTransition),
        ),
      );
      var bounced = false;
      scale.scale.addListener(() => bounced |= scale.scale.value != 1);
      await tester.pumpAndSettle();
      expect(bounced, isTrue, reason: 'the cart bounces on landing');
      expect(find.byType(RawImage), findsNothing, reason: 'entry removed');
      expect(scale.scale.value, 1);
    });

    testWidgets('Reduce Motion: no flight', (tester) async {
      late BuildContext button;
      await tester.pumpWidget(
        _app(
          FlyToCartScope(
            child: Column(
              children: [
                const CartFlyTarget(child: Icon(Icons.shopping_cart)),
                const FlyToCartSource(child: SizedBox(width: 50, height: 50)),
                Builder(
                  builder: (context) {
                    button = context;
                    return const SizedBox(width: 10, height: 10);
                  },
                ),
              ],
            ),
          ),
          reduceMotion: true,
        ),
      );
      FlyToCart.launch(button, kind: CartFlyKind.parts);
      await tester.pump();
      expect(find.byType(RawImage), findsNothing);
    });
  });

  group('ThemeReveal', () {
    testWidgets('without the host the change applies at once', (tester) async {
      var applied = 0;
      await tester.pumpWidget(
        _app(
          ThemeSwitcher.switcher(
            builder: (context, switcher) => TextButton(
              onPressed: () => ThemeReveal.run(
                switcher,
                toDark: true,
                apply: () => applied++,
              ),
              child: const Text('dark'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('dark'));
      expect(applied, 1);
      expect(ThemeReveal.inProgress, isFalse);
    });

    testWidgets('with the host: captures, applies once, reveals, cleans up', (
      tester,
    ) async {
      var mode = ThemeMode.light;
      var applied = 0;
      late StateSetter setMode;
      await tester.pumpWidget(
        ThemeRevealHost(
          child: StatefulBuilder(
            builder: (context, set) {
              setMode = set;
              return MaterialApp(
                theme: ThemeData.light(),
                darkTheme: ThemeData.dark(),
                themeMode: mode,
                builder: (context, child) => ThemeRevealLayer(child: child!),
                home: Scaffold(
                  body: Center(
                    child: ThemeSwitcher.switcher(
                      builder: (context, switcher) => TextButton(
                        onPressed: () => ThemeReveal.run(
                          switcher,
                          toDark: true,
                          apply: () {
                            applied++;
                            setMode(() => mode = ThemeMode.dark);
                          },
                        ),
                        child: const Text('dark'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('dark'));
      expect(ThemeReveal.inProgress, isTrue);
      // The capture (`toImage`) resolves off the fake clock.
      await tester.runAsync(() async {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(applied, 1, reason: 'applied right after the capture');
      await tester.pumpAndSettle();
      expect(applied, 1);
      expect(ThemeReveal.inProgress, isFalse);
      expect(
        Theme.of(tester.element(find.text('dark'))).brightness,
        Brightness.dark,
      );
    });
  });
}
