# F002 — Visual Design System: Tasks

**Status:** Evidence-only revision pending human approval. Obtain approval of the revised [design](design.md) and task plan before dependent work. References are to the [F002 requirements](requirements.md) at `14560e968cce30ce127a281cf62cf9f1a975e886` (approval `bb1fba9`) and the [pinned F001 baseline](../f001-syllabus-catalog/requirements.md), with only the approved home preview exception.

T01–T06 retain their original scope, checkboxes and completion evidence through `aeafbac`. They do not attest to the human visual commit `7c42250188050caf2247eae2274718644719961d` or to the final Windows candidate.

1. [x] **F002-T01 — Bundle the two offline font families and notices.**  
   **Depends on:** None.  
   **Trace:** F002-NFR-02, F002-NFR-04 / F002-AC-05; F001-NFR-01 / F001-AC-02.  
   **Work and verification:** Add only the two pinned, unmodified upright TTFs and their matching OFL notices; register both faces and both notices in `app/pubspec.yaml`. Record each source revision, filename, checksum and licence. Verify the files and registrations match, both faces load from the Flutter asset bundle, and the notices are included as bundled assets. Confirm the existing catalog asset registration is unchanged. Record the asset/notice checks; defer native glyph and distribution checks to F002-T08.

2. [x] **F002-T02 — Define the reusable Material 3 themes.**  
   **Depends on:** F002-T01.  
   **Trace:** F002-NFR-01–03 / F002-AC-05.  
   **Work and verification:** Define both schemes, typography roles and shared component/spacing settings from the design. Test exact colours and role assignments in both themes, including app-bar resting/scrolled backgrounds, selected/unselected control state colours, focus indicator, tooltip, spinner and error colours. Recompute the contrast table from the defined values; record ratios and assert the 4.5:1 text and 3:1 required non-text minima for the proposed roles (including large titles checked conservatively at 4.5:1). Mark this as token-level evidence, not proof of final state rendering.

3. [x] **F002-T03 — Implement and test the single-value theme store.**  
   **Depends on:** None; may proceed independently of F002-T01–02.  
   **Trace:** F002-FR-03–04, F002-NFR-04 / F002-AC-02.  
   **Work and verification:** Use the dedicated Windows user-data file and the exact three tokens; write via flushed same-directory temporary file and replace without deleting the prior value first. With temporary test storage, verify a fresh reader restores each valid token, missing storage defaults to `System`, and empty/unknown tokens, invalid UTF-8, unavailable directory and simulated read errors also yield `System` without startup writes. Verify explicit selection replaces bad data when writable; simulate a failed replacement with an existing valid token and check that failure is reported and the prior token remains. Check no persistent fields other than the mode, and cleanup of a failed temporary file when possible.

4. [x] **F002-T04 — Wire theme lifecycle and both app-bar utilities.**  
   **Depends on:** F002-T02, F002-T03.  
   **Trace:** F002-FR-01–04, F002-NFR-01–04 / F002-AC-01–02, F002-AC-05; F001-FR-01–02, F001-NFR-02 / F001-AC-01–02.  
   **Work and verification:** Initialise the app root with the stored mode, use Flutter's platform brightness in `System`, apply/persist selections from both app bars, and restyle home without adding feature actions. Widget-test launch on home, `Temario` as the sole feature action, catalog/back, option and selected semantics on both pages, and route retention. With simulated platform brightness changes, confirm `System` follows them and both overrides ignore them; returning to `System` uses current brightness. Check mouse/keyboard menu activation, focus, selection and dismissal; verify save ordering under rapid selections, continued usability after a failed save, a subsequent successful save and normal exit with a pending save through a controlled callback. Native exit and Windows settings behaviour are still to be checked in F002-T07.

5. [x] **F002-T05 — Render responsive, read-only syllabus cards.**  
   **Depends on:** F002-T04.  
   **Trace:** F002-FR-05–07, F002-NFR-01–03 / F002-AC-03, F002-AC-05; F001-FR-04–05, F001-NFR-03–04 / F001-AC-03–04.  
   **Work and verification:** Apply approved-in-design typography and spacing; render five rounded cards in one vertical scroll area without editing the data or loader. Widget-test both themes at 320, 799, 800 and a wider logical viewport, including live wide → narrow → wide and a 200% text-scale case. Verify the last card spans the wide row, topic order and semantic reading order are section-first, and all IDs and text remain reachable and untruncated with no horizontal scrolling. Compare all 38 lesson pairs and five labels/headings with the pinned F001 source (including lessons 6, 10 and 26); verify last-lesson reachability and keep the documented source URL/reference date. Inspect that topic rows and cards are not actions and that scrolling works by keyboard and pointer.

