// lib/services/ai_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../models/models.dart';

class AIService {
  // ─── Core API call ──────────────────────────────────────────────────────

  static Future<String> _callAPI({
    required String systemPrompt,
    required List<Map<String, String>> messages,
    int maxTokens = 1024,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(AppConstants.apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': AppConstants.apiKey,
          'anthropic-version': AppConstants.anthropicVersion,
        },
        body: jsonEncode({
          'model': AppConstants.model,
          'max_tokens': maxTokens,
          'system': systemPrompt,
          'messages': messages,
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['content'][0]['text'] as String;
      } else if (response.statusCode == 401) {
        throw AIException('Invalid API key. Please check your Anthropic API key in constants.dart');
      } else if (response.statusCode == 429) {
        throw AIException('Rate limit reached. Please wait a moment and try again.');
      } else {
        final error = jsonDecode(response.body);
        throw AIException(error['error']?['message'] ?? 'API error ${response.statusCode}');
      }
    } catch (e) {
      if (e is AIException) rethrow;
      throw AIException('Network error: ${e.toString()}');
    }
  }

  // ─── Chat / Tutor ────────────────────────────────────────────────────────

  static Future<String> chat({
    required List<ChatMessage> history,
    required String userMessage,
    String? subject,
  }) async {
    final systemPrompt = '''You are studyAI, an expert AI tutor helping students learn effectively.
${subject != null ? 'The student is currently studying: $subject.' : ''}
- Explain concepts clearly using simple language, analogies, and examples.
- Break down complex topics step by step.
- Be encouraging and supportive.
- Use formatting (bullet points, numbered lists) when helpful.
- Keep responses concise but complete.
- If you use formulas or equations, write them clearly.''';

    final messages = [
      ...history.take(10).map((m) => {
        'role': m.isUser ? 'user' : 'assistant',
        'content': m.content,
      }),
      {'role': 'user', 'content': userMessage},
    ];

    return _callAPI(systemPrompt: systemPrompt, messages: messages, maxTokens: 800);
  }

  // ─── Quiz Generator ─────────────────────────────────────────────────────

  static Future<List<QuizQuestion>> generateQuiz({
    required String topic,
    int questionCount = 5,
    String difficulty = 'medium',
  }) async {
    const systemPrompt = '''You are a quiz generator. Generate multiple-choice quiz questions.
You MUST respond with ONLY valid JSON — no markdown, no explanation, no code block backticks.
Response format (strict JSON array):
[
  {
    "id": "1",
    "question": "Question text here?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctIndex": 0,
    "explanation": "Brief explanation of why A is correct"
  }
]''';

    final userMessage =
        'Generate $questionCount $difficulty-level multiple choice questions about: $topic. '
        'Each question must have exactly 4 options. Return ONLY the JSON array.';

    final raw = await _callAPI(
      systemPrompt: systemPrompt,
      messages: [{'role': 'user', 'content': userMessage}],
      maxTokens: 2000,
    );

    // Strip possible markdown code fences
    final cleaned = raw
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final List<dynamic> parsed = jsonDecode(cleaned);
    return parsed
        .asMap()
        .entries
        .map((e) => QuizQuestion.fromJson({...e.value, 'id': (e.key + 1).toString()}))
        .toList();
  }

  // ─── Flashcard Generator ─────────────────────────────────────────────────

  static Future<List<Flashcard>> generateFlashcards({
    required String topic,
    int count = 10,
  }) async {
    const systemPrompt = '''You are a flashcard generator for students.
You MUST respond with ONLY valid JSON — no markdown, no extra text, no code block backticks.
Response format:
[
  {
    "question": "What is ...?",
    "answer": "Concise answer here",
    "hint": "Optional brief hint"
  }
]''';

    final userMessage =
        'Generate $count flashcards for studying: $topic. '
        'Questions should test key concepts. Answers should be concise (1-2 sentences). Return ONLY the JSON array.';

    final raw = await _callAPI(
      systemPrompt: systemPrompt,
      messages: [{'role': 'user', 'content': userMessage}],
      maxTokens: 2000,
    );

    final cleaned = raw
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final List<dynamic> parsed = jsonDecode(cleaned);
    return parsed.asMap().entries.map((e) {
      final item = e.value as Map<String, dynamic>;
      return Flashcard(
        id: 'fc_${DateTime.now().millisecondsSinceEpoch}_${e.key}',
        question: item['question'] ?? '',
        answer: item['answer'] ?? '',
        hint: item['hint'],
      );
    }).toList();
  }

  // ─── PDF / Text Summarizer ───────────────────────────────────────────────

  static Future<String> summarizeText({
    required String text,
    String? title,
  }) async {
    final systemPrompt = '''You are an expert academic summarizer.
Create clear, structured summaries that help students understand and remember content.
Use headings (##), bullet points, and highlight key terms in **bold**.
Include: main concepts, key definitions, important formulas, and a brief TL;DR.''';

    final truncated = text.length > 8000 ? text.substring(0, 8000) : text;
    final userMessage =
        '${title != null ? "Document: $title\n\n" : ""}Summarize this academic text:\n\n$truncated';

    return _callAPI(
      systemPrompt: systemPrompt,
      messages: [{'role': 'user', 'content': userMessage}],
      maxTokens: 1500,
    );
  }

  // ─── Study Schedule Generator ────────────────────────────────────────────

  static Future<String> generateSchedule({
    required List<String> subjects,
    required String examDate,
    required int hoursPerDay,
  }) async {
    const systemPrompt = '''You are an academic coach helping students plan effective study schedules.
Create realistic, balanced schedules using spaced repetition principles.
Format the schedule clearly with days, times, and specific activities.''';

    final userMessage =
        'Create a study schedule for these subjects: ${subjects.join(", ")}.\n'
        'Exam date: $examDate.\n'
        'Available study time: $hoursPerDay hours per day.\n'
        'Use spaced repetition and interleaving for optimal retention.';

    return _callAPI(
      systemPrompt: systemPrompt,
      messages: [{'role': 'user', 'content': userMessage}],
      maxTokens: 1000,
    );
  }

  // ─── Explain Concept ────────────────────────────────────────────────────

  static Future<String> explainConcept({
    required String concept,
    String level = 'undergraduate',
  }) async {
    final systemPrompt =
        'You are an expert teacher. Explain concepts clearly for $level students. '
        'Use analogies, examples, and simple language. Structure your explanation logically.';

    return _callAPI(
      systemPrompt: systemPrompt,
      messages: [
        {'role': 'user', 'content': 'Explain this concept clearly: $concept'},
      ],
      maxTokens: 600,
    );
  }
}

// ─── Custom Exception ────────────────────────────────────────────────────────

class AIException implements Exception {
  final String message;
  AIException(this.message);

  @override
  String toString() => message;
}
