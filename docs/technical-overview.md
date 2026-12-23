# Technical Overview

## Technology Stack

- Language: Dart.
- UI framework: Flutter.
- Target platform: Windows desktop.
- Application directory: app/.
- Testing: Flutter Test.
- Backend: none.

## Architecture

Follow a lightweight layered architecture:

- Presentation: screens, widgets and user interaction.
- Domain: business entities and learning rules.
- Data: knowledge base and local persistence.
- AI Integration: communication with the AI provider.

Keep business logic independent of Flutter widgets
and external AI services.

## Data

- Use local JSON files for the initial knowledge base.
- Preserve stable identifiers for topics, sections and concepts.
- Select a local persistence solution when progress tracking
  is implemented.

## AI Integration

- Keep the AI provider replaceable.
- Ground generated learning content in the knowledge base.
- Never commit API keys.
- Keep non-AI functionality independent of API availability.

## Development Environment

- Flutter 3.47.7.
- Dart 3.13.5.
- Windows with Visual Studio C++ desktop development tools.

## Architectural Principles

- Avoid unnecessary abstractions and dependencies.
- Introduce additional architectural patterns only when justified.
- Follow the project constitution.