import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'assessment_controller.dart';
import 'assessment_history_store.dart';
import 'focus_ring.dart';
import 'progress_controller.dart';
import 'progress_store.dart';
import 'progress_widgets.dart';
import 'syllabus_catalog_screen.dart';
import 'theme_menu.dart';
import 'theme_preference.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ThemePreference preference = ThemePreference();
  final ThemeMode initialThemeMode = await preference.read();
  final progressStore = ProgressStore();
  final assessmentStore = AssessmentHistoryStore();
  runApp(
    DrivingCoachApp(
      initialThemeMode: initialThemeMode,
      writeThemeMode: preference.write,
      progressController: ProgressController(
        readProgress: progressStore.read,
        writeProgress: progressStore.write,
      ),
      assessmentController: AssessmentController(
        readHistory: assessmentStore.read,
        writeHistory: assessmentStore.write,
      ),
    ),
  );
}

class DrivingCoachApp extends StatefulWidget {
  const DrivingCoachApp({
    super.key,
    this.readAsset,
    this.readTopicAsset,
    this.initialThemeMode = ThemeMode.system,
    this.writeThemeMode,
    this.progressController,
    this.assessmentController,
  });

  final Future<String> Function()? readAsset;
  final Future<String> Function()? readTopicAsset;
  final ThemeMode initialThemeMode;
  final Future<void> Function(ThemeMode mode)? writeThemeMode;
  // The app owns this controller, including initialization and disposal.
  // Tests may omit it or inject isolated readers and writers.
  final ProgressController? progressController;
  final AssessmentController? assessmentController;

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
    widget.progressController?.initialize();
    widget.assessmentController?.initialize();
    _lifecycleListener = AppLifecycleListener(
      onExitRequested: _handleExitRequested,
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _themeMode.dispose();
    widget.progressController?.dispose();
    widget.assessmentController?.dispose();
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
    await Future.wait<void>([
      _saveQueue,
      if (widget.progressController case final progress?)
        progress.waitForPendingSave(),
      if (widget.assessmentController case final assessment?)
        assessment.waitForPendingSave(),
    ]);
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
            readTopicAsset: widget.readTopicAsset,
            progressController: widget.progressController,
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
    this.readTopicAsset,
    this.progressController,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final Future<String> Function()? readAsset;
  final Future<String> Function()? readTopicAsset;
  final ProgressController? progressController;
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
          readTopicAsset: widget.readTopicAsset,
          progressController: widget.progressController,
          themeMode: widget.themeMode,
          onThemeModeSelected: widget.onThemeModeSelected,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(DrivingCoachSpacing.cardRadius);
    final temario = FocusRing(
      focusNode: _temarioFocusNode,
      outside: true,
      borderRadius: radius,
      child: FilledButton(
        focusNode: _temarioFocusNode,
        onPressed: _openCatalog,
        style: ButtonStyle(
          shape: WidgetStatePropertyAll<RoundedRectangleBorder>(
            RoundedRectangleBorder(borderRadius: radius),
          ),
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return tokens.controlPressed;
            }
            if (states.contains(WidgetState.hovered)) {
              return tokens.controlHover;
            }
            return scheme.surfaceContainerLow;
          }),
          foregroundColor: WidgetStatePropertyAll<Color>(scheme.onSurface),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.all(20),
          ),
          alignment: Alignment.topLeft,
        ),
        child: _HomeTile(
          icon: Icons.menu_book_outlined,
          title: 'Temario',
          subtitle: '38 temas',
          trailing: Icons.arrow_forward,
          progress: widget.progressController == null
              ? null
              : HomeMastery(
                  key: const ValueKey('home-mastery'),
                  progress: widget.progressController!,
                ),
        ),
      ),
    );
    final planning = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: _HomeTile(
          icon: Icons.calendar_month_outlined,
          title: 'Planificación',
          subtitle: 'Calendario de estudio · Próximamente',
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text('DrivingCoach', style: tokens.actionLabelStyle),
        actions: <Widget>[
          ThemeMenu(
            themeMode: widget.themeMode,
            onThemeModeSelected: widget.onThemeModeSelected,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: DrivingCoachSpacing.narrowGutter,
          vertical: DrivingCoachSpacing.pageVerticalPadding,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: DrivingCoachSpacing.homeContentMaxWidth,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 520;
                return Column(
                  key: const ValueKey('home-module'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        '¡Hola, Lucía!',
                        style: tokens.pageTitleStyle,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      color: scheme.primary,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.auto_stories_outlined,
                              color: scheme.onPrimary,
                              size: 32,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Comenzar lección',
                              style: tokens.sectionHeadingStyle.copyWith(
                                color: scheme.onPrimary,
                                fontSize: 28,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tu próxima sesión · 30 min',
                              style: tokens.bodyStyle.copyWith(
                                color: scheme.onPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Próximamente',
                              style: tokens.actionLabelStyle.copyWith(
                                color: scheme.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: DrivingCoachSpacing.cardGap),
                    if (wide)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: temario),
                            const SizedBox(width: DrivingCoachSpacing.cardGap),
                            Expanded(child: planning),
                          ],
                        ),
                      )
                    else ...[
                      temario,
                      const SizedBox(height: DrivingCoachSpacing.cardGap),
                      planning,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.progress,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData? trailing;
  final Widget? progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = DrivingCoachThemeTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.onSecondaryContainer, size: 24),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text(title, style: tokens.sectionHeadingStyle)),
            if (trailing != null)
              ExcludeSemantics(child: Icon(trailing, color: scheme.onSurface)),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: tokens.bodyStyle),
        if (progress != null) ...[const SizedBox(height: 12), progress!],
      ],
    );
  }
}
