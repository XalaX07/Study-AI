// lib/screens/flashcard_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class FlashcardScreen extends StatefulWidget {
  final String? initialDeckId;
  const FlashcardScreen({super.key, this.initialDeckId});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  FlashcardDeck? _activeDeck;
  int _cardIndex = 0;
  bool _isFlipped = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      if (widget.initialDeckId != null) {
        final deck = provider.decks.firstWhere(
          (d) => d.id == widget.initialDeckId,
          orElse: () => provider.decks.first,
        );
        setState(() => _activeDeck = deck);
      }
    });
  }

  void _openDeck(FlashcardDeck deck) {
    setState(() { _activeDeck = deck; _cardIndex = 0; _isFlipped = false; });
  }

  void _flipCard() => setState(() => _isFlipped = !_isFlipped);

  void _nextCard() {
    if (_activeDeck == null) return;
    setState(() {
      _isFlipped = false;
      _cardIndex = (_cardIndex + 1) % _activeDeck!.cards.length;
    });
  }

  void _prevCard() {
    if (_activeDeck == null) return;
    setState(() {
      _isFlipped = false;
      _cardIndex = (_cardIndex - 1 + _activeDeck!.cards.length) % _activeDeck!.cards.length;
    });
  }

  void _markKnown(bool known) {
    if (_activeDeck == null) return;
    final provider = context.read<AppProvider>();
    _activeDeck!.cards[_cardIndex].isKnown = known;
    provider.updateDeck(_activeDeck!);
    if (known) provider.addXP(AppConstants.xpPerFlashcard);
    setState(() => _activeDeck = _activeDeck);
    _nextCard();
  }

  Future<void> _generateDeck() async {
    final provider = context.read<AppProvider>();
    if (!provider.canUseAI) {
      showError(context, 'Daily limit reached. Upgrade to Premium!');
      return;
    }

    String topic = '';
    int count = 10;

    await showDialog(context: context, builder: (_) => _GenerateDeckDialog(
      onGenerate: (t, c) { topic = t; count = c; },
    ));

    if (topic.isEmpty) return;

    setState(() => _isGenerating = true);
    provider.incrementDailyQueries();

    try {
      final cards = await AIService.generateFlashcards(topic: topic, count: count);
      const uuid = Uuid();
      final deck = FlashcardDeck(
        id: uuid.v4(),
        title: topic,
        subject: topic,
        cards: cards,
        createdAt: DateTime.now(),
        colorIndex: provider.decks.length % AppColors.subjectColors.length,
      );
      provider.addDeck(deck);
      provider.addXP(AppConstants.xpPerSummary);
      setState(() { _activeDeck = deck; _cardIndex = 0; _isFlipped = false; });
      if (mounted) showSuccess(context, '${cards.length} flashcards generated!');
    } catch (e) {
      if (mounted) showError(context, e.toString());
    }

    setState(() => _isGenerating = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: _activeDeck != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => setState(() { _activeDeck = null; _isFlipped = false; }),
              )
            : (Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    onPressed: () => Navigator.pop(context),
                  )
                : null),
        title: Text(
          _activeDeck?.title ?? 'Flashcards',
          style: GoogleFonts.syne(fontWeight: FontWeight.w800, fontSize: 18),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_activeDeck == null)
            _isGenerating
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    icon: const Icon(Icons.auto_awesome),
                    color: AppColors.brand,
                    tooltip: 'Generate deck with AI',
                    onPressed: _generateDeck,
                  ),
        ],
      ),
      body: _activeDeck == null ? _DeckList(onOpenDeck: _openDeck) : _CardStudyView(
        deck: _activeDeck!,
        cardIndex: _cardIndex,
        isFlipped: _isFlipped,
        onFlip: _flipCard,
        onNext: _nextCard,
        onPrev: _prevCard,
        onKnown: () => _markKnown(true),
        onNotKnown: () => _markKnown(false),
      ),
    );
  }
}

// ─── Deck List ────────────────────────────────────────────────────────────────

class _DeckList extends StatelessWidget {
  final Function(FlashcardDeck) onOpenDeck;
  const _DeckList({required this.onOpenDeck});

  @override
  Widget build(BuildContext context) {
    final decks = context.watch<AppProvider>().decks;
    if (decks.isEmpty) {
      return EmptyState(
        icon: Icons.style_outlined,
        title: 'No flashcard decks yet',
        subtitle: 'Tap the ✨ button above to generate\na deck using AI on any topic',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: decks.length,
      itemBuilder: (_, i) {
        final deck = decks[i];
        final color = AppColors.subjectColors[deck.colorIndex % AppColors.subjectColors.length];
        return GestureDetector(
          onTap: () => onOpenDeck(deck),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Row(children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.style_outlined, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(deck.title, style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('${deck.cards.length} cards · ${deck.knownCount} known',
                    style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: deck.progress,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 4,
                  ),
                ),
              ])),
              const SizedBox(width: 10),
              const Icon(Icons.chevron_right, color: AppColors.textHint),
            ]),
          ),
        );
      },
    );
  }
}

// ─── Card Study View ──────────────────────────────────────────────────────────

