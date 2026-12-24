import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'focus_ring.dart';

/// Shared app-bar theme selector.
///
/// It only reflects the selected mode and reports selection; the app root owns
/// [ThemeMode] and persistence.
class ThemeMenu extends StatefulWidget {
  const ThemeMenu({
    super.key,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final ValueListenable<ThemeMode> themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;

  @override
  State<ThemeMenu> createState() => _ThemeMenuState();
}

class _ThemeMenuState extends State<ThemeMenu> {
  static const List<(ThemeMode, String)> _options = <(ThemeMode, String)>[
    (ThemeMode.system, 'System'),
    (ThemeMode.light, 'Light'),
    (ThemeMode.dark, 'Dark'),
  ];

  final MenuController _menuController = MenuController();
  final FocusNode _triggerFocusNode = FocusNode(debugLabel: 'Theme menu');
  late final Map<ThemeMode, FocusNode> _optionFocusNodes =
      <ThemeMode, FocusNode>{
        for (final (ThemeMode mode, _) in _options)
          mode: FocusNode(debugLabel: 'Theme option ${mode.name}'),
      };

  @override
  void dispose() {
    _triggerFocusNode.dispose();
    for (final FocusNode focusNode in _optionFocusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _toggleMenu() {
    if (_menuController.isOpen) {
      _menuController.close();
    } else {
      _menuController.open();
    }
  }

  void _handleMenuClosed() {
    if (mounted) {
      _triggerFocusNode.requestFocus();
    }
  }

  ButtonStyle _optionStyle(BuildContext context, {required bool selected}) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final DrivingCoachThemeTokens tokens = DrivingCoachThemeTokens.of(context);
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        if (selected) {
          if (states.contains(WidgetState.pressed)) {
            return tokens.selectedMenuItemPressed;
          }
          if (states.contains(WidgetState.hovered)) {
            return tokens.selectedMenuItemHover;
          }
          return scheme.secondaryContainer;
        }
        if (states.contains(WidgetState.pressed)) {
          return tokens.controlPressed;
        }
        if (states.contains(WidgetState.hovered)) {
          return tokens.controlHover;
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStatePropertyAll<Color?>(
        selected ? scheme.onSecondaryContainer : scheme.onSurface,
      ),
      overlayColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll<Color?>(
        Colors.transparent,
      ),
      elevation: const WidgetStatePropertyAll<double?>(0),
      textStyle: WidgetStatePropertyAll<TextStyle?>(tokens.actionLabelStyle),
      minimumSize: const WidgetStatePropertyAll<Size?>(
        Size(64, DrivingCoachSpacing.minimumControlSize),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      animationDuration: Duration.zero,
      splashFactory: NoSplash.splashFactory,
    );
  }

  Widget _buildOption(
    BuildContext context,
    ThemeMode selectedMode,
    ThemeMode mode,
    String label,
  ) {
    final bool selected = selectedMode == mode;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final FocusNode focusNode = _optionFocusNodes[mode]!;
    return FocusRing(
      focusNode: focusNode,
      borderRadius: BorderRadius.circular(4),
      child: MenuItemButton(
        focusNode: focusNode,
        style: _optionStyle(context, selected: selected),
        onPressed: () => widget.onThemeModeSelected(mode),
        trailingIcon: selected
            ? Icon(Icons.check, color: scheme.onSecondaryContainer)
            : null,
        child: Semantics(selected: selected, child: Text(label)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: widget.themeMode,
      builder: (BuildContext context, ThemeMode selectedMode, Widget? child) {
        return MenuAnchor(
          controller: _menuController,
          childFocusNode: _triggerFocusNode,
          onClose: _handleMenuClosed,
          menuChildren: <Widget>[
            for (final (ThemeMode mode, String label) in _options)
              _buildOption(context, selectedMode, mode, label),
          ],
          builder:
              (BuildContext context, MenuController controller, Widget? child) {
                return FocusRing(
                  focusNode: _triggerFocusNode,
                  child: IconButton(
                    focusNode: _triggerFocusNode,
                    tooltip: 'Tema',
                    onPressed: _toggleMenu,
                    icon: const Icon(
                      Icons.brightness_6_outlined,
                      semanticLabel: 'Tema',
                    ),
                  ),
                );
              },
        );
      },
    );
  }
}
