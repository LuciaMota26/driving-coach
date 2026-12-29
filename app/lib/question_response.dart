import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'question_bank.dart';

QuestionAnswer initialResponse(StudyQuestion question) =>
    switch (question.format) {
      QuestionFormat.singleChoice ||
      QuestionFormat.multipleSelect => SelectionAnswer([]),
      QuestionFormat.matching => MatchingAnswer({}),
      QuestionFormat.ordering => OrderingAnswer(
        question.items.map((item) => item.id),
      ),
    };

bool responseComplete(StudyQuestion question, QuestionAnswer response) =>
    switch (response) {
      SelectionAnswer(:final ids) => ids.isNotEmpty,
      MatchingAnswer(:final pairs) =>
        pairs.length == question.items.length &&
            pairs.values.toSet().length == pairs.length,
      OrderingAnswer(:final ids) => ids.length == question.items.length,
    };

String questionAnswerText(StudyQuestion question, {QuestionAnswer? response}) {
  String item(String id) =>
      question.items.singleWhere((item) => item.id == id).text;
  String target(String id) =>
      question.targets.singleWhere((item) => item.id == id).text;
  return switch (response ?? question.answer) {
    SelectionAnswer(:final ids) => ids.map(item).join('\n'),
    MatchingAnswer(:final pairs) =>
      question.items
          .where((i) => pairs.containsKey(i.id))
          .map((i) => '${i.text} → ${target(pairs[i.id]!)}')
          .join('\n'),
    OrderingAnswer(:final ids) => [
      for (var i = 0; i < ids.length; i++) '${i + 1}. ${item(ids[i])}',
    ].join('\n'),
  };
}

/// Muted outcome accents that remain legible on both theme surfaces.
Color studyOutcomeAccent(BuildContext context, bool? correct) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (correct) {
    true => dark ? const Color(0xFFA8CEB2) : const Color(0xFF376A4C),
    false => dark ? const Color(0xFFE7A6AE) : const Color(0xFF9B4350),
    null => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}

Color studyOutcomeFill(BuildContext context, bool? correct) {
  final colors = Theme.of(context).colorScheme;
  return Color.alphaBlend(
    studyOutcomeAccent(context, correct).withValues(alpha: 0.16),
    colors.surfaceContainerLow,
  );
}

class QuestionResponseView extends StatelessWidget {
  const QuestionResponseView({
    super.key,
    required this.question,
    required this.response,
    required this.enabled,
    required this.onChanged,
    this.reveal = false,
  });

