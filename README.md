# Quiz Mobile App

A Flutter mobile application for exam preparation through interactive quizzes, gamification, and progress tracking. Originally built for the Spanish citizenship exam (CCSE), the app is designed to be easily adapted for any multiple-choice exam.

![Flutter](https://img.shields.io/badge/Flutter-3.12+-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.12+-0175C2?logo=dart)
![License](https://img.shields.io/badge/license-MIT-blue)

## Features

### Quiz Modes
- **Category Practice** — Focus on specific topics with configurable question counts (5, 10, 15, or all)
- **Full Simulation** — Timed exam simulation with fixed question distribution matching real exam formats

### Gamification
- **Points System** — Earn +10 for correct answers, -5 for incorrect (floor at 0)
- **Level Progression** — Bronze → Silver → Gold → Platinum
- **Achievements** — Unlock badges for milestones (first quiz, perfect scores, streaks, etc.)
- **Streak Tracking** — Daily and consecutive correct answer streaks

### Progress Tracking
- **Performance Analytics** — Accuracy by category, weak area identification, rolling 7-day charts
- **Quiz History** — Review past attempts with detailed question-by-question breakdowns
- **Visual Feedback** — Color-coded answers (green/red/gray) for quick review

### User Experience
- **Offline-First** — All questions stored locally in SQLite, no internet required
- **Responsive Design** — Optimized for mobile screens with Material 3 design
- **Persistent Progress** — Quiz state saved even if app is closed mid-quiz
- **Customizable** — Easy to swap question sets and categories for different exams

## Screenshots

| Home Screen | Quiz Mode | Results | Progress |
|-------------|-----------|---------|----------|
| ![Home](docs/screenshots/home.png) | ![Quiz](docs/screenshots/quiz.png) | ![Results](docs/screenshots/results.png) | ![Progress](docs/screenshots/progress.png) |

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.12+ / Dart 3.12+ |
| State Management | Riverpod 3.3+ |
| Local Database | sqflite (SQLite) |
| Navigation | GoRouter 17.3+ |
| Charts | fl_chart 1.2+ |
| Typography | Google Fonts (Outfit, DM Sans, Roboto Mono) |

## Architecture

The app follows a **repository pattern** with **Riverpod dependency injection**:

```
lib/
├── database/          # SQLite initialization and schema
├── models/            # Data classes (Question, QuizResult, UserProgress, etc.)
├── providers/         # Riverpod state management
├── repositories/      # Database access layer
├── routing/           # GoRouter configuration
├── screens/           # UI screens (9 total)
├── theme/             # Colors, typography, Material 3 theme
└── widgets/           # Reusable UI components
```

**Key Components:**
- `DatabaseHelper` — Singleton managing SQLite connection and migrations
- `QuizSession` — ChangeNotifier orchestrating quiz lifecycle
- `AchievementChecker` — Centralized achievement unlock logic
- Repository classes — Wrap database operations for questions, quizzes, and progress

## Getting Started

### Prerequisites
- Flutter SDK 3.12 or higher
- Dart SDK 3.12 or higher
- Android Studio / Xcode (for mobile development)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/Quiz-mobile-app.git
   cd Quiz-mobile-app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

### Building for Production

**Android APK:**
```bash
flutter build apk --release
```

**iOS (requires macOS):**
```bash
flutter build ios --release
```

## Customizing for Your Exam

The app is designed to be easily adapted for different exams:

### 1. Replace Questions
The question bank is stored in `assets/questions.db`. To customize:

1. Prepare your questions in JSON format:
   ```json
   {
     "id": 1,
     "category_id": 1,
     "question_text": "Your question here?",
     "option_a": "Option A",
     "option_b": "Option B",
     "option_c": "Option C",
     "option_d": "Option D",
     "correct_option": "a",
     "explanation": "Why this is correct"
   }
   ```

2. Use the provided Python scripts in `scripts/` to convert your data to SQLite:
   ```bash
   python scripts/create_questions_db.py
   ```

3. Update category names in the database to match your exam topics

### 2. Adjust Quiz Configuration
Edit `lib/models/quiz_mode.dart` to change:
- Question distribution per category
- Time limits
- Quiz modes

### 3. Customize Gamification
Modify achievement definitions in `lib/models/achievement_definitions.dart`:
- Point values
- Level thresholds
- Achievement types and descriptions

### 4. Update Branding
- Colors: `lib/theme/app_colors.dart`
- Typography: `lib/theme/app_theme.dart`
- App name: `pubspec.yaml` and platform-specific configs

## Project Structure

```
Quiz-mobile-app/
├── assets/
│   ├── fonts/              # Bundled fonts
│   └── questions.db        # Question database
├── docs/
│   ├── DESIGN.md           # Design system documentation
│   ├── PLAN.md             # Project plan and architecture
│   └── screenshots/        # App screenshots
├── lib/
│   ├── main.dart           # App entry point
│   ├── database/           # SQLite setup
│   ├── models/             # 12 data models
│   ├── providers/          # Riverpod state management
│   ├── repositories/       # Database access layer
│   ├── routing/            # Navigation config
│   ├── screens/            # 9 UI screens
│   ├── theme/              # Design tokens
│   └── widgets/            # Reusable components
├── scripts/
│   ├── extract_questions.py    # PDF to JSON parser
│   └── create_questions_db.py  # JSON to SQLite converter
└── test/                   # Unit and widget tests
```

## Database Schema

The app uses 8 SQLite tables:
- `Category` — Exam topics (bundled with questions)
- `Question` — Quiz questions with options and answers
- `QuizResult` — Quiz attempt history
- `QuestionAnswer` — Per-question responses
- `InProgressQuiz` — Saved quiz state (singleton)
- `DailyStats` — Daily aggregated statistics
- `UserProgress` — Points, level, streaks (singleton)
- `Achievement` — Unlocked achievements
- `QuestionStat` — Per-question accuracy tracking

## Contributing

Contributions are welcome! Areas where you can help:
- Bug fixes (see `docs/BUG_FIXES.md` for known issues)
- New features and enhancements
- Test coverage improvements
- Documentation updates
- Translations for internationalization

Please open an issue or submit a pull request.

## Known Issues

See `docs/BUG_FIXES.md` for a list of known issues and their priority levels.

## Roadmap

- [ ] Dark mode support
- [ ] iOS App Store release
- [ ] Spaced repetition algorithm
- [ ] Export/import progress
- [ ] Multi-language support
- [ ] Cloud sync for cross-device progress
- [ ] Custom quiz creation by users

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with [Flutter](https://flutter.dev/)
- State management by [Riverpod](https://riverpod.dev/)
- Typography by [Google Fonts](https://fonts.google.com/)
- Original question set from Spanish Ministry of Justice CCSE manual

## Contact

For questions or feedback, please open an issue on GitHub.

---

**Note:** This app is a study tool and is not affiliated with or endorsed by any official examination body.
