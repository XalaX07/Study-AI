// lib/screens/quiz_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // ─── Phase: setup | loading | active | results
  String _phase = 'setup';
  String _topic = '';
  int _questionCount = 5;
  String _difficulty = 'medium';
  List<QuizQuestion> _questions = [];
  int _currentIndex = 0;
  bool _showExplanation = false;
  int _score = 0;

  final TextEditingController _topicController = TextEditingController();

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  Future<void> _generateQuiz() async {
    final topic = _topicController.text.trim();
    if (topic.isEmpty) {
      showError(context, 'Please enter a topic');
      return;
    }

    final provider = context.read<AppProvider>();
    if (!provider.canUseAI) {
      showError(context, 'Daily limit reached. Upgrade to Premium!');
      return;
    }

    setState(() { _phase = 'loading'; _topic = topic; });
    provider.incrementDailyQueries();

    try {
      final questions = await AIService.generateQuiz(
        topic: topic,
        questionCount: _questionCount,
        difficulty: _difficulty,
      );
      setState(() {
        _questions = questions;
        _currentIndex = 0;
        _score = 0;
        _phase = 'active';
        _showExplanation = false;
      });
    } catch (e) {
      setState(() => _phase = 'setup');
      if (mounted) showError(context, e.toString());
    }
  }

  void _selectAnswer(int index) {
    if (_questions[_currentIndex].isAnswered) return;
    setState(() {
      _questions[_currentIndex].selectedIndex = index;
      if (_questions[_currentIndex].isCorrect) _score++;
      _showExplanation = true;
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _showExplanation = false;
      });
    } else {
      setState(() => _phase = 'results');
      final provider = context.read<AppProvider>();
      provider.addXP(AppConstants.xpPerQuiz + _score * 3);
    }
  }

  void _reset() => setState(() {
    _phase = 'setup';
    _questions = [];
    _topicController.clear();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => _phase == 'setup' ? Navigator.pop(context) : _reset(),
        ),
        title: Text(
          _phase == 'setup' ? 'Quiz Generator'
              : _phase == 'loading' ? 'Generating…'
              : _phase == 'results' ? 'Results'
              : 'Question ${_currentIndex + 1} / ${_questions.length}',
          style: GoogleFonts.syne(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_phase == 'active')
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: _ScorePill(score: _score, total: _currentIndex)),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_phase) {
          'setup' => _SetupView(
            controller: _topicController,
            questionCount: _questionCount,
            difficulty: _difficulty,
            onCountChanged: (v) => setState(() => _questionCount = v),
            onDifficultyChanged: (v) => setState(() => _difficulty = v),
            onGenerate: _generateQuiz,
          ),
          'loading' => _LoadingView(topic: _topic),
          'active' => _QuizView(
            question: _questions[_currentIndex],
            showExplanation: _showExplanation,
            onSelect: _selectAnswer,
            onNext: _nextQuestion,
            isLast: _currentIndex == _questions.length - 1,
          ),
          'results' => _ResultsView(
            score: _score,
            total: _questions.length,
            questions: _questions,
            onRestart: _reset,
          ),
          _ => const SizedBox(),
        },
      ),
    );
  }
}

// ─── Setup View ───────────────────────────────────────────────────────────────

class _SetupView extends StatelessWidget {
  final TextEditingController controller;
  final int questionCount;
  final String difficulty;
  final Function(int) onCountChanged;
  final Function(String) onDifficultyChanged;
  final VoidCallback onGenerate;

  const _SetupView({
    required this.controller, required this.questionCount,
    required this.difficulty, required this.onCountChanged,
    required this.onDifficultyChanged, required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Topic field
        Text('What topic should I quiz you on?',
            style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          style: GoogleFonts.dmSans(fontSize: 15),
          decoration: InputDecoration(
            hintText: 'e.g. Photosynthesis, French Revolution, Calculus...',
            prefixIcon: const Icon(Icons.topic_outlined, color: AppColors.brand),
          ),
        ),

        const SizedBox(height: 24),

        // Question count
        Text('Number of questions',
            style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(children: [5, 10, 15, 20].map((n) {
          final selected = questionCount == n;
          return Expanded(
            child: GestureDetector(
              onTap: () => onCountChanged(n),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? AppColors.brand : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? AppColors.brand : AppColors.border, width: 0.5,
                  ),
                ),
                child: Text('$n',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.syne(fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textSecondary)),
              ),
            ),
          );
        }).toList()),

        const SizedBox(height: 24),

        // Difficulty
        Text('Difficulty',
            style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(children: ['easy', 'medium', 'hard'].map((d) {
          final selected = difficulty == d;
          final color = d == 'easy' ? AppColors.success
              : d == 'medium' ? AppColors.accent : AppColors.danger;
          return Expanded(
            child: GestureDetector(
              onTap: () => onDifficultyChanged(d),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? color.withOpacity(0.1) : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? color : AppColors.border, width: selected ? 1.5 : 0.5),
                ),
                child: Text(d[0].toUpperCase() + d.substring(1),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.syne(fontWeight: FontWeight.w700,
                        color: selected ? color : AppColors.textSecondary)),
              ),
            ),
          );
        }).toList()),

        const SizedBox(height: 32),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onGenerate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate Quiz'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          ),
        ),

        const SizedBox(height: 12),
        Center(child: Text('Uses 1 AI credit',
            style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textHint))),
      ]),
    );
  }
}

