# Project Constitution

## I. Simplicity

- Prefer the simplest solution that satisfies the requirements.
- Avoid premature optimization and overengineering.
- Introduce features and dependencies only when justified
  by an actual need.

## II. Specification-Driven Development

- Apply lightweight full SDD to non-trivial features: concise requirements,
  design and tasks prepared together.
- Use a simplified workflow for minor changes.
- Maintain consistency between specifications, code and tests.
- Resolve ambiguities before implementation.

## III. Human in the Loop

- Obtain one combined human approval of requirements, design and task plan
  (or scope and acceptance criteria for minor work) before implementation.
- Material changes to approved scope, requirements, design decisions or
  verification require renewed approval; editorial changes and completion
  checkboxes do not.
- Final feature acceptance belongs to the human developer.

## IV. Separation of Concerns

- Separate business logic from the user interface.
- Keep responsibilities clear and modules cohesive.
- Minimize unnecessary coupling between components.

## V. Verification

- Every change requires proportional validation.
- Tests must verify expected behaviour and acceptance criteria.
- Failed tests must not be ignored or hidden.
- A feature cannot be completed without independent implementation review.
- Separate specification review is reserved for material risk or human request.
- Use existing evidence for unchanged behavior; do not invent extra acceptance
  criteria or require redundant verification.

## VI. Context and Traceability

- Keep project knowledge and progress in the repository.
- Provide agents with only the context they need.
- Maintain traceability between requirements, tasks and tests.
- Keep documentation concise and up to date.

## VII. Security and Data Integrity

- Never commit credentials or secrets.
- Avoid unnecessary collection of personal information.
- Preserve user data when modifying persistence mechanisms.

## VIII. Learning and Maintainability

- Prefer understandable code over unnecessarily clever solutions.
- The human developer must retain control of the project.
- Treat AI-generated code as unverified until validated.