import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'learning_progress.dart';
import 'progress_controller.dart';
import 'topic_detail.dart';

String masteryLabel(MasterySummary summary) =>
    '${summary.mastered} de ${summary.total} dominados (manual)';

String _stateLabel(ConceptState state) => switch (state) {
  ConceptState.unseen => 'Sin estudiar',
  ConceptState.learning => 'En aprendizaje',
  ConceptState.mastered => 'Dominado',
};

IconData _stateIcon(ConceptState state) => switch (state) {
  ConceptState.unseen => Icons.radio_button_unchecked,
  ConceptState.learning => Icons.timelapse,
  ConceptState.mastered => Icons.check_circle_outline,
};

class _MasteryBar extends StatelessWidget {
  const _MasteryBar(this.summary);

  final MasterySummary summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = DrivingCoachThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(masteryLabel(summary), style: tokens.sectionLabelStyle),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: summary.fraction,
          minHeight: 6,
          borderRadius: BorderRadius.circular(8),
          color: scheme.primary,
          backgroundColor: scheme.secondaryContainer,
          semanticsLabel: 'Conceptos dominados según valoración manual',
          semanticsValue: (summary.fraction * 100).round().toString(),
        ),
      ],
    );
  }
}

class HomeMastery extends StatelessWidget {
  const HomeMastery({super.key, required this.progress});

  final ProgressController progress;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final summary = progress.overall;
      final tokens = DrivingCoachThemeTokens.of(context);
      if (summary != null) return _MasteryBar(summary);
      return Text(
        progress.unavailable
            ? 'No se pudo cargar el progreso.'
            : progress.reading || progress.inventoryLoading
            ? 'Cargando progreso…'
            : 'Progreso no disponible.',
        style: progress.unavailable
            ? tokens.errorStyle
            : tokens.sectionLabelStyle,
      );
    },
  );
}

class CatalogMasteryNotice extends StatelessWidget {
  const CatalogMasteryNotice({super.key, required this.progress});

  final ProgressController progress;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      if (!progress.unavailable &&
          !progress.reading &&
          !progress.inventoryLoading &&
          progress.overall != null) {
        return const SizedBox.shrink();
      }
      final tokens = DrivingCoachThemeTokens.of(context);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          progress.unavailable
              ? 'No se pudo cargar el progreso.'
              : progress.reading || progress.inventoryLoading
              ? 'Cargando progreso…'
              : 'El progreso de algunos temas no está disponible.',
          style: progress.unavailable
              ? tokens.errorStyle
              : tokens.sectionLabelStyle,
        ),
      );
    },
  );
}

class CatalogTopicMastery extends StatelessWidget {
  const CatalogTopicMastery({
    super.key,
    required this.progress,
    required this.topicId,
  });

  final ProgressController progress;
  final int topicId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final summary = progress.forTopic(topicId);
      if (summary == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          masteryLabel(summary),
          style: DrivingCoachThemeTokens.of(context).sectionLabelStyle,
        ),
      );
    },
  );
}

class TopicMastery extends StatelessWidget {
  const TopicMastery({super.key, required this.progress, required this.detail});

  final ProgressController progress;
  final TopicDetail detail;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final tokens = DrivingCoachThemeTokens.of(context);
      final summary = progress.forDetail(detail);
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (summary != null) ...[
                _MasteryBar(summary),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    for (final (state, count) in [
                      (ConceptState.unseen, summary.unseen),
                      (ConceptState.learning, summary.learning),
                      (ConceptState.mastered, summary.mastered),
                    ])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _stateIcon(state),
                            size: 17,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$count ${_stateLabel(state).toLowerCase()}',
                            style: tokens.sectionLabelStyle,
                          ),
                        ],
                      ),
                  ],
                ),
                if (progress.saving || progress.saveFailed) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      progress.saving ? 'Guardando valoración…' : 'No se pudo guardar la valoración. Inténtalo de nuevo.',
                      style: progress.saveFailed
                          ? tokens.errorStyle
                          : tokens.sectionLabelStyle,
                    ),
                  ),
                ],
              ] else
                Text(
                  progress.reading
                      ? 'Cargando progreso…'
                      : 'No se pudo cargar el progreso.',
                  style: progress.unavailable
                      ? tokens.errorStyle
                      : tokens.sectionLabelStyle,
                ),
            ],
          ),
        ),
      );
    },
  );
}

class ConceptAssessmentControl extends StatelessWidget {
  const ConceptAssessmentControl({
    super.key,
    required this.progress,
    required this.conceptKey,
    required this.heading,
  });

  final ProgressController progress;
  final ConceptKey conceptKey;
  final String heading;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final state = progress.stateFor(conceptKey);
      final tokens = DrivingCoachThemeTokens.of(context);
      final scheme = Theme.of(context).colorScheme;
      final label = state == null
          ? 'Sin valoración disponible'
          : _stateLabel(state);
      final color = state == ConceptState.mastered
          ? scheme.onPrimary
          : state == ConceptState.learning
          ? scheme.onSecondaryContainer
          : scheme.onSurface;
      final background = state == ConceptState.mastered
          ? scheme.primary
          : state == ConceptState.learning
          ? scheme.secondaryContainer
          : scheme.surfaceContainerHigh;
      return PopupMenuButton<ConceptState>(
        key: ValueKey(
          'assessment-${conceptKey.topicId}-${conceptKey.conceptId}',
        ),
        tooltip: 'Valoración manual de $heading: $label',
        enabled: progress.canAssess,
        initialValue: state,
        onSelected: (choice) async {
          final saved = await progress.assess(conceptKey, choice);
          if (!saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No se pudo guardar la valoración. Inténtalo de nuevo.',
                ),
              ),
            );
          }
        },
        itemBuilder: (context) => [
          for (final choice in ConceptState.values)
            PopupMenuItem<ConceptState>(
              value: choice,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_stateIcon(choice), size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(_stateLabel(choice), style: tokens.bodyStyle),
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                state == null ? Icons.info_outline : _stateIcon(state),
                size: 18,
                color: color,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  style: tokens.actionLabelStyle.copyWith(color: color),
                ),
              ),
              if (progress.canAssess) ...[
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 18, color: color),
              ] else if (progress.saving) ...[
                const SizedBox(width: 4),
                Icon(Icons.hourglass_top, size: 16, color: color),
              ],
            ],
          ),
        ),
      );
    },
  );
}
