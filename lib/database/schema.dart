const int kDatabaseVersion = 1;
const String kDatabaseName = 'ccse_prep.db';
const String kBundledDbAsset = 'assets/questions.db';

const String kCreateQuizResult = '''
  CREATE TABLE IF NOT EXISTS QuizResult (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    date TEXT NOT NULL,
    mode TEXT NOT NULL,
    categoryId INTEGER,
    score INTEGER NOT NULL DEFAULT 0,
    totalQuestions INTEGER NOT NULL DEFAULT 0,
    timeTakenSeconds INTEGER NOT NULL DEFAULT 0,
    skippedCount INTEGER NOT NULL DEFAULT 0
  )
''';

const String kCreateQuestionAnswer = '''
  CREATE TABLE IF NOT EXISTS QuestionAnswer (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    quizResultId INTEGER NOT NULL,
    questionId INTEGER NOT NULL,
    selectedAnswer INTEGER,
    isCorrect INTEGER,
    isSkipped INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE,
    FOREIGN KEY (questionId) REFERENCES Question(id)
  )
''';

const String kCreateInProgressQuiz = '''
  CREATE TABLE IF NOT EXISTS InProgressQuiz (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    quizResultId INTEGER NOT NULL,
    currentQuestionIndex INTEGER NOT NULL,
    quizStartTimeMs INTEGER NOT NULL,
    elapsedTimeBeforePauseMs INTEGER NOT NULL DEFAULT 0,
    isPaused INTEGER NOT NULL DEFAULT 0,
    pauseStartMs INTEGER,
    lastUpdatedMs INTEGER NOT NULL,
    FOREIGN KEY (quizResultId) REFERENCES QuizResult(id) ON DELETE CASCADE
  )
''';

const String kCreateDailyStats = '''
  CREATE TABLE IF NOT EXISTS DailyStats (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    date TEXT NOT NULL UNIQUE,
    totalAnswered INTEGER NOT NULL DEFAULT 0,
    totalCorrect INTEGER NOT NULL DEFAULT 0,
    totalSkipped INTEGER NOT NULL DEFAULT 0,
    quizzesCompleted INTEGER NOT NULL DEFAULT 0
  )
''';

const String kCreateUserProgress = '''
  CREATE TABLE IF NOT EXISTS UserProgress (
    id INTEGER PRIMARY KEY,
    totalPoints INTEGER NOT NULL DEFAULT 0,
    level TEXT NOT NULL DEFAULT 'bronze',
    correctStreak INTEGER NOT NULL DEFAULT 0,
    dailyStreakDays INTEGER NOT NULL DEFAULT 0,
    lastQuizDateUtc TEXT,
    questionsVersion INTEGER NOT NULL DEFAULT 1,
    createdAt TEXT NOT NULL,
    updatedAt TEXT NOT NULL
  )
''';

const String kCreateAchievement = '''
  CREATE TABLE IF NOT EXISTS Achievement (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    userId INTEGER NOT NULL DEFAULT 1,
    achievementType TEXT NOT NULL,
    unlockedAt TEXT NOT NULL,
    FOREIGN KEY (userId) REFERENCES UserProgress(id)
  )
''';

const String kCreateQuestionStat = '''
  CREATE TABLE IF NOT EXISTS QuestionStat (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    questionId INTEGER NOT NULL UNIQUE,
    timesAnswered INTEGER NOT NULL DEFAULT 0,
    timesCorrect INTEGER NOT NULL DEFAULT 0,
    timesSkipped INTEGER NOT NULL DEFAULT 0,
    lastInteracted TEXT,
    FOREIGN KEY (questionId) REFERENCES Question(id)
  )
''';

const List<String> kAppTableStatements = [
  kCreateQuizResult,
  kCreateQuestionAnswer,
  kCreateInProgressQuiz,
  kCreateDailyStats,
  kCreateUserProgress,
  kCreateAchievement,
  kCreateQuestionStat,
];

const List<String> kIndexStatements = [
  'CREATE INDEX IF NOT EXISTS idx_question_answer_quiz ON QuestionAnswer(quizResultId)',
  'CREATE INDEX IF NOT EXISTS idx_question_answer_question ON QuestionAnswer(questionId)',
  'CREATE INDEX IF NOT EXISTS idx_quiz_result_date ON QuizResult(date)',
  'CREATE INDEX IF NOT EXISTS idx_daily_stats_date ON DailyStats(date)',
  'CREATE INDEX IF NOT EXISTS idx_question_stat_question ON QuestionStat(questionId)',
  'CREATE INDEX IF NOT EXISTS idx_in_progress_quiz_last_updated ON InProgressQuiz(lastUpdatedMs)',
];
