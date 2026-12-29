import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'assessment_controller.dart';
import 'assessment_history.dart';
import 'learning_blocks.dart';
import 'question_bank.dart';
import 'question_response.dart';
import 'study_resources.dart';
import 'study_session.dart';
import 'theme_menu.dart';

String phaseName(StudyPhase phase) => switch (phase) {
  StudyPhase.recall => 'Repaso activo',
  StudyPhase.reinforcement => 'Refuerzo de conceptos',
  StudyPhase.simulation => 'Minisimulacro',
};

IconData _phaseIcon(StudyPhase phase) => switch (phase) {
  StudyPhase.recall => Icons.psychology_outlined,
  StudyPhase.reinforcement => Icons.auto_stories_outlined,
  StudyPhase.simulation => Icons.assignment_outlined,
};

String _clock(Duration duration) =>
    '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

class GuidedStudyScreen extends StatefulWidget {
  const GuidedStudyScreen({
    super.key,
    required this.assessment,
    required this.themeMode,
    required this.onThemeModeSelected,
    this.readResources,
    this.monotonicNow,
  });

  final AssessmentController? assessment;
  final Future<StudyResources> Function()? readResources;
  final ValueListenable<ThemeMode> themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;
  final Duration Function()? monotonicNow;

  @override
  State<GuidedStudyScreen> createState() => _GuidedStudyScreenState();
}

class _GuidedStudyScreenState extends State<GuidedStudyScreen> {
  final _scroll = ScrollController();
  final _durationFocus = FocusNode(debugLabel: 'Duración de la sesión');
  final _feedbackAnchor = GlobalKey();
  final _outcomes = <String, AssessmentAttempt>{};
  final _submittedResponses = <String, QuestionAnswer>{};
  int _minutes = 15;
  bool _preparing = false;
  String? _preparationError;
  StudyResources? _resources;
  StudySession? _session;
  QuestionAnswer? _response;
  bool _showLesson = false;
  bool _transition = false;
  bool _submitting = false;
  bool _saveFailed = false;
  bool _confirming = false;
  Timer? _timer;

  bool get _running => _session != null && !_session!.finished;

