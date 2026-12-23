# F002 — Visual Design System

**Status:** Draft for human approval (full SDD).

## Context and objectives

Give DrivingCoach a minimalist, elegant Material Design 3 identity that can be reused as the Windows desktop app grows. Apply it only to the existing home and syllabus catalog. The [product vision](../../docs/product-vision.md) calls for limited visual distraction; this feature does not introduce any of its future study features. The [technical overview](../../docs/technical-overview.md) and [constitution](../../docs/constitution.md) still apply.

The regression baseline is the [approved F001 requirements](../f001-syllabus-catalog/requirements.md) at `bb5699e7f3dc553fc015bbb9c31179c73786b089`, including the pinned PracticaTest index. F002 changes presentation and adds a theme utility, not catalog content or study behaviour.

Visual references: [palette](../../docs/design/palette.png), [light/dark comparison](../../docs/design/both-modes.png), [catalog mockup 1](../../docs/design/catalog-mockup-1.png) and [catalog mockup 2](../../docs/design/catalog-mockup-2.png). Use them for colour direction, hierarchy, spacing and rounded section cards, not as pixel-perfect targets. The mockups' sample content, casing, icons and final-card treatment do not override the requirements below or the pinned F001 index.

## User stories

| ID | Story | Requirements |
|---|---|---|
| F002-US-01 | As a learner, I want a calm, consistent interface so I can find `Temario` immediately and focus on the catalog. | F002-FR-01, F002-NFR-01–03 |
| F002-US-02 | As a learner, I want the app to follow Windows by default, with a choice I can change from either screen and keep across launches. | F002-FR-02–04 |
| F002-US-03 | As a learner, I want to browse the full syllabus in source order at wide and narrow window widths, even offline. | F002-FR-05–07, F002-NFR-02–04 |

## Functional requirements (EARS)

| ID | Requirement |
|---|---|
| F002-FR-01 | **When** the user launches DrivingCoach, it **shall** open on home with `Temario` as its only feature action and no placeholder actions or panels for future features. **When** the user activates `Temario`, the app **shall** open the read-only catalog and provide ordinary back navigation to home. |
| F002-FR-02 | **While** either home or the catalog is open, including catalog loading and failure states, DrivingCoach **shall** offer `System`, `Light` and `Dark` through a separate app-bar utility on that screen. **When** a theme option is selected, the app **shall** apply its effective appearance on the current screen without navigating, and use that same appearance when navigating between screens. |
| F002-FR-03 | **When** no theme preference has been set, DrivingCoach **shall** default to `System`. **While** `System` is selected, it **shall** follow Windows' light/dark app appearance, including changes while DrivingCoach is open. **While** `Light` or `Dark` is selected, it **shall** retain the selected appearance regardless of Windows' setting. |
| F002-FR-04 | **When** the user selects a theme option, DrivingCoach **shall** remember the selected option locally and use it after a full app restart. A saved `System` selection shall follow the current Windows appearance rather than store the last effective light/dark appearance. F002 shall persist only the theme preference. |
| F002-FR-05 | **When** the catalog loads successfully, DrivingCoach **shall** render one rounded card for each of the five pinned F001 sections. Each card shall show the verbatim section label and heading and all of its topics in pinned order, with stable lesson numbers and verbatim Spanish titles. |
| F002-FR-06 | **While** the catalog is displayed, DrivingCoach **shall** arrange section cards in two columns at desktop widths and one column at narrow widths, reflowing as the window is resized. Reading order shall remain sections 1–5 (left to right within each row, then top to bottom at wide widths; top to bottom at narrow widths), completing each section's topics in sequence. Every section heading, lesson number and full topic title shall remain reachable and readable without clipping, ellipses, overlap or horizontal scrolling. |
| F002-FR-07 | **When** the user opens the catalog, DrivingCoach **shall** load the supplied local JSON once for that visit and show a loading indication while the result is pending. **If** the data is missing, unreadable or invalid, it **shall** show a short catalog-load error with no fabricated or partial catalog and no recovery workflow. **When** the appearance changes or the window resizes during a visit, it **shall** retain the current catalog state without initiating another load. Ordinary back navigation shall remain available from all catalog states. |

## Non-functional requirements

| ID | Requirement |
|---|---|
| F002-NFR-01 | Home and catalog shall share a reusable Material Design 3 visual identity in light and dark. The brand palette shall include the exact values Blue `#272030`, Cloud `#E3EBF2`, Mauve `#C79A99` and Maroon `#3B0A0A`; no exclusive palette or fixed per-mode colour-role mapping is implied. Both screens shall use a common spacing and component style, with clear hierarchy and without decorative elements that distract from content or resemble controls with no function. |
| F002-NFR-02 | DrivingCoach shall use Bodoni Moda for screen/page titles and section headings, and Inter for body text (including topic rows), buttons, navigation controls and navigation labels. Typography follows the element's role, not its location: a screen title in an app bar uses Bodoni Moda, while an app-bar navigation label uses Inter. Both families shall render on first launch without downloading fonts or depending on the learner having preinstalled them. |
| F002-NFR-03 | In both light and dark appearances, DrivingCoach shall meet WCAG 2.2 AA contrast thresholds against the actual adjacent colours: at least 4.5:1 for normal text, 3:1 for large text, and 3:1 for visual information needed to identify controls and their states or understand graphics. This applies to both screens, including navigation, the theme utility, and catalog loading and error states. This is a contrast-only requirement, not a requirement for full WCAG conformance. |
| F002-NFR-04 | DrivingCoach shall remain a Flutter Windows desktop application under `app/`. Home, catalog access and the theme utility shall work locally with network access disabled before first launch and across restarts. The pinned catalog source URL and baseline reference date shall remain recorded in repository documentation. |

