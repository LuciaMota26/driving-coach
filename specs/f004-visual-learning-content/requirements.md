# F004 - Visual Learning Content

**Objective:** Turn the sample from F003 into a reusable, visually engaging offline study area covering the 38 existing syllabus topics.

## Requirements and acceptance

| ID | EARS requirement | Acceptance check |
|---|---|---|
| F004-FR-01 | When the learner selects any of the 38 catalog topics, DrivingCoach shall open the matching study content. | All 38 numbered topics and their order remain unchanged, except for the human-approved editorial correction to topic 6 (see below); each opens its own content. No sample-only notice or placeholder content in the completed feature. Back returns to the same catalog visit. |
| F004-FR-02 | When a topic opens, DrivingCoach shall show a brief overview and a navigable list of its subsections; selecting one shall show its concepts and explanations. | The sidebar marks the active overview/section and remains usable with long lists. At narrow widths it becomes a compact section selector; all content remains readable and vertically scrollable. Mouse and keyboard navigation work. |
| F004-FR-03 | While viewing study content, DrivingCoach shall present concise original Spanish explanations, key facts, examples and meaningful visual aids appropriate to the subject. | A fully developed lesson 1 demonstrates the shared visual style, including a labelled diagram; the remaining topics follow the format. Use summaries, diagrams, tables, comparisons and/or key-point cards where useful, not every type everywhere. Label-selectable diagrams may reveal explanations without scoring. |
| F004-FR-04 | When study content is loaded, DrivingCoach shall resolve it from bundled local data with stable topic, section and concept identifiers. | Each catalog ID has valid content; IDs are unique in their scope and remain stable across visits. Invalid or missing content shows a clear error without invented material; navigation and theme controls remain available. No network required. |
| F004-FR-05 | When presenting learning content, DrivingCoach shall provide traceable source references and content review dates. | All topics have source-backed coverage; check regulatory facts, numerical limits and exceptions against applicable BOE/DGT official sources. Use original explanations and illustrations, not commercial course copies. Identify unresolved source or coverage gaps rather than presenting them as verified. |
| F004-FR-06 | While the topic view is open, DrivingCoach shall preserve the existing light/dark/system appearance and minimalist visual identity. | Both themes use the existing palette and shared typography; text and diagrams remain legible on wide and narrow windows. List bullets align with the first line of each item, including wrapped items. Existing navigation, theme persistence and catalog behaviour remain intact. |

**Scope:** All 38 topics, overview plus subsections/concepts, original diagrams and reusable didactic components. Implement and review the appearance of topic 1 first, then extend the shared format in batches following the five catalog groups.

**Out of scope:** AI integration, graded exercises, quizzes, mastery/progress, calendar, remote updates, complex simulations. The earlier product vision's restriction on complex interactive illustrations still applies. F004 replaces F003's lesson-1-only sample constraints; unrelated F001-F003 behaviour is preserved.

## Editorial correction to catalog title

At the learner's request (2026-12-27), lesson 6 is displayed as
«Conducción económica y circunstancias del medio ambiente». This narrowly
supersedes the verbatim punctuation requirement for that title in F001/F002.
The original pinned source baseline remains unchanged for provenance; the
topic ID, order and all other titles are preserved. Apply the corrected title
in the catalog and topic detail view.
