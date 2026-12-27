import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _PinnedTopic = ({int id, String title});

class _PinnedSection {
  const _PinnedSection({
    required this.label,
    required this.heading,
    required this.topics,
  });

  final String label;
  final String heading;
  final List<_PinnedTopic> topics;
}

typedef _ThemeCase = ({String name, ThemeData theme, ThemeMode mode});

final List<_ThemeCase> _themeCases = <_ThemeCase>[
  (name: 'light', theme: DrivingCoachThemes.light, mode: ThemeMode.light),
  (name: 'dark', theme: DrivingCoachThemes.dark, mode: ThemeMode.dark),
];

const List<double> _responsiveWidths = <double>[320, 799, 800, 1400];

const String _catalogNotice = 'Algunos temas aún están en preparación.';

File _findPinnedRequirements() {
  for (final String path in const <String>[
    '../specs/f001-syllabus-catalog/requirements.md',
    'specs/f001-syllabus-catalog/requirements.md',
  ]) {
    final File file = File(path);
    if (file.existsSync()) {
      return file;
    }
  }
  throw StateError(
    'Could not locate pinned F001 requirements from ${Directory.current.path}',
  );
}

List<_PinnedSection> _readPinnedBaseline() {
  final File file = _findPinnedRequirements();
  final String text = file.readAsStringSync();
  expect(text, contains('https://practicatest.com/temario/permiso-B'));
  expect(text, contains('inspected on 2026-12-23'));

  final List<String> lines = const LineSplitter().convert(text);
  final List<_PinnedSection> sections = <_PinnedSection>[];
  final RegExp labelPattern = RegExp(r'^### (SECCIÓN \d+)$');
  var lineIndex = 0;

  while (lineIndex < lines.length) {
    final String line = lines[lineIndex].trim();
    final RegExpMatch? match = labelPattern.firstMatch(line);
    if (match == null) {
      lineIndex++;
      continue;
    }

    final String label = match.group(1)!;
    lineIndex++;
    while (lineIndex < lines.length && lines[lineIndex].trim().isEmpty) {
      lineIndex++;
    }
    final String headingLine = lines[lineIndex].trim();
    expect(
      headingLine.startsWith('**') && headingLine.endsWith('**'),
      isTrue,
      reason: 'Expected bold heading after $label',
    );
    final String heading = headingLine.substring(2, headingLine.length - 2);
    lineIndex++;

    final List<_PinnedTopic> topics = <_PinnedTopic>[];
    while (lineIndex < lines.length) {
      final String current = lines[lineIndex].trim();
      if (current.startsWith('#')) {
        break;
      }
      if (current.startsWith('|')) {
        final List<String> cells = current
            .split('|')
            .map((String cell) => cell.trim())
            .toList();
        if (cells.length >= 4) {
          final int? id = int.tryParse(cells[1]);
          if (id != null) {
            topics.add((id: id, title: cells[2]));
          }
        }
      }
      lineIndex++;
    }

    sections.add(
      _PinnedSection(
        label: label,
        heading: heading,
        topics: List<_PinnedTopic>.unmodifiable(topics),
      ),
    );
  }

  return sections;
}

List<String> _pinnedTexts(List<_PinnedSection> sections) {
  return <String>[
    for (final _PinnedSection section in sections) ...<String>[
      section.label,
      section.heading,
      for (final _PinnedTopic topic in section.topics) ...<String>[
        '${topic.id}',
        topic.title,
      ],
    ],
  ];
}

List<String> _pinnedSectionLabels(List<_PinnedSection> sections) {
  return <String>[
    for (final _PinnedSection section in sections) ...<String>[
      section.label,
      section.heading,
      for (final _PinnedTopic topic in section.topics)
        '${topic.id}\n${topic.title}',
    ],
  ];
}

List<String> _pinnedTextsWithNotice(List<_PinnedSection> sections) {
  return <String>[_catalogNotice, ..._pinnedTexts(sections)];
}

Finder _noticeFinder() => find.text(_catalogNotice);

Finder _scrollableFinder() {
  return find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Scrollable),
  );
}

Finder _cardFinder(String label) {
  return find.ancestor(of: find.text(label), matching: find.byType(Card));
}

Rect _cardRect(WidgetTester tester, String label) {
  return tester.getRect(_cardFinder(label));
}

void _expectUntruncated(WidgetTester tester, Finder finder) {
  final Text widget = tester.widget<Text>(finder);
  expect(widget.maxLines, isNull);
  expect(widget.softWrap, isNot(false));
  expect(widget.overflow, isNot(TextOverflow.ellipsis));
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
    finder,
  );
  expect(paragraph.didExceedMaxLines, isFalse);
}

