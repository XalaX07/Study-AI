# studyAI — Flutter App

An AI-powered study assistant built with Flutter and the Anthropic Claude API.

---

## Features

- **AI Tutor Chat** — Ask questions about any subject, get instant explanations
- **PDF Summarizer** — Upload documents and generate structured AI summaries
- **Quiz Generator** — Auto-generate MCQ quizzes from any topic
- **Flashcard Decks** — AI-generated or manual cards with flip animation
- **Study Scheduler** — Plan sessions with a day-by-day calendar
- **Voice Explain** — Text-to-speech for any AI response
- **OCR Scanner** — Scan handwritten notes (via `file_picker`)
- **XP & Streaks** — Gamification to keep students motivated
- **Freemium** — Free tier (5 AI queries/day) + Premium plan

---

## Project Structure

```
lib/
├── main.dart                  # App entry point + bottom nav shell
├── constants.dart             # API key, model, limits
├── theme/
│   └── app_theme.dart         # Colors, typography, Material 3 theme
├── models/
│   └── models.dart            # ChatMessage, Flashcard, Quiz, Session, PDF
├── services/
│   └── ai_service.dart        # All Anthropic API calls
├── providers/
│   └── app_provider.dart      # Global state (ChangeNotifier + SharedPrefs)
├── screens/
│   ├── home_screen.dart       # Dashboard with tools, decks, schedule
│   ├── tutor_screen.dart      # AI chat with voice TTS
│   ├── quiz_screen.dart       # Quiz generator + result review
│   ├── flashcard_screen.dart  # Deck list + flip card study mode
│   ├── library_screen.dart    # PDF upload + AI summarization
│   ├── schedule_screen.dart   # Day picker + session management
│   └── profile_screen.dart    # Stats, premium upsell, settings
└── widgets/
    └── common_widgets.dart    # Shared UI components
```

---

## Setup

### 1. Install Flutter
Follow the official guide: https://docs.flutter.dev/get-started/install

### 2. Clone & install dependencies
```bash
git clone <your-repo>
cd study_ai
flutter pub get
```

### 3. Add your Anthropic API key
Open `lib/constants.dart` and replace the placeholder:
```dart
static const String apiKey = 'YOUR_ANTHROPIC_API_KEY_HERE';
```
Get your key at: https://console.anthropic.com

### 4. Run the app
```bash
# iOS
flutter run -d ios

# Android
flutter run -d android

# Web (limited — TTS may not work)
flutter run -d chrome
```

---

## Dependencies

| Package | Use |
|---|---|
| `http` | Anthropic API HTTP calls |
| `google_fonts` | Syne + DM Sans typography |
| `provider` | State management |
| `shared_preferences` | Persist XP, streak, decks |
| `file_picker` | PDF/TXT file upload |
| `flutter_tts` | Voice explanations |
| `flutter_markdown` | Render AI markdown responses |
| `percent_indicator` | Progress bars |
| `flutter_animate` | Smooth animations |
| `uuid` | Unique IDs for sessions/decks |
| `intl` | Date formatting |

---

## Monetization

- **Free tier**: 5 AI queries per day, basic flashcards
- **Premium (\$4.99/month)**: Unlimited queries, all features

To integrate real payments, add [`in_app_purchase`](https://pub.dev/packages/in_app_purchase) for iOS/Android.

---

## Firebase Integration (optional)

To add cloud sync and auth:
```bash
flutter pub add firebase_core firebase_auth cloud_firestore
flutterfire configure
```

Then replace `SharedPreferences` calls in `app_provider.dart` with Firestore.

---

## Android Permissions

Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

## iOS Permissions

Add to `ios/Runner/Info.plist`:
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Used for voice explanations</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Used to scan handwritten notes</string>
```
