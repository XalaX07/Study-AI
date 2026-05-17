// lib/providers/app_provider.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  // ─── State ────────────────────────────────────────────────────────────────

  int _streakDays = 14;
  int _totalXP = 1240;
  bool _isPremium = false;
  int _dailyQueriesUsed = 0;
  List<FlashcardDeck> _decks = [];
  List<StudySession> _sessions = [];
  List<PDFDocument> _documents = [];
  List<ChatMessage> _chatHistory = [];
  String? _currentSubject;

  // ─── Getters ──────────────────────────────────────────────────────────────

  int get streakDays => _streakDays;
  int get totalXP => _totalXP;
  bool get isPremium => _isPremium;
  int get dailyQueriesUsed => _dailyQueriesUsed;
  int get dailyQueriesRemaining =>
      _isPremium ? 999 : (AppConstants.freeAiQueriesPerDay - _dailyQueriesUsed);
  bool get canUseAI =>
      _isPremium || _dailyQueriesUsed < AppConstants.freeAiQueriesPerDay;
  List<FlashcardDeck> get decks => List.unmodifiable(_decks);
  List<StudySession> get sessions => List.unmodifiable(_sessions);
  List<PDFDocument> get documents => List.unmodifiable(_documents);
  List<ChatMessage> get chatHistory => List.unmodifiable(_chatHistory);
  String? get currentSubject => _currentSubject;

  List<StudySession> get todaySessions {
    final now = DateTime.now();
    return _sessions.where((s) {
      final d = s.scheduledAt;
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  // ─── Init ─────────────────────────────────────────────────────────────────

  AppProvider() {
    _loadData();
    _seedSampleData();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _streakDays = prefs.getInt(AppConstants.keyStreak) ?? 14;
      _totalXP = prefs.getInt(AppConstants.keyXP) ?? 1240;
      _isPremium = prefs.getBool(AppConstants.keyIsPremium) ?? false;

      final sessionsJson = prefs.getString(AppConstants.keySessions);
      if (sessionsJson != null) {
        final list = jsonDecode(sessionsJson) as List;
        _sessions = list.map((e) => StudySession.fromJson(e)).toList();
      }

      final decksJson = prefs.getString(AppConstants.keyFlashcards);
      if (decksJson != null) {
        final list = jsonDecode(decksJson) as List;
        _decks = list.map((e) => FlashcardDeck.fromJson(e)).toList();
      }

      notifyListeners();
    } catch (_) {}
  }

  void _seedSampleData() {
    if (_sessions.isEmpty) {
      final now = DateTime.now();
      _sessions = [
        StudySession(
          id: 's1', subject: 'Organic Chemistry',
          type: 'flashcards',
          scheduledAt: DateTime(now.year, now.month, now.day, 9, 0),
          durationMinutes: 45, colorIndex: 0,
        ),
        StudySession(
          id: 's2', subject: 'Calculus — Integration',
          type: 'quiz',
          scheduledAt: DateTime(now.year, now.month, now.day, 11, 30),
          durationMinutes: 30, colorIndex: 1,
        ),
        StudySession(
          id: 's3', subject: 'English Literature',
          type: 'pdf',
          scheduledAt: DateTime(now.year, now.month, now.day, 15, 0),
          durationMinutes: 60, colorIndex: 2,
        ),
        StudySession(
          id: 's4', subject: 'Physics — Waves',
          type: 'revision',
          scheduledAt: DateTime(now.year, now.month, now.day + 1, 10, 0),
          durationMinutes: 45, colorIndex: 3,
        ),
      ];
    }

    if (_decks.isEmpty) {
      _decks = [
        FlashcardDeck(
          id: 'd1',
          title: 'Organic Chemistry Fundamentals',
          subject: 'Chemistry',
          colorIndex: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
          cards: [
            Flashcard(id: 'f1', question: 'What is a functional group?',
                answer: 'A specific group of atoms within a molecule that is responsible for the characteristic chemical reactions of that molecule.',
                hint: 'Think about what makes each organic compound unique'),
            Flashcard(id: 'f2', question: 'What is electronegativity?',
                answer: 'The tendency of an atom to attract a shared pair of electrons towards itself in a covalent bond.',
                hint: 'Related to position on the periodic table'),
            Flashcard(id: 'f3', question: 'Define a covalent bond.',
                answer: 'A chemical bond formed by the sharing of one or more electron pairs between atoms.',
                isKnown: true),
            Flashcard(id: 'f4', question: 'What is an isomer?',
                answer: 'Molecules with the same molecular formula but different structural arrangements.',
                isKnown: true),
            Flashcard(id: 'f5', question: 'What is chirality?',
                answer: 'A property of a molecule that makes it non-superimposable on its mirror image, like left and right hands.'),
          ],
        ),
        FlashcardDeck(
          id: 'd2',
          title: 'Calculus Key Formulas',
          subject: 'Mathematics',
          colorIndex: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          cards: [
            Flashcard(id: 'f6', question: 'What is the power rule for differentiation?',
                answer: 'd/dx [xⁿ] = n·xⁿ⁻¹',
                hint: 'Bring the exponent down and reduce it by one'),
            Flashcard(id: 'f7', question: 'What is the chain rule?',
                answer: 'd/dx[f(g(x))] = f\'(g(x)) · g\'(x)',
                isKnown: true),
            Flashcard(id: 'f8', question: 'State the Fundamental Theorem of Calculus.',
                answer: 'If F is an antiderivative of f, then ∫[a to b] f(x)dx = F(b) − F(a)'),
          ],
        ),
      ];
    }
  }

  Future<void> _saveSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.keySessions,
      jsonEncode(_sessions.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _saveDecks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.keyFlashcards,
      jsonEncode(_decks.map((d) => d.toJson()).toList()),
    );
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  void addXP(int amount) {
    _totalXP += amount;
    notifyListeners();
    _saveXP();
  }

  Future<void> _saveXP() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.keyXP, _totalXP);
  }

  void incrementDailyQueries() {
    _dailyQueriesUsed++;
    notifyListeners();
  }

  void addChatMessage(ChatMessage message) {
    _chatHistory.add(message);
    notifyListeners();
  }

  void updateLastMessage(ChatMessage updated) {
    final idx = _chatHistory.indexWhere((m) => m.id == updated.id);
    if (idx != -1) {
      _chatHistory[idx] = updated;
      notifyListeners();
    }
  }

  void clearChat() {
    _chatHistory.clear();
    notifyListeners();
  }

  void setCurrentSubject(String? subject) {
    _currentSubject = subject;
    notifyListeners();
  }

  void addDeck(FlashcardDeck deck) {
    _decks.insert(0, deck);
    notifyListeners();
    _saveDecks();
  }

  void updateDeck(FlashcardDeck deck) {
    final idx = _decks.indexWhere((d) => d.id == deck.id);
    if (idx != -1) {
      _decks[idx] = deck;
      notifyListeners();
      _saveDecks();
    }
  }

  void deleteDeck(String id) {
    _decks.removeWhere((d) => d.id == id);
    notifyListeners();
    _saveDecks();
  }

  void addSession(StudySession session) {
    _sessions.add(session);
    notifyListeners();
    _saveSessions();
  }

  void completeSession(String id) {
    final idx = _sessions.indexWhere((s) => s.id == id);
    if (idx != -1) {
      _sessions[idx].isCompleted = true;
      notifyListeners();
      _saveSessions();
    }
  }

  void deleteSession(String id) {
    _sessions.removeWhere((s) => s.id == id);
    notifyListeners();
    _saveSessions();
  }

  void addDocument(PDFDocument doc) {
    _documents.insert(0, doc);
    notifyListeners();
  }

  void updateDocument(PDFDocument doc) {
    final idx = _documents.indexWhere((d) => d.id == doc.id);
    if (idx != -1) {
      _documents[idx] = doc;
      notifyListeners();
    }
  }

  void setPremium(bool value) {
    _isPremium = value;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setBool(AppConstants.keyIsPremium, value));
  }

  // ─── Stats ────────────────────────────────────────────────────────────────

  int get totalCards => _decks.fold(0, (sum, d) => sum + d.cards.length);
  int get knownCards => _decks.fold(0, (sum, d) => sum + d.knownCount);
  int get completedSessions => _sessions.where((s) => s.isCompleted).length;
  double get overallProgress => totalCards == 0 ? 0 : knownCards / totalCards;

  String get xpLevel {
    if (_totalXP < 500) return 'Beginner';
    if (_totalXP < 1500) return 'Learner';
    if (_totalXP < 3000) return 'Scholar';
    if (_totalXP < 6000) return 'Expert';
    return 'Master';
  }
}
