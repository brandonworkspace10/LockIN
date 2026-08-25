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
flutter run --dart-define=GEMINI_API_KEY=...
```

`flutter create .` regenerates the `ios/` and `android/` folders around this
`lib/` — it will not overwrite existing Dart or `pubspec.yaml`.

The scan/solve flow needs `GEMINI_API_KEY` at run time (see AI solve below,
free key at aistudio.google.com/apikey) — omit it and the app still runs,
but scanning shows an inline error instead of a result.

## Structure

```
lib/
  main.dart              app + HomeShell + bottom bar with centre FAB
  theme.dart             LI design tokens (ember accent, light base, type)
  models.dart            SchoolClass / ScanItem / Flashcard / SolveStep + mock data
  services/ai_service.dart  Gemini API call: photo/PDF/text in, solved problems + flashcards out
  widgets/common.dart    ScreenHeader, SectionTitle, Pill, SearchBarStub, DashedAction
  screens/
    classes_screen.dart
    learn_screen.dart
    scans_screen.dart
    voice_screen.dart
    scan_screen.dart     camera phases: idle → reading → result
```

## Shell status

Most of `models.dart` is still mock (Classes / Learn / Scans / Voice tabs).
Not yet wired:

- feeding a real scan's result into the Learn tab (it solves and displays
  inline on the Scan screen now, but Learn's walkthrough/flashcards are
  still the old mock data — needs state lifted above `HomeShell`)
- file/PDF picking beyond images, auth, persistence, spaced-repetition scheduling
- speech-to-text on the Voice tab

`scan_screen.dart` drives a real camera: live preview via the `camera`
package (back/front flip, torch toggle), shutter capture, and an
`image_picker` gallery fallback — used automatically when there's no camera
(simulators) or camera permission is denied. Camera/photo-library permission
strings are in `ios/Runner/Info.plist` and
`android/app/src/main/AndroidManifest.xml`.

### AI solve (OCR + step-by-step solutions)

A captured/picked photo, an uploaded PDF, or pasted text is sent straight to
the free-tier **Gemini API** (`lib/services/ai_service.dart`, model
`gemini-3.6-flash`) — one vision/text request that reads the page and
returns structured JSON (subject, title, each problem's steps, and a few
flashcards) via `generationConfig.responseSchema`. No separate OCR step;
Gemini reads the handwriting/print and solves it in the same call. The
Paste-mode chat (`answerAboutText`) is a second, freeform (non-schema) call
that answers follow-up questions grounded in the pasted text.

Free tier is generous for a personal project (roughly 1,500 requests/day,
15/minute as of writing) but is rate-limited, not unlimited — get a key at
[aistudio.google.com/apikey](https://aistudio.google.com/apikey), no card
required.

**This calls Google directly from the device, with the API key compiled in
via `--dart-define`.** That's fine for local development — the key is still
extractable from a built app/binary by anyone who has it, so **do not ship
this to the App/Play Store as-is.** Before release, either put a small
backend between the app and Google (it holds the key, the app calls your
backend), or switch to **Firebase AI Logic** — Google's recommended
client-side path, which authenticates via your Firebase project instead of
an embedded key.
