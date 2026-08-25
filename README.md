# Locked In

Scan homework → get a walkthrough → study from your own material.
Flutter shell for iOS and Android, 6th grade through college.

## Navigation

Five-slot bottom bar with a raised camera button in the centre:

| Slot | Screen | What it holds |
| --- | --- | --- |
| 1 | **Classes** | The student's subjects as row cards with progress |
| 2 | **Learn** | Due assignment, AI walkthrough (step by step), flashcards |
| 3 | **Scan** (centre) | Camera sheet — Photo / PDF / Paste / Assignment |
| 4 | **Scans** | Everything captured: PDFs, photos, pastes — filterable |
| 5 | **Voice** | Voice tutor transcript + push-to-talk mic |

## Run it

```bash
flutter create . --org com.lockedin --platforms=ios,android
flutter pub get
flutter run
```

`flutter create .` regenerates the `ios/` and `android/` folders around this
`lib/` — it will not overwrite existing Dart or `pubspec.yaml`.

## Structure

```
lib/
  main.dart            app + HomeShell + bottom bar with centre FAB
  theme.dart           LI design tokens (ember accent, light base, type)
  models.dart          SchoolClass / ScanItem / Flashcard / SolveStep + mock data
  widgets/common.dart  ScreenHeader, SectionTitle, Pill, SearchBarStub, DashedAction
  screens/
    classes_screen.dart
    learn_screen.dart
    scans_screen.dart
    voice_screen.dart
    scan_screen.dart   camera phases: idle → reading → result
```

## Shell status

All data in `models.dart` is mock. Not yet wired:

- real camera (add `camera` or `image_picker` inside `scan_screen.dart`)
- file/PDF picking, OCR, and the AI solve call
- auth, persistence, spaced-repetition scheduling
- speech-to-text on the Voice tab

The phase machine in `scan_screen.dart` (`idle → reading → result`) is where a
real capture + upload should slot in; the rest of the UI already responds to it.
