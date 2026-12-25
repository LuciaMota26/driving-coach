import 'package:flutter/material.dart';

/// The four fixed brand colours from the approved F002 palette.
abstract final class DrivingCoachPalette {
  static const Color blue = Color(0xFF272030);
  static const Color cloud = Color(0xFFE3EBF2);
  static const Color mauve = Color(0xFFC79A99);
  static const Color maroon = Color(0xFF3B0A0A);
}

/// Shared spacing, shape and focus dimensions from the F002 design.
abstract final class DrivingCoachSpacing {
  static const double appBarHeight = 56;
  static const double minimumControlSize = 48;
  static const double homeContentMaxWidth = 720;
  static const double catalogContentMaxWidth = 1120;
  static const double wideLayoutBreakpoint = 800;
  static const double narrowGutter = 16;
  static const double wideGutter = 24;
  static const double pageVerticalPadding = 24;
  static const double cardRadius = 20;
  static const double cardPadding = 20;
  static const double cardGap = 16;
  static const double labelToHeadingGap = 4;
  static const double headingToTopicsGap = 16;
  static const double topicRowVerticalPadding = 8;
  static const double lessonNumberGap = 12;
  static const double focusOutlineWidth = 2;
}

/// Theme-specific colours, text roles and focus details not represented by
/// [ColorScheme] or the Material component themes.
@immutable
class DrivingCoachThemeTokens extends ThemeExtension<DrivingCoachThemeTokens> {
  const DrivingCoachThemeTokens({
    required this.filledButtonHover,
    required this.filledButtonPressed,
    required this.controlHover,
    required this.controlPressed,
    required this.selectedMenuItemHover,
    required this.selectedMenuItemPressed,
    required this.focusOutline,
    required this.pageTitleStyle,
    required this.sectionHeadingStyle,
    required this.bodyStyle,
    required this.lessonNumberStyle,
    required this.sectionLabelStyle,
    required this.actionLabelStyle,
    required this.tooltipStyle,
    required this.errorStyle,
  });

  final Color filledButtonHover;
  final Color filledButtonPressed;
  final Color controlHover;
  final Color controlPressed;
  final Color selectedMenuItemHover;
  final Color selectedMenuItemPressed;
  final Color focusOutline;

  final TextStyle pageTitleStyle;
  final TextStyle sectionHeadingStyle;
  final TextStyle bodyStyle;
  final TextStyle lessonNumberStyle;
  final TextStyle sectionLabelStyle;
  final TextStyle actionLabelStyle;
  final TextStyle tooltipStyle;
  final TextStyle errorStyle;

  static DrivingCoachThemeTokens of(BuildContext context) {
    final tokens = Theme.of(context).extension<DrivingCoachThemeTokens>();
    assert(
      tokens != null,
      'DrivingCoachThemeTokens is not registered in the current theme.',
    );
    return tokens!;
  }

  @override
  DrivingCoachThemeTokens copyWith({
    Color? filledButtonHover,
    Color? filledButtonPressed,
    Color? controlHover,
    Color? controlPressed,
    Color? selectedMenuItemHover,
    Color? selectedMenuItemPressed,
    Color? focusOutline,
    TextStyle? pageTitleStyle,
    TextStyle? sectionHeadingStyle,
    TextStyle? bodyStyle,
    TextStyle? lessonNumberStyle,
    TextStyle? sectionLabelStyle,
    TextStyle? actionLabelStyle,
    TextStyle? tooltipStyle,
    TextStyle? errorStyle,
  }) {
    return DrivingCoachThemeTokens(
      filledButtonHover: filledButtonHover ?? this.filledButtonHover,
      filledButtonPressed: filledButtonPressed ?? this.filledButtonPressed,
      controlHover: controlHover ?? this.controlHover,
      controlPressed: controlPressed ?? this.controlPressed,
      selectedMenuItemHover:
          selectedMenuItemHover ?? this.selectedMenuItemHover,
      selectedMenuItemPressed:
          selectedMenuItemPressed ?? this.selectedMenuItemPressed,
      focusOutline: focusOutline ?? this.focusOutline,
      pageTitleStyle: pageTitleStyle ?? this.pageTitleStyle,
      sectionHeadingStyle: sectionHeadingStyle ?? this.sectionHeadingStyle,
      bodyStyle: bodyStyle ?? this.bodyStyle,
      lessonNumberStyle: lessonNumberStyle ?? this.lessonNumberStyle,
      sectionLabelStyle: sectionLabelStyle ?? this.sectionLabelStyle,
      actionLabelStyle: actionLabelStyle ?? this.actionLabelStyle,
      tooltipStyle: tooltipStyle ?? this.tooltipStyle,
      errorStyle: errorStyle ?? this.errorStyle,
    );
  }

