# F001 — Syllabus Catalog: Design

**Status:** Proposed for human approval.  
**Approved input:** [requirements.md](requirements.md) at `bb5699e7f3dc553fc015bbb9c31179c73786b089`.

## Solution

Create a Windows-only Flutter project under `app/`. Start at a Material home screen with one feature action, `Temario`. Use Flutter's built-in `Navigator` to open a catalog screen; ordinary back navigation remains available. The catalog reads one packaged JSON asset when opened and keeps the result only in memory for that visit. No backend, network client, storage service, routing package or state management package is needed.

| Component | Responsibility | Requirements / acceptance |
|---|---|---|
| App and home | Start on the home screen and provide the single syllabus action. | F001-FR-01, F001-FR-02, F001-NFR-01, F001-NFR-02 / F001-AC-01, F001-AC-02 |
| Catalog data loader | Read the packaged UTF-8 asset; decode and validate the whole document before returning any catalog data. | F001-FR-03, F001-FR-04, F001-FR-06, F001-NFR-01, F001-NFR-03 / F001-AC-02, F001-AC-03, F001-AC-05 |
| Catalog screen | Start the load once per screen visit, not on rebuilds. On success, render the five groups in one scrollable list with read-only numbered titles. Let text wrap, with no row-height assumption, line cap or ellipsis. On load failure, show only a short message such as `No se pudo cargar el temario.` in the catalog body; no rows, fallback data or recovery controls. | F001-FR-04, F001-FR-05, F001-FR-06 / F001-AC-03–05 |
| Catalog asset and approved specification | The asset supplies the runtime labels and order. The pinned specification supplies the independent reference, source URL and baseline date. | F001-FR-03, F001-FR-04, F001-NFR-03, F001-NFR-04 / F001-AC-02, F001-AC-03 |

## Data and interface

- The JSON root is an object containing an ordered `sections` array. Each section contains `label` (e.g. `SECCIÓN 1`), `heading` (the accompanying source heading) and an ordered `topics` array. A topic contains integer `id` and string `title`. Preserve source capitalization, accents, punctuation and word spacing; do not generate identifiers from row positions or sort the content.
- Use simple immutable section and topic values. One asynchronous loader accepts a `Future<String> Function()` to read the asset text and returns a complete ordered list of sections or fails. The production reader uses Flutter's `rootBundle.loadString` for the one registered asset. Tests can supply text or a read failure to the same loader. Keep JSON parsing and validation independent of widgets; no repository interface or dependency injection framework.
- Reject read errors, missing or malformed documents, wrong container or field types, and blank or missing required labels and titles. Require five sections and the ordered lesson ID ranges `1–8`, `9–15`, `16–22`, `23–29`, `30–38` in their respective groups. This rejects missing, duplicate, reordered and out-of-range IDs, extra rows, and subsets. Validate the entire document before rendering, including defects in the last section.
- Runtime validation checks data structure and completeness, not exact wording against a second copy of the index. Verify heading and title fidelity against the pinned specification before release. This keeps the asset as the only runtime source and avoids a live source check or redundant title table in application code.

## Files to create or modify during implementation

| Path | Purpose |
|---|---|
| `app/` Flutter scaffold, including `app/windows/` | Windows desktop runner and standard project configuration. Replace or remove the generated counter demo and its test. |
| `app/pubspec.yaml`, `app/assets/syllabus_catalog.json` | Register and package the single catalog asset. |
| `app/lib/main.dart` | App entry point, home screen and catalog navigation. |
| `app/lib/syllabus_catalog.dart` | Value types, loader and validation. |
| `app/lib/syllabus_catalog_screen.dart` | Catalog loading, list and error presentation. |
| `app/test/syllabus_catalog_test.dart`, `app/test/syllabus_catalog_widget_test.dart` | Loader and asset checks; navigation, rendering and error state tests. |

## Verification strategy

**Automated:** Run Flutter analysis and Flutter Test from `app/`. Verify the loader accepts the real asset and the widget test opens the catalog from home using the registered asset. Collect all rendered section headings and topic rows in order (scroll as needed) and compare them to the parsed asset; check that a long title such as lesson 26 can wrap and that lesson 38 is reachable in a constrained viewport. Check exact source fidelity separately: compare **every** asset section label, heading and numbered title against the pinned tables, including lessons 6 and 10; record the source URL/date and comparison result. A test comparing widgets against the asset alone would not detect a mistranscription.

**Invalid data (F001-AC-05):** Use the valid asset as the base for mutations so each case isolates a defect. Pass each through the production loader and catalog screen using the test reader. Assert a load failure and visible short error, with no catalog headings or rows and no recovery controls. Keep the missing and unreadable cases separate even if Flutter surfaces them as similar errors.

| Case | Test input |
|---|---|
| Missing asset | Reader backed by a test bundle with no entry for the registered asset path. |
| Unreadable asset | Reader fails with a simulated read error for an existing entry; no JSON reaches the parser. |
| Malformed JSON | Truncate valid JSON so that it cannot be decoded. |
| Empty JSON | Supply empty text and, separately, a decoded empty catalog (empty sections array). |
| Missing identifier | Remove `id` from one topic. |
| Missing title | Remove `title` from one topic; separately test a whitespace-only title. |
| Duplicate identifier | Replace one ID with an adjacent topic's ID while preserving the number of records. |
| Incorrect count / valid subset | Remove the last lesson, leaving 37 otherwise valid topics in order. Verify no earlier group is displayed as a complete catalog. |

**Real Windows acceptance:** Use the Flutter and Dart versions specified in the [technical overview](../../docs/technical-overview.md) (Flutter 3.47.7 and Dart 3.13.5) on Windows with Visual Studio's Desktop development with C++ workload and a Windows SDK. Check Windows desktop tooling in `flutter doctor -v`, confirm the SDK versions and a Windows target, then build the Windows app from `app/`. Tool installation and build dependency downloads may be done online; they are not app runtime dependencies. Keep the executable and its supporting files together.

The human developer may perform this smoke test manually using an existing Windows profile where DrivingCoach has never been launched and no catalog cache exists; a clean profile or VM is not required. Disable network access **before** the first launch of the built app and keep it disabled throughout the smoke test, including the relaunch. Verify the home, open the catalog, and shrink the window so not all rows are visible. Scroll through the groups to lesson 38 and check full titles (including lesson 26), then close and relaunch offline and confirm identifiers are unchanged. Record the Windows/toolchain versions, build and test results, offline conditions and observed results. These are planned checks, not results from spec authoring; simulated asset failures and widget tests do not substitute for the real Windows launch. Report any unavailable prerequisite or unrun check rather than marking it passed.

## Scope and trade-offs

A flat scrolling view with section headings is sufficient for 38 read-only rows. The design has no theory or section detail views, quizzes, study workflows, progress, search, filtering, editing, synchronization, automatic updates, AI, or non-Windows runner. Returning from the catalog is ordinary navigation, not a recovery workflow.
