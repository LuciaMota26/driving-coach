# DrivingCoach

Personal offline Windows desktop coach for the Spanish B driving licence theory exam, built with Flutter.

## Current functionality

- Browse all 38 syllabus topics and 253 concepts with Spanish explanations, diagrams and source links.
- Track concept progress and assessment history locally.
- Start a guided session lasting 15–30 minutes. The coach selects recall and reinforcement content from past results; sessions of at least 20 minutes can include a mini simulation.
- Answer varied questions with internally progressive difficulty, without difficulty labels in the UI.
- Switch between System, Light and Dark themes.

## Question bank

The tracked original bank contains 855 questions covering all 253 concepts at all three difficulty levels.

An optional local personal supplement adds 186 verified questions from the learner's Anki Tests subdeck, for 1,041 questions on the learner's machine. All 306 Tests notes were reviewed: 154 corrected or clarified, 32 otherwise admitted, 83 duplicates and 37 deferred. The other 665 notes in the archive are out of scope for F007.

The personal bank and its 29 supplied images are stored in `assets/questions/personal_bank.json` and `assets/questions/personal-*.png`. They and the source Anki archive must not be committed or redistributed. A clean checkout works without them; build a clean checkout for distribution.

## Windows development

From this directory, with Flutter and the Windows C++ development tools installed:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build windows --release
```

Launch `build/windows/x64/runner/Release/driving_coach.exe`, keeping its supporting files in place.

See the project specifications and task records in `../specs/` for acceptance criteria and verification evidence.