## Acceptance criteria

Use the built Windows app for offline, Windows appearance, restart and resize verification. Record the network condition, Windows app appearance, selected option, effective appearance and window sizes checked; support visual checks with screenshots and code or test evidence where appropriate. Controlled pending and defective-data tests complement, but do not replace, the Windows check.

| ID | Requirements | Verification |
|---|---|---|
| F002-AC-01 | F002-FR-01, F002-FR-07, F002-NFR-04; F001-FR-01–03, F001-NFR-01–02 / F001-AC-01–02 | Confirm the Flutter project remains under `app/`. Disable networking before first launch with no prior app data and keep it disabled for the Windows checks. Verify launch to home, only one feature action (`Temario`), no placeholders, catalog open and back to home in both effective appearances. Verify by inspection or test that the running catalog is populated from the supplied local JSON, not from inline or remote data. |
| F002-AC-02 | F002-FR-02–04, F002-NFR-04 | On first launch with no saved choice, verify the app follows Windows in light and dark; change the Windows app appearance while the app is open. Use the utility on **each** screen to exercise `Light`, `Dark` and `System`, observing the current screen and navigating to the other screen. Force `Light` with Windows dark and `Dark` with Windows light; verify neither override follows subsequent Windows changes. Fully close and relaunch offline after saving each option. For saved `System`, change Windows appearance between exit and relaunch to verify the app uses the current Windows setting. Verify by inspection that F002 stores no new app data other than the theme preference. |
| F002-AC-03 | F002-FR-02, F002-FR-05–06, F002-NFR-04; F001-FR-04–05, F001-NFR-03–04 / F001-AC-03–04 | In both appearances, resize the Windows window wide → narrow → wide with the catalog open and observe two → one → two columns. At representative widths on both sides of the layout transition, compare the five rounded cards and all 38 rows to the pinned F001 baseline, including section labels/headings, order, lesson 6's comma and lesson 10's dated suffix. At the narrowest supported width, verify the utility remains usable on both screens. Scroll to lesson 38; verify long headings and titles (e.g. section 5 and lesson 26) remain readable in full, without horizontal scrolling and with Spanish characters preserved. Verify IDs are unchanged across relaunch and that the source URL and date remain documented. |
| F002-AC-04 | F002-FR-02, F002-FR-07, F002-NFR-03; F001-FR-03, F001-FR-06 / F001-AC-02, F001-AC-05 | Hold the data read pending and verify a visible loading state, no premature rows and availability of theme and back controls. Resize and change theme during the visit; verify the reader was not restarted and the original result can be displayed. In both appearances, exercise defective data cases below and verify a visible short error, no fabricated or partial catalog, no recovery action, and working theme and back controls. |
| F002-AC-05 | F002-NFR-01–03 | Review both screens side by side in light and dark against the visual references for shared Material 3 hierarchy, component styling and spacing, rounded catalog cards and absence of distracting decoration. Inspect the shared styling for the four exact brand colours and verify Bodoni Moda for screen/page titles and section headings and Inter for body text, buttons and navigation controls/labels, including where titles and labels share an app bar. On Windows offline, without either font preinstalled, verify both families render in their intended roles on first use rather than falling back. For each theme on both screens, including catalog loading and failure, measure and record contrast against the actual adjacent colours: normal text must reach 4.5:1, large text 3:1, and visual information needed to identify controls and their states or understand graphics 3:1. Use WCAG 2.2's definition of large text. |

## Edge cases

- **Uneven section lengths and odd card count:** Check that the fifth card is reachable and that differing card heights do not change section or topic order (F002-AC-03).
- **Least available width and transition:** Check long Spanish text and app-bar utility access in the narrowest supported window and resize across the transition in both directions (F002-AC-02–03).
- **Slow or invalid catalog:** Check pending I/O, missing and unreadable asset, malformed or empty JSON, missing identifiers or titles, blank titles, duplicate identifiers and an incorrect count using a valid subset (F002-AC-04).
- **Clean offline start and saved System:** Check that neither fonts nor syllabus require prior online use and that `System` does not persist a stale effective appearance (F002-AC-01–02, F002-AC-05).

## Out of scope

- Screens other than home and syllabus, a separate settings screen, placeholder study features, or interactive section/topic cards that open new content.
- Changes to the catalog source, content, identifiers, validation behaviour or F001 scope. No search, editing, quizzes, calendar, progress, AI or sync.
- Additional saved preferences, non-Windows targets and pixel-perfect mockup reproduction.

## Design decisions

- **For design after requirements approval:** Specify colour-role mappings and any supporting colours, remaining visual token values and font weights, the responsive breakpoint and treatment of the unpaired final card, the app-bar utility presentation, offline font packaging and licensing, and the local persistence mechanism.
