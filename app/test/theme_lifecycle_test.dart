import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/focus_ring.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:driving_coach/theme_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late String assetText;

  setUpAll(() async {
    rootBundle.evict(syllabusCatalogAssetPath);
    assetText = await readSyllabusCatalogAsset();
    rootBundle.evict(syllabusCatalogAssetPath);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    ThemeMode initialThemeMode = ThemeMode.system,
    Future<void> Function(ThemeMode mode)? writeThemeMode,
    Future<String> Function()? readAsset,
  }) {
    return tester.pumpWidget(
      DrivingCoachApp(
        initialThemeMode: initialThemeMode,
        writeThemeMode: writeThemeMode ?? (_) async {},
        readAsset: readAsset ?? () async => assetText,
      ),
    );
  }

  void useViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  void usePlatformBrightness(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Finder themeTrigger() => find.byTooltip('Tema');

  Finder themeOption(String label) =>
      find.widgetWithText(MenuItemButton, label);

  Future<void> openThemeMenu(WidgetTester tester) async {
    await tester.tap(themeTrigger());
    await tester.pumpAndSettle();
  }

  Future<void> chooseTheme(WidgetTester tester, String label) async {
    await openThemeMenu(tester);
    await tester.tap(themeOption(label));
    await tester.pumpAndSettle();
  }

  Future<void> captureDebugPrints(
    List<String> diagnostics,
    Future<void> Function() action,
  ) async {
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) {
        diagnostics.add(message);
      }
    };
    try {
      await action();
    } finally {
      debugPrint = originalDebugPrint;
    }
  }

  Brightness homeBrightness(WidgetTester tester) {
    return Theme.of(tester.element(find.byType(HomeScreen))).brightness;
  }

  Brightness catalogBrightness(WidgetTester tester) {
    return Theme.of(tester.element(find.byType(SyllabusCatalogScreen)))
        .brightness;
  }

  void expectRoleStyle(
    TextStyle? style, {
    required String reason,
    required String fontFamily,
    required double fontSize,
    required double lineHeight,
    required int weight,
    required Color color,
  }) {
    expect(style, isNotNull, reason: reason);
    expect(style!.fontFamily, fontFamily, reason: reason);
    expect(style.fontSize, fontSize, reason: reason);
    expect(
      style.height! * style.fontSize!,
      closeTo(lineHeight, 0.01),
      reason: reason,
    );
    expect(style.fontWeight?.value, weight, reason: reason);
    final wght = (style.fontVariations ?? const <FontVariation>[])
        .where((FontVariation variation) => variation.axis == 'wght')
        .toList();
    expect(wght, hasLength(1), reason: reason);
    expect(wght.single.value, weight.toDouble(), reason: reason);
    expect(style.color, color, reason: reason);
    expect(style.letterSpacing, 0, reason: reason);
  }

  Future<void> expectMenuChoices(
    WidgetTester tester, {
    required String selected,
  }) async {
    for (final label in const <String>['System', 'Light', 'Dark']) {
      final option = themeOption(label);
      expect(option, findsOneWidget);
      final isSelected = label == selected;
      expect(
        find.descendant(of: option, matching: find.byIcon(Icons.check)),
        isSelected ? findsOneWidget : findsNothing,
      );
      expect(
        tester.getSemantics(option),
        isSemantics(label: label, isSelected: isSelected),
      );
      expect(
        tester.getSize(option).height,
        greaterThanOrEqualTo(DrivingCoachSpacing.minimumControlSize),
      );
    }
    final systemTop = tester.getTopLeft(themeOption('System')).dy;
    final lightTop = tester.getTopLeft(themeOption('Light')).dy;
    final darkTop = tester.getTopLeft(themeOption('Dark')).dy;
    expect(systemTop, lessThan(lightTop));
    expect(lightTop, lessThan(darkTop));
  }

  testWidgets('launch starts on home in the supplied initial theme mode', (
    tester,
  ) async {
    final writes = <ThemeMode>[];
    await pumpApp(
      tester,
      initialThemeMode: ThemeMode.dark,
      writeThemeMode: (mode) async => writes.add(mode),
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('DrivingCoach'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Temario'), findsOneWidget);
    expect(find.byType(ThemeMenu), findsOneWidget);
    expect(homeBrightness(tester), Brightness.dark);
    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).colorScheme,
      DrivingCoachThemes.dark.colorScheme,
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, same(DrivingCoachThemes.light));
    expect(app.darkTheme, same(DrivingCoachThemes.dark));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.themeAnimationDuration, Duration.zero);
    expect(app.themeAnimationStyle, AnimationStyle.noAnimation);
    expect(writes, isEmpty);

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Tema'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Tema')),
      isSemantics(label: 'Tema', tooltip: 'Tema', isButton: true),
    );

    await openThemeMenu(tester);
    await expectMenuChoices(tester, selected: 'Dark');
    semantics.dispose();
  });

  testWidgets('home uses the shared shell and a centred scrollable module', (
    tester,
  ) async {
    useViewport(tester, const Size(1000, 700));
    await pumpApp(tester);

    expect(tester.getSize(find.byType(AppBar)).height, 56);
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(ThemeMenu),
          matching: find.byType(IconButton),
        ),
      ),
      const Size(48, 48),
    );

    final tokens = DrivingCoachThemeTokens.of(
      tester.element(find.byType(HomeScreen)),
    );
    final titleFinder = find.text('¡Hola, Lucía!');
    expect(tester.widget<Text>(titleFinder).style, tokens.pageTitleStyle);
    expect(tester.widget<Text>(titleFinder).style?.fontFamily, 'Bodoni Moda');

    final buttonFinder = find.widgetWithText(FilledButton, 'Temario');
    expect(buttonFinder, findsOneWidget);
    expect(
      tester.getSize(buttonFinder).height,
      greaterThanOrEqualTo(DrivingCoachSpacing.minimumControlSize),
    );
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(buttonFinder)
          .style
          ?.shape
          ?.resolve(<WidgetState>{}),
      isA<RoundedRectangleBorder>(),
    );
    expect(find.text('Comenzar sesión'), findsOneWidget);
    expect(find.text('Planificación'), findsOneWidget);
    expect(find.byType(FilledButton), findsNWidgets(2));
    final module = find.byKey(const ValueKey('home-module'));
    expect(tester.getCenter(module).dx, 500);
    expect(
      tester.getSize(module).width,
      lessThanOrEqualTo(DrivingCoachSpacing.homeContentMaxWidth),
    );
    expect(
      tester.getRect(buttonFinder).top,
      tester
          .getRect(
            find.ancestor(
              of: find.text('Planificación'),
              matching: find.byType(Card),
            ),
          )
          .top,
    );
    expect(
      tester.getRect(buttonFinder).height,
      closeTo(
        tester
            .getRect(
              find.ancestor(
                of: find.text('Planificación'),
                matching: find.byType(Card),
              ),
            )
            .height,
        0.01,
      ),
    );

    tester.view.physicalSize = const Size(800, 240);
    await tester.pumpAndSettle();
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    await tester.scrollUntilVisible(
      buttonFinder,
      50,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    final buttonRect = tester.getRect(buttonFinder);
    expect(buttonRect.center.dy, inInclusiveRange(56, 240));
  });

  testWidgets('home and catalog resolve approved Bodoni and Inter roles', (
    tester,
  ) async {
    useViewport(tester, const Size(1000, 700));
    for (final ThemeMode mode in const <ThemeMode>[
      ThemeMode.light,
      ThemeMode.dark,
    ]) {
      await pumpApp(tester, initialThemeMode: mode);
      await tester.pumpAndSettle();
      final ThemeData theme = Theme.of(tester.element(find.byType(HomeScreen)));
      final ColorScheme scheme = theme.colorScheme;
      final String prefix = mode.name;

      expectRoleStyle(
        tester.widget<Text>(find.text('¡Hola, Lucía!')).style,
        reason: '$prefix home page title',
        fontFamily: 'Bodoni Moda',
        fontSize: 32,
        lineHeight: 40,
        weight: 600,
        color: scheme.onSurface,
      );
      expectRoleStyle(
        tester.widget<Text>(find.text('Comenzar sesión')).style,
        reason: '$prefix session card title',
        fontFamily: 'Bodoni Moda',
        fontSize: 28,
        lineHeight: 33.6,
        weight: 700,
        color: scheme.onPrimary,
      );
      expectRoleStyle(
        tester
            .widget<Text>(
              find.descendant(
                of: find.widgetWithText(FilledButton, 'Temario'),
                matching: find.text('Temario'),
              ),
            )
            .style,
        reason: '$prefix actionable Temario card title',
        fontFamily: 'Bodoni Moda',
        fontSize: 22,
        lineHeight: 28,
        weight: 700,
        color: scheme.onSurface,
      );
      expectRoleStyle(
        tester.widget<Text>(find.text('Planificación')).style,
        reason: '$prefix Planificación card title',
        fontFamily: 'Bodoni Moda',
        fontSize: 22,
        lineHeight: 28,
        weight: 700,
        color: scheme.onSurface,
      );

      expectRoleStyle(
        tester.widget<Text>(find.text('DrivingCoach')).style,
        reason: '$prefix app bar brand label',
        fontFamily: 'Inter',
        fontSize: 14,
        lineHeight: 20,
        weight: 600,
        color: scheme.onSurface,
      );
      expectRoleStyle(
        tester.widget<Text>(find.text('38 temas')).style,
        reason: '$prefix Temario subtitle',
        fontFamily: 'Inter',
        fontSize: 16,
        lineHeight: 24,
        weight: 400,
        color: scheme.onSurface,
      );
      expectRoleStyle(
        tester
            .widget<Text>(find.text('Una sesión a tu medida · 15–30 min'))
            .style,
        reason: '$prefix session card subtitle',
        fontFamily: 'Inter',
        fontSize: 16,
        lineHeight: 24,
        weight: 400,
        color: scheme.onPrimary,
      );
      expectRoleStyle(
        tester.widget<Text>(find.text('Empezar')).style,
        reason: '$prefix session card status',
        fontFamily: 'Inter',
        fontSize: 14,
        lineHeight: 20,
        weight: 600,
        color: scheme.onPrimary,
      );
      expectRoleStyle(
        tester
            .widget<Text>(find.text('Calendario de estudio · Próximamente'))
            .style,
        reason: '$prefix planning subtitle',
        fontFamily: 'Inter',
        fontSize: 16,
        lineHeight: 24,
        weight: 400,
        color: scheme.onSurface,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Temario'));
      await tester.pumpAndSettle();
      final Finder catalogTitle = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Temario'),
      );
      expect(catalogTitle, findsOneWidget);
      expectRoleStyle(
        DefaultTextStyle.of(tester.element(catalogTitle)).style,
        reason: '$prefix catalog screen title',
        fontFamily: 'Bodoni Moda',
        fontSize: 22,
        lineHeight: 28,
        weight: 700,
        color: scheme.onSurface,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('home copy, previews and layouts match wide and narrow design', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const layouts = <({String name, Size size, bool wide})>[
      (name: 'wide', size: Size(1000, 700), wide: true),
      (name: 'narrow', size: Size(320, 900), wide: false),
    ];
    for (final layout in layouts) {
      tester.view.physicalSize = layout.size;
      await pumpApp(tester);
      await tester.pumpAndSettle();
      final String prefix = layout.name;

      for (final String copy in const <String>[
        'DrivingCoach',
        '¡Hola, Lucía!',
        'Comenzar sesión',
        'Una sesión a tu medida · 15–30 min',
        'Empezar',
        'Temario',
        '38 temas',
        'Planificación',
        'Calendario de estudio · Próximamente',
      ]) {
        expect(
          find.text(copy),
          findsOneWidget,
          reason: '$prefix fixed home copy "$copy"',
        );
      }
      expect(find.byType(FilledButton), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(IconButton), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      final semantics = tester.ensureSemantics();
      try {
        final SemanticsData temarioData = tester
            .getSemantics(find.widgetWithText(FilledButton, 'Temario'))
            .getSemanticsData();
        expect(
          temarioData.flagsCollection.isButton,
          isTrue,
          reason: '$prefix Temario button semantics',
        );
        expect(
          temarioData.hasAction(SemanticsAction.tap),
          isTrue,
          reason: '$prefix Temario tap action',
        );
        final sessionData = tester
            .getSemantics(find.byKey(const ValueKey('start-session-card')))
            .getSemanticsData();
        expect(sessionData.flagsCollection.isButton, isTrue);
        expect(sessionData.hasAction(SemanticsAction.tap), isTrue);
        for (final String preview in const <String>[
          'Planificación',
          'Calendario de estudio · Próximamente',
        ]) {
          final SemanticsData data = tester
              .getSemantics(find.text(preview))
              .getSemanticsData();
          expect(
            data.flagsCollection.isButton,
            isFalse,
            reason: '$prefix preview "$preview" is not a button',
          );
          expect(
            data.hasAction(SemanticsAction.tap),
            isFalse,
            reason: '$prefix preview "$preview" has no tap action',
          );
        }
      } finally {
        semantics.dispose();
      }

      await tester.tap(find.text('Comenzar sesión'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('session-duration')), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.tap(find.text('Planificación'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SyllabusCatalogScreen), findsNothing);

      final Set<String?> focusLabels = <String?>{};
      var reachedTemario = false;
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final String? label = FocusManager.instance.primaryFocus?.debugLabel;
        focusLabels.add(label);
        if (label == 'Temario') {
          reachedTemario = true;
        }
      }
      expect(
        reachedTemario,
        isTrue,
        reason: '$prefix Temario reachable by keyboard',
      );
      expect(
        focusLabels.difference(<String?>{
          'Theme menu',
          'Temario',
          'Comenzar sesión',
          null,
        }),
        isEmpty,
        reason: '$prefix only actionable controls receive focus: $focusLabels',
      );

      final Rect temarioRect = tester.getRect(
        find.widgetWithText(FilledButton, 'Temario'),
      );
      final Rect planningRect = tester.getRect(
        find.ancestor(
          of: find.text('Planificación'),
          matching: find.byType(Card),
        ),
      );
      if (layout.wide) {
        expect(
          temarioRect.top,
          closeTo(planningRect.top, 0.01),
          reason: '$prefix paired card tops',
        );
        expect(
          temarioRect.height,
          closeTo(planningRect.height, 0.01),
          reason: '$prefix paired card heights',
        );
        expect(
          temarioRect.width,
          closeTo(planningRect.width, 0.01),
          reason: '$prefix paired card widths',
        );
        expect(
          temarioRect.right + DrivingCoachSpacing.cardGap,
          closeTo(planningRect.left, 0.01),
          reason: '$prefix paired card gap',
        );
      } else {
        expect(
          planningRect.top,
          closeTo(temarioRect.bottom + DrivingCoachSpacing.cardGap, 0.01),
          reason: '$prefix stacked card order and gap',
        );
        expect(
          temarioRect.left,
          closeTo(planningRect.left, 0.01),
          reason: '$prefix stacked card left alignment',
        );
        expect(
          temarioRect.width,
          closeTo(planningRect.width, 0.01),
          reason: '$prefix stacked card widths',
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'theme choices update both pages, keep state and report selected options',
    (tester) async {
      useViewport(tester, const Size(1000, 700));
      usePlatformBrightness(tester, Brightness.light);
      final writes = <ThemeMode>[];
      var readCount = 0;
      await pumpApp(
        tester,
        writeThemeMode: (mode) async => writes.add(mode),
        readAsset: () async {
          readCount++;
          return assetText;
        },
      );

      final semantics = tester.ensureSemantics();
      final navigatorState = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      final homeState = tester.state(find.byType(HomeScreen));

      await openThemeMenu(tester);
      await expectMenuChoices(tester, selected: 'System');
      await tester.tap(themeOption('Light'));
      await tester.pumpAndSettle();

      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.state(find.byType(HomeScreen)), same(homeState));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)),
        same(navigatorState),
      );
      expect(homeBrightness(tester), Brightness.light);
      expect(writes, <ThemeMode>[ThemeMode.light]);

      await openThemeMenu(tester);
      await expectMenuChoices(tester, selected: 'Light');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Temario'));
      await tester.pumpAndSettle();
      expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
      expect(readCount, 1);
      final catalogState = tester.state(find.byType(SyllabusCatalogScreen));

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      final offsetBeforeThemeChange = scrollable.position.pixels;
      expect(offsetBeforeThemeChange, greaterThan(0));

      await openThemeMenu(tester);
      await expectMenuChoices(tester, selected: 'Light');
      await tester.tap(themeOption('Dark'));
      await tester.pumpAndSettle();

      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
      expect(
        tester.state(find.byType(SyllabusCatalogScreen)),
        same(catalogState),
      );
      expect(readCount, 1);
      expect(catalogBrightness(tester), Brightness.dark);
      expect(scrollable.position.pixels, offsetBeforeThemeChange);
      expect(writes, <ThemeMode>[ThemeMode.light, ThemeMode.dark]);

      await openThemeMenu(tester);
      await expectMenuChoices(tester, selected: 'Dark');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(homeBrightness(tester), Brightness.dark);
      await openThemeMenu(tester);
      await expectMenuChoices(tester, selected: 'Dark');
      semantics.dispose();
    },
  );

  testWidgets(
    'System mode follows simulated platform brightness on both pages',
    (tester) async {
      usePlatformBrightness(tester, Brightness.light);
      final writes = <ThemeMode>[];
      await pumpApp(tester, writeThemeMode: (mode) async => writes.add(mode));

      expect(homeBrightness(tester), Brightness.light);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(homeBrightness(tester), Brightness.dark);
      expect(
        Theme.of(tester.element(find.byType(HomeScreen))).colorScheme,
        DrivingCoachThemes.dark.colorScheme,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Temario'));
      await tester.pumpAndSettle();
      expect(catalogBrightness(tester), Brightness.dark);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(catalogBrightness(tester), Brightness.light);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(homeBrightness(tester), Brightness.light);
      expect(writes, isEmpty);
    },
  );

  testWidgets('Light and Dark ignore platform changes; System uses current', (
    tester,
  ) async {
    usePlatformBrightness(tester, Brightness.light);
    final writes = <ThemeMode>[];
    await pumpApp(tester, writeThemeMode: (mode) async => writes.add(mode));

    await chooseTheme(tester, 'Light');
    expect(homeBrightness(tester), Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(homeBrightness(tester), Brightness.light);
    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).colorScheme,
      DrivingCoachThemes.light.colorScheme,
    );

    await chooseTheme(tester, 'Dark');
    expect(homeBrightness(tester), Brightness.dark);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(homeBrightness(tester), Brightness.dark);
    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).colorScheme,
      DrivingCoachThemes.dark.colorScheme,
    );

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    await chooseTheme(tester, 'System');
    expect(homeBrightness(tester), Brightness.dark);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(homeBrightness(tester), Brightness.light);
    expect(writes, <ThemeMode>[
      ThemeMode.light,
      ThemeMode.dark,
      ThemeMode.system,
    ]);
  });

  testWidgets('keyboard drives the menu with focus rings and focus return', (
    tester,
  ) async {
    usePlatformBrightness(tester, Brightness.light);
    final writes = <ThemeMode>[];
    await pumpApp(tester, writeThemeMode: (mode) async => writes.add(mode));

    var tabPresses = 0;
    while (FocusManager.instance.primaryFocus?.debugLabel != 'Theme menu' &&
        tabPresses < 4) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      tabPresses++;
    }
    expect(tabPresses, greaterThan(0));
    expect(tabPresses, lessThanOrEqualTo(4));
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Theme menu');

    final tokens = DrivingCoachThemeTokens.of(
      tester.element(find.byType(HomeScreen)),
    );
    expect(find.byType(FocusRingIndicator), findsOneWidget);
    expect(
      tester.widget<FocusRingIndicator>(find.byType(FocusRingIndicator)).color,
      tokens.focusOutline,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(themeOption('System'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'Theme option system',
    );
    final optionRing = tester.widget<FocusRingIndicator>(
      find.byType(FocusRingIndicator),
    );
    expect(optionRing.color, tokens.focusOutline);
    expect(optionRing.borderRadius, BorderRadius.circular(4));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'Theme option light',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();

    expect(find.byType(MenuItemButton), findsNothing);
    expect(writes, <ThemeMode>[ThemeMode.light]);
    expect(homeBrightness(tester), Brightness.light);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Theme menu');

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(themeOption('System'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Theme option dark');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byType(MenuItemButton), findsNothing);
    expect(writes, <ThemeMode>[ThemeMode.light, ThemeMode.dark]);
    expect(homeBrightness(tester), Brightness.dark);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Theme menu');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(themeOption('System'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNothing);
    expect(writes, <ThemeMode>[ThemeMode.light, ThemeMode.dark]);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Theme menu');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Comenzar sesión');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Temario');
    final temarioRing = tester.widget<FocusRing>(
      find.ancestor(
        of: find.widgetWithText(FilledButton, 'Temario'),
        matching: find.byType(FocusRing),
      ),
    );
    expect(temarioRing.outside, isTrue);
    final positioned = tester.widget<Positioned>(
      find.ancestor(
        of: find.byType(FocusRingIndicator),
        matching: find.byType(Positioned),
      ),
    );
    expect(positioned.left, -4);
    expect(positioned.top, -4);
    expect(positioned.right, -4);
    expect(positioned.bottom, -4);
  });

  testWidgets('rapid selections persist in order while applying immediately', (
    tester,
  ) async {
    usePlatformBrightness(tester, Brightness.light);
    final writes = <ThemeMode>[];
    final completers = <Completer<void>>[];
    Future<void> writer(ThemeMode mode) {
      writes.add(mode);
      final completer = Completer<void>();
      completers.add(completer);
      return completer.future;
    }

    await pumpApp(tester, writeThemeMode: writer);

    await chooseTheme(tester, 'Light');
    expect(writes, <ThemeMode>[ThemeMode.light]);
    expect(homeBrightness(tester), Brightness.light);

    await chooseTheme(tester, 'Dark');
    expect(writes, <ThemeMode>[ThemeMode.light]);
    expect(homeBrightness(tester), Brightness.dark);

    await chooseTheme(tester, 'System');
    expect(writes, <ThemeMode>[ThemeMode.light]);
    expect(homeBrightness(tester), Brightness.light);

    completers[0].complete();
    await tester.pump();
    expect(writes, <ThemeMode>[ThemeMode.light, ThemeMode.dark]);

    completers[1].complete();
    await tester.pump();
    expect(writes, <ThemeMode>[
      ThemeMode.light,
      ThemeMode.dark,
      ThemeMode.system,
    ]);

    completers[2].complete();
    await tester.pump();
  });

  testWidgets('failed save keeps the appearance and allows later saves', (
    tester,
  ) async {
    usePlatformBrightness(tester, Brightness.light);
    final writes = <ThemeMode>[];
    final diagnostics = <String>[];

    Future<void> writer(ThemeMode mode) async {
      writes.add(mode);
      if (writes.length == 1) {
        throw StateError('save failed');
      }
    }

    await captureDebugPrints(diagnostics, () async {
      await pumpApp(tester, writeThemeMode: writer);

      await chooseTheme(tester, 'Light');
      expect(writes, <ThemeMode>[ThemeMode.light]);
      expect(homeBrightness(tester), Brightness.light);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(diagnostics, hasLength(1));
      expect(diagnostics.single, contains('save failed'));

      await chooseTheme(tester, 'Dark');
      expect(writes, <ThemeMode>[ThemeMode.light, ThemeMode.dark]);
      expect(homeBrightness(tester), Brightness.dark);
      expect(diagnostics, hasLength(1));
    });
  });

  testWidgets('normal exit waits for a pending save', (tester) async {
    final writes = <ThemeMode>[];
    final completer = Completer<void>();
    await pumpApp(
      tester,
      writeThemeMode: (mode) {
        writes.add(mode);
        return completer.future;
      },
    );

    await chooseTheme(tester, 'Light');
    expect(writes, <ThemeMode>[ThemeMode.light]);

    var exited = false;
    final exitFuture = tester.binding.handleRequestAppExit().then((response) {
      exited = true;
      return response;
    });
    await tester.pump();
    expect(exited, isFalse);

    completer.complete();
    await tester.pump();
    expect(await exitFuture, AppExitResponse.exit);
    expect(exited, isTrue);
  });

  testWidgets('normal exit still proceeds when the pending save fails', (
    tester,
  ) async {
    final completer = Completer<void>();
    final diagnostics = <String>[];
    await captureDebugPrints(diagnostics, () async {
      await pumpApp(tester, writeThemeMode: (_) => completer.future);

      await chooseTheme(tester, 'Dark');
      expect(homeBrightness(tester), Brightness.dark);

      var exited = false;
      final exitFuture = tester.binding.handleRequestAppExit().then((response) {
        exited = true;
        return response;
      });
      await tester.pump();
      expect(exited, isFalse);

      completer.completeError(StateError('disk unavailable'));
      await tester.pump();
      expect(await exitFuture, AppExitResponse.exit);
      expect(exited, isTrue);
      expect(diagnostics.single, contains('disk unavailable'));
      expect(homeBrightness(tester), Brightness.dark);
    });
  });
}
