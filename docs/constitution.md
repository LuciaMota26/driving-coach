# Project Constitution

## I. Simplicity

- Prefer the simplest solution that satisfies the requirements.
- Avoid premature optimization and overengineering.
- Introduce features and dependencies only when justified
  by an actual need.

## II. Specification-Driven Development

- Apply full SDD to non-trivial features.
- Use a simplified workflow for minor changes.
- Maintain consistency between specifications, code and tests.
- Resolve ambiguities before implementation.

## III. Human in the Loop

- Requirements, technical designs and task plans require
  human approval before implementation.
- Changes to approved requirements or designs require
  additional approval.
- Final feature acceptance belongs to the human developer.

## IV. Separation of Concerns

- Separate business logic from the user interface.
- Keep responsibilities clear and modules cohesive.
- Minimize unnecessary coupling between components.

## V. Verification

- Every change requires proportional validation.
- Tests must verify expected behaviour and acceptance criteria.
- Failed tests must not be ignored or hidden.
- A feature cannot be completed without independent review.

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