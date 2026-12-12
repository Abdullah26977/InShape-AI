# InShape AI

Next-generation AI-powered virtual fitness, multimodal nutrition vision, 3D workout coaching, and real-time pose estimation app built with **Flutter**, **Riverpod**, **GoRouter**, **Firebase**, **Google ML Kit**, and **Gemini**.

---

## Architecture Overview

```text
lib/
├── core/
│   ├── constants/        # Palette, spacing, runtime GEMINI_API_KEY config
│   ├── router/           # GoRouter + StatefulShellRoute + AI Coach orb shell
│   ├── services/         # GeminiAIService, NotificationService, TTSService, FirebaseBootstrapService
│   ├── theme/            # Obsidian/Volt-Lime dark ThemeData & glassmorphic widgets
│   └── utils/            # Mifflin-St Jeor metabolic calculator, atan2 pose math, formatters
├── features/
│   ├── auth/             # Email/Password, Google Sign-In, and Offline Demo Mode
│   ├── ai_coach/         # Conversational onboarding, 7-day plan engine, persistent AI Coach drawer
│   ├── dashboard/        # Calorie/Macro rings, hydration, today's split, 7D/30D/90D fl_chart telemetry
│   ├── pose_trainer/     # Live CameraPreview, ML Kit pose detector, neon CustomPainter, rep state machine
│   ├── nutrition/        # AI Food Vision scanner, 0.5x-2.0x portion slider, manual logging
│   ├── workouts_3d/      # 3D motion loop video player + interactive .glb model_viewer_plus anatomy
│   └── reminders/        # Timezone-aware workout, meal, and hydration notifications
└── main.dart
```

---

## Quick Setup

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Configure Firebase (Optional for Offline Demo Mode)
The app boots gracefully in **Local Demo Mode** before Firebase is configured. To enable Cloud Auth, Cloud Firestore sync, and Storage:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Then deploy the included security rules and indexes:
```bash
npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes
```

### 3. Pass Gemini API Key Securely
Never commit API keys. Launch with `--dart-define`:
```bash
flutter run --dart-define=GEMINI_API_KEY=your_gemini_api_key
```
(You can also set a temporary session key inside **Habits & Settings -> Gemini Vision & Coach Key**.)

### 4. Add Custom 3D Assets (Optional)
- Place `.mp4` 3D motion loops in `assets/videos/` (`squat_loop.mp4`, `pushup_loop.mp4`, etc.).
- Place `.glb` anatomy models in `assets/models/`.
- Update paths/URLs centrally in `lib/features/workouts_3d/data/exercise_media_repository.dart`.

### 5. Verify Static Analysis & Unit Tests
```bash
flutter analyze
flutter test
```