6. [x] **F002-T06 — Verify loading, failure and F001 regression coverage.**  
   **Depends on:** F002-T04, F002-T05.  
   **Trace:** F002-FR-01–02, F002-FR-05–07, F002-NFR-03–04 / F002-AC-01, F002-AC-03–04; F001-FR-01–06, F001-NFR-01–04 / F001-AC-01–05.  
   **Work and verification:** With the controlled reader, hold a load pending in each effective appearance, exercise resize and theme changes, then complete the same future and confirm a single read and the original result. Verify back and the utility while loading and after failure; revisit and verify the loader starts once for the new visit. Exercise missing and unreadable asset, malformed and empty JSON (including decoded empty catalog), missing ID/title, blank title, duplicate ID and valid 37-row subset in both appearances. Confirm a short readable failure with no rows, fake/subset catalog or recovery actions. Adapt tests coupled to the former list or button tree without weakening behaviour assertions. Run Flutter analysis and the full Flutter test suite, keep pass/fail output and note any unrun checks. These tests do not substitute for F002-T07–08.

7. [x] **F002-T06A — Verify the visual delta before building the acceptance candidate.**  
   **Depends on:** F002-T06.  
   **Trace:** F002-FR-01–02, F002-FR-05–07, F002-NFR-01–03 / F002-AC-01, F002-AC-03–05; F001-FR-01–06 / F001-AC-01–05 (home preview exception).  
   **Work and verification:** Run the affected home/lifecycle, catalog card, catalog state and visual-style tests against the identified candidate source. Verify the fixed copy, sole actionable `Temario`, pointer/keyboard/semantics distinction from the previews, and both home layout widths. Check catalog equal-height pairs, heading-aligned icons, bold headings, digit-only badges, spacing and non-interactive separators across reflow, including full wrapping text at 320 logical px and increased text scale. Confirm unchanged F001 labels, IDs, titles and reading order; check the shared app bar during a controlled pending and representative error case with no extra read on reflow/theme change. Inspect resolved styles for the three Bodoni home titles, Inter labels and the catalog screen title; report the catalog title font gap if confirmed. Compare the actual widget state mappings with the design's computed pairs, including the `Temario` arrow and focus outline rather than its card edge. Record assertions, test results and open gaps for the Leader; token evidence is not rendered contrast. Do not rerun unrelated font asset, storage or defective-data permutations only because the visual baseline changed.

8. [x] **F002-T07 — Verify real Windows offline startup, appearance and restart.**  
   **Depends on:** F002-T06A.  
   **Trace:** F002-FR-01–04, F002-FR-07, F002-NFR-04 / F002-AC-01–02; F001-FR-01–03, F001-NFR-01–02 / F001-AC-01–02.  
   **Work and verification:** Use the built Windows app with networking disabled before first launch and no saved preference. In both appearances check the home copy and preview behaviour, local catalog and back navigation, live Windows app appearance following in `System`, both overrides against the opposite Windows appearance from both screens and across navigation, and full offline relaunch with each saved option. For saved `System`, change Windows appearance before relaunch; include a normal close immediately after selection.  
   **Completion evidence:** Reuse the human manual Windows PASS on `432d5e0`, recorded in `6525eb8`, for these checks and T08's native resize check. No rerun, per-step logs or new Windows screenshots are required.

9. [x] **F002-T08 — Verify Windows layout, fonts and rendered contrast; collect review evidence.**  
   **Depends on:** F002-T07.  
   **Trace:** F002-FR-02, F002-FR-05–07, F002-NFR-01–04 / F002-AC-03–05; F001-FR-04–06, F001-NFR-01, F001-NFR-03–04 / F001-AC-03–05.  
   **Work and verification:** Reuse T07 for native resize and existing candidate checks for reflow, narrow utility access, layout and pinned content (all five sections and 38 lessons). Reuse the tracked AC-04 pending and defective-data checks cited in `ee86f57`. Review light/dark styling against the references and inspect the four brand values. Reference the verified Windows bundle (both faces and notices) and the existing check that neither family was installed on the verification machine. Use controlled Flutter evidence that the bundled faces load and render on the candidate in the roles required by AC-05: Bodoni Moda for screen titles (including catalog `Temario`), section headings and all three home card titles; Inter for body and other button/navigation labels.

   Cover painted pairs in both themes on home and catalog, including navigation, the theme utility, and loading/error. Reuse existing captures for demonstrated pairs or sample them where adequate; render only remaining gaps identified against AC-05 and `ee86f57`, including any missing text pairs, scrollbar thumb against its painted track or exposed surface, and combined focus/pressed states. Keep a durable, candidate-linked record of screen, appearance, widget/state, painted foreground and adjacent background, ratio, threshold and capture reference or sampling details. Apply 4.5:1 for normal text, 3:1 for WCAG large text and 3:1 for required non-text cues. A passing scratch run is not a contrast assertion result; count only demonstrated measurements, not source tokens, and report any gaps or failures before closing T08.
