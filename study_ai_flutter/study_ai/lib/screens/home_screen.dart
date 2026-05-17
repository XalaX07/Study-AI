// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../widgets/common_widgets.dart';
import 'quiz_screen.dart';
import 'flashcard_screen.dart';
import 'library_screen.dart';
import 'tutor_screen.dart';
import 'schedule_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // ─── Header ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: GradientHeader(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top bar
                      Row(children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            _greeting(now),
                            style: GoogleFonts.dmSans(color: Colors.white60, fontSize: 13),
                          ),
                          Text(
                            'Ready to learn?',
                            style: GoogleFonts.syne(
                              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800,
                            ),
                          ),
                        ]),
                        const Spacer(),
                        // Streak
                        _StreakBadge(days: provider.streakDays),
                        const SizedBox(width: 8),
                        // XP
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(children: [
                            const Icon(Icons.bolt, size: 14, color: Color(0xFFFFD166)),
                            const SizedBox(width: 3),
                            Text('${provider.totalXP} XP',
                                style: GoogleFonts.syne(color: Colors.white, fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ]),

                      const SizedBox(height: 18),

                      // Progress card
                      _ProgressCard(provider: provider),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ─── Body ─────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: SliverList(delegate: SliverChildListDelegate([

              // AI Tools
              SectionTitle('AI Tools', trailing: TextButton(
                onPressed: () {},
                child: Text('See all', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.brand)),
              )),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.05,
                children: [
                  ToolCard(
                    icon: Icons.picture_as_pdf_outlined,
                    label: 'PDF Summarizer',
                    description: 'Upload any lecture or textbook chapter',
                    color: AppColors.brand,
                    bgColor: AppColors.brandLight,
                    badge: 'AI powered',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LibraryScreen())),
                  ),
                  ToolCard(
                    icon: Icons.quiz_outlined,
                    label: 'Quiz Generator',
                    description: 'Auto-generate MCQs from your notes',
                    color: AppColors.danger,
                    bgColor: AppColors.dangerLight,
                    badge: '+15 XP',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizScreen())),
                  ),
                  ToolCard(
                    icon: Icons.mic_outlined,
                    label: 'Voice Explain',
                    description: 'Hear any concept explained out loud',
                    color: AppColors.success,
                    bgColor: AppColors.successLight,
                    badge: 'New',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TutorScreen())),
                  ),
                  ToolCard(
                    icon: Icons.document_scanner_outlined,
                    label: 'OCR Scanner',
                    description: 'Scan handwritten notes instantly',
                    color: AppColors.purple,
                    bgColor: AppColors.purpleLight,
                    badge: 'Offline',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LibraryScreen())),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Flashcard decks
              if (provider.decks.isNotEmpty) ...[
                SectionTitle('Your Flashcard Decks', trailing: TextButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const FlashcardScreen())),
                  child: Text('All decks', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.brand)),
                )),
                SizedBox(
                  height: 120,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: provider.decks.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final deck = provider.decks[i];
                      return _DeckPreviewCard(deck: deck, onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => FlashcardScreen(initialDeckId: deck.id),
                        ));
                      });
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Today's schedule
              SectionTitle("Today's Schedule", trailing: TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ScheduleScreen())),
                child: Text('View all', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.brand)),
              )),
              if (provider.todaySessions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Center(
                    child: Column(children: [
                      const Icon(Icons.calendar_today_outlined, color: AppColors.textHint, size: 28),
                      const SizedBox(height: 8),
                      Text('No sessions today', style: GoogleFonts.syne(fontSize: 14,
                          fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Tap "View all" to add a study session',
                          style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
                    ]),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Column(
                    children: provider.todaySessions.asMap().entries.map((e) {
                      final session = e.value;
                      final isLast = e.key == provider.todaySessions.length - 1;
                      return _ScheduleItem(session: session, isLast: isLast,
                          onComplete: () => provider.completeSession(session.id));
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 24),

              // Quick stats
              SectionTitle('Your Progress'),
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10, mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  StatCard(label: 'Cards learned', value: '${provider.knownCards}',
                      icon: Icons.check_circle_outline, color: AppColors.success),
                  StatCard(label: 'Day streak', value: '${provider.streakDays}',
                      icon: Icons.local_fire_department_outlined, color: AppColors.accent),
                  StatCard(label: 'Sessions done', value: '${provider.completedSessions}',
                      icon: Icons.task_alt_outlined, color: AppColors.brand),
                  StatCard(label: 'Total XP', value: '${provider.totalXP}',
                      icon: Icons.bolt_outlined, color: AppColors.purple),
                ],
              ),
            ])),
          ),
        ],
      ),
    );
  }

  String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning 🌤';
    if (h < 17) return 'Good afternoon ☀️';
    return 'Good evening 🌙';
  }
}

