# F003 — Topic Detail: Design

**Status:** Proposed with [requirements](requirements.md) and [tasks](tasks.md).

## Approach

Keep the existing catalog asset and loader unchanged. Add one registered UTF-8 asset, `app/assets/topic_1.json`, and use the existing `Navigator` stack. No new dependencies, storage, backend or routing layer.

| Location | Responsibility |
|---|---|
| `app/assets/topic_1.json`, `app/pubspec.yaml` | Bundle one record keyed by numeric `topicId: 1`. Store two ordered sections with stable local IDs, `heading` and plain Spanish `body`; the example lives in the body. Store `source` with a short BOE citation, anchored URL, ISO edition date and ISO content review date. Keep the title and number in the catalog only. |
| `app/lib/topic_detail.dart` | Own the single supported ID and asset path. Use a small typed loader with an injectable text reader (production: `rootBundle.loadString`), following the catalog pattern. Reject failed reads, invalid JSON, mismatched ID, missing/empty sections, duplicate or blank section IDs, blank required text and missing or malformed source metadata. Return one complete record or fail. |
| `app/lib/syllabus_catalog_screen.dart` | Add one wrapping Spanish availability notice at the top of the successful scroll content, outside the five cards (e.g. `Solo el tema 1 incluye una muestra de estudio. Los demás temas se muestran solo en el índice.`). Match the lesson by `SyllabusTopic.id`, not by title or list position. Keep the existing badge/title layout; only lesson 1 gets a standard focusable Material action, forward cue and shared `FocusRing`. Preserve section-first semantics, with lesson 1 as one named button in its original position. Push detail with the selected `SyllabusTopic` and the existing theme listenable/callback. Keep the original route, future and scroll controller underneath and restore focus to the invoking row on keyboard return. |
| `app/lib/topic_detail_screen.dart` | Start the sample read once per detail visit and keep it through rebuilds. Keep Back and `ThemeMenu` in the app bar, using the catalog’s focus/navigation conventions. Use a short app-bar title (`Tema 1`) and the verbatim catalog title as a wrapping page heading. In success, render a centered, width-capped, vertically scrollable reading column with the sample limit, two subsections and a plain-text citation with both dates; the precise URL stays in the asset and spec, with no browser action. Use short status copy (`Cargando muestra…`, `No se pudo cargar la muestra.`) for pending and error. |

Use F002 spacing, Bodoni Moda heading roles, Inter body/control roles, and the same foreground/surface, control state, focus and error color pairs as the existing screens. Keep the lesson badge numeric, with no separately actionable icon. Reuse existing contrast evidence for equivalent pairs; confirm affected widgets resolve to those roles in both themes.

## Verification

- **F003-FR-01, FR-03:** Widget tests open lesson 1 by mouse and keyboard, verify back/focus and that the catalog reader does not restart. Update only affected catalog expectations for the notice and lesson 1 action; retain all 38 pinned entries, layout/reading-order tests and non-actionable semantics for every other row, card and decoration.
- **F003-FR-02, FR-04:** Test the packaged positive record and the loader’s representative read, malformed, incomplete and wrong-ID failures. Widget-test actual bundled success and injected pending/failure, including Back/Theme and no partial text. Check the citation and paraphrases against the pinned BOE points by inspection; test that theme changes do not replace the active route or restart its read.
- **Windows:** A short offline smoke check of the built candidate covers opening/reading the sample, a static row, Back, light/dark and narrow wrapping/scrolling. Use the existing Flutter test suite for unchanged F001/F002 behavior rather than replaying native matrices.
