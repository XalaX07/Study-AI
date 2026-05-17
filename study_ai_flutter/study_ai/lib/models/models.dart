// lib/models/models.dart
import 'dart:convert';

// ─── Chat Message ───────────────────────────────────────────────────────────

class ChatMessage {
  final String id;
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final bool isLoading;

  ChatMessage({
    required this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.isLoading = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'],
    content: json['content'],
    isUser: json['isUser'],
    timestamp: DateTime.parse(json['timestamp']),
  );
}

// ─── Flashcard ───────────────────────────────────────────────────────────────

class Flashcard {
  final String id;
  final String question;
  final String answer;
  final String? hint;
  bool isKnown;
  int reviewCount;
  DateTime? lastReviewed;

  Flashcard({
    required this.id,
    required this.question,
    required this.answer,
    this.hint,
    this.isKnown = false,
    this.reviewCount = 0,
    this.lastReviewed,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'answer': answer,
    'hint': hint,
    'isKnown': isKnown,
    'reviewCount': reviewCount,
    'lastReviewed': lastReviewed?.toIso8601String(),
  };

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
    id: json['id'],
    question: json['question'],
    answer: json['answer'],
    hint: json['hint'],
    isKnown: json['isKnown'] ?? false,
    reviewCount: json['reviewCount'] ?? 0,
    lastReviewed: json['lastReviewed'] != null ? DateTime.parse(json['lastReviewed']) : null,
  );
}

// ─── Flashcard Deck ─────────────────────────────────────────────────────────

class FlashcardDeck {
  final String id;
  final String title;
  final String subject;
  final List<Flashcard> cards;
  final DateTime createdAt;
  final int colorIndex;

  FlashcardDeck({
    required this.id,
    required this.title,
    required this.subject,
    required this.cards,
    required this.createdAt,
    this.colorIndex = 0,
  });

  int get knownCount => cards.where((c) => c.isKnown).length;
  double get progress => cards.isEmpty ? 0 : knownCount / cards.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subject': subject,
    'cards': cards.map((c) => c.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'colorIndex': colorIndex,
  };

  factory FlashcardDeck.fromJson(Map<String, dynamic> json) => FlashcardDeck(
    id: json['id'],
    title: json['title'],
    subject: json['subject'],
    cards: (json['cards'] as List).map((c) => Flashcard.fromJson(c)).toList(),
    createdAt: DateTime.parse(json['createdAt']),
    colorIndex: json['colorIndex'] ?? 0,
  );
}

// ─── Quiz Question ───────────────────────────────────────────────────────────

class QuizQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String? explanation;
  int? selectedIndex;

  QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.selectedIndex,
  });

  bool get isAnswered => selectedIndex != null;
  bool get isCorrect => selectedIndex == correctIndex;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final options = List<String>.from(json['options'] ?? []);
    return QuizQuestion(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      question: json['question'] ?? '',
      options: options,
      correctIndex: json['correctIndex'] ?? 0,
      explanation: json['explanation'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'options': options,
    'correctIndex': correctIndex,
    'explanation': explanation,
  };
}

// ─── Study Session ───────────────────────────────────────────────────────────

class StudySession {
  final String id;
  final String subject;
  final String type; // 'flashcards', 'quiz', 'reading', 'revision'
  final DateTime scheduledAt;
  final int durationMinutes;
  bool isCompleted;
  final int colorIndex;

  StudySession({
    required this.id,
    required this.subject,
    required this.type,
    required this.scheduledAt,
    required this.durationMinutes,
    this.isCompleted = false,
    this.colorIndex = 0,
  });

  String get typeLabel {
    switch (type) {
      case 'flashcards': return 'Flashcards';
      case 'quiz': return 'Quiz';
      case 'reading': return 'Reading';
      case 'revision': return 'Revision';
      case 'pdf': return 'PDF Summary';
      default: return 'Study';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject,
    'type': type,
    'scheduledAt': scheduledAt.toIso8601String(),
    'durationMinutes': durationMinutes,
    'isCompleted': isCompleted,
    'colorIndex': colorIndex,
  };

  factory StudySession.fromJson(Map<String, dynamic> json) => StudySession(
    id: json['id'],
    subject: json['subject'],
    type: json['type'],
    scheduledAt: DateTime.parse(json['scheduledAt']),
    durationMinutes: json['durationMinutes'],
    isCompleted: json['isCompleted'] ?? false,
    colorIndex: json['colorIndex'] ?? 0,
  );
}

// ─── PDF Document ────────────────────────────────────────────────────────────

class PDFDocument {
  final String id;
  final String name;
  final String path;
  final DateTime addedAt;
  String? summary;
  bool isSummarized;
  final int pageCount;

  PDFDocument({
    required this.id,
    required this.name,
    required this.path,
    required this.addedAt,
    this.summary,
    this.isSummarized = false,
    this.pageCount = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'path': path,
    'addedAt': addedAt.toIso8601String(),
    'summary': summary,
    'isSummarized': isSummarized,
    'pageCount': pageCount,
  };

  factory PDFDocument.fromJson(Map<String, dynamic> json) => PDFDocument(
    id: json['id'],
    name: json['name'],
    path: json['path'],
    addedAt: DateTime.parse(json['addedAt']),
    summary: json['summary'],
    isSummarized: json['isSummarized'] ?? false,
    pageCount: json['pageCount'] ?? 0,
  );
}
