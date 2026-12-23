# DrivingCoach — Agent Instructions

## Project Overview

DrivingCoach is a personal desktop application for preparing
the Spanish B driving licence theory exam.

## Development Methodology

- Follow adaptive Spec-Driven Development (SDD).
- Maintain a Spec-Anchored approach.
- Keep specifications, implementation and tests consistent.
- Respect human approval gates.
- Provide verifiable evidence of completed work.

## Repository Map

- `.opencode/agents/`: agent definitions.
- `.opencode/skills/`: reusable agent procedures.
- `docs/constitution.md`: project principles.
- `specs/`: feature specifications, designs and tasks.
- `progress/features.json`: feature states.
- `progress/history.md`: development history.
- `docs/product-vision.md`: product objectives, scope and learning principles.
- `docs/technical-overview.md`: technology stack and architectural guidelines.

## Agent Responsibilities

- **Leader:** orchestrates development and manages feature states.
- **Spec Author:** defines requirements, design and tasks.
- **Implementer:** implements approved tasks and tests.
- **Reviewer:** independently validates specifications and code.

## Git Workflow

- Create one branch per feature or fix.
- Commit each completed and verified task.
- Merge into `main` only after final human approval.

## General Rules

- Read relevant documentation before starting a task.
- Respect the scope of the assigned task.
- Do not introduce unnecessary complexity.
- Never silently change approved requirements.
- Never claim completion without verification.
- Never commit secrets or API keys.
- Request clarification when requirements are ambiguous.