class _CardStudyView extends StatelessWidget {
  final FlashcardDeck deck;
  final int cardIndex;
  final bool isFlipped;
  final VoidCallback onFlip;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final VoidCallback onKnown;
  final VoidCallback onNotKnown;

  const _CardStudyView({
    required this.deck, required this.cardIndex, required this.isFlipped,
    required this.onFlip, required this.onNext, required this.onPrev,
    required this.onKnown, required this.onNotKnown,
  });

  @override
  Widget build(BuildContext context) {
    final card = deck.cards[cardIndex];
    final color = AppColors.subjectColors[deck.colorIndex % AppColors.subjectColors.length];

    return Column(children: [
      // Progress bar
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(children: [
          Row(children: [
            Text('${cardIndex + 1} / ${deck.cards.length}',
                style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
            const Spacer(),
            Text('${deck.knownCount} known', style: GoogleFonts.dmSans(
                fontSize: 12, color: AppColors.success)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (cardIndex + 1) / deck.cards.length,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 4,
            ),
          ),
        ]),
      ),

      const SizedBox(height: 16),

      // Flip card
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: onFlip,
            child: _FlipCard(card: card, isFlipped: isFlipped, color: color),
          ),
        ),
      ),

      const SizedBox(height: 12),

      // Tap to flip hint
      if (!isFlipped)
        Text('Tap card to reveal answer',
            style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textHint)),

      const SizedBox(height: 16),

      // Action buttons
      Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).padding.bottom + 20),
        child: isFlipped
            ? Row(children: [
                Expanded(child: _ActionBtn(
                  label: 'Still learning',
                  icon: Icons.close,
                  color: AppColors.danger,
                  onTap: onNotKnown,
                )),
                const SizedBox(width: 12),
                Expanded(child: _ActionBtn(
                  label: 'Got it!',
                  icon: Icons.check,
                  color: AppColors.success,
                  onTap: onKnown,
                )),
              ])
            : Row(children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: onPrev,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 14),
                  label: const Text('Previous'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton.icon(
                  onPressed: onNext,
                  icon: const Text('Skip'),
                  label: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: color,
                  ),
                )),
              ]),
      ),
    ]);
  }
}

// ─── Flip Card ────────────────────────────────────────────────────────────────

class _FlipCard extends StatelessWidget {
  final Flashcard card;
  final bool isFlipped;
  final Color color;

  const _FlipCard({required this.card, required this.isFlipped, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) {
        final rotate = Tween(begin: math.pi, end: 0.0).animate(animation);
        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (_, child) {
            final isUnder = (ValueKey(isFlipped) != child!.key);
            final value = isUnder ? math.min(rotate.value, math.pi / 2) : rotate.value;
            return Transform(
              transform: Matrix4.rotationY(value),
              alignment: Alignment.center,
              child: child,
            );
          },
        );
      },
      child: isFlipped
          ? _CardFace(key: const ValueKey(true),
              label: 'Answer',
              content: card.answer,
              color: color,
              isBack: true)
          : _CardFace(key: const ValueKey(false),
              label: 'Question',
              content: card.question,
              color: color,
              isBack: false,
              hint: card.hint),
    );
  }
}

class _CardFace extends StatelessWidget {
  final String label;
  final String content;
  final Color color;
  final bool isBack;
  final String? hint;

  const _CardFace({
    super.key, required this.label, required this.content,
    required this.color, required this.isBack, this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isBack
              ? [AppColors.success, const Color(0xFF0F6E56)]
              : [color, color.withOpacity(0.75)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label, style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 12,
                fontWeight: FontWeight.w500)),
          ),
          const SizedBox(height: 24),
          Text(content, textAlign: TextAlign.center,
              style: GoogleFonts.syne(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, height: 1.4)),
          if (hint != null && !isBack) ...[
            const SizedBox(height: 16),
            Text('💡 $hint', textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 13, height: 1.4)),
          ],
        ]),
      ),
    );
  }
}

// ─── Action Button ────────────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.syne(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
        ]),
      ),
    );
  }
}

// ─── Generate Deck Dialog ────────────────────────────────────────────────────

class _GenerateDeckDialog extends StatefulWidget {
  final Function(String, int) onGenerate;
  const _GenerateDeckDialog({required this.onGenerate});

  @override
  State<_GenerateDeckDialog> createState() => _GenerateDeckDialogState();
}

class _GenerateDeckDialogState extends State<_GenerateDeckDialog> {
  final _controller = TextEditingController();
  int _count = 10;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Generate Flashcards', style: GoogleFonts.syne(fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Human digestive system',
            prefixIcon: Icon(Icons.auto_awesome),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Text('Cards: $_count', style: GoogleFonts.dmSans(fontSize: 14)),
          Expanded(child: Slider(
            value: _count.toDouble(), min: 5, max: 20, divisions: 3,
            label: '$_count',
            onChanged: (v) => setState(() => _count = v.round()),
          )),
        ]),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            widget.onGenerate(_controller.text.trim(), _count);
            Navigator.pop(context);
          },
          child: const Text('Generate'),
        ),
      ],
    );
  }
}
