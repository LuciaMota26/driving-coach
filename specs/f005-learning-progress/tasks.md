# F005 - Learning Progress: Tasks

Begin implementation after one combined approval of requirements.md, design.md and tasks.md.

- [x] **F005-T01 - Domain and local persistence.** Define concept state, inventory, summaries and injectable JSON store/controller. Connect app lifecycle and verify storage, validation, state isolation, counts and failure handling. Trace: FR-01-04. Verification: human reported all 15 focused tests passed; targeted Dart analysis was clean in the isolated copy.
- [x] **F005-T02 - Integrate progress into existing study views.** Add concept selectors, topic summaries, catalog counts and home mastery bar with existing visual styling. Verify changes, navigation, both themes, responsive layout and errors with focused widget tests. Trace: FR-01-05. Verification: human reported all four focused widget tests passed after correcting progress-bar semantics and test asset injection.
- [ ] **F005-T03 - Final verification and acceptance.** Run analysis, full regression suite and Windows release build once. Obtain human offline smoke-test summary and independent review, record actual results/gaps, and request approval of the exact merge candidate. Trace: FR-01-05. No repeated checks of unchanged behaviour beyond regression tests.
