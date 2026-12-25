import 'dart:math' as math;

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/focus_ring.dart';
import 'package:driving_coach/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _ThemeCase = ({String name, ThemeData theme, Brightness brightness});

typedef _StateContrast = ({
  String label,
  Set<WidgetState> states,
  Color fill,
  double light,
  double dark,
});

final List<_ThemeCase> _themeCases = <_ThemeCase>[
  (
    name: 'light',
    theme: DrivingCoachThemes.light,
    brightness: Brightness.light,
  ),
  (name: 'dark', theme: DrivingCoachThemes.dark, brightness: Brightness.dark),
];

({
  Color filledButtonHover,
  Color filledButtonPressed,
  Color controlHover,
  Color controlPressed,
  Color selectedMenuItemHover,
  Color selectedMenuItemPressed,
  Color focusOutline,
})
_expectedStates(Brightness brightness) {
  if (brightness == Brightness.light) {
    return (
      filledButtonHover: const Color(0xFF551A1A),
      filledButtonPressed: const Color(0xFF641E26),
      controlHover: const Color(0xFFD5DFE8),
      controlPressed: const Color(0xFFC8D4E1),
      selectedMenuItemHover: const Color(0xFFE8C9C9),
      selectedMenuItemPressed: const Color(0xFFDEB8B8),
      focusOutline: const Color(0xFF6F3046),
    );
  }
  return (
    filledButtonHover: const Color(0xFFDBB3B2),
    filledButtonPressed: const Color(0xFFB78A89),
    controlHover: const Color(0xFF40364A),
    controlPressed: const Color(0xFF493C54),
    selectedMenuItemHover: const Color(0xFF56465C),
    selectedMenuItemPressed: const Color(0xFF5C4B63),
    focusOutline: const Color(0xFFF1C9C8),
  );
}

({
  Color primary,
  Color onPrimary,
  Color secondaryContainer,
  Color onSecondaryContainer,
  Color error,
  Color surface,
  Color onSurface,
  Color surfaceContainerLow,
  Color onSurfaceVariant,
  Color outline,
  Color inverseSurface,
  Color onInverseSurface,
})
_expectedScheme(Brightness brightness) {
  if (brightness == Brightness.light) {
    return (
      primary: const Color(0xFF3B0A0A),
      onPrimary: const Color(0xFFE3EBF2),
      secondaryContainer: const Color(0xFFF0D8D8),
      onSecondaryContainer: const Color(0xFF272030),
      error: const Color(0xFF8C1D22),
      surface: const Color(0xFFE3EBF2),
      onSurface: const Color(0xFF272030),
      surfaceContainerLow: const Color(0xFFF6F8FB),
      onSurfaceVariant: const Color(0xFF514656),
      outline: const Color(0xFF756579),
      inverseSurface: const Color(0xFF272030),
      onInverseSurface: const Color(0xFFE3EBF2),
    );
  }
  return (
    primary: const Color(0xFFC79A99),
    onPrimary: const Color(0xFF272030),
    secondaryContainer: const Color(0xFF534459),
    onSecondaryContainer: const Color(0xFFE3EBF2),
    error: const Color(0xFFFFB4AB),
    surface: const Color(0xFF272030),
    onSurface: const Color(0xFFE3EBF2),
    surfaceContainerLow: const Color(0xFF342C40),
    onSurfaceVariant: const Color(0xFFC4B6CB),
    outline: const Color(0xFFA99BB3),
    inverseSurface: const Color(0xFFE3EBF2),
    onInverseSurface: const Color(0xFF272030),
  );
}

FontWeight _weight(int value) =>
    FontWeight.values.firstWhere((FontWeight weight) => weight.value == value);

void _expectRoleStyle(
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
    closeTo(lineHeight, 0.0001),
    reason: reason,
  );
  expect(style.fontWeight, _weight(weight), reason: reason);
  final variations = style.fontVariations ?? const <FontVariation>[];
  final wght = variations
      .where((FontVariation variation) => variation.axis == 'wght')
      .toList();
  expect(wght, hasLength(1), reason: reason);
  expect(wght.single.value, weight.toDouble(), reason: reason);
  expect(style.color, color, reason: reason);
  expect(style.letterSpacing, 0, reason: reason);
}

double _linearChannel(int channel) {
  final double s = channel / 255.0;
  return s <= 0.04045
      ? s / 12.92
      : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final int argb = color.toARGB32();
  final int red = (argb >> 16) & 0xFF;
  final int green = (argb >> 8) & 0xFF;
  final int blue = argb & 0xFF;
  return 0.2126 * _linearChannel(red) +
      0.7152 * _linearChannel(green) +
      0.0722 * _linearChannel(blue);
}