// ─── Streak Badge ─────────────────────────────────────────────────────────────

class _StreakBadge extends StatelessWidget {
  final int days;
  const _StreakBadge({required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        const Icon(Icons.local_fire_department, size: 15, color: Color(0xFFFFD166)),
        const SizedBox(width: 4),
        Text('$days days', style: GoogleFonts.syne(color: Colors.white, fontSize: 12,
            fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

// ─── Progress Card ────────────────────────────────────────────────────────────

class _ProgressCard extends StatelessWidget {
  final AppProvider provider;
  const _ProgressCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Current focus', style: GoogleFonts.dmSans(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          provider.decks.isNotEmpty ? provider.decks.first.title : 'No active deck',
          style: GoogleFonts.syne(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: provider.decks.isNotEmpty ? provider.decks.first.progress : 0,
            backgroundColor: Colors.white.withOpacity(0.2),
            valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text(
            provider.decks.isNotEmpty
                ? '${(provider.decks.first.progress * 100).toStringAsFixed(0)}% complete'
                : '0% complete',
            style: GoogleFonts.dmSans(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          Text(
            provider.decks.isNotEmpty
                ? '${provider.decks.first.cards.length - provider.decks.first.knownCount} cards left'
                : '0 cards',
            style: GoogleFonts.dmSans(color: Colors.white60, fontSize: 12),
          ),
        ]),
      ]),
    );
  }
}

// ─── Deck Preview Card ────────────────────────────────────────────────────────

class _DeckPreviewCard extends StatelessWidget {
  final dynamic deck;
  final VoidCallback onTap;

  const _DeckPreviewCard({required this.deck, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.subjectColors;
    final color = colors[deck.colorIndex % colors.length];
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.75)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.style_outlined, color: Colors.white70, size: 20),
          const SizedBox(height: 8),
          Text(deck.title, maxLines: 2,
              style: GoogleFonts.syne(color: Colors.white, fontSize: 13,
                  fontWeight: FontWeight.w700, height: 1.3)),
          const Spacer(),
          Text('${deck.cards.length} cards • ${(deck.progress * 100).toStringAsFixed(0)}% done',
              style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 11)),
        ]),
      ),
    );
  }
}

// ─── Schedule Item ────────────────────────────────────────────────────────────

class _ScheduleItem extends StatelessWidget {
  final dynamic session;
  final bool isLast;
  final VoidCallback onComplete;

  const _ScheduleItem({required this.session, required this.isLast, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.subjectColors;
    final color = colors[session.colorIndex % colors.length];
    final time = session.scheduledAt;
    final timeStr =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(children: [
        Container(
          width: 10, height: 10,
          decoration: BoxDecoration(
            color: session.isCompleted ? AppColors.success : color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(session.subject,
              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500,
                  decoration: session.isCompleted ? TextDecoration.lineThrough : null,
                  color: session.isCompleted ? AppColors.textSecondary
                      : Theme.of(context).textTheme.bodyLarge?.color)),
          const SizedBox(height: 2),
          Text('$timeStr · ${session.typeLabel}',
              style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary)),
        ])),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('${session.durationMinutes}m',
              style: GoogleFonts.syne(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ),
        if (!session.isCompleted) ...[
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onComplete,
            child: Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.check, size: 16, color: AppColors.success),
            ),
          ),
        ],
      ]),
    );
  }
}
