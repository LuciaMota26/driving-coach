import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'topic_detail.dart';

class LearningBlockView extends StatelessWidget {
  const LearningBlockView({super.key, required this.block});
  final LearningBlock block;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    switch (block.type) {
      case LearningBlockType.text:
        return Text(block.text!, style: tokens.bodyStyle);
      case LearningBlockType.points:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(block.title!, style: tokens.lessonNumberStyle),
            for (final item in block.items)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '•',
                      style: tokens.bodyStyle.copyWith(color: colors.primary),
                      semanticsLabel: '',
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item, style: tokens.bodyStyle)),
                  ],
                ),
              ),
          ],
        );
      case LearningBlockType.note:
      case LearningBlockType.example:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      block.type == LearningBlockType.note
                          ? Icons.lightbulb_outline
                          : Icons.auto_stories_outlined,
                      color: colors.onSecondaryContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        block.title!,
                        style: tokens.lessonNumberStyle.copyWith(
                          color: colors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  block.text!,
                  style: tokens.bodyStyle.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        );
      case LearningBlockType.table:
        return _LearningTable(block: block);
      case LearningBlockType.diagram:
        return _LearningDiagram(block: block);
    }
  }
}

class _LearningTable extends StatelessWidget {
  const _LearningTable({required this.block});
  final LearningBlock block;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(block.title!, style: tokens.lessonNumberStyle),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < block.columns.length * 150 ||
                MediaQuery.textScalerOf(context).scale(16) > 22;
            if (compact) {
              return Column(
                children: [
                  for (final row in block.rows)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: colors.outline),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < row.length; i++) ...[
                            Text(
                              block.columns[i],
                              style: tokens.sectionLabelStyle,
                            ),
                            Text(row[i], style: tokens.bodyStyle),
                            if (i < row.length - 1) const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            }
            return Table(
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: colors.outline.withValues(alpha: .4),
                ),
              ),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: BoxDecoration(color: colors.secondaryContainer),
                  children: [
                    for (final column in block.columns)
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          column,
                          style: tokens.lessonNumberStyle.copyWith(
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                      ),
                  ],
                ),
                for (final row in block.rows)
                  TableRow(
                    children: [
                      for (final cell in row)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(cell, style: tokens.bodyStyle),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LearningDiagram extends StatefulWidget {
  const _LearningDiagram({required this.block});
  final LearningBlock block;
  @override
  State<_LearningDiagram> createState() => _LearningDiagramState();
}

class _LearningDiagramState extends State<_LearningDiagram> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final tokens = DrivingCoachThemeTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(block.title!, style: tokens.lessonNumberStyle),
        const SizedBox(height: 12),
        if (block.image != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              block.image!,
              semanticLabel: block.description,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Text(
                'No se pudo cargar la ilustración.',
                style: tokens.errorStyle,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(block.description!, style: tokens.bodyStyle),
        if (block.labels.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < block.labels.length; i++)
                ChoiceChip(
                  label: Text(block.labels[i].label),
                  selected: _selected == i,
                  selectedColor: colors.secondaryContainer,
                  labelStyle: tokens.bodyStyle.copyWith(
                    color: _selected == i
                        ? colors.onSecondaryContainer
                        : colors.onSurface,
                  ),
                  onSelected: (selected) =>
                      setState(() => _selected = selected ? i : null),
                ),
            ],
          ),
          if (_selected != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                block.labels[_selected!].explanation,
                style: tokens.bodyStyle,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