  @override
  DrivingCoachThemeTokens lerp(
    covariant ThemeExtension<DrivingCoachThemeTokens>? other,
    double t,
  ) {
    if (other is! DrivingCoachThemeTokens) {
      return this;
    }
    return DrivingCoachThemeTokens(
      filledButtonHover: Color.lerp(
        filledButtonHover,
        other.filledButtonHover,
        t,
      )!,
      filledButtonPressed: Color.lerp(
        filledButtonPressed,
        other.filledButtonPressed,
        t,
      )!,
      controlHover: Color.lerp(controlHover, other.controlHover, t)!,
      controlPressed: Color.lerp(controlPressed, other.controlPressed, t)!,
      selectedMenuItemHover: Color.lerp(
        selectedMenuItemHover,
        other.selectedMenuItemHover,
        t,
      )!,
      selectedMenuItemPressed: Color.lerp(
        selectedMenuItemPressed,
        other.selectedMenuItemPressed,
        t,
      )!,
      focusOutline: Color.lerp(focusOutline, other.focusOutline, t)!,
      pageTitleStyle: TextStyle.lerp(pageTitleStyle, other.pageTitleStyle, t)!,
      sectionHeadingStyle: TextStyle.lerp(
        sectionHeadingStyle,
        other.sectionHeadingStyle,
        t,
      )!,
      bodyStyle: TextStyle.lerp(bodyStyle, other.bodyStyle, t)!,
      lessonNumberStyle: TextStyle.lerp(
        lessonNumberStyle,
        other.lessonNumberStyle,
        t,
      )!,
      sectionLabelStyle: TextStyle.lerp(
        sectionLabelStyle,
        other.sectionLabelStyle,
        t,
      )!,
      actionLabelStyle: TextStyle.lerp(
        actionLabelStyle,
        other.actionLabelStyle,
        t,
      )!,
      tooltipStyle: TextStyle.lerp(tooltipStyle, other.tooltipStyle, t)!,
      errorStyle: TextStyle.lerp(errorStyle, other.errorStyle, t)!,
    );
  }
}

/// Reusable light and dark Material 3 themes for DrivingCoach.
abstract final class DrivingCoachThemes {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);
}

const Color _lightFilledButtonHover = Color(0xFF551A1A);
const Color _lightFilledButtonPressed = Color(0xFF641E26);
const Color _lightControlHover = Color(0xFFD5DFE8);
const Color _lightControlPressed = Color(0xFFC8D4E1);
const Color _lightSelectedMenuItemHover = Color(0xFFE8C9C9);
const Color _lightSelectedMenuItemPressed = Color(0xFFDEB8B8);
const Color _lightFocusOutline = Color(0xFF6F3046);

const Color _darkFilledButtonHover = Color(0xFFDBB3B2);
const Color _darkFilledButtonPressed = Color(0xFFB78A89);
const Color _darkControlHover = Color(0xFF40364A);
const Color _darkControlPressed = Color(0xFF493C54);
const Color _darkSelectedMenuItemHover = Color(0xFF56465C);
const Color _darkSelectedMenuItemPressed = Color(0xFF5C4B63);
const Color _darkFocusOutline = Color(0xFFF1C9C8);

const ColorScheme _lightScheme = ColorScheme.light(
  primary: DrivingCoachPalette.maroon,
  onPrimary: DrivingCoachPalette.cloud,
  secondaryContainer: Color(0xFFF0D8D8),
  onSecondaryContainer: DrivingCoachPalette.blue,
  error: Color(0xFF8C1D22),
  surface: DrivingCoachPalette.cloud,
  onSurface: DrivingCoachPalette.blue,
  surfaceContainerLow: Color(0xFFF6F8FB),
  onSurfaceVariant: Color(0xFF514656),
  outline: Color(0xFF756579),
  inverseSurface: DrivingCoachPalette.blue,
  onInverseSurface: DrivingCoachPalette.cloud,
  surfaceTint: Colors.transparent,
);

