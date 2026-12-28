# F005 - Learning Progress

**Objective:** Let the learner mark mastery at concept level during independent study and see honest, locally persisted progress across the 38 topics.

## Requirements and acceptance

| ID | EARS requirement | Acceptance check |
|---|---|---|
| F005-FR-01 | While reading any published concept, DrivingCoach shall show its current self-assessed state and allow selection of Sin estudiar, En aprendizaje or Dominado. | Every concept has the same control, initially Sin estudiar. All three choices are reversible; opening a topic or reading a section never changes state automatically. Changing one concept does not change others, even across topics. |
| F005-FR-02 | When the learner changes a concept state, DrivingCoach shall save it locally and restore it on subsequent visits and full restarts. | Changes use the existing stable topic/concept IDs, survive navigation and a normal close immediately after a selection, and work offline. Returning to Sin estudiar clears that concept's assessment. |
| F005-FR-03 | When progress is available, DrivingCoach shall show concept mastery summaries on home, catalog and topic detail. | Home Temario card shows total mastered/total concepts and a discreet bar; each catalog row shows mastered/total for that topic; detail shows the three state counts and mastered/total. The denominator comes from bundled concept data, not duplicated constants; only Dominado counts towards mastery. All summaries update after a successful change. |
| F005-FR-04 | If progress cannot be read or saved, DrivingCoach shall preserve existing data and communicate the failure without presenting false progress. | A missing file starts with no assessments. A malformed/unreadable file is not overwritten; hide progress counts and disable assessment while it is unavailable. A failed save does not report the new state as saved; retain the previously confirmed state and allow another attempt. The syllabus remains readable. If a concept inventory cannot be loaded, affected summaries are unavailable, not fabricated. |
| F005-FR-05 | While using progress controls, DrivingCoach shall preserve the existing visual identity and study navigation. | Light/dark/system, keyboard operation, narrow/wide layouts, all 38 topics, original content and diagrams still work. Temario remains the only functional home feature card. |

**Scope:** Manual self-assessment, local persistence, last assessment date for marked concepts, small progress summaries. No automatic mastery, scores, quizzes, spaced repetition algorithm, calendar, AI, history dashboard, multi-user profiles or sync. The two preview cards remain non-interactive. Manual ratings are not exam results or measured proficiency.