Future<void> _pumpCatalog(
  WidgetTester tester, {
  required _ThemeCase themeCase,
  required Size viewport,
  required String assetText,
  double textScaleFactor = 1,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );
  addTearDown(themeMode.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: themeCase.theme,
      home: SyllabusCatalogScreen(
        key: UniqueKey(),
        readAsset: () async => assetText,
        themeMode: themeMode,
        onThemeModeSelected: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void _expectSemantics(
  WidgetTester tester,
  List<_PinnedSection> sections, {
  required String reasonPrefix,
}) {
  final SemanticsHandle handle = tester.ensureSemantics();
  try {
    final SemanticsNode root = tester
        .binding
        .renderViews
        .single
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!;
    final List<SemanticsNode> nodes = collectAllSemanticsNodesFrom(root)
        .toList();

    final RegExp groupName = RegExp('^syllabus-section\$');
    final List<SemanticsNode> cardNodes = nodes.where((SemanticsNode node) {
      final SemanticsSortKey? key = node.sortKey;
      return key is OrdinalSortKey && groupName.hasMatch(key.name ?? '');
    }).toList();
    expect(cardNodes, hasLength(5), reason: '$reasonPrefix card nodes');

    for (var i = 0; i < sections.length; i++) {
      final OrdinalSortKey key = cardNodes[i].sortKey! as OrdinalSortKey;
      expect(
        key.order,
        closeTo(i.toDouble(), 0.001),
        reason: '$reasonPrefix section ${i + 1} sort key',
      );
      final List<String> labels = collectAllSemanticsNodesFrom(cardNodes[i])
          .map((SemanticsNode node) => node.getSemanticsData().label)
          .where((String label) => label.isNotEmpty)
          .toList();
      final List<String> expected = <String>[
        sections[i].label,
        sections[i].heading,
        for (final _PinnedTopic topic in sections[i].topics)
          '${topic.id}\n${topic.title}',
      ];
      expect(
        labels,
        expected,
        reason: '$reasonPrefix section ${i + 1} grouped semantics order',
      );
    }

    final List<String> expectedLabels = _pinnedSectionLabels(sections);
    final Set<String> expectedLabelSet = expectedLabels.toSet();
    final List<String> actualLabels = nodes
        .map((SemanticsNode node) => node.getSemanticsData().label)
        .where(expectedLabelSet.contains)
        .toList();
    expect(
      actualLabels,
      expectedLabels,
      reason: '$reasonPrefix section-first semantic reading order',
    );

    final Set<String> headingLabels = sections
        .map((_PinnedSection section) => section.heading)
        .toSet();
    final List<SemanticsNode> headingNodes = nodes
        .where(
          (SemanticsNode node) =>
              headingLabels.contains(node.getSemanticsData().label),
        )
        .toList();
    expect(headingNodes, hasLength(5), reason: '$reasonPrefix heading nodes');
    for (final SemanticsNode node in headingNodes) {
      final SemanticsData data = node.getSemanticsData();
      expect(
        data.flagsCollection.isHeader,
        isTrue,
        reason: '$reasonPrefix heading flag on ${data.label}',
      );
      expect(
        data.headingLevel,
        2,
        reason: '$reasonPrefix heading level on ${data.label}',
      );
    }

    final publishedLabels = {
      for (final section in sections)
        for (final topic in section.topics)
          if (availableTopicIds.contains(topic.id))
            '${topic.id}\n${topic.title}',
    };
    for (final SemanticsNode node in nodes) {
      final SemanticsData data = node.getSemanticsData();
      final bool isSectionNode =
          expectedLabelSet.contains(data.label) ||
          (node.sortKey is OrdinalSortKey &&
              groupName.hasMatch((node.sortKey! as OrdinalSortKey).name ?? ''));
      if (!isSectionNode) {
        continue;
      }
      if (publishedLabels.contains(data.label)) {
        expect(
          data.flagsCollection.isButton,
          isTrue,
          reason: '$reasonPrefix published lesson button semantics',
        );
        expect(
          data.hasAction(SemanticsAction.tap),
          isTrue,
          reason: '$reasonPrefix published lesson tap action',
        );
        continue;
      }
      expect(
        data.actions,
        0,
        reason: '$reasonPrefix non-action semantics for "${data.label}"',
      );
      expect(
        data.flagsCollection.isButton,
        isFalse,
        reason: '$reasonPrefix non-button semantics for "${data.label}"',
      );
      expect(
        data.hasAction(SemanticsAction.tap),
        isFalse,
        reason: '$reasonPrefix no tap action for "${data.label}"',
      );
    }
  } finally {
    handle.dispose();
  }
}

void _expectNoActionWidgetsInList(
  WidgetTester tester, {
  required String reasonPrefix,
}) {
  final Finder list = find.byType(ListView);
  for (final id in availableTopicIds) {
    final action = find.descendant(
      of: list,
      matching: find.byKey(ValueKey('lesson-action-$id')),
    );
    expect(action, findsOneWidget, reason: '$reasonPrefix lesson $id action');
    expect(tester.widget(action), isA<InkWell>());
  }
  expect(
    find.descendant(of: list, matching: find.byType(InkWell)),
    findsNWidgets(availableTopicIds.length),
    reason: '$reasonPrefix only published lessons are actionable',
  );
  for (final Type type in const <Type>[
    InkResponse,
    IconButton,
    FilledButton,
    ElevatedButton,
    OutlinedButton,
    TextButton,
    FloatingActionButton,
    ListTile,
  ]) {
    expect(
      find.descendant(of: list, matching: find.byType(type)),
      findsNothing,
      reason: '$reasonPrefix no $type inside catalog cards',
    );
  }
}

void _expectApprovedCardSpacingAndShape(
  WidgetTester tester,
  _ThemeCase themeCase,
  List<_PinnedSection> sections, {
  required String reasonPrefix,
}) {
  final DrivingCoachThemeTokens tokens = DrivingCoachThemeTokens.of(
    tester.element(find.byType(ListView)),
  );
  final ColorScheme scheme = themeCase.theme.colorScheme;
  final List<Text> texts = tester
      .widgetList<Text>(
        find.descendant(of: find.byType(ListView), matching: find.byType(Text)),
      )
      .toList();
  expect(
    texts,
    hasLength(87),
    reason: '$reasonPrefix pinned text count under ListView',
  );
  final Text noticeText = texts[0];
  expect(noticeText.data, _catalogNotice);
  expect(
    noticeText.style,
    same(tokens.bodyStyle),
    reason: '$reasonPrefix catalog sample notice style',
  );
  expect(noticeText.maxLines, isNull);
  expect(noticeText.softWrap, isNot(false));
  expect(noticeText.overflow, isNot(TextOverflow.ellipsis));

  var textIndex = 1;
  for (final _PinnedSection section in sections) {
    final Finder card = _cardFinder(section.label);
    final Rect cardRect = tester.getRect(card);
    final Material material = tester.widget<Material>(
      find.descendant(of: card, matching: find.byType(Material)).first,
    );
    expect(
      material.color,
      scheme.surfaceContainerLow,
      reason: '$reasonPrefix ${section.label} card fill',
    );
    expect(
      material.elevation,
      0,
      reason: '$reasonPrefix ${section.label} card elevation',
    );
    final List<Divider> dividers = tester
        .widgetList<Divider>(
          find.descendant(of: card, matching: find.byType(Divider)),
        )
        .toList();
    expect(
      dividers,
      hasLength(section.topics.length),
      reason: '$reasonPrefix ${section.label} non-interactive separators',
    );
    for (final Divider divider in dividers) {
      expect(divider.height, 1);
      expect(divider.thickness, 1);
      expect(
        divider.color,
        scheme.outline.withValues(alpha: 0.26),
        reason: '$reasonPrefix ${section.label} separator colour',
      );
    }
    expect(material.shape, isA<RoundedRectangleBorder>());
    expect(
      (material.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(DrivingCoachSpacing.cardRadius),
      reason: '$reasonPrefix ${section.label} card radius',
    );

    final Text labelText = texts[textIndex++];
    expect(labelText.data, section.label);
    expect(
      labelText.style,
      same(tokens.sectionLabelStyle),
      reason: '$reasonPrefix ${section.label} label style',
    );
    final Rect labelRect = tester.getRect(find.text(section.label));

    final Text headingText = texts[textIndex++];
    expect(headingText.data, section.heading);
    expect(
      headingText.style,
      same(tokens.sectionHeadingStyle),
      reason: '$reasonPrefix ${section.label} heading style',
    );
    final Rect headingRect = tester.getRect(find.text(section.heading));

    expect(
      labelRect.left - cardRect.left,
      closeTo(DrivingCoachSpacing.cardPadding + 44 + 14, 0.01),
      reason: '$reasonPrefix ${section.label} card left padding',
    );
    expect(
      labelRect.top - cardRect.top,
      closeTo(DrivingCoachSpacing.cardPadding, 0.01),
      reason: '$reasonPrefix ${section.label} card top padding',
    );
    final Finder iconBadge = find.byKey(
      ValueKey('section-icon-${sections.indexOf(section)}'),
    );
    expect(iconBadge, findsOneWidget);
    final Rect iconRect = tester.getRect(iconBadge);
    expect(
      math.min(headingRect.top, iconRect.top) - labelRect.bottom,
      closeTo(DrivingCoachSpacing.labelToHeadingGap, 0.01),
      reason: '$reasonPrefix ${section.label} label-to-heading row gap',
    );
    expect(
      iconRect.center.dy,
      closeTo(headingRect.center.dy, 0.01),
      reason: '$reasonPrefix ${section.label} icon aligned with title',
    );

    final _PinnedTopic firstTopic = section.topics[0];
    final _PinnedTopic secondTopic = section.topics[1];
    final Text firstNumber = texts[textIndex++];
    expect(firstNumber.data, '${firstTopic.id}');
    expect(
      firstNumber.style,
      tokens.lessonNumberStyle.copyWith(color: scheme.onSecondaryContainer),
      reason: '$reasonPrefix ${section.label} lesson number style',
    );
    final Text firstTitle = texts[textIndex++];
    expect(firstTitle.data, firstTopic.title);
    expect(
      firstTitle.style,
      same(tokens.bodyStyle),
      reason: '$reasonPrefix ${section.label} topic title style',
    );
    final Rect numberRect = tester.getRect(
      find.byKey(ValueKey('lesson-number-${firstTopic.id}')),
    );
    expect(
      find.descendant(of: iconBadge, matching: find.byType(Icon)),
      findsOneWidget,
    );
    final Rect titleRect = tester.getRect(find.text(firstTopic.title));

    final Text secondNumber = texts[textIndex++];
    expect(secondNumber.data, '${secondTopic.id}');
    expect(
      secondNumber.style,
      tokens.lessonNumberStyle.copyWith(color: scheme.onSecondaryContainer),
      reason: '$reasonPrefix ${section.label} second lesson number style',
    );
    final Text secondTitle = texts[textIndex++];
    expect(secondTitle.data, secondTopic.title);
    expect(
      secondTitle.style,
      same(tokens.bodyStyle),
      reason: '$reasonPrefix ${section.label} second topic title style',
    );
    final Rect secondTitleRect = tester.getRect(find.text(secondTopic.title));

    expect(
      titleRect.top - math.max(headingRect.bottom, iconRect.bottom),
      closeTo(
        DrivingCoachSpacing.headingToTopicsGap +
            DrivingCoachSpacing.topicRowVerticalPadding +
            1,
        0.01,
      ),
      reason: '$reasonPrefix ${section.label} heading-to-topics gap',
    );
    expect(
      titleRect.left - numberRect.right,
      closeTo(DrivingCoachSpacing.lessonNumberGap, 0.01),
      reason: '$reasonPrefix ${section.label} lesson number gap',
    );
    expect(
      secondTitleRect.top - titleRect.bottom,
      closeTo(DrivingCoachSpacing.topicRowVerticalPadding * 2 + 1, 0.01),
      reason: '$reasonPrefix ${section.label} topic row padding',
    );

    for (final _PinnedTopic topic in section.topics.skip(2)) {
      final Text number = texts[textIndex++];
      expect(number.data, '${topic.id}');
      expect(
        number.style,
        tokens.lessonNumberStyle.copyWith(color: scheme.onSecondaryContainer),
        reason: '$reasonPrefix ${section.label} number style',
      );
      final Text title = texts[textIndex++];
      expect(title.data, topic.title);
      expect(
        title.style,
        same(tokens.bodyStyle),
        reason: '$reasonPrefix ${section.label} title style',
      );
    }
  }
  expect(textIndex, 87);
}

void _expectViewportGeometry(
  WidgetTester tester,
  List<_PinnedSection> sections,
  double width, {
  required String reasonPrefix,
}) {
  final Finder listFinder = find.byType(ListView);
  expect(listFinder, findsOneWidget, reason: '$reasonPrefix single ListView');
  expect(
    find.descendant(of: listFinder, matching: find.byType(Scrollable)),
    findsOneWidget,
    reason: '$reasonPrefix single vertical scrollable',
  );
  expect(
    find.byType(Card),
    findsNWidgets(5),
    reason: '$reasonPrefix five cards',
  );

  final ListView listView = tester.widget<ListView>(listFinder);
  expect(
    listView.scrollDirection,
    Axis.vertical,
    reason: '$reasonPrefix vertical only',
  );
  final bool wide = width >= DrivingCoachSpacing.wideLayoutBreakpoint;
  final double gutter = wide
      ? DrivingCoachSpacing.wideGutter
      : DrivingCoachSpacing.narrowGutter;
  expect(
    listView.padding,
    EdgeInsets.fromLTRB(
      gutter,
      DrivingCoachSpacing.pageVerticalPadding,
      gutter,
      DrivingCoachSpacing.pageVerticalPadding,
    ),
    reason: '$reasonPrefix scroll padding',
  );

  final Rect listRect = tester.getRect(listFinder);
  final double expectedListWidth = math.min(
    width,
    DrivingCoachSpacing.catalogContentMaxWidth,
  );
  expect(
    listRect.width,
    closeTo(expectedListWidth, 0.01),
    reason: '$reasonPrefix scroll area max width',
  );
  expect(
    listRect.center.dx,
    closeTo(width / 2, 0.01),
    reason: '$reasonPrefix centred scroll area',
  );

  final double contentLeft = listRect.left + gutter;
  final double contentWidth = listRect.width - gutter * 2;
  final Finder noticeFinder = _noticeFinder();
  expect(
    noticeFinder,
    findsOneWidget,
    reason: '$reasonPrefix sample availability notice',
  );
  final Rect noticeRect = tester.getRect(noticeFinder);
  expect(
    noticeRect.top - listRect.top,
    closeTo(DrivingCoachSpacing.pageVerticalPadding, 0.01),
    reason: '$reasonPrefix top page padding',
  );
  expect(
    noticeRect.left,
    closeTo(contentLeft, 0.01),
    reason: '$reasonPrefix notice left',
  );
  expect(
    noticeRect.width,
    closeTo(contentWidth, 0.01),
    reason: '$reasonPrefix notice width',
  );
  expect(
    noticeRect.right,
    lessThanOrEqualTo(width + 0.01),
    reason: '$reasonPrefix notice within viewport',
  );
  final List<Rect> cards = <Rect>[
    for (final _PinnedSection section in sections)
      _cardRect(tester, section.label),
  ];
  expect(
    cards.first.top,
    closeTo(noticeRect.bottom + DrivingCoachSpacing.cardGap, 0.01),
    reason: '$reasonPrefix first card follows notice',
  );

  for (final Rect card in cards) {
    expect(card.left, greaterThanOrEqualTo(0));
    expect(card.right, lessThanOrEqualTo(width + 0.01));
  }

  if (!wide) {
    for (var i = 0; i < cards.length; i++) {
      final Rect card = cards[i];
      expect(
        card.left,
        closeTo(contentLeft, 0.01),
        reason: '$reasonPrefix narrow card $i left',
      );
      expect(
        card.width,
        closeTo(contentWidth, 0.01),
        reason: '$reasonPrefix narrow card $i width',
      );
      if (i > 0) {
        expect(
          card.top,
          closeTo(cards[i - 1].bottom + DrivingCoachSpacing.cardGap, 0.01),
          reason: '$reasonPrefix narrow card $i gap',
        );
      }
    }
  } else {
    final double trackWidth = (contentWidth - DrivingCoachSpacing.cardGap) / 2;
    for (final int rowStart in const <int>[0, 2]) {
      final Rect first = cards[rowStart];
      final Rect second = cards[rowStart + 1];
      final double expectedTop = rowStart == 0
          ? noticeRect.bottom + DrivingCoachSpacing.cardGap
          : math.max(cards[rowStart - 2].bottom, cards[rowStart - 1].bottom) +
                DrivingCoachSpacing.cardGap;
      expect(
        first.top,
        closeTo(expectedTop, 0.01),
        reason: '$reasonPrefix wide row $rowStart top',
      );
      expect(
        second.top,
        closeTo(first.top, 0.01),
        reason: '$reasonPrefix wide row $rowStart top alignment',
      );
      expect(
        first.left,
        closeTo(contentLeft, 0.01),
        reason: '$reasonPrefix wide row $rowStart first left',
      );
      expect(
        first.width,
        closeTo(trackWidth, 0.01),
        reason: '$reasonPrefix wide row $rowStart first width',
      );
      expect(
        second.left,
        closeTo(first.right + DrivingCoachSpacing.cardGap, 0.01),
        reason: '$reasonPrefix wide row $rowStart second left',
      );
      expect(
        second.width,
        closeTo(trackWidth, 0.01),
        reason: '$reasonPrefix wide row $rowStart second width',
      );
      final Row row = tester.widget<Row>(
        find.ancestor(
          of: _cardFinder(sections[rowStart].label),
          matching: find.byType(Row),
        ),
      );
      expect(
        row.crossAxisAlignment,
        CrossAxisAlignment.stretch,
        reason: '$reasonPrefix wide row $rowStart equal height mode',
      );
      expect(row.children.whereType<Expanded>(), hasLength(2));
      expect(
        second.height,
        closeTo(first.height, 0.01),
        reason: '$reasonPrefix wide row $rowStart equal card heights',
      );
    }

    final Rect lastCard = cards[4];
    final double row2Bottom = math.max(cards[2].bottom, cards[3].bottom);
    expect(
      lastCard.top,
      closeTo(row2Bottom + DrivingCoachSpacing.cardGap, 0.01),
      reason: '$reasonPrefix wide last row top',
    );
    expect(
      lastCard.left,
      closeTo(contentLeft, 0.01),
      reason: '$reasonPrefix wide last card left',
    );
    expect(
      lastCard.width,
      closeTo(contentWidth, 0.01),
      reason: '$reasonPrefix wide last card spans row',
    );
  }
}

void _expectAllRenderedTextIsContained(
  WidgetTester tester,
  double width, {
  required String reasonPrefix,
}) {
  final Finder richTextFinder = find.descendant(
    of: find.descendant(of: find.byType(ListView), matching: find.byType(Text)),
    matching: find.byType(RichText),
  );
  expect(
    richTextFinder,
    findsNWidgets(87),
    reason: '$reasonPrefix 87 rendered text paragraphs',
  );
  final List<RenderParagraph> paragraphs = tester
      .renderObjectList<RenderParagraph>(richTextFinder)
      .toList();
  expect(paragraphs, hasLength(87));
  for (var i = 0; i < paragraphs.length; i++) {
    expect(
      paragraphs[i].didExceedMaxLines,
      isFalse,
      reason: '$reasonPrefix paragraph $i not truncated',
    );
    final Rect rect = tester.getRect(richTextFinder.at(i));
    expect(
      rect.left,
      greaterThanOrEqualTo(0),
      reason: '$reasonPrefix paragraph $i left within viewport',
    );
    expect(
      rect.right,
      lessThanOrEqualTo(width + 0.01),
      reason: '$reasonPrefix paragraph $i right within viewport',
    );
  }
}

Future<void> _expectReachable(
  WidgetTester tester,
  List<_PinnedSection> sections,
  double width, {
  required String reasonPrefix,
}) async {
  final Finder scrollable = _scrollableFinder();
  final ScrollableState scrollableState = tester.state<ScrollableState>(
    scrollable,
  );
  expect(
    scrollableState.position.maxScrollExtent,
    greaterThan(0),
    reason: '$reasonPrefix scrollable content',
  );

  final _PinnedTopic lesson26 = sections[3].topics[3];
  final Finder lesson26Title = find.text(lesson26.title);
  await tester.scrollUntilVisible(
    lesson26Title,
    300,
    scrollable: scrollable,
    maxScrolls: 120,
  );
  await tester.pumpAndSettle();
  expect(lesson26Title, findsOneWidget);
  _expectUntruncated(tester, lesson26Title);
  final Rect lesson26TitleRect = tester.getRect(lesson26Title);
  expect(lesson26TitleRect.left, greaterThanOrEqualTo(0));
  expect(lesson26TitleRect.right, lessThanOrEqualTo(width + 0.01));

  final _PinnedTopic lastTopic = sections.last.topics.last;
  final Finder lastTitle = find.text(lastTopic.title);
  final Finder lastNumber = find.text('${lastTopic.id}');
  await tester.scrollUntilVisible(
    lastTitle,
    300,
    scrollable: scrollable,
    maxScrolls: 120,
  );
  await tester.pumpAndSettle();
  expect(lastTitle, findsOneWidget);
  expect(lastNumber, findsOneWidget);
  _expectUntruncated(tester, lastTitle);
  _expectUntruncated(tester, lastNumber);

  final Rect lastTitleRect = tester.getRect(lastTitle);
  final Rect lastNumberRect = tester.getRect(lastNumber);
  expect(
    lastTitleRect.left,
    greaterThanOrEqualTo(0),
    reason: '$reasonPrefix last title rect $lastTitleRect',
  );
  expect(
    lastTitleRect.right,
    lessThanOrEqualTo(width + 0.01),
    reason: '$reasonPrefix last title rect $lastTitleRect',
  );
  expect(
    lastTitleRect.top,
    greaterThanOrEqualTo(0),
    reason: '$reasonPrefix last title rect $lastTitleRect',
  );
  expect(
    lastTitleRect.top,
    lessThan(480),
    reason: '$reasonPrefix last title rect $lastTitleRect',
  );
  expect(
    lastNumberRect.top,
    greaterThanOrEqualTo(0),
    reason: '$reasonPrefix last number rect $lastNumberRect',
  );
  expect(
    lastNumberRect.bottom,
    lessThanOrEqualTo(480 + 0.01),
    reason: '$reasonPrefix last number rect $lastNumberRect',
  );

  scrollableState.position.jumpTo(scrollableState.position.maxScrollExtent);
  await tester.pumpAndSettle();
  final Rect lastTitleTailRect = tester.getRect(lastTitle);
  expect(
    lastTitleTailRect.bottom,
    lessThanOrEqualTo(480 + 0.01),
    reason: '$reasonPrefix last title tail rect $lastTitleTailRect',
  );
  expect(
    lastTitleTailRect.bottom,
    greaterThan(0),
    reason: '$reasonPrefix last title tail rect $lastTitleTailRect',
  );
  expect(
    lastTitleTailRect.left,
    greaterThanOrEqualTo(0),
    reason: '$reasonPrefix last title tail rect $lastTitleTailRect',
  );
  expect(
    lastTitleTailRect.right,
    lessThanOrEqualTo(width + 0.01),
    reason: '$reasonPrefix last title tail rect $lastTitleTailRect',
  );

  final double gutter = width >= DrivingCoachSpacing.wideLayoutBreakpoint
      ? DrivingCoachSpacing.wideGutter
      : DrivingCoachSpacing.narrowGutter;
  final Rect listRect = tester.getRect(find.byType(ListView));
  final Rect lastCardRect = tester.getRect(
    find.ancestor(of: lastTitle, matching: find.byType(Card)),
  );
  expect(
    lastCardRect.left,
    closeTo(listRect.left + gutter, 0.01),
    reason: '$reasonPrefix last card left',
  );
  expect(
    lastCardRect.width,
    closeTo(listRect.width - gutter * 2, 0.01),
    reason: '$reasonPrefix last card full-width row',
  );
  expect(tester.takeException(), isNull);
}

void main() {
  late String assetText;
  late List<_PinnedSection> sections;

  setUpAll(() async {
    rootBundle.evict(syllabusCatalogAssetPath);
    assetText = await readSyllabusCatalogAsset();
    rootBundle.evict(syllabusCatalogAssetPath);
    // F004 permits only this editorial correction to the pinned titles.
    sections = _readPinnedBaseline().map((section) {
      return _PinnedSection(
        label: section.label,
        heading: section.heading,
        topics: section.topics.map((topic) {
          return topic.id == 6
              ? (
                  id: topic.id,
                  title:
                      'Conducción económica y circunstancias del medio ambiente',
                )
              : topic;
        }).toList(),
      );
    }).toList();
  });

  test('pinned F001 baseline records URL, date and key lessons', () {
    expect(sections, hasLength(5));
    final List<_PinnedTopic> topics = sections
        .expand((_PinnedSection section) => section.topics)
        .toList();
    expect(topics, hasLength(38));
    expect(
      topics.map((_PinnedTopic topic) => topic.id),
      orderedEquals(List<int>.generate(38, (int index) => index + 1)),
    );
    expect(
      _readPinnedBaseline()[0].topics[5].title,
      'Conducción, económica y circunstancias del medio ambiente',
    );
    expect(
      sections[0].topics[5].title,
      'Conducción económica y circunstancias del medio ambiente',
    );
    expect(
      sections[1].topics[1].title,
      'Señales verticales de tráfico - Actualizado en 2026',
    );
    expect(
      sections[3].topics[3].title,
      'Maniobras de incorporación a la circulación y desplazamientos '
      'laterales',
    );
  });

  for (final _ThemeCase themeCase in _themeCases) {
    testWidgets(
      '${themeCase.name} responsive cards match layout and pinned baseline '
      'at 320, 799, 800 and 1400',
      (WidgetTester tester) async {
        for (final double width in _responsiveWidths) {
          final String reasonPrefix = '${themeCase.name} width $width';
          await _pumpCatalog(
            tester,
            themeCase: themeCase,
            viewport: Size(width, 10000),
            assetText: assetText,
          );

          expect(
            Theme.of(tester.element(find.byType(ListView))).colorScheme,
            themeCase.theme.colorScheme,
            reason: '$reasonPrefix active theme',
          );
          _expectViewportGeometry(
            tester,
            sections,
            width,
            reasonPrefix: reasonPrefix,
          );
          _expectApprovedCardSpacingAndShape(
            tester,
            themeCase,
            sections,
            reasonPrefix: reasonPrefix,
          );

          final List<Text> renderedTexts = tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Text),
                ),
              )
              .toList();
          expect(
            renderedTexts.map((Text text) => text.data),
            orderedEquals(_pinnedTextsWithNotice(sections)),
            reason: '$reasonPrefix pinned labels, headings, IDs and titles',
          );
          _expectAllRenderedTextIsContained(
            tester,
            width,
            reasonPrefix: reasonPrefix,
          );
          _expectNoActionWidgetsInList(tester, reasonPrefix: reasonPrefix);
          _expectSemantics(tester, sections, reasonPrefix: reasonPrefix);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '${themeCase.name} cards remain readable, grouped and reachable at '
      '320, 799, 800 and 1400 including 200% text scale',
      (WidgetTester tester) async {
        for (final double textScaleFactor in const <double>[1, 2]) {
          for (final double width in _responsiveWidths) {
            final String reasonPrefix =
                '${themeCase.name} width $width scale $textScaleFactor';
            await _pumpCatalog(
              tester,
              themeCase: themeCase,
              viewport: Size(width, 480),
              assetText: assetText,
              textScaleFactor: textScaleFactor,
            );

            final BuildContext context = tester.element(find.byType(ListView));
            expect(
              MediaQuery.textScalerOf(context).scale(100),
              closeTo(100 * textScaleFactor, 0.01),
              reason: '$reasonPrefix applied text scale',
            );
            final bool wide = width >= DrivingCoachSpacing.wideLayoutBreakpoint;
            final double gutter = wide
                ? DrivingCoachSpacing.wideGutter
                : DrivingCoachSpacing.narrowGutter;
            final ListView listView = tester.widget<ListView>(
              find.byType(ListView),
            );
            expect(
              listView.padding,
              EdgeInsets.fromLTRB(
                gutter,
                DrivingCoachSpacing.pageVerticalPadding,
                gutter,
                DrivingCoachSpacing.pageVerticalPadding,
              ),
              reason: '$reasonPrefix scroll padding',
            );
            final Rect listRect = tester.getRect(find.byType(ListView));
            expect(
              listRect.width,
              closeTo(
                math.min(width, DrivingCoachSpacing.catalogContentMaxWidth),
                0.01,
              ),
              reason: '$reasonPrefix scroll width',
            );

            await _expectReachable(
              tester,
              sections,
              width,
              reasonPrefix: reasonPrefix,
            );
          }
        }
      },
    );

    testWidgets(
      '${themeCase.name} cards keep section-first semantics and untruncated '
      'text at 200% text scale',
      (WidgetTester tester) async {
        for (final double width in const <double>[799, 1400]) {
          final String reasonPrefix = '${themeCase.name} 200% width $width';
          await _pumpCatalog(
            tester,
            themeCase: themeCase,
            viewport: Size(width, 20000),
            assetText: assetText,
            textScaleFactor: 2,
          );
          expect(find.byType(Card), findsNWidgets(5));
          final List<Text> renderedTexts = tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Text),
                ),
              )
              .toList();
          expect(
            renderedTexts.map((Text text) => text.data),
            orderedEquals(_pinnedTextsWithNotice(sections)),
            reason: '$reasonPrefix pinned text',
          );
          _expectAllRenderedTextIsContained(
            tester,
            width,
            reasonPrefix: reasonPrefix,
          );
          _expectSemantics(tester, sections, reasonPrefix: reasonPrefix);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '${themeCase.name} live wide to narrow to wide reflow preserves route, '
      'state, controller and load',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1400, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var readCount = 0;
        await tester.pumpWidget(
          DrivingCoachApp(
            initialThemeMode: themeCase.mode,
            writeThemeMode: (_) async {},
            readAsset: () async {
              readCount++;
              return assetText;
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Temario'));
        await tester.pumpAndSettle();

        expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
        final State catalogState = tester.state(
          find.byType(SyllabusCatalogScreen),
        );
        final NavigatorState navigatorState = tester.state<NavigatorState>(
          find.byType(Navigator),
        );
        final ScrollController? controller = tester
            .widget<ListView>(find.byType(ListView))
            .controller;
        expect(controller, isNotNull);
        final ScrollableState scrollableState = tester.state<ScrollableState>(
          _scrollableFinder(),
        );
        expect(readCount, 1);
        expect(
          Theme.of(tester.element(find.byType(SyllabusCatalogScreen)))
              .colorScheme,
          themeCase.theme.colorScheme,
        );

        void expectReflowState() {
          expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
          expect(
            tester.state(find.byType(SyllabusCatalogScreen)),
            same(catalogState),
          );
          expect(
            tester.state<NavigatorState>(find.byType(Navigator)),
            same(navigatorState),
          );
          expect(readCount, 1);
          expect(
            tester.widget<ListView>(find.byType(ListView)).controller,
            same(controller),
          );
          expect(
            tester.state<ScrollableState>(_scrollableFinder()),
            same(scrollableState),
          );
        }

        _expectViewportGeometry(
          tester,
          sections,
          1400,
          reasonPrefix: '${themeCase.name} initial wide',
        );
        expectReflowState();

        tester.view.physicalSize = const Size(799, 2400);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _expectViewportGeometry(
          tester,
          sections,
          799,
          reasonPrefix: '${themeCase.name} reflowed narrow',
        );
        expectReflowState();

        tester.view.physicalSize = const Size(1400, 2400);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _expectViewportGeometry(
          tester,
          sections,
          1400,
          reasonPrefix: '${themeCase.name} reflowed wide again',
        );
        expectReflowState();
      },
    );

    testWidgets('${themeCase.name} catalog scrolls with keyboard and pointer', (
      WidgetTester tester,
    ) async {
      await _pumpCatalog(
        tester,
        themeCase: themeCase,
        viewport: const Size(800, 420),
        assetText: assetText,
      );
      final ScrollableState scrollableState = tester.state<ScrollableState>(
        _scrollableFinder(),
      );
      expect(scrollableState.position.pixels, 0);
      expect(scrollableState.position.maxScrollExtent, greaterThan(0));

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      final double afterKeyboard = scrollableState.position.pixels;
      expect(afterKeyboard, greaterThan(0));

      final TestPointer pointer = TestPointer(1, PointerDeviceKind.mouse);
      pointer.hover(tester.getCenter(find.byType(ListView)));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 240)));
      await tester.pumpAndSettle();
      final double afterPointerWheel = scrollableState.position.pixels;
      expect(afterPointerWheel, greaterThan(afterKeyboard));

      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(scrollableState.position.pixels, lessThan(afterPointerWheel));
      expect(tester.takeException(), isNull);
    });
  }
}
