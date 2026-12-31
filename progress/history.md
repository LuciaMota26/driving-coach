# Development History

This file records significant development decisions,
completed features and verification results.

## 2026-12-22 — Project initialization

- Initialized the Git repository.
- Connected the repository to GitHub.
- Defined the adaptive SDD workflow.
- Adopted the Spec-Anchored approach.
- Defined agent responsibilities and human approval gates.
- Established the project constitution.

## 2026-12-23 — F001: Syllabus Catalog

- Completed the Windows Flutter app scaffold and offline catalog of 38 Spanish
  theory topics in five sections, loaded from bundled JSON.
- Independent implementation review passed: analysis, all 48 tests, the
  Windows release build, and exact comparison with the pinned syllabus.
  The human developer passed the offline first-launch and relaunch smoke test.
- The human developer approved `1f72d761e754553f87a6a84776bf02753cd01542`.
  Fast-forwarded `main` to that exact commit before recording closure.

## 2026-12-26 — F002: Visual Design System

- Added light and dark Material 3 themes, bundled fonts, a locally remembered
  theme preference, and responsive home and syllabus cards.
- Independent implementation review passed with 114 tracked tests, the human
  Windows acceptance run, and controlled painted contrast evidence.
- The human developer approved `6c2609c18e1f6716cc7e905b98200a4b30e538de`.
  Fast-forwarded `main` to that exact commit before recording closure.

## 2026-12-27 - F003: Topic Detail

- Added an offline Spanish study sample for `Conceptos básicos`; lessons 2–38
  remain static index entries.
- Independent implementation review passed with clean analysis and 137 focused
  tests, using the existing 176-test regression and human Windows smoke PASS.
- Fast-forwarded `main` to the human-approved `6fe4e7b2879f7477a25b74dc91dcae4d9677ebe0`.

## 2026-12-28 - F004: Visual Learning Content

- Completed offline, source-linked study content for all 38 topics, with 253
  concepts and 120 referenced illustrations, reusable section navigation,
  diagrams, tables, examples and responsive light/dark presentation.
- Human developer reviewed content and visual refinements; reported successful
  final Flutter analysis, full regression suite, Windows release build and
  offline Windows acceptance. Agent verified the data and image references.
- Fast-forwarded `main` to the human-approved
  `a68b6db21d6b5b0664b05d986ce52143856a613a`.

## 2026-12-29 - F005: Learning Progress

- Added manual concept-level mastery ratings, offline local JSON persistence,
  and live mastery summaries on home, syllabus and topic detail.
- Human developer reported clean analysis, all 172 regression tests passed,
  a successful Windows release build, and the offline progress smoke test passed.
- Fast-forwarded `main` to the human-approved `4704d078d6ae006e1e5c6751b3dabc664be466bf`.

## 2026-12-29 - F006: Guided Study Session

- Added automatic offline sessions of 15-30 minutes with objective assessment,
  adaptive recall, reinforcement and optional mini simulation, plus 76 seed
  questions covering 38 of the 253 syllabus concepts.
- Added local assessment history, phase transitions, visual feedback, outcome
  charts and expandable review of mistakes and unanswered questions.
- Human reported clean analysis, 206 passing regression tests, successful
  Windows release build and three real sessions. Automated history and planning
  tests supported acceptance without another manual error/restart session;
  final offline status and separate restart sequence were not explicitly confirmed.
- Fast-forwarded `main` to the human-approved `0cc6edb75f18c0976cb36a25f2ccc75d25dab34b`.

## 2026-12-31 - F007: Question Bank and Progressive Difficulty

- Expanded the original offline question bank to 855 questions covering all
  253 concepts across 38 topics, with three internal difficulty levels and
  progressive objective assessment. Preserved all 76 seed question IDs and
  grading semantics.
- Reviewed all 306 Anki Tests notes; admitted 186 (154 corrected or clarified),
  excluded 83 duplicates and deferred 37 unresolved notes. The optional local
  supplement includes 29 supplied images and brings the local total to 1,041.
  The remaining 665 notes were deferred by human-approved scope revision.
  Private assets remain outside Git and the distributable baseline.
- Human reported 216 passing regression tests, successful Windows release
  build, clean analysis and focused tests after test-only import cleanup,
  and a successful 15-minute Windows session. Native offline status and a
  separate native simulation/restart were not explicitly confirmed; automated
  evidence covers simulation, duration, persistence and progressive difficulty.
- Fast-forwarded `main` to the human-approved
  `570e4485a13189c45ff0eadc3fa8fcb93a3928b6`.

## 2026-12-31 - F008: Adaptive Spaced Repetition

- Added deterministic, offline concept-level review intervals of 1, 3, 7,
  14 and 30 days, based on saved unaided answers. Errors reset the schedule
  and require a qualifying later-session recovery. Early or same-session
  successes and aided practice do not postpone due reviews.
- Integrated urgent and overdue priorities with adaptive time allocation,
  balanced new coverage, progressive difficulty and existing phase reservations.
  No storage migration or new learner controls.
- Human reported all 10 schedule tests and focused planner/widget tests
  passing after fixing the explicit priority order, clean analysis, passing
  full regression suite and functional Windows smoke check. Exact regression
  count and build log were not supplied separately.
- Fast-forwarded `main` to the human-approved
  `de6e8d1793697bb9c950ae699caaf8cf2f874733`.
