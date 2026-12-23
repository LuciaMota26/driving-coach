# F001 — Syllabus Catalog

**Status:** Draft for human approval.

## Context and objective

DrivingCoach is a personal Windows desktop application for preparing the Spanish B driving licence theory exam. F001 establishes the Flutter application and lets a learner open a read-only index of the 38 topics. It implements the syllabus navigation and minimalist interface from the [product vision](../../docs/product-vision.md), within the Windows, Flutter, local JSON and stable identifier constraints of the [technical overview](../../docs/technical-overview.md). The [constitution](../../docs/constitution.md) governs approval and verification.

## User stories

| ID | Story | Requirements |
|---|---|---|
| F001-US-01 | As a learner, I want to open DrivingCoach and find the syllabus directly from home so I can see what the exam covers. | F001-FR-01, F001-FR-02, F001-NFR-02 |
| F001-US-02 | As a learner, I want to browse all 38 topics by section, lesson number and Spanish title, even offline, so I can refer to the syllabus without opening study material. | F001-FR-03, F001-FR-04, F001-FR-05, F001-NFR-01, F001-NFR-03 |

## Functional requirements (EARS)

| ID | Requirement |
|---|---|
| F001-FR-01 | **When** the user launches the Windows desktop application, DrivingCoach **shall** show the home screen. |
| F001-FR-02 | **When** the user activates the syllabus entry on the home screen, DrivingCoach **shall** open the syllabus catalog. |
| F001-FR-03 | **When** the user opens the catalog, DrivingCoach **shall** load the topic records from a local JSON file supplied with the application. |
| F001-FR-04 | **When** the supplied catalog loads successfully, DrivingCoach **shall** display exactly the 38 topics in the [pinned baseline](#practicatest-baseline), in source order under the five verbatim source section headings. Each topic shall show its source lesson number (1–38) as its visible identifier and its Spanish index title verbatim, including accents, capitalization, punctuation and lesson 10’s dated suffix. |
| F001-FR-05 | **While** the catalog is open, DrivingCoach **shall** let the user reach and read every topic identifier and full title, including entries not initially visible. |
| F001-FR-06 | **If** the bundled JSON is missing, unreadable or invalid, DrivingCoach **shall** show a short message that the catalog could not be loaded, without showing fabricated entries, presenting a partial catalog as complete or offering a recovery workflow. |

## Non-functional requirements

| ID | Requirement |
|---|---|
| F001-NFR-01 | The application shall be a Flutter Windows desktop application located under `app/` in the repository. Home and catalog access shall work without an internet connection, including on first launch. |
| F001-NFR-02 | To keep the home screen minimal, it shall expose one feature entry: the syllabus catalog. It shall not present placeholder controls for future study features. |
| F001-NFR-03 | Each topic identifier shall be unique within the catalog and remain unchanged for the same topic across application launches. |
| F001-NFR-04 | The catalog's source URL and baseline reference date shall be recorded in repository documentation so the released topic data can be reviewed against the intended source. |

## PracticaTest baseline

The public [PracticaTest «Temario del Permiso B» index](https://practicatest.com/temario/permiso-B) was inspected on 2026-12-23. The online lesson list has 38 entries across five sections (8, 7, 7, 7 and 9 entries). The separate print manual promotion mentions 11 topics and is not the catalog source. Lesson identifiers are the visible lesson numbers, not the numeric suffixes in lesson URLs. This is the PracticaTest index, not an independently verified DGT taxonomy.

The labels below are the reference for verification, even if the live page changes.

### SECCIÓN 1

**CONCEPTOS BÁSICOS Y NORMAS DE CIRCULACIÓN**

| Lesson | Index title |
|---|---|
| 1 | Conceptos básicos |
| 2 | Requisitos administrativos para conducir un vehículo a motor |
| 3 | El conductor, los demás usuarios y la prioridad de paso |
| 4 | Progresión normal y sentido de circulación |
| 5 | Placas, señales y distintivos en el automóvil |
| 6 | Conducción, económica y circunstancias del medio ambiente |
| 7 | Preparación y desarrollo de un viaje |
| 8 | Factores concernientes a la carga y personas transportados |

### SECCIÓN 2

**SEÑALIZACIÓN DE LA VÍA Y VELOCIDAD**

| Lesson | Index title |
|---|---|
| 9 | Normas generales de las señales de circulación |
| 10 | Señales verticales de tráfico - Actualizado en 2026 |
| 11 | Marcas viales |
| 12 | Los semáforos |
| 13 | Otros dispositivos de señalización en el vehículo |
| 14 | Señalización circunstancial que modifica la utilización de la vía y señales |
| 15 | La velocidad |

### SECCIÓN 3

**ELEMENTOS DEL VEHÍCULO**

| Lesson | Index title |
|---|---|
| 16 | Mandos y reglajes del automóvil |
| 17 | La visibilidad y elementos transparentes del vehículo |
| 18 | Dispositivos de iluminación en los vehículos |
| 19 | Los neumáticos y la adherencia |
| 20 | Los frenos y su utilización |
| 21 | Funcionamiento y mantenimiento del automóvil |
| 22 | Accesorios, repuestos y herramientas. Inspecciones periódicas |

### SECCIÓN 4

**MANIOBRAS Y ÓRDENES DE LOS AGENTES**

| Lesson | Index title |
|---|---|
| 23 | Los Adelantamientos |
| 24 | Cambio de sentido y marcha atrás |
| 25 | Detención, parada y estacionamiento |
| 26 | Maniobras de incorporación a la circulación y desplazamientos laterales |
| 27 | Prioridad de paso, intersecciones, pasos a nivel y puentes móviles |
| 28 | Inmovilización de los vehículos por los agentes de la circulación |
| 29 | Señales y órdenes de los agentes de circulación |

### SECCIÓN 5

**VEHÍCULOS ESPECIALES, SEGURIDAD AL VOLANTE Y ACCIDENTES DE TRÁFICO**

| Lesson | Index title |
|---|---|
| 30 | Vehículos especiales y Vehículos de Movilidad Personal |
| 31 | Los peligros concretos de la vía y su señalización |
| 32 | Factores que disminuyen las aptitudes del conductor |
| 33 | La seguridad pasiva |
| 34 | Sistemas Avanzados de Asistencia al Conductor (ADAS) |
| 35 | La conducción nocturna y en condiciones adversas |
| 36 | La conducción en autopistas y autovías |
| 37 | Elementos que intervienen en los accidentes de circulación |
| 38 | Comportamiento en caso de accidente |

## Acceptance criteria

| ID | Requirements | Verification |
|---|---|---|
| F001-AC-01 | F001-FR-01, F001-NFR-01, F001-NFR-02 | Verify the Flutter project's location under `app/`. Build and launch it on Windows; it opens on a home screen with the syllabus as its only feature entry and no placeholders for study features. |
| F001-AC-02 | F001-FR-02, F001-FR-03, F001-NFR-01 | With network access disabled before first launch, activate the syllabus entry and verify the catalog opens. Verify by inspection or test that the displayed records are loaded from the supplied local JSON rather than hardcoded in the view or fetched remotely. |
| F001-AC-03 | F001-FR-04, F001-NFR-03, F001-NFR-04 | Verify the baseline records the source URL and reference date. Compare the displayed headings, numbers and titles to the pinned baseline: five headings in order and 38 rows numbered 1–38 without gaps or duplicates, in order under their respective headings. Verify all titles match verbatim, including the comma in lesson 6 and the dated suffix in lesson 10. Close and relaunch the application; verify each topic retains its identifier. |
| F001-AC-04 | F001-FR-05 | In a Windows window where not all rows fit at once, browse to the last row and verify that the identifiers and full titles remain readable, including long titles and initially off-screen rows. |
| F001-AC-05 | F001-FR-06 | Open the catalog with each defective-data case listed below. In each case, verify a short catalog-load error is visible, no fabricated entries appear, no partial catalog is presented as complete, and no catalog recovery controls are offered. For the incorrect-count case, include a valid subset of lessons to exercise the partial-catalog case. |

## Edge cases

- **Long titles and Spanish characters:** Verify that long titles (for example, lesson 26) are readable in full and characters such as `ñ` and accented vowels are preserved (F001-AC-03, F001-AC-04).
- **No internet on first launch:** The catalog must not depend on a prior online load or cache (F001-AC-02).
- **Missing, unreadable, malformed or empty JSON; missing identifiers or titles, duplicate identifiers or incorrect topic count:** These cases must not produce a successful catalog (F001-AC-05).

## Out of scope

- Detailed theory, topic detail screens, section or concept content, quizzes and tests.
- Study sessions, study calendar, progress tracking and AI integration.
- Search, filtering, catalog editing, remote synchronization and automatic source updates.
- Non-Windows targets.