  Future<void> _prepare() async {
    setState(() {
      _preparing = true;
      _preparationError = null;
    });
    try {
      final assessment = widget.assessment;
      if (assessment == null) throw StateError('History unavailable.');
      await assessment.initialize();
      if (assessment.history == null) {
        if (mounted) {
          setState(() {
            _preparationError = 'No se pudo leer el historial de evaluación. Tus datos no se han modificado.';
            _preparing = false;
          });
        }
        return;
      }
      final resources = await (widget.readResources ?? loadStudyResources)();
      final now = DateTime.now();
      final plan = prepareStudySession(
        minutes: _minutes,
        bank: resources.bank,
        history: assessment.history!,
        now: now,
      );
      if (!mounted) return;
      setState(() {
        _resources = resources;
        _session = StudySession(
          id: 's-${now.microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}',
          plan: plan,
          monotonicNow: widget.monotonicNow,
        );
        _preparing = false;
        _resetQuestion();
        _presentQuestionIfReady();
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _running && !_session!.paused) setState(() {});
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _preparationError = 'No se pudo preparar la sesión con los contenidos y preguntas disponibles.';
      });
    }
  }

  void _resetQuestion() {
    final question = _session!.currentQuestion;
    _response = question == null ? null : initialResponse(question);
    _showLesson =
        question != null &&
        _session!.currentPhase.phase == StudyPhase.reinforcement;
    _saveFailed = false;
  }

  void _presentQuestionIfReady() {
    if (!_transition && !_showLesson) _session!.markQuestionPresented();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _submit() async {
    final session = _session!;
    final question = session.currentQuestion!;
    final response = _response!;
    if (_submitting ||
        session.paused ||
        !responseComplete(question, response)) {
      return;
    }
    setState(() {
      _submitting = true;
      _saveFailed = false;
    });
    AssessmentAttempt? attempt;
    try {
      attempt = await widget.assessment!.submit(
        sessionId: session.id,
        question: question,
        phase: session.currentPhase.phase,
        response: response,
      );
    } catch (_) {
      // Do not advance or report a score that has not been saved.
      attempt = null;
    }
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (attempt == null) {
        _saveFailed = true;
        return;
      }
      session.record(attempt);
      _outcomes[question.id] = attempt;
      _submittedResponses[question.id] = response;
    });
    if (attempt != null &&
        session.currentPhase.phase == StudyPhase.simulation) {
      _advance();
    } else if (attempt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final feedback = _feedbackAnchor.currentContext;
        if (mounted && feedback != null) {
          Scrollable.ensureVisible(feedback, alignment: 0.15);
        }
      });
    }
  }

  void _advance() {
    final oldPosition = _session!.phasePosition;
    setState(() {
      _session!.advance();
      _resetQuestion();
      if (!_session!.finished && _session!.phasePosition != oldPosition) {
        _transition = true;
        _session!.pause();
      }
      _presentQuestionIfReady();
    });
    if (_session!.finished) _timer?.cancel();
    _top();
  }

  Future<void> _confirmSkip() async {
    if (_submitting || _saveFailed || _confirming) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Omitir esta pregunta?'),
        content: const Text(
          'Quedará sin responder y podrás revisarla al terminar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver a la pregunta'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Omitir'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (mounted && accepted == true) _advance();
  }

  Future<void> _confirmFinish() async {
    if (!_running || _submitting || _confirming) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Terminar la sesión?'),
        content: Text(
          _saveFailed
              ? 'La última respuesta no se ha guardado. Se conservarán solo las respuestas guardadas.'
              : 'Se conservarán tus respuestas guardadas. Las preguntas pendientes no contarán como errores.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar sesión'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!mounted || accepted != true) return;
    setState(() => _session!.finish());
    _timer?.cancel();
    _top();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _durationFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final Widget content;
    if (_preparing) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 40),
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text('Preparando tu sesión…', style: tokens.sectionHeadingStyle),
          const SizedBox(height: 8),
          const Text('Seleccionando preguntas y revisando tu historial local.'),
        ],
      );
    } else if (_session == null) {
      content = _durationPicker(context);
    } else if (_session!.finished) {
      content = _recap(context);
    } else if (_transition) {
      content = _phaseTransition(context);
    } else {
      content = _sessionBody(context);
    }
    return PopScope<void>(
      canPop: !_running && !_submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _running) _confirmFinish();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Sesión de estudio', style: tokens.sectionHeadingStyle),
          actions: [
            ThemeMenu(
              themeMode: widget.themeMode,
              onThemeModeSelected: widget.onThemeModeSelected,
            ),
          ],
        ),
        body: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  Widget _phaseTransition(BuildContext context) {
    final session = _session!;
    final tokens = DrivingCoachThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 64),
        Text(
          'Siguiente parte: ${phaseName(session.currentPhase.phase)}',
          style: tokens.pageTitleStyle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        Center(
          child: FilledButton(
            key: const ValueKey('continue-phase'),
            onPressed: () {
              setState(() {
                _transition = false;
                session.resume();
                _presentQuestionIfReady();
              });
              _top();
            },
            child: const Text('Continuar'),
          ),
        ),
      ],
    );
  }

  Widget _durationPicker(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('¿Cuánto tiempo tienes hoy?', style: tokens.pageTitleStyle),
        const SizedBox(height: 8),
        Text(
          'El coach elegirá qué estudiar y organizará la sesión por ti.',
          style: tokens.bodyStyle,
        ),
        const SizedBox(height: 20),
        _StudyCard(
          children: [
            Text(
              '$_minutes min',
              key: const ValueKey('selected-minutes'),
              style: tokens.pageTitleStyle.copyWith(color: colors.primary),
              textAlign: TextAlign.center,
            ),
            Slider(
              key: const ValueKey('session-duration'),
              focusNode: _durationFocus,
              min: 15,
              max: 30,
              divisions: 15,
              label: '$_minutes minutos',
              value: _minutes.toDouble(),
              onChanged: (value) => setState(() => _minutes = value.round()),
              semanticFormatterCallback: (value) => '${value.round()} minutos',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [Text('15 min'), Text('30 min')],
            ),
            const Divider(height: 28),
            for (final phase in allocateStudyTime(_minutes))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(_phaseIcon(phase.phase), color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(phaseName(phase.phase))),
                  ],
                ),
              ),
          ],
        ),
        if (_preparationError != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(_preparationError!, style: tokens.errorStyle),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const ValueKey('prepare-session'),
          onPressed: _prepare,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Preparar sesión'),
        ),
      ],
    );
  }

  Widget _coverage(BuildContext context) {
    final resources = _resources!;
    final evidence = summarizeEvidence(
      resources.bank,
      widget.assessment!.history!,
    );
    final assessed = evidence.values
        .where((e) => e.lastUnaidedAt != null)
        .length;
    return Text(
      '$assessed evaluados sin ayuda · ${resources.bank.coveredConcepts.length} evaluables de ${resources.conceptCount} conceptos del temario',
      style: DrivingCoachThemeTokens.of(context).sectionLabelStyle,
    );
  }

  Widget _sessionBody(BuildContext context) {
    final session = _session!;
    final question = session.currentQuestion!;
    final phase = session.currentPhase.phase;
    final colors = Theme.of(context).colorScheme;
    final tokens = DrivingCoachThemeTokens.of(context);
    final remaining =
        session.currentPhase.budget.duration - session.phaseElapsed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, planned) in session.phases.indexed)
              Chip(
                avatar: Icon(_phaseIcon(planned.phase), size: 18),
                label: Text(
                  '${phaseName(planned.phase)} · ${planned.budget.minutes} min',
                ),
                backgroundColor: index + 1 == session.phasePosition
                    ? colors.secondaryContainer
                    : colors.surfaceContainerLow,
                side: BorderSide(
                  color: index + 1 == session.phasePosition
                      ? colors.primary
                      : colors.outlineVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _StudyCard(
          children: [
            Text(phaseName(phase), style: tokens.sectionHeadingStyle),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'Pregunta ${session.questionPosition} de ${session.currentPhase.questions.length}',
                ),
                Text(
                  '${_clock(session.elapsed)} / ${session.plan.minutes} min',
                  key: const ValueKey('session-clock'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value:
                  (session.elapsed.inMilliseconds /
                          session.plan.target.inMilliseconds)
                      .clamp(0, 1)
                      .toDouble(),
              semanticsLabel: 'Tiempo de estudio transcurrido',
            ),
            const SizedBox(height: 8),
            _coverage(context),
            if (phase == StudyPhase.recall &&
                !summarizeEvidence(
                  session.plan.bank,
                  session.plan.history,
                ).values.any((e) => e.lastUnaidedAt != null)) ...[
              const SizedBox(height: 6),
              Text(
                'Diagnóstico inicial de distintos temas.',
                style: tokens.sectionLabelStyle,
              ),
            ],
            if (session.elapsed >= session.plan.target ||
                remaining <= const Duration(minutes: 1)) ...[
              const SizedBox(height: 8),
              Text(
                session.elapsed >= session.plan.target
                    ? 'Tiempo previsto alcanzado. Terminaremos al cerrar esta pregunta.'
                    : 'Se acerca el final de esta fase. Termina la pregunta con calma.',
                style: tokens.sectionLabelStyle,
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                          if (session.paused) {
                            session.resume();
                          } else {
                            session.pause();
                          }
                        }),
                  icon: Icon(session.paused ? Icons.play_arrow : Icons.pause),
                  label: Text(session.paused ? 'Reanudar' : 'Pausar'),
                ),
                TextButton(
                  onPressed: _submitting ? null : _confirmFinish,
                  child: const Text('Terminar sesión'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (session.paused)
          _StudyCard(
            children: [
              const Icon(Icons.pause_circle_outline, size: 42),
              Text(
                'Sesión en pausa',
                style: tokens.sectionHeadingStyle,
                textAlign: TextAlign.center,
              ),
            ],
          )
        else if (_showLesson)
          _reinforcement(context, question)
        else
          _question(context, question),
      ],
    );
  }

  Widget _reinforcement(BuildContext context, StudyQuestion question) {
    final resources = _resources!;
    final concept = resources.conceptFor(question.concept);
    final tokens = DrivingCoachThemeTokens.of(context);
    return _StudyCard(
      children: [
        Text(
          'Tema ${question.concept.topicId} · ${resources.titles[question.concept.topicId]}',
          style: tokens.sectionLabelStyle,
        ),
        const SizedBox(height: 6),
        Text(concept.heading, style: tokens.sectionHeadingStyle),
        const SizedBox(height: 16),
        for (final block in concept.blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: LearningBlockView(block: block),
          ),
        Text('Fuentes', style: tokens.sectionLabelStyle),
        for (final source
            in resources.topics[question.concept.topicId]!.sources.where(
              (s) => concept.sourceIds.contains(s.id),
            ))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(source.citation, style: tokens.sectionLabelStyle),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            setState(() {
              _showLesson = false;
              _presentQuestionIfReady();
            });
            _top();
          },
          child: const Text('Practicar'),
        ),
      ],
    );
  }

  Widget _question(BuildContext context, StudyQuestion question) {
    final session = _session!;
    final outcome = session.currentOutcome;
    final simulation = session.currentPhase.phase == StudyPhase.simulation;
    final tokens = DrivingCoachThemeTokens.of(context);
    return _StudyCard(
      children: [
        if (simulation) ...[
          Text(
            'Simulacro breve de práctica · no es un examen oficial',
            style: tokens.sectionLabelStyle,
          ),
          const SizedBox(height: 12),
        ],
        Text(
          question.prompt,
          key: const ValueKey('question-prompt'),
          style: tokens.sectionHeadingStyle,
        ),
        if (question.image != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              question.image!,
              semanticLabel: question.imageDescription,
              fit: BoxFit.contain,
              height: 220,
              errorBuilder: (_, _, _) => Text(question.imageDescription!),
            ),
          ),
        ],
        const SizedBox(height: 16),
        QuestionResponseView(
          key: ValueKey(question.id),
          question: question,
          response: _response!,
          enabled: outcome == null && !_submitting && !_saveFailed,
          reveal: outcome != null && !simulation,
          onChanged: (response) => setState(() => _response = response),
        ),
        const SizedBox(height: 12),
        if (outcome != null && !simulation) ...[
          _Feedback(
            key: _feedbackAnchor,
            question: question,
            correct: outcome.correct,
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _advance, child: const Text('Continuar')),
        ] else ...[
          if (_saveFailed)
            Semantics(
              liveRegion: true,
              child: Text(
                'No se pudo guardar la respuesta. Reinténtalo antes de avanzar.',
                style: tokens.errorStyle,
              ),
            ),
          FilledButton(
            key: const ValueKey('submit-answer'),
            onPressed: !_submitting && responseComplete(question, _response!)
                ? _submit
                : null,
            child: Text(
              _submitting
                  ? 'Guardando…'
                  : _saveFailed
                  ? 'Reintentar guardado'
                  : 'Responder',
            ),
          ),
          TextButton(
            onPressed: _submitting || _saveFailed ? null : _confirmSkip,
            child: const Text('Pasar sin responder'),
          ),
        ],
      ],
    );
  }

  Widget _recap(BuildContext context) {
    final session = _session!;
    final recap = session.recap();
    final resources = _resources!;
    final tokens = DrivingCoachThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Sesión finalizada', style: tokens.pageTitleStyle),
        const SizedBox(height: 8),
        Text(
          'Tiempo activo: ${_clock(recap.elapsed)}',
          style: tokens.bodyStyle,
        ),
        const SizedBox(height: 16),
        for (final entry in recap.results.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _phaseRecap(
              context,
              entry.key,
              entry.value,
              recap.completedPhases.contains(entry.key),
            ),
          ),
        _StudyCard(
          children: [
            Text('Para tu próxima sesión', style: tokens.sectionHeadingStyle),
            const SizedBox(height: 8),
            if (recap.weakConcepts.isEmpty)
              const Text(
                'No se han registrado errores en las respuestas guardadas. Seguiremos evaluando y repasando conceptos.',
              )
            else ...[
              const Text(
                'Reforzaremos los conceptos en los que has tenido dificultades:',
              ),
              for (final key in recap.weakConcepts)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Tema ${key.topicId} · ${resources.conceptFor(key).heading}',
                  ),
                ),
            ],
            const SizedBox(height: 12),
            _coverage(context),
            Text(
              'La evidencia es provisional, no una predicción de aprobado.',
              style: tokens.sectionLabelStyle,
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver al inicio'),
        ),
      ],
    );
  }

  Widget _phaseRecap(
    BuildContext context,
    StudyPhase phase,
    PhaseResult result,
    bool completed,
  ) {
    final session = _session!;
    final planned = session.phases.singleWhere((p) => p.phase == phase);
    final review = planned.questions
        .where(
          (q) => session.wasPresented(q.id) && _outcomes[q.id]?.correct != true,
        )
        .toList();
    final tokens = DrivingCoachThemeTokens.of(context);
    return Card(
      child: ExpansionTile(
        key: ValueKey('recap-${phase.name}'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Text(phaseName(phase), style: tokens.sectionHeadingStyle),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              completed ? 'Fase completada' : 'Fase parcial',
              style: tokens.sectionLabelStyle,
            ),
            const SizedBox(height: 12),
            _ResultChart(result: result, ring: phase == StudyPhase.simulation),
            if (result.notPresented > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${result.notPresented} no presentadas (fuera de la evaluación)',
                style: tokens.sectionLabelStyle,
              ),
            ],
            if (phase == StudyPhase.reinforcement)
              Text(
                'Práctica con ayuda: no demuestra dominio por sí sola.',
                style: tokens.sectionLabelStyle,
              ),
            const SizedBox(height: 8),
            Text(
              review.isEmpty
                  ? 'Sin preguntas para revisar'
                  : 'Revisar ${review.length} preguntas',
              style: tokens.actionLabelStyle,
            ),
          ],
        ),
        children: [
          if (review.isEmpty)
            const Text(
              'No hay respuestas incorrectas ni preguntas presentadas sin responder.',
            ),
          for (final question in review)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(question.prompt, style: tokens.lessonNumberStyle),
                  if (question.image != null)
                    Image.asset(
                      question.image!,
                      height: 140,
                      fit: BoxFit.contain,
                      semanticLabel: question.imageDescription,
                      errorBuilder: (_, _, _) =>
                          Text(question.imageDescription!),
                    ),
                  const SizedBox(height: 8),
                  if (_submittedResponses[question.id] case final response?)
                    Text(
                      'Tu respuesta: ${questionAnswerText(question, response: response)}',
                      style: tokens.bodyStyle,
                    )
                  else
                    Text(
                      session.wasSkipped(question.id)
                          ? 'Omitida por ti'
                          : 'La sesión terminó sin una respuesta guardada.',
                      style: tokens.sectionLabelStyle,
                    ),
                  const SizedBox(height: 8),
                  _Feedback(
                    question: question,
                    correct: _outcomes[question.id]?.correct,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StudyCard extends StatelessWidget {
  const _StudyCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _ResultChart extends StatelessWidget {
  const _ResultChart({required this.result, required this.ring});
  final PhaseResult result;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final counts = [result.correct, result.incorrect, result.unanswered];
    final colors = [
      studyOutcomeAccent(context, true),
      studyOutcomeAccent(context, false),
      studyOutcomeAccent(context, null),
    ];
    final labels = ['Aciertos', 'Fallos', 'Sin responder'];
    final legend = Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (var i = 0; i < counts.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: colors[i],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${counts[i]} ${labels[i].toLowerCase()}',
                style: tokens.sectionLabelStyle,
              ),
            ],
          ),
      ],
    );
    if (ring) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 108,
            height: 108,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _OutcomeRing(
                    counts,
                    colors,
                    Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                Center(
                  child: Text(
                    '${result.correct}/${result.presented}',
                    style: tokens.sectionHeadingStyle,
                  ),
                ),
              ],
            ),
          ),
          legend,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 14,
            child: result.presented == 0
                ? ColoredBox(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < counts.length; i++)
                        if (counts[i] > 0)
                          Expanded(
                            flex: counts[i],
                            child: ColoredBox(color: colors[i]),
                          ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 10),
        legend,
      ],
    );
  }
}

