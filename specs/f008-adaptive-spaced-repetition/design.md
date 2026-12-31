# F008 - Adaptive Spaced Repetition: Design

## Domain

Add a small pure Dart scheduling module (e.g. review_schedule.dart). Derive schedule entries keyed by ConceptKey from QuestionBank, AssessmentHistory and an injected now. Reuse existing attempt identities and bank validation. Keep F007 ConceptEvidence and manual F005 progress unchanged. No persistence schema migration.

Each entry has a status (unassessed, urgent, due, not due), interval index, nullable dueAt, and internal replay metadata: last credited session/question, pending error session and highest unresolved difficulty. A day is 24 elapsed hours in UTC. Due means now >= dueAt. Replay stored append order, deduplicating by existing attempt key and excluding unknown or concept-mismatched questions and aided attempts. Clamp future timestamps to now and use nondecreasing effective times within each concept when timestamps go backwards. Never mutate the source records. Historical intervals are anchored to the effective attempt time rather than recalculated from today's date. A missing optional personal bank leaves its records untouched; if restored, those records become eligible again.

## Transition rules

| Event | Schedule |
|---|---|
| No valid unaided answers | Unassessed, no due date |
| First correct | 1 day from answer |
| Early correct or another correct in same credited session | Unchanged |
| Correct on/after due, different session and distinct credited variant | Next interval in [1, 3, 7, 14, 30], capped at 30 days |
| Correct on/after due, different session but same credited variant | Maintain current interval and reschedule from answer |
| Any incorrect unaided answer | Urgent; clear due date and reset interval to first step; retain highest pending error difficulty, update most recent error session |
| Correct while urgent | Remain urgent if same session as most recent error or below highest pending error difficulty; otherwise schedule 1 day from answer and clear pending error |
| Aided or missing answer | No transition |

Urgent status takes precedence over any interval and does not change F007's difficulty algorithm. If existing F007 evidence still reports unresolved error, treat the concept as urgent; preserve its target difficulty. Crediting a success is separate from changing objective mastery evidence. A subsequent due recall uses an appropriate unused variant when possible, respecting F007 difficulty preference.

Example: first correct on day 0 -> due day 1; valid review on day 1 -> day 4; early correct on day 2 -> still day 4; valid review on day 4 -> day 11; error on day 11 -> urgent; qualifying correct in a later session on day 12 -> due day 13.

## Planning

Replace the fixed 3/7-day review checks in study_session.dart with derived schedule statuses. Compute once per preparation; sort by status, due date ascending for overdue concepts, older errors for urgent ties, stable concept/topic order otherwise. Retain the existing spread order for unassessed concepts and question ranking within concepts. Use the same schedule for recall preview and final selection; reserve a feasible new-concept slot if needed in the final recall pool without consuming questions reserved for the other required phases. Limit repeats by concept before selecting extra variants. Preserve simulation eligibility/mix and reinforcement's runtime preference for recall errors. Pass urgent + due count, excluding unassessed, into the existing budget allocator; its existing time bounds remain.

Do not change storage, public UI or question assets. The next-session recap may report actual weak concepts but must not promise a particular future plan. Session planning remains local, synchronous and deterministic given fixed inputs.

## Verification

Pure domain tests use a fixed clock and synthetic attempts: progression through cap, boundary equality, early and repeated success, failure/recovery, advanced failure followed by easier success, same-session correction, aided/skipped, old history, clock anomalies, absent bank and duplicate handling. Planner tests cover actual due ranking, overdue ordering, protected new coverage under backlog, no-due and all-unassessed cases, short/long budgets, reserve conflicts and variant diversity. Existing tests protect F005-F007 behavior. Use fixed dates instead of asking the human to wait days or complete multiple sessions.
