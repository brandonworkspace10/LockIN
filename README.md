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

- OCR and the real AI solve call (the "reading" phase is still a timed stub)
- file/PDF picking beyond images, auth, persistence, spaced-repetition scheduling
- speech-to-text on the Voice tab

`scan_screen.dart` now drives a real camera: live preview via the `camera`
package (back/front flip, torch toggle), shutter capture, and an
`image_picker` gallery fallback — used automatically when there's no camera
(simulators) or camera permission is denied. `_startReading()` is where the
real upload + OCR/AI call should replace the timer.

Requires camera/photo-library permission strings, already added to
`ios/Runner/Info.plist` and `android/app/src/main/AndroidManifest.xml`.
