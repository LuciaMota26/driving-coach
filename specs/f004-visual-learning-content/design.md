# F004 - Visual Learning Content: Design

Reuse the existing Flutter app, catalog, shared theme, navigation and injectable asset loader. No backend or additional package by default.

## Data

- Store one UTF-8 JSON file per topic, e.g. `app/assets/topics/1.json`; bundle the directory. Use existing catalog IDs/titles as the index. Remove the obsolete sample once replaced.
- Each record has `topicId`, `overview`, ordered `sections`, and source references. Sections contain stable IDs, headings and ordered concepts (stable ID, heading, content blocks). Keep IDs independent of display order; preserve existing section IDs where their meaning is retained.
- Use only a small common set of typed blocks: text, key points/list, example or note, table, and diagram. Support original labelled diagrams with descriptive text and optional label-to-explanation selection. Use local images or Flutter drawing/widgets where appropriate; avoid a special screen for each topic.
- Include reference IDs, official source title/URL, relevant article or section, edition/version when available, and review date. Link facts/concepts to the applicable sources. No copied commercial study material. Validate IDs, required content, source links and known block types before showing the topic.

## Presentation

- The detail screen has the existing app bar, Back and theme control. On desktop, place a scrollable subsection sidebar on the left and a readable-width content column on the right. Default to the overview; selecting a subsection shows its content and highlights its navigation item. On narrow windows replace the sidebar with a compact selector.
- Keep Bodoni Moda headings, Inter body, existing semantic colours, rounded cards, whitespace, meaningful labels, keyboard focus and readable diagrams. Use wrapping text or vertically reflowing tables at narrow widths. Do not overload every concept with decorative artwork.
- Use concept components independently of the catalog; loading/error states work without partial content. Theme/reflow must not restart the active read.
- Prepare lesson 1 with an original visual layout and an example diagram first; obtain informal visual feedback before mass authoring. Minor styling iterations within approved scope do not require new approval.

## Verification

Focused loader/asset integrity and widget tests cover all IDs, content structure/source references, navigation, responsive selection, both themes, and pending/errors. Validate the original content against official sources in each batch; record source pointers in the data. Use one final Flutter analysis/regression run, Windows build and short manual visual/offline check; no screenshot matrix or duplicate native checks. Human developer independently reviews the result because this feature uses no subagents.
