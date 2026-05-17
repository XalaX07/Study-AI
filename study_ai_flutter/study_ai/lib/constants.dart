// lib/constants.dart
class AppConstants {
  // ⚠️  Replace with your Anthropic API key
  static const String apiKey = 'YOUR_ANTHROPIC_API_KEY_HERE';
  static const String model = 'claude-sonnet-4-20250514';
  static const String apiUrl = 'https://api.anthropic.com/v1/messages';
  static const String anthropicVersion = '2023-06-01';
  static const int maxTokens = 1024;

  // App info
  static const String appName = 'studyAI';
  static const String appVersion = '1.0.0';

  // Shared prefs keys
  static const String keyStreak = 'streak_days';
  static const String keyXP = 'total_xp';
  static const String keyIsPremium = 'is_premium';
  static const String keySessions = 'study_sessions';
  static const String keyFlashcards = 'flashcard_decks';

  // Gamification
  static const int xpPerQuiz = 15;
  static const int xpPerFlashcard = 5;
  static const int xpPerSummary = 20;

  // Free tier limits
  static const int freeAiQueriesPerDay = 5;
}