// ─── Loading View ─────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  final String topic;
  const _LoadingView({required this.topic});

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 80, height: 80,
        decoration: const BoxDecoration(color: AppColors.brandLight, shape: BoxShape.circle),
        child: const Icon(Icons.auto_awesome, size: 36, color: AppColors.brand),
      ),
      const SizedBox(height: 20),
      Text('Generating your quiz…',
          style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text('Topic: $topic', style: GoogleFonts.dmSans(color: AppColors.textSecondary, fontSize: 14)),
      const SizedBox(height: 24),
      const LoadingDots(),
    ]));
  }
}

// ─── Quiz View ────────────────────────────────────────────────────────────────

class _QuizView extends StatelessWidget {
  final QuizQuestion question;
  final bool showExplanation;
  final Function(int) onSelect;
  final VoidCallback onNext;
  final bool isLast;

  const _QuizView({
    required this.question, required this.showExplanation,
    required this.onSelect, required this.onNext, required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Question
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.brandDark, AppColors.brand],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(question.question,
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 16, height: 1.5)),
        ),
        const SizedBox(height: 20),

        // Options
        ...question.options.asMap().entries.map((e) {
          final i = e.key;
          final option = e.value;
          final answered = question.isAnswered;
          final selected = question.selectedIndex == i;
          final correct = i == question.correctIndex;

          Color borderColor = AppColors.border;
          Color bgColor = Theme.of(context).cardColor;
          Color textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;

          if (answered) {
            if (correct) {
              bgColor = AppColors.successLight;
              borderColor = AppColors.success;
              textColor = AppColors.success;
            } else if (selected && !correct) {
              bgColor = AppColors.dangerLight;
              borderColor = AppColors.danger;
              textColor = AppColors.danger;
            }
          } else if (selected) {
            bgColor = AppColors.brandLight;
            borderColor = AppColors.brand;
          }

          return GestureDetector(
            onTap: () => onSelect(i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: answered && (correct || selected) ? 1.5 : 0.5),
              ),
              child: Row(children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: answered && correct ? AppColors.success
                        : answered && selected ? AppColors.danger
                        : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: answered && correct
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : answered && selected
                          ? const Icon(Icons.close, size: 16, color: Colors.white)
                          : Text(String.fromCharCode(65 + i),
                              style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary))),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(option,
                    style: GoogleFonts.dmSans(fontSize: 14, color: textColor, height: 1.4))),
              ]),
            ),
          );
        }),

        // Explanation
        if (showExplanation && question.explanation != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.brandMid.withOpacity(0.3), width: 0.5),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lightbulb_outline, color: AppColors.brand, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text(question.explanation!,
                  style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.brand, height: 1.5))),
            ]),
          ),
        ],

        const SizedBox(height: 20),

        if (question.isAnswered)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: question.isCorrect ? AppColors.success : AppColors.brand,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(isLast ? 'See Results' : 'Next Question',
                  style: GoogleFonts.syne(fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
    );
  }
}

// ─── Results View ─────────────────────────────────────────────────────────────

class _ResultsView extends StatelessWidget {
  final int score;
  final int total;
  final List<QuizQuestion> questions;
  final VoidCallback onRestart;

  const _ResultsView({
    required this.score, required this.total,
    required this.questions, required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (score / total * 100).round();
    final color = pct >= 80 ? AppColors.success : pct >= 50 ? AppColors.accent : AppColors.danger;
    final xpEarned = AppConstants.xpPerQuiz + score * 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 12),
        // Score circle
        Container(
          width: 130, height: 130,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 3),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$pct%', style: GoogleFonts.syne(fontSize: 36, fontWeight: FontWeight.w800, color: color)),
            Text('$score / $total correct', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
          ]),
        ),
        const SizedBox(height: 20),
        Text(
          pct >= 80 ? 'Excellent work! 🎉' : pct >= 50 ? 'Good effort! 💪' : 'Keep practising! 📚',
          style: GoogleFonts.syne(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        XPChip(xpEarned),
        const SizedBox(height: 24),

        // Question review
        Text('Review', style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...questions.map((q) {
          final correct = q.isCorrect;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Row(children: [
              Icon(correct ? Icons.check_circle : Icons.cancel,
                  color: correct ? AppColors.success : AppColors.danger, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.question, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500)),
                if (!correct) ...[
                  const SizedBox(height: 2),
                  Text('Correct: ${q.options[q.correctIndex]}',
                      style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.success)),
                ],
              ])),
            ]),
          );
        }),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onRestart,
            icon: const Icon(Icons.refresh),
            label: const Text('New Quiz'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ),
      ]),
    );
  }
}

// ─── Score Pill ───────────────────────────────────────────────────────────────

class _ScorePill extends StatelessWidget {
  final int score;
  final int total;
  const _ScorePill({required this.score, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text('$score / $total',
          style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.success)),
    );
  }
}