double _contrast(Color foreground, Color background) {
  final double first = _relativeLuminance(foreground);
  final double second = _relativeLuminance(background);
  final double lighter = math.max(first, second);
  final double darker = math.min(first, second);
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectContrast(
  String label, {
  required Color foreground,
  required Color background,
  required double threshold,
  required double light,
  required double dark,
  required Brightness brightness,
}) {
  final double actual = _contrast(foreground, background);
  final double expected = brightness == Brightness.light ? light : dark;
  final double rounded = (actual * 100).round() / 100;
  final String detail =
      '$label (${brightness.name}): ${actual.toStringAsFixed(4)}:1 '
      'rounded ${rounded.toStringAsFixed(2)}:1';
  expect(rounded, closeTo(expected, 0.0001), reason: detail);
  expect(
    actual,
    greaterThanOrEqualTo(threshold),
    reason: '$detail must meet $threshold:1',
  );
}

void _expectComputedRatio(
  String label, {
  required Color foreground,
  required Color background,
  required double light,
  required double dark,
  required Brightness brightness,
}) {
  final double actual = _contrast(foreground, background);
  final double expected = brightness == Brightness.light ? light : dark;
  final double rounded = (actual * 100).round() / 100;
  expect(
    rounded,
    closeTo(expected, 0.0001),
    reason:
        '$label (${brightness.name}): ${actual.toStringAsFixed(4)}:1 '
        'rounded ${rounded.toStringAsFixed(2)}:1',
  );
}

void _verifyContrastTable(ThemeData theme, Brightness brightness) {
  final ColorScheme scheme = theme.colorScheme;
  final DrivingCoachThemeTokens tokens = theme
      .extension<DrivingCoachThemeTokens>()!;
  final ButtonStyle filled = theme.filledButtonTheme.style!;
  final ButtonStyle iconButton = theme.iconButtonTheme.style!;
  final ButtonStyle menuButton = theme.menuButtonTheme.style!;
  final MenuStyle menu = theme.menuTheme.style!;

  Color filledBackground(Set<WidgetState> states) =>
      filled.backgroundColor!.resolve(states)!;
  Color filledForeground(Set<WidgetState> states) =>
      filled.foregroundColor!.resolve(states)!;
  Color iconForeground(Set<WidgetState> states) =>
      iconButton.foregroundColor!.resolve(states)!;
  Color menuLabel(Set<WidgetState> states) =>
      menuButton.foregroundColor!.resolve(states)!;
  Color menuBackground = menu.backgroundColor!.resolve(<WidgetState>{})!;
  Color scrollbarThumb = theme.scrollbarTheme.thumbColor!.resolve(
    <WidgetState>{},
  )!;
  Color scrollbarTrack = theme.scrollbarTheme.trackColor!.resolve(
    <WidgetState>{},
  )!;
  Color tooltipBackground =
      (theme.tooltipTheme.decoration! as BoxDecoration).color!;
  Color tooltipForeground = theme.tooltipTheme.textStyle!.color!;
  Color errorText = tokens.errorStyle.color!;
  Color focusOutline = tokens.focusOutline;

  _expectContrast(
    'Page titles and loading label / surface',
    foreground: tokens.pageTitleStyle.color!,
    background: scheme.surface,
    threshold: 4.5,
    light: 13.05,
    dark: 13.05,
    brightness: brightness,
  );
  _expectContrast(
    'Loading status label / surface',
    foreground: tokens.bodyStyle.color!,
    background: scheme.surface,
    threshold: 4.5,
    light: 13.05,
    dark: 13.05,
    brightness: brightness,
  );
  _expectContrast(
    'App-bar icons at rest / surface',
    foreground: theme.appBarTheme.iconTheme!.color!,
    background: scheme.surface,
    threshold: 3,
    light: 13.05,
    dark: 13.05,
    brightness: brightness,
  );

  _expectContrast(
    'Section headings / surfaceContainerLow',
    foreground: tokens.sectionHeadingStyle.color!,
    background: scheme.surfaceContainerLow,
    threshold: 4.5,
    light: 14.78,
    dark: 11.03,
    brightness: brightness,
  );
  _expectContrast(
    'Topic text / surfaceContainerLow',
    foreground: tokens.bodyStyle.color!,
    background: scheme.surfaceContainerLow,
    threshold: 4.5,
    light: 14.78,
    dark: 11.03,
    brightness: brightness,
  );
  _expectContrast(
    'Unselected menu labels at rest / menu panel',
    foreground: menuLabel(<WidgetState>{}),
    background: menuBackground,
    threshold: 4.5,
    light: 14.78,
    dark: 11.03,
    brightness: brightness,
  );
  _expectContrast(
    'Section labels / surfaceContainerLow',
    foreground: tokens.sectionLabelStyle.color!,
    background: scheme.surfaceContainerLow,
    threshold: 4.5,
    light: 8.36,
    dark: 6.90,
    brightness: brightness,
  );
  _expectContrast(
    'Lesson numbers / surfaceContainerLow',
    foreground: tokens.lessonNumberStyle.color!,
    background: scheme.surfaceContainerLow,
    threshold: 4.5,
    light: 8.36,
    dark: 6.90,
    brightness: brightness,
  );

  _expectContrast(
    'App-bar icons on unselected hover fill',
    foreground: iconForeground(<WidgetState>{WidgetState.hovered}),
    background: tokens.controlHover,
    threshold: 3,
    light: 11.64,
    dark: 9.45,
    brightness: brightness,
  );
  _expectContrast(
    'App-bar icons on unselected pressed fill',
    foreground: iconForeground(<WidgetState>{WidgetState.pressed}),
    background: tokens.controlPressed,
    threshold: 3,
    light: 10.45,
    dark: 8.47,
    brightness: brightness,
  );
  _expectContrast(
    'Unselected menu labels on hover fill',
    foreground: menuLabel(<WidgetState>{WidgetState.hovered}),
    background: tokens.controlHover,
    threshold: 4.5,
    light: 11.64,
    dark: 9.45,
    brightness: brightness,
  );
  _expectContrast(
    'Unselected menu labels on pressed fill',
    foreground: menuLabel(<WidgetState>{WidgetState.pressed}),
    background: tokens.controlPressed,
    threshold: 4.5,
    light: 10.45,
    dark: 8.47,
    brightness: brightness,
  );

  _expectContrast(
    'Selected menu label and checkmark at rest',
    foreground: scheme.onSecondaryContainer,
    background: scheme.secondaryContainer,
    threshold: 4.5,
    light: 11.62,
    dark: 7.45,
    brightness: brightness,
  );
  _expectContrast(
    'Selected menu label and checkmark on hover fill',
    foreground: scheme.onSecondaryContainer,
    background: tokens.selectedMenuItemHover,
    threshold: 4.5,
    light: 10.20,
    dark: 7.18,
    brightness: brightness,
  );
  _expectContrast(
    'Selected menu label and checkmark on pressed fill',
    foreground: scheme.onSecondaryContainer,
    background: tokens.selectedMenuItemPressed,
    threshold: 4.5,
    light: 8.73,
    dark: 6.60,
    brightness: brightness,
  );

  _expectContrast(
    'Temario label on rest fill',
    foreground: filledForeground(<WidgetState>{}),
    background: filledBackground(<WidgetState>{}),
    threshold: 4.5,
    light: 14.13,
    dark: 6.37,
    brightness: brightness,
  );
  _expectContrast(
    'Temario label on hover fill',
    foreground: filledForeground(<WidgetState>{WidgetState.hovered}),
    background: filledBackground(<WidgetState>{WidgetState.hovered}),
    threshold: 4.5,
    light: 11.25,
    dark: 8.31,
    brightness: brightness,
  );
  _expectContrast(
    'Temario label on pressed fill',
    foreground: filledForeground(<WidgetState>{WidgetState.pressed}),
    background: filledBackground(<WidgetState>{WidgetState.pressed}),
    threshold: 4.5,
    light: 9.93,
    dark: 5.25,
    brightness: brightness,
  );

  _expectContrast(
    'Temario button silhouette at rest / surface',
    foreground: filledBackground(<WidgetState>{}),
    background: scheme.surface,
    threshold: 3,
    light: 14.13,
    dark: 6.37,
    brightness: brightness,
  );
  _expectContrast(
    'Temario button silhouette on hover / surface',
    foreground: filledBackground(<WidgetState>{WidgetState.hovered}),
    background: scheme.surface,
    threshold: 3,
    light: 11.25,
    dark: 8.31,
    brightness: brightness,
  );
  _expectContrast(
    'Temario button silhouette on pressed / surface',
    foreground: filledBackground(<WidgetState>{WidgetState.pressed}),
    background: scheme.surface,
    threshold: 3,
    light: 9.93,
    dark: 5.25,
    brightness: brightness,
  );
  _expectContrast(
    'Spinner stroke / surface',
    foreground: theme.progressIndicatorTheme.color!,
    background: scheme.surface,
    threshold: 3,
    light: 14.13,
    dark: 6.37,
    brightness: brightness,
  );

  _expectContrast(
    'Focus outline / canvas',
    foreground: focusOutline,
    background: scheme.surface,
    threshold: 3,
    light: 7.97,
    dark: 10.43,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / menu rest',
    foreground: focusOutline,
    background: scheme.surfaceContainerLow,
    threshold: 3,
    light: 9.02,
    dark: 8.81,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / unselected hover',
    foreground: focusOutline,
    background: tokens.controlHover,
    threshold: 3,
    light: 7.11,
    dark: 7.55,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / unselected pressed',
    foreground: focusOutline,
    background: tokens.controlPressed,
    threshold: 3,
    light: 6.38,
    dark: 6.77,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / selected rest',
    foreground: focusOutline,
    background: scheme.secondaryContainer,
    threshold: 3,
    light: 7.10,
    dark: 5.96,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / selected hover',
    foreground: focusOutline,
    background: tokens.selectedMenuItemHover,
    threshold: 3,
    light: 6.23,
    dark: 5.74,
    brightness: brightness,
  );
  _expectContrast(
    'Focus outline / selected pressed',
    foreground: focusOutline,
    background: tokens.selectedMenuItemPressed,
    threshold: 3,
    light: 5.33,
    dark: 5.27,
    brightness: brightness,
  );

  _expectContrast(
    'Scrollbar thumb / track',
    foreground: scrollbarThumb,
    background: scrollbarTrack,
    threshold: 3,
    light: 4.48,
    dark: 6.01,
    brightness: brightness,
  );
  _expectContrast(
    'Catalog error text / surface',
    foreground: errorText,
    background: scheme.surface,
    threshold: 4.5,
    light: 7.53,
    dark: 9.26,
    brightness: brightness,
  );
  _expectContrast(
    'Tooltip text / inverse tooltip background',
    foreground: tooltipForeground,
    background: tooltipBackground,
    threshold: 4.5,
    light: 13.05,
    dark: 13.05,
    brightness: brightness,
  );
}

void main() {
  test('brand palette exposes the four exact F002 colours', () {
    expect(DrivingCoachPalette.blue, const Color(0xFF272030));
    expect(DrivingCoachPalette.cloud, const Color(0xFFE3EBF2));
    expect(DrivingCoachPalette.mauve, const Color(0xFFC79A99));
    expect(DrivingCoachPalette.maroon, const Color(0xFF3B0A0A));
  });

  test('shared spacing and shape tokens match the F002 design', () {
    expect(DrivingCoachSpacing.appBarHeight, 56);
    expect(DrivingCoachSpacing.minimumControlSize, 48);
    expect(DrivingCoachSpacing.homeContentMaxWidth, 720);
    expect(DrivingCoachSpacing.catalogContentMaxWidth, 1120);
    expect(DrivingCoachSpacing.wideLayoutBreakpoint, 800);
    expect(DrivingCoachSpacing.narrowGutter, 16);
    expect(DrivingCoachSpacing.wideGutter, 24);
    expect(DrivingCoachSpacing.pageVerticalPadding, 24);
    expect(DrivingCoachSpacing.cardRadius, 20);
    expect(DrivingCoachSpacing.cardPadding, 20);
    expect(DrivingCoachSpacing.cardGap, 16);
    expect(DrivingCoachSpacing.labelToHeadingGap, 4);
    expect(DrivingCoachSpacing.headingToTopicsGap, 16);
    expect(DrivingCoachSpacing.topicRowVerticalPadding, 8);
    expect(DrivingCoachSpacing.lessonNumberGap, 12);
    expect(DrivingCoachSpacing.focusOutlineWidth, 2);
  });

  for (final _ThemeCase themeCase in _themeCases) {
    group('${themeCase.name} theme', () {
      test('defines exact ColorScheme roles', () {
        final ThemeData theme = themeCase.theme;
        final ColorScheme scheme = theme.colorScheme;
        final expected = _expectedScheme(themeCase.brightness);

        expect(scheme.brightness, themeCase.brightness);
        expect(scheme.primary, expected.primary);
        expect(scheme.onPrimary, expected.onPrimary);
        expect(scheme.secondaryContainer, expected.secondaryContainer);
        expect(scheme.onSecondaryContainer, expected.onSecondaryContainer);
        expect(scheme.error, expected.error);
        expect(scheme.surface, expected.surface);
        expect(scheme.onSurface, expected.onSurface);
        expect(scheme.surfaceContainerLow, expected.surfaceContainerLow);
        expect(scheme.onSurfaceVariant, expected.onSurfaceVariant);
        expect(scheme.outline, expected.outline);
        expect(scheme.inverseSurface, expected.inverseSurface);
        expect(scheme.onInverseSurface, expected.onInverseSurface);
        expect(scheme.surfaceTint, Colors.transparent);
      });

      test('defines app bar, buttons, menu, scrollbar and tooltip roles', () {
        final ThemeData theme = themeCase.theme;
        final ColorScheme scheme = theme.colorScheme;
        final DrivingCoachThemeTokens tokens = theme
            .extension<DrivingCoachThemeTokens>()!;
        final expectedStates = _expectedStates(themeCase.brightness);

        expect(theme.useMaterial3, isTrue);
        expect(theme.scaffoldBackgroundColor, scheme.surface);
        expect(theme.splashFactory, NoSplash.splashFactory);

        final AppBarThemeData appBar = theme.appBarTheme;
        expect(appBar.backgroundColor, scheme.surface);
        expect(appBar.foregroundColor, scheme.onSurface);
        expect(appBar.surfaceTintColor, Colors.transparent);
        expect(appBar.shadowColor, Colors.transparent);
        expect(appBar.elevation, 0);
        expect(appBar.scrolledUnderElevation, 0);
        expect(appBar.toolbarHeight, DrivingCoachSpacing.appBarHeight);
        _expectRoleStyle(
          appBar.titleTextStyle,
          reason: 'app bar screen title',
          fontFamily: 'Bodoni Moda',
          fontSize: 22,
          lineHeight: 28,
          weight: 700,
          color: scheme.onSurface,
        );
        expect(appBar.iconTheme!.color, scheme.onSurface);
        expect(appBar.actionsIconTheme!.color, scheme.onSurface);

        final ButtonStyle filled = theme.filledButtonTheme.style!;
        Color filledBackground(Set<WidgetState> states) =>
            filled.backgroundColor!.resolve(states)!;
        expect(filledBackground(<WidgetState>{}), scheme.primary);
        expect(
          filledBackground(<WidgetState>{WidgetState.focused}),
          scheme.primary,
        );
        expect(
          filledBackground(<WidgetState>{WidgetState.hovered}),
          expectedStates.filledButtonHover,
        );
        expect(
          filledBackground(<WidgetState>{WidgetState.pressed}),
          expectedStates.filledButtonPressed,
        );
        expect(
          filledBackground(<WidgetState>{
            WidgetState.hovered,
            WidgetState.pressed,
          }),
          expectedStates.filledButtonPressed,
        );
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{},
          <WidgetState>{WidgetState.focused},
          <WidgetState>{WidgetState.hovered},
          <WidgetState>{WidgetState.pressed},
        ]) {
          expect(filled.foregroundColor!.resolve(states), scheme.onPrimary);
          expect(filled.overlayColor!.resolve(states), Colors.transparent);
        }
        expect(
          filled.elevation!.resolve(<WidgetState>{WidgetState.hovered}),
          0,
        );
        expect(
          filled.shadowColor!.resolve(<WidgetState>{}),
          Colors.transparent,
        );
        expect(
          filled.surfaceTintColor!.resolve(<WidgetState>{}),
          Colors.transparent,
        );
        expect(filled.shape!.resolve(<WidgetState>{}), isA<StadiumBorder>());
        expect(
          filled.minimumSize!.resolve(<WidgetState>{})!.height,
          greaterThanOrEqualTo(DrivingCoachSpacing.minimumControlSize),
        );
        expect(filled.animationDuration, Duration.zero);
        expect(filled.splashFactory, NoSplash.splashFactory);

        final ButtonStyle iconButton = theme.iconButtonTheme.style!;
        Color iconBackground(Set<WidgetState> states) =>
            iconButton.backgroundColor!.resolve(states)!;
        expect(iconBackground(<WidgetState>{}), Colors.transparent);
        expect(
          iconBackground(<WidgetState>{WidgetState.focused}),
          Colors.transparent,
        );
        expect(
          iconBackground(<WidgetState>{WidgetState.hovered}),
          expectedStates.controlHover,
        );
        expect(
          iconBackground(<WidgetState>{WidgetState.pressed}),
          expectedStates.controlPressed,
        );
        expect(
          iconBackground(<WidgetState>{
            WidgetState.hovered,
            WidgetState.pressed,
          }),
          expectedStates.controlPressed,
        );
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{},
          <WidgetState>{WidgetState.focused},
          <WidgetState>{WidgetState.hovered},
          <WidgetState>{WidgetState.pressed},
        ]) {
          expect(iconButton.foregroundColor!.resolve(states), scheme.onSurface);
          expect(iconButton.overlayColor!.resolve(states), Colors.transparent);
        }
        expect(
          iconButton.minimumSize!.resolve(<WidgetState>{}),
          const Size.square(DrivingCoachSpacing.minimumControlSize),
        );
        expect(
          iconButton.shape!.resolve(<WidgetState>{}),
          isA<StadiumBorder>(),
        );

        final MenuStyle menu = theme.menuTheme.style!;
        expect(
          menu.backgroundColor!.resolve(<WidgetState>{}),
          scheme.surfaceContainerLow,
        );
        expect(
          menu.surfaceTintColor!.resolve(<WidgetState>{}),
          Colors.transparent,
        );
        expect(menu.shadowColor!.resolve(<WidgetState>{}), Colors.transparent);
        expect(menu.elevation!.resolve(<WidgetState>{}), 0);

        final ButtonStyle menuButton = theme.menuButtonTheme.style!;
        Color menuBackground(Set<WidgetState> states) =>
            menuButton.backgroundColor!.resolve(states)!;
        expect(menuBackground(<WidgetState>{}), Colors.transparent);
        expect(
          menuBackground(<WidgetState>{WidgetState.focused}),
          Colors.transparent,
        );
        expect(
          menuBackground(<WidgetState>{WidgetState.hovered}),
          expectedStates.controlHover,
        );
        expect(
          menuBackground(<WidgetState>{WidgetState.pressed}),
          expectedStates.controlPressed,
        );
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{},
          <WidgetState>{WidgetState.focused},
          <WidgetState>{WidgetState.hovered},
          <WidgetState>{WidgetState.pressed},
        ]) {
          expect(menuButton.foregroundColor!.resolve(states), scheme.onSurface);
          expect(menuButton.overlayColor!.resolve(states), Colors.transparent);
        }
        expect(menuButton.elevation!.resolve(<WidgetState>{}), 0);
        expect(
          menuButton.minimumSize!.resolve(<WidgetState>{})!.height,
          greaterThanOrEqualTo(DrivingCoachSpacing.minimumControlSize),
        );

        expect(tokens.filledButtonHover, expectedStates.filledButtonHover);
        expect(tokens.filledButtonPressed, expectedStates.filledButtonPressed);
        expect(tokens.controlHover, expectedStates.controlHover);
        expect(tokens.controlPressed, expectedStates.controlPressed);
        expect(
          tokens.selectedMenuItemHover,
          expectedStates.selectedMenuItemHover,
        );
        expect(
          tokens.selectedMenuItemPressed,
          expectedStates.selectedMenuItemPressed,
        );
        expect(tokens.focusOutline, expectedStates.focusOutline);

        final ScrollbarThemeData scrollbar = theme.scrollbarTheme;
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{},
          <WidgetState>{WidgetState.hovered},
          <WidgetState>{WidgetState.dragged},
        ]) {
          expect(scrollbar.thumbColor!.resolve(states), scheme.outline);
        }
        expect(scrollbar.trackColor!.resolve(<WidgetState>{}), scheme.surface);
        expect(
          scrollbar.trackBorderColor!.resolve(<WidgetState>{}),
          Colors.transparent,
        );

        final TooltipThemeData tooltip = theme.tooltipTheme;
        expect(tooltip.decoration, isA<BoxDecoration>());
        expect(
          (tooltip.decoration! as BoxDecoration).color,
          scheme.inverseSurface,
        );
        _expectRoleStyle(
          tooltip.textStyle,
          reason: 'tooltip',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 400,
          color: scheme.onInverseSurface,
        );

        expect(theme.progressIndicatorTheme.color, scheme.primary);
        expect(
          theme.progressIndicatorTheme.circularTrackColor,
          Colors.transparent,
        );

        final CardThemeData card = theme.cardTheme;
        expect(card.color, scheme.surfaceContainerLow);
        expect(card.surfaceTintColor, Colors.transparent);
        expect(card.shadowColor, Colors.transparent);
        expect(card.elevation, 0);
        expect(card.margin, EdgeInsets.zero);
        expect(card.shape, isA<RoundedRectangleBorder>());
        expect(
          (card.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(DrivingCoachSpacing.cardRadius),
        );

        _expectRoleStyle(
          tokens.errorStyle,
          reason: 'error text',
          fontFamily: 'Inter',
          fontSize: 16,
          lineHeight: 24,
          weight: 400,
          color: scheme.error,
        );
      });

      test('defines typography roles with explicit variable weights', () {
        final ThemeData theme = themeCase.theme;
        final ColorScheme scheme = theme.colorScheme;
        final DrivingCoachThemeTokens tokens = theme
            .extension<DrivingCoachThemeTokens>()!;

        _expectRoleStyle(
          tokens.pageTitleStyle,
          reason: 'page title',
          fontFamily: 'Bodoni Moda',
          fontSize: 32,
          lineHeight: 40,
          weight: 600,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          tokens.sectionHeadingStyle,
          reason: 'section heading',
          fontFamily: 'Bodoni Moda',
          fontSize: 22,
          lineHeight: 28,
          weight: 700,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          tokens.bodyStyle,
          reason: 'topic title and status text',
          fontFamily: 'Inter',
          fontSize: 16,
          lineHeight: 24,
          weight: 400,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          tokens.lessonNumberStyle,
          reason: 'lesson number',
          fontFamily: 'Inter',
          fontSize: 16,
          lineHeight: 24,
          weight: 600,
          color: scheme.onSurfaceVariant,
        );
        _expectRoleStyle(
          tokens.sectionLabelStyle,
          reason: 'section label',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 600,
          color: scheme.onSurfaceVariant,
        );
        _expectRoleStyle(
          tokens.actionLabelStyle,
          reason: 'action and navigation label',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 600,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          tokens.tooltipStyle,
          reason: 'tooltip',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 400,
          color: scheme.onInverseSurface,
        );

        _expectRoleStyle(
          theme.textTheme.displayLarge,
          reason: 'displayLarge page title role',
          fontFamily: 'Bodoni Moda',
          fontSize: 32,
          lineHeight: 40,
          weight: 600,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          theme.textTheme.headlineMedium,
          reason: 'headlineMedium section heading role',
          fontFamily: 'Bodoni Moda',
          fontSize: 22,
          lineHeight: 28,
          weight: 700,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          theme.textTheme.bodyLarge,
          reason: 'bodyLarge topic and status role',
          fontFamily: 'Inter',
          fontSize: 16,
          lineHeight: 24,
          weight: 400,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          theme.textTheme.titleMedium,
          reason: 'titleMedium lesson number role',
          fontFamily: 'Inter',
          fontSize: 16,
          lineHeight: 24,
          weight: 600,
          color: scheme.onSurfaceVariant,
        );
        _expectRoleStyle(
          theme.textTheme.labelLarge,
          reason: 'labelLarge action and navigation role',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 600,
          color: scheme.onSurface,
        );
        _expectRoleStyle(
          theme.textTheme.labelMedium,
          reason: 'labelMedium section label role',
          fontFamily: 'Inter',
          fontSize: 14,
          lineHeight: 20,
          weight: 600,
          color: scheme.onSurfaceVariant,
        );
      });

      test('recomputes and verifies the approved contrast table', () {
        _verifyContrastTable(themeCase.theme, themeCase.brightness);
      });
    });

    testWidgets(
      '${themeCase.name} app bar stays on surface at rest and when scrolled',
      (WidgetTester tester) async {
        final ThemeData theme = themeCase.theme;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              appBar: AppBar(
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Tema',
                    onPressed: () {},
                    icon: const Icon(Icons.palette_outlined),
                  ),
                ],
              ),
              body: ListView.builder(
                itemCount: 50,
                itemBuilder: (BuildContext context, int index) =>
                    SizedBox(height: 40, child: Text('Row $index')),
              ),
            ),
          ),
        );

        Material appBarMaterial() => tester.widget<Material>(
          find
              .descendant(
                of: find.byType(AppBar),
                matching: find.byType(Material),
              )
              .first,
        );

        expect(appBarMaterial().color, theme.colorScheme.surface);
        expect(appBarMaterial().surfaceTintColor, Colors.transparent);
        expect(appBarMaterial().elevation, 0);

        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();

        expect(appBarMaterial().color, theme.colorScheme.surface);
        expect(appBarMaterial().surfaceTintColor, Colors.transparent);
        expect(appBarMaterial().elevation, 0);
      },
    );

    testWidgets(
      '${themeCase.name} actual home and menu widget mappings match design pairs',
      (WidgetTester tester) async {
        final ThemeData theme = themeCase.theme;
        final Brightness brightness = themeCase.brightness;
        final ColorScheme scheme = theme.colorScheme;
        final DrivingCoachThemeTokens tokens = theme
            .extension<DrivingCoachThemeTokens>()!;
        final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
          ThemeMode.system,
        );
        addTearDown(themeMode.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: HomeScreen(themeMode: themeMode, onThemeModeSelected: (_) {}),
          ),
        );

        final Finder temarioFinder = find.widgetWithText(
          FilledButton,
          'Temario',
        );
        final FilledButton temario = tester.widget<FilledButton>(temarioFinder);
        final ButtonStyle temarioStyle = temario.style!;
        Color temarioBackground(Set<WidgetState> states) =>
            temarioStyle.backgroundColor!.resolve(states)!;
        for (final Set<WidgetState> states in const <Set<WidgetState>>[
          <WidgetState>{},
          <WidgetState>{WidgetState.focused},
        ]) {
          expect(temarioBackground(states), scheme.surfaceContainerLow);
          expect(
            temarioStyle.foregroundColor!.resolve(states),
            scheme.onSurface,
          );
        }
        expect(
          temarioBackground(<WidgetState>{WidgetState.hovered}),
          tokens.controlHover,
        );
        expect(
          temarioBackground(<WidgetState>{WidgetState.pressed}),
          tokens.controlPressed,
        );

        final Text temarioTitle = tester.widget<Text>(
          find.descendant(of: temarioFinder, matching: find.text('Temario')),
        );
        final Text temarioSubtitle = tester.widget<Text>(
          find.descendant(of: temarioFinder, matching: find.text('38 temas')),
        );
        expect(temarioTitle.style!.color, scheme.onSurface);
        expect(temarioSubtitle.style!.color, scheme.onSurface);
        final Finder arrowFinder = find.descendant(
          of: temarioFinder,
          matching: find.byIcon(Icons.arrow_forward),
        );
        expect(arrowFinder, findsOneWidget);
        final Color arrowColor = tester.widget<Icon>(arrowFinder).color!;
        expect(arrowColor, scheme.onSurface);

        final List<_StateContrast> temarioStates = <_StateContrast>[
          (
            label: 'rest',
            states: <WidgetState>{},
            fill: temarioBackground(<WidgetState>{}),
            light: 14.78,
            dark: 11.03,
          ),
          (
            label: 'hover',
            states: <WidgetState>{WidgetState.hovered},
            fill: temarioBackground(<WidgetState>{WidgetState.hovered}),
            light: 11.64,
            dark: 9.45,
          ),
          (
            label: 'pressed',
            states: <WidgetState>{WidgetState.pressed},
            fill: temarioBackground(<WidgetState>{WidgetState.pressed}),
            light: 10.45,
            dark: 8.47,
          ),
        ];
        for (final _StateContrast state in temarioStates) {
          _expectContrast(
            'Temario title/subtitle / ${state.label} fill',
            foreground: temarioTitle.style!.color!,
            background: state.fill,
            threshold: 4.5,
            light: state.light,
            dark: state.dark,
            brightness: brightness,
          );
          _expectContrast(
            'Temario arrow / ${state.label} fill',
            foreground: arrowColor,
            background: state.fill,
            threshold: 3,
            light: state.light,
            dark: state.dark,
            brightness: brightness,
          );
        }
        // The card edge alone is not an action cue; assert the documented
        // low-contrast values instead of applying a 3:1 edge threshold.
        _expectComputedRatio(
          'Temario card fill / surface at rest',
          foreground: temarioBackground(<WidgetState>{}),
          background: scheme.surface,
          light: 1.13,
          dark: 1.18,
          brightness: brightness,
        );
        _expectComputedRatio(
          'Temario card fill / surface on hover',
          foreground: temarioBackground(<WidgetState>{WidgetState.hovered}),
          background: scheme.surface,
          light: 1.12,
          dark: 1.38,
          brightness: brightness,
        );
        _expectComputedRatio(
          'Temario card fill / surface on press',
          foreground: temarioBackground(<WidgetState>{WidgetState.pressed}),
          background: scheme.surface,
          light: 1.25,
          dark: 1.54,
          brightness: brightness,
        );

        final Finder lessonCard = find.ancestor(
          of: find.text('Comenzar lección'),
          matching: find.byType(Card),
        );
        final Material lessonMaterial = tester.widget<Material>(
          find
              .descendant(of: lessonCard, matching: find.byType(Material))
              .first,
        );
        expect(lessonMaterial.color, scheme.primary);
        for (final String copy in const <String>[
          'Comenzar lección',
          'Tu próxima sesión · 30 min',
          'Próximamente',
        ]) {
          expect(
            tester.widget<Text>(find.text(copy)).style!.color,
            scheme.onPrimary,
          );
        }
        _expectContrast(
          'Lesson preview copy / primary',
          foreground: scheme.onPrimary,
          background: scheme.primary,
          threshold: 4.5,
          light: 14.13,
          dark: 6.37,
          brightness: brightness,
        );

        temario.focusNode!.requestFocus();
        await tester.pump();
        final FocusRingIndicator ring = tester.widget<FocusRingIndicator>(
          find.byType(FocusRingIndicator),
        );
        expect(ring.color, tokens.focusOutline);
        final Positioned positioned = tester.widget<Positioned>(
          find.ancestor(
            of: find.byType(FocusRingIndicator),
            matching: find.byType(Positioned),
          ),
        );
        expect(
          <double?>[
            positioned.left,
            positioned.top,
            positioned.right,
            positioned.bottom,
          ],
          <double>[-4, -4, -4, -4],
        );
        _expectContrast(
          'Temario focus outline / canvas',
          foreground: ring.color,
          background: scheme.surface,
          threshold: 3,
          light: 7.97,
          dark: 10.43,
          brightness: brightness,
        );

        await tester.tap(find.byTooltip('Tema'));
        await tester.pumpAndSettle();
        final Finder selectedOption = find.widgetWithText(
          MenuItemButton,
          'System',
        );
        final Finder unselectedOption = find.widgetWithText(
          MenuItemButton,
          'Light',
        );
        final ButtonStyle selectedStyle = tester
            .widget<MenuItemButton>(selectedOption)
            .style!;
        final ButtonStyle unselectedStyle = tester
            .widget<MenuItemButton>(unselectedOption)
            .style!;
        Color menuBackground(ButtonStyle style, Set<WidgetState> states) =>
            style.backgroundColor!.resolve(states)!;
        expect(
          menuBackground(selectedStyle, <WidgetState>{}),
          scheme.secondaryContainer,
        );
        expect(
          menuBackground(selectedStyle, <WidgetState>{WidgetState.hovered}),
          tokens.selectedMenuItemHover,
        );
        expect(
          menuBackground(selectedStyle, <WidgetState>{WidgetState.pressed}),
          tokens.selectedMenuItemPressed,
        );
        expect(
          selectedStyle.foregroundColor!.resolve(<WidgetState>{}),
          scheme.onSecondaryContainer,
        );
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: selectedOption,
                  matching: find.byIcon(Icons.check),
                ),
              )
              .color,
          scheme.onSecondaryContainer,
        );
        final List<_StateContrast> selectedStates = <_StateContrast>[
          (
            label: 'rest',
            states: <WidgetState>{},
            fill: scheme.secondaryContainer,
            light: 11.62,
            dark: 7.45,
          ),
          (
            label: 'hover',
            states: <WidgetState>{WidgetState.hovered},
            fill: tokens.selectedMenuItemHover,
            light: 10.20,
            dark: 7.18,
          ),
          (
            label: 'pressed',
            states: <WidgetState>{WidgetState.pressed},
            fill: tokens.selectedMenuItemPressed,
            light: 8.73,
            dark: 6.60,
          ),
        ];
        for (final _StateContrast state in selectedStates) {
          expect(menuBackground(selectedStyle, state.states), state.fill);
          _expectContrast(
            'Selected menu label/checkmark / ${state.label} fill',
            foreground: scheme.onSecondaryContainer,
            background: state.fill,
            threshold: 4.5,
            light: state.light,
            dark: state.dark,
            brightness: brightness,
          );
        }
        expect(
          menuBackground(unselectedStyle, <WidgetState>{}),
          Colors.transparent,
        );
        expect(
          menuBackground(unselectedStyle, <WidgetState>{WidgetState.hovered}),
          tokens.controlHover,
        );
        expect(
          menuBackground(unselectedStyle, <WidgetState>{WidgetState.pressed}),
          tokens.controlPressed,
        );
        final List<_StateContrast> unselectedStates = <_StateContrast>[
          (
            label: 'rest',
            states: <WidgetState>{},
            fill: scheme.surfaceContainerLow,
            light: 14.78,
            dark: 11.03,
          ),
          (
            label: 'hover',
            states: <WidgetState>{WidgetState.hovered},
            fill: tokens.controlHover,
            light: 11.64,
            dark: 9.45,
          ),
          (
            label: 'pressed',
            states: <WidgetState>{WidgetState.pressed},
            fill: tokens.controlPressed,
            light: 10.45,
            dark: 8.47,
          ),
        ];
        for (final _StateContrast state in unselectedStates) {
          expect(
            unselectedStyle.foregroundColor!.resolve(state.states),
            scheme.onSurface,
          );
          _expectContrast(
            'Unselected menu label / ${state.label} fill',
            foreground: scheme.onSurface,
            background: state.fill,
            threshold: 4.5,
            light: state.light,
            dark: state.dark,
            brightness: brightness,
          );
        }
      },
    );
  }
}
