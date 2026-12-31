# F008 - Adaptive Spaced Repetition: Tasks

One combined approval of requirements, design and tasks before implementation.

- [x] **F008-T01 - Review schedule.** Implement the pure schedule replay and transition rules; add focused deterministic domain tests, including timestamp and history compatibility. Trace FR-01-03, FR-06. Verification: human reported all 10 focused schedule tests passed on Windows.
- [ ] **F008-T02 - Adaptive session planning.** Integrate schedule priorities, due-count budgets and protected new coverage into existing planner while retaining phase reservations, variant rotation, reinforcement and simulation. Adjust recap only if required. Test mixed and sparse pools, short/long sessions, failure-driven scheduling and regressions with fixed clocks. Trace FR-04-07.
- [ ] **F008-T03 - Final verification and acceptance.** Run flutter analyze, one full regression suite and Windows release build. One short manual session sufficient to check workflow and presentation if needed; interval advancement and error prioritization covered by deterministic tests, no repeated manual multi-day sessions required. Human independent implementation review against requirements and test evidence. Record actual verification and limitations, then request exact final candidate approval before merge. Trace all FRs.