class _OutcomeRing extends CustomPainter {
  const _OutcomeRing(this.counts, this.colors, this.track);
  final List<int> counts;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final bounds = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawOval(bounds, paint..color = track);
    final total = counts.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    var start = -pi / 2;
    for (var i = 0; i < counts.length; i++) {
      if (counts[i] == 0) continue;
      final sweep = 2 * pi * counts[i] / total;
      canvas.drawArc(bounds, start, sweep, false, paint..color = colors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_OutcomeRing oldDelegate) =>
      !listEquals(counts, oldDelegate.counts) ||
      !listEquals(colors, oldDelegate.colors) ||
      track != oldDelegate.track;
}

class _Feedback extends StatelessWidget {
  const _Feedback({super.key, required this.question, required this.correct});
  final StudyQuestion question;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: studyOutcomeFill(context, correct),
        border: Border.all(
          color: studyOutcomeAccent(context, correct).withValues(alpha: 0.55),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  correct == null
                      ? Icons.remove_circle_outline
                      : correct!
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  color: studyOutcomeAccent(context, correct),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    correct == null
                        ? 'Sin responder'
                        : correct!
                        ? 'Respuesta correcta'
                        : 'Respuesta incorrecta',
                    style: tokens.lessonNumberStyle.copyWith(
                      color: studyOutcomeAccent(context, correct),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Solución: ${questionAnswerText(question)}',
              style: tokens.bodyStyle.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              question.explanation,
              style: tokens.bodyStyle.copyWith(color: colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
