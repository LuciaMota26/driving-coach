import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'focus_ring.dart';
import 'syllabus_catalog_screen.dart';
import 'theme_menu.dart';
import 'theme_preference.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ThemePreference preference = ThemePreference();
  final ThemeMode initialThemeMode = await preference.read();
  runApp(
    DrivingCoachApp(
      initialThemeMode: initialThemeMode,
      writeThemeMode: preference.write,
    ),
  );
}

class DrivingCoachApp extends StatefulWidget {
  const DrivingCoachApp({
    super.key,
    this.readAsset,
    this.initialThemeMode = ThemeMode.system,
    this.writeThemeMode,
  });

  final Future<String> Function()? readAsset;
  final ThemeMode initialThemeMode;
  final Future<void> Function(ThemeMode mode)? writeThemeMode;

  @override
  State<DrivingCoachApp> createState() => _DrivingCoachAppState();
}

class _DrivingCoachAppState extends State<DrivingCoachApp> {
  late final ValueNotifier<ThemeMode> _themeMode;
  late final Future<void> Function(ThemeMode mode) _writeThemeMode;
  late final AppLifecycleListener _lifecycleListener;
  Future<void> _saveQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _themeMode = ValueNotifier<ThemeMode>(widget.initialThemeMode);
    _writeThemeMode = widget.writeThemeMode ?? ThemePreference().write;
    _lifecycleListener = AppLifecycleListener(
      onExitRequested: _handleExitRequested,
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _themeMode.dispose();
    super.dispose();
  }

  void _selectThemeMode(ThemeMode mode) {
    _themeMode.value = mode;
    _saveQueue = _saveQueue.then((_) async {
      try {
        await _writeThemeMode(mode);
      } catch (error) {
        debugPrint('No se pudo guardar la preferencia de tema: $error');
      }
    });
  }

  Future<AppExitResponse> _handleExitRequested() async {
    await _saveQueue;
    return AppExitResponse.exit;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (BuildContext context, ThemeMode mode, Widget? child) {
        return MaterialApp(
          title: 'DrivingCoach',
          theme: DrivingCoachThemes.light,
          darkTheme: DrivingCoachThemes.dark,
          themeMode: mode,
          themeAnimationDuration: Duration.zero,
          themeAnimationStyle: AnimationStyle.noAnimation,
          home: HomeScreen(
            readAsset: widget.readAsset,
            themeMode: _themeMode,
            onThemeModeSelected: _selectThemeMode,
          ),
        );
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.readAsset,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final Future<String> Function()? readAsset;
  final ValueListenable<ThemeMode> themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FocusNode _temarioFocusNode = FocusNode(debugLabel: 'Temario');

  @override
  void dispose() {
    _temarioFocusNode.dispose();
    super.dispose();
  }

  void _openCatalog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SyllabusCatalogScreen(
          readAsset: widget.readAsset,
          themeMode: widget.themeMode,
          onThemeModeSelected: widget.onThemeModeSelected,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DrivingCoachThemeTokens tokens = DrivingCoachThemeTokens.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          ThemeMenu(
            themeMode: widget.themeMode,
            onThemeModeSelected: widget.onThemeModeSelected,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double minHeight =
              (constraints.maxHeight -
                      DrivingCoachSpacing.pageVerticalPadding * 2)
                  .clamp(0.0, double.infinity);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              vertical: DrivingCoachSpacing.pageVerticalPadding,
              horizontal: DrivingCoachSpacing.narrowGutter,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: DrivingCoachSpacing.homeContentMaxWidth,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          'DrivingCoach',
                          textAlign: TextAlign.center,
                          style: tokens.pageTitleStyle,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FocusRing(
                        focusNode: _temarioFocusNode,
                        outside: true,
                        child: FilledButton(
                          focusNode: _temarioFocusNode,
                          onPressed: _openCatalog,
                          child: const Text('Temario'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