  final StudyQuestion question;
  final QuestionAnswer response;
  final bool enabled;
  final ValueChanged<QuestionAnswer> onChanged;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    final instruction = switch (question.format) {
      QuestionFormat.singleChoice => 'Elige una respuesta.',
      QuestionFormat.multipleSelect =>
        'Selecciona todas las respuestas correctas.',
      QuestionFormat.matching =>
        'Relaciona cada elemento con una opción distinta.',
      QuestionFormat.ordering => 'Ordena los elementos con las flechas.',
    };
    bool? selectionResult(String id, bool selected) => reveal && selected
        ? (question.answer as SelectionAnswer).ids.contains(id)
        : null;
    bool? matchingResult(String id, String? target) => reveal && target != null
        ? (question.answer as MatchingAnswer).pairs[id] == target
        : null;
    bool? orderingResult(int index, String id) =>
        reveal ? (question.answer as OrderingAnswer).ids[index] == id : null;
    Widget? outcomeIcon(bool? correct) => correct == null
        ? null
        : Icon(
            correct ? Icons.check_circle_outline : Icons.cancel_outlined,
            color: studyOutcomeAccent(context, correct),
            semanticLabel: correct ? 'Correcta' : 'Incorrecta',
          );
    Widget option(Widget child, bool selected, [bool? correct]) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: correct != null
            ? studyOutcomeFill(context, correct)
            : selected
            ? colors.secondaryContainer
            : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: correct != null
                ? studyOutcomeAccent(context, correct)
                : selected
                ? colors.primary
                : colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
    final Widget controls;
    switch (question.format) {
      case QuestionFormat.singleChoice:
        final ids = (response as SelectionAnswer).ids;
        controls = RadioGroup<String>(
          groupValue: ids.firstOrNull,
          onChanged: (id) {
            if (enabled && id != null) onChanged(SelectionAnswer([id]));
          },
          child: Column(
            children: [
              for (final item in question.items)
                option(
                  RadioListTile<String>(
                    key: ValueKey('answer-${item.id}'),
                    value: item.id,
                    enabled: enabled,
                    title: Text(
                      item.text,
                      style: reveal ? tokens.bodyStyle : null,
                    ),
                    secondary: outcomeIcon(
                      selectionResult(item.id, ids.contains(item.id)),
                    ),
                  ),
                  ids.contains(item.id),
                  selectionResult(item.id, ids.contains(item.id)),
                ),
            ],
          ),
        );
      case QuestionFormat.multipleSelect:
        final ids = (response as SelectionAnswer).ids;
        controls = Column(
          children: [
            for (final item in question.items)
              option(
                CheckboxListTile(
                  key: ValueKey('answer-${item.id}'),
                  value: ids.contains(item.id),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    item.text,
                    style: reveal ? tokens.bodyStyle : null,
                  ),
                  secondary: outcomeIcon(
                    selectionResult(item.id, ids.contains(item.id)),
                  ),
                  onChanged: !enabled
                      ? null
                      : (checked) {
                          final updated = ids.toSet();
                          if (checked == true) {
                            updated.add(item.id);
                          } else {
                            updated.remove(item.id);
                          }
                          onChanged(SelectionAnswer(updated));
                        },
                ),
                ids.contains(item.id),
                selectionResult(item.id, ids.contains(item.id)),
              ),
          ],
        );
      case QuestionFormat.matching:
        final pairs = (response as MatchingAnswer).pairs;
        controls = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in question.items)
              option(
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.text,
                              style: tokens.lessonNumberStyle,
                            ),
                          ),
                          if (matchingResult(item.id, pairs[item.id]) != null)
                            outcomeIcon(
                              matchingResult(item.id, pairs[item.id]),
                            )!,
                        ],
                      ),
                      DropdownButton<String>(
                        key: ValueKey('match-${item.id}'),
                        isExpanded: true,
                        itemHeight: null,
                        value: pairs[item.id],
                        style: tokens.bodyStyle,
                        hint: const Text('Elige una opción'),
                        items: [
                          for (final target in question.targets)
                            DropdownMenuItem(
                              value: target.id,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Text(target.text),
                              ),
                            ),
                        ],
                        onChanged: !enabled
                            ? null
                            : (id) {
                                if (id == null) return;
                                onChanged(
                                  MatchingAnswer({...pairs, item.id: id}),
                                );
                              },
                      ),
                    ],
                  ),
                ),
                pairs.containsKey(item.id),
                matchingResult(item.id, pairs[item.id]),
              ),
            if (pairs.values.toSet().length != pairs.length)
              Text(
                'Cada opción solo se puede utilizar una vez.',
                style: tokens.errorStyle,
              ),
          ],
        );
      case QuestionFormat.ordering:
        final ids = (response as OrderingAnswer).ids;
        void move(int from, int to) {
          final updated = ids.toList();
          final id = updated.removeAt(from);
          updated.insert(to, id);
          onChanged(OrderingAnswer(updated));
        }
        controls = Column(
          children: [
            for (var i = 0; i < ids.length; i++)
              option(
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Text('${i + 1}', style: tokens.lessonNumberStyle),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          question.items
                              .singleWhere((item) => item.id == ids[i])
                              .text,
                        ),
                      ),
                      if (reveal)
                        outcomeIcon(orderingResult(i, ids[i]))!
                      else
                        IconButton(
                          key: ValueKey('up-${ids[i]}'),
                          tooltip: 'Subir elemento ${i + 1}',
                          onPressed: enabled && i > 0
                              ? () => move(i, i - 1)
                              : null,
                          icon: const Icon(Icons.arrow_upward),
                        ),
                      if (!reveal)
                        IconButton(
                          key: ValueKey('down-${ids[i]}'),
                          tooltip: 'Bajar elemento ${i + 1}',
                          onPressed: enabled && i + 1 < ids.length
                              ? () => move(i, i + 1)
                              : null,
                          icon: const Icon(Icons.arrow_downward),
                        ),
                    ],
                  ),
                ),
                false,
                orderingResult(i, ids[i]),
              ),
          ],
        );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(instruction, style: tokens.sectionLabelStyle),
        const SizedBox(height: 12),
        controls,
      ],
    );
  }
}
