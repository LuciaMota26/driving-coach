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
- Store concept progress, assessment history and theme preferences locally.
- Load 855 original offline questions from `app/assets/questions/question_bank.json`; difficulty is internal and never a visible label.
- The optional private `personal_bank.json` and `personal-*.png` supplement in the same directory adds 186 verified Tests questions on the learner's machine (1,041 total). These files and the original Anki archive are ignored by Git. Invalid or absent personal content falls back to the original bank. The 665 notes outside Tests and 37 unresolved Tests notes are not imported.
- Distribute only a clean build without personal Anki assets unless redistribution rights are established.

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