const ColorScheme _darkScheme = ColorScheme.dark(
  primary: DrivingCoachPalette.mauve,
  onPrimary: DrivingCoachPalette.blue,
  secondaryContainer: Color(0xFF534459),
  onSecondaryContainer: DrivingCoachPalette.cloud,
  error: Color(0xFFFFB4AB),
  surface: DrivingCoachPalette.blue,
  onSurface: DrivingCoachPalette.cloud,
  surfaceContainerLow: Color(0xFF342C40),
  onSurfaceVariant: Color(0xFFC4B6CB),
  outline: Color(0xFFA99BB3),
  inverseSurface: DrivingCoachPalette.cloud,
  onInverseSurface: DrivingCoachPalette.blue,
  surfaceTint: Colors.transparent,
);

TextStyle _roleStyle({
  required String fontFamily,
  required double fontSize,
  required double lineHeight,
  required FontWeight fontWeight,
  required Color color,
}) {
  return TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    height: lineHeight / fontSize,
    fontWeight: fontWeight,
    fontVariations: <FontVariation>[
      FontVariation('wght', fontWeight.value.toDouble()),
    ],
    letterSpacing: 0,
    color: color,
  );
}

ThemeData _build(Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  final ColorScheme scheme = isDark ? _darkScheme : _lightScheme;

  final Color filledButtonHover = isDark
      ? _darkFilledButtonHover
      : _lightFilledButtonHover;
  final Color filledButtonPressed = isDark
      ? _darkFilledButtonPressed
      : _lightFilledButtonPressed;
  final Color controlHover = isDark ? _darkControlHover : _lightControlHover;
  final Color controlPressed = isDark
      ? _darkControlPressed
      : _lightControlPressed;
  final Color selectedMenuItemHover = isDark
      ? _darkSelectedMenuItemHover
      : _lightSelectedMenuItemHover;
  final Color selectedMenuItemPressed = isDark
      ? _darkSelectedMenuItemPressed
      : _lightSelectedMenuItemPressed;
  final Color focusOutline = isDark ? _darkFocusOutline : _lightFocusOutline;

  final TextStyle pageTitleStyle = _roleStyle(
    fontFamily: 'Bodoni Moda',
    fontSize: 32,
    lineHeight: 40,
    fontWeight: FontWeight.w600,
    color: scheme.onSurface,
  );
  final TextStyle sectionHeadingStyle = _roleStyle(
    fontFamily: 'Bodoni Moda',
    fontSize: 22,
    lineHeight: 28,
    fontWeight: FontWeight.w700,
    color: scheme.onSurface,
  );
  final TextStyle bodyStyle = _roleStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    lineHeight: 24,
    fontWeight: FontWeight.w400,
    color: scheme.onSurface,
  );
  final TextStyle lessonNumberStyle = _roleStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    lineHeight: 24,
    fontWeight: FontWeight.w600,
    color: scheme.onSurfaceVariant,
  );
  final TextStyle sectionLabelStyle = _roleStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    lineHeight: 20,
    fontWeight: FontWeight.w600,
    color: scheme.onSurfaceVariant,
  );
  final TextStyle actionLabelStyle = _roleStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    lineHeight: 20,
    fontWeight: FontWeight.w600,
    color: scheme.onSurface,
  );
  final TextStyle tooltipStyle = _roleStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    lineHeight: 20,
    fontWeight: FontWeight.w400,
    color: scheme.onInverseSurface,
  );
  final TextStyle errorStyle = bodyStyle.copyWith(color: scheme.error);

  final DrivingCoachThemeTokens tokens = DrivingCoachThemeTokens(
    filledButtonHover: filledButtonHover,
    filledButtonPressed: filledButtonPressed,
    controlHover: controlHover,
    controlPressed: controlPressed,
    selectedMenuItemHover: selectedMenuItemHover,
    selectedMenuItemPressed: selectedMenuItemPressed,
    focusOutline: focusOutline,
    pageTitleStyle: pageTitleStyle,
    sectionHeadingStyle: sectionHeadingStyle,
    bodyStyle: bodyStyle,
    lessonNumberStyle: lessonNumberStyle,
    sectionLabelStyle: sectionLabelStyle,
    actionLabelStyle: actionLabelStyle,
    tooltipStyle: tooltipStyle,
    errorStyle: errorStyle,
  );

  final WidgetStateProperty<Color?> filledButtonBackground =
      WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return filledButtonPressed;
        }
        if (states.contains(WidgetState.hovered)) {
          return filledButtonHover;
        }
        return scheme.primary;
      });

  final WidgetStateProperty<Color?> controlBackground =
      WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return controlPressed;
        }
        if (states.contains(WidgetState.hovered)) {
          return controlHover;
        }
        return Colors.transparent;
      });

  final ButtonStyle filledButtonStyle = ButtonStyle(
    backgroundColor: filledButtonBackground,
    foregroundColor: WidgetStatePropertyAll<Color?>(scheme.onPrimary),
    overlayColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    shadowColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    elevation: const WidgetStatePropertyAll<double?>(0),
    textStyle: WidgetStatePropertyAll<TextStyle?>(actionLabelStyle),
    minimumSize: const WidgetStatePropertyAll<Size?>(Size(64, 48)),
    shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
    animationDuration: Duration.zero,
    splashFactory: NoSplash.splashFactory,
  );

  final ButtonStyle iconButtonStyle = ButtonStyle(
    backgroundColor: controlBackground,
    foregroundColor: WidgetStatePropertyAll<Color?>(scheme.onSurface),
    overlayColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    shadowColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    elevation: const WidgetStatePropertyAll<double?>(0),
    minimumSize: const WidgetStatePropertyAll<Size?>(
      Size.square(DrivingCoachSpacing.minimumControlSize),
    ),
    iconSize: const WidgetStatePropertyAll<double?>(24),
    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry?>(
      EdgeInsets.all(12),
    ),
    shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
    animationDuration: Duration.zero,
    splashFactory: NoSplash.splashFactory,
  );

  final ButtonStyle menuButtonStyle = ButtonStyle(
    backgroundColor: controlBackground,
    foregroundColor: WidgetStatePropertyAll<Color?>(scheme.onSurface),
    overlayColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    shadowColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
    elevation: const WidgetStatePropertyAll<double?>(0),
    textStyle: WidgetStatePropertyAll<TextStyle?>(actionLabelStyle),
    minimumSize: WidgetStatePropertyAll<Size?>(
      const Size(64, DrivingCoachSpacing.minimumControlSize),
    ),
    animationDuration: Duration.zero,
    splashFactory: NoSplash.splashFactory,
  );

  final TextTheme textTheme = TextTheme(
    displayLarge: pageTitleStyle,
    headlineMedium: sectionHeadingStyle,
    bodyLarge: bodyStyle,
    titleMedium: lessonNumberStyle,
    labelLarge: actionLabelStyle,
    labelMedium: sectionLabelStyle,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Inter',
    textTheme: textTheme,
    visualDensity: VisualDensity.standard,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: DrivingCoachSpacing.appBarHeight,
      titleTextStyle: sectionHeadingStyle,
      iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 24),
    ),
    filledButtonTheme: FilledButtonThemeData(style: filledButtonStyle),
    iconButtonTheme: IconButtonThemeData(style: iconButtonStyle),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color?>(
          scheme.surfaceContainerLow,
        ),
        surfaceTintColor: const WidgetStatePropertyAll<Color?>(
          Colors.transparent,
        ),
        shadowColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
        elevation: const WidgetStatePropertyAll<double?>(0),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(style: menuButtonStyle),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DrivingCoachSpacing.cardRadius),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll<Color?>(scheme.outline),
      trackColor: WidgetStatePropertyAll<Color?>(scheme.surface),
      trackBorderColor: const WidgetStatePropertyAll<Color?>(
        Colors.transparent,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(4),
      ),
      textStyle: tooltipStyle,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      circularTrackColor: Colors.transparent,
    ),
    extensions: <ThemeExtension<dynamic>>[tokens],
  );
}
