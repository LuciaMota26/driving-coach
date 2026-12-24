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

## Project Scale and Development Efficiency

DrivingCoach is a small, single-user personal learning
project, not a production or enterprise application.

- Prioritize simplicity, learning and practical value.
- Keep specifications, designs and task plans concise.
- Apply verification proportional to the complexity and
  risk of each change.
- Focus reviews on actual defects and approved
  acceptance criteria, not hypothetical future needs.
- Report non-blocking improvements without starting
  unnecessary correction or review cycles.
- Avoid redundant tool calls, repeated analysis and
  unnecessary subagent delegation.
- Minimize context size, token consumption and
  execution time.
- Keep reports short and focused on results, blockers
  and verification evidence.
- Prefer sensible, reversible defaults for minor
  decisions instead of asking unnecessary questions.
- Stop once the approved acceptance criteria are met.

These guidelines do not override the constitution,
approved specifications, required verification or
human approval gates.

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