# F001 — Syllabus Catalog: Tasks

**Status:** Proposed for human approval; no implementation or verification has been performed.  
**References:** [Approved requirements](requirements.md) at `bb5699e7f3dc553fc015bbb9c31179c73786b089`; [proposed design](design.md).

Start only after human approval of the design and task plan. For each task, record the verification result and any gap; leave unchecked if its verification cannot be completed.

- [x] **F001-T01 — Establish the Windows Flutter project.** Create the Windows-only scaffold under `app/`.  
  **Depends on:** none. **Trace:** F001-NFR-01 / F001-AC-01 (project setup).  
  **Verify:** Confirm the project location and Windows runner, check the documented Flutter/Dart versions and Windows tooling with `flutter doctor -v` and a Windows target check, then build the scaffold for Windows. Record tool versions and any blocking prerequisite. This task does not verify the feature launch.

- [x] **F001-T02 — Package the approved index.** Transcribe the five section labels and headings plus the 38 topics into the UTF-8 JSON asset and register it in `pubspec.yaml`.  
  **Depends on:** F001-T01. **Trace:** F001-FR-03, F001-FR-04, F001-NFR-03, F001-NFR-04 / F001-AC-02, F001-AC-03 (data and provenance).  
  **Verify:** Check the asset declaration resolves to the local file. Compare each section label, heading, lesson number and title in the asset directly with the pinned 2026-12-23 tables: five groups in order, ranges 1–8, 9–15, 16–22, 23–29 and 30–38, with exact text including lesson 6's comma and lesson 10's dated suffix. Confirm the URL and date are present in the spec. Record the ordered comparison result; do not treat the live page or the asset itself as the expected baseline.

- [x] **F001-T03 — Load and validate the whole catalog.** Implement the data values, asset read boundary and JSON validation independently of widgets.  
  **Depends on:** F001-T02. **Trace:** F001-FR-03, F001-FR-04, F001-FR-06, F001-NFR-03 / F001-AC-02, F001-AC-03, F001-AC-05 (data behavior).  
  **Verify:** Loader tests accept the supplied asset in order and reject every case in the design's invalid-data matrix: missing, unreadable, malformed, empty, missing ID, missing or blank title, duplicate ID, and wrong count including the valid 37-topic subset. Assert failures return no partial list. Run the loader tests.

- [x] **F001-T04 — Connect home and render the read-only catalog.** Replace the scaffold demo with home and its single syllabus action. Open the catalog, load the registered asset once per visit, and render grouped, numbered, wrapping rows in a scrollable view.  
  **Depends on:** F001-T03. **Trace:** F001-FR-01–05, F001-NFR-01–03 / F001-AC-01–04 (widget coverage; real Windows check in F001-T06).  
  **Verify:** Replace the demo test. Widget tests assert home appears first with only the syllabus feature action and no placeholders; activating it loads the real registered asset and shows all five groups and 38 matching rows in order. In a constrained viewport verify a long title wraps without truncation and the last row is reachable. Review the asset-to-view wiring for no network fetch or hardcoded catalog rows.

- [x] **F001-T05 — Verify user-visible load failures.** Connect the loader failure to the short catalog error state and add widget coverage for defective data.  
  **Depends on:** F001-T03, F001-T04. **Trace:** F001-FR-06 / F001-AC-05.  
  **Verify:** Open the catalog with each input in the design's invalid-data matrix through the same loading path as production, substituting only the reader. For each, assert the short message is visible, no fabricated or partial catalog rows appear and there are no recovery controls. Run the widget tests and record the per-case result.

- [x] **F001-T06 — Verify the built app on Windows.** Run analysis and the full Flutter test suite, build the feature, and perform the real Windows smoke test in the design.  
  **Depends on:** F001-T01–05. **Trace:** F001-FR-01–06, F001-NFR-01–04 / F001-AC-01–05 (collect all evidence; real app for F001-AC-01–04, controlled fault tests for F001-AC-05).  
  **Verify:** The human developer may run the smoke test manually on an existing Windows profile where DrivingCoach has never been launched and no catalog cache exists; a clean profile or VM is not required. Disable network access before the built app's first launch and keep it disabled throughout the smoke test, including the relaunch. Confirm the minimalist home opens, select the catalog, scroll through the five sections to lesson 38 in a window that cannot show all rows, and check full titles including lesson 26. Close and relaunch while still offline; verify the lesson IDs are unchanged. Include the pinned-source comparison and invalid-case test results in the verification record, along with Windows/toolchain versions, build/test results and offline conditions. Any unavailable environment or unrun check remains a verification gap. Submit the evidence for independent review and human acceptance; do not treat the task plan as approval.

Do not add behavior outside the approved catalog scope. In particular, no study content or flows, progress, AI, search, editing, updates, or other platform support.
