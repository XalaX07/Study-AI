// lib/screens/tutor_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key});

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FlutterTts _tts = FlutterTts();

  bool _isLoading = false;
  bool _isSpeaking = false;
  String? _speakingMessageId;
  String _selectedSubject = 'General';

  static const List<String> _subjects = [
    'General', 'Mathematics', 'Physics', 'Chemistry',
    'Biology', 'History', 'Literature', 'Computer Science',
  ];

  @override
  void initState() {
    super.initState();
    _initTTS();
  }

  Future<void> _initTTS() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.85);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() { _isSpeaking = false; _speakingMessageId = null; });
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isLoading) return;

    final provider = context.read<AppProvider>();
    if (!provider.canUseAI) {
      showError(context, 'Daily limit reached. Upgrade to Premium for unlimited queries!');
      return;
    }

    _inputController.clear();
    setState(() => _isLoading = true);

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: text, isUser: true, timestamp: DateTime.now(),
    );
    provider.addChatMessage(userMsg);
    provider.incrementDailyQueries();

    // Placeholder loading
    final loadingId = 'loading_${DateTime.now().millisecondsSinceEpoch}';
    final loadingMsg = ChatMessage(
      id: loadingId, content: '', isUser: false,
      timestamp: DateTime.now(), isLoading: true,
    );
    provider.addChatMessage(loadingMsg);
    _scrollToBottom();

    try {
      final reply = await AIService.chat(
        history: provider.chatHistory.where((m) => !m.isLoading).toList(),
        userMessage: text,
        subject: _selectedSubject == 'General' ? null : _selectedSubject,
      );

      provider.updateLastMessage(ChatMessage(
        id: loadingId, content: reply, isUser: false, timestamp: DateTime.now(),
      ));
      provider.addXP(2);
    } catch (e) {
      provider.updateLastMessage(ChatMessage(
        id: loadingId,
        content: '⚠️ ${e.toString()}',
        isUser: false, timestamp: DateTime.now(),
      ));
    }

    setState(() => _isLoading = false);
    _scrollToBottom();
  }

  Future<void> _toggleSpeak(ChatMessage msg) async {
    if (_isSpeaking && _speakingMessageId == msg.id) {
      await _tts.stop();
      setState(() { _isSpeaking = false; _speakingMessageId = null; });
    } else {
      await _tts.stop();
      setState(() { _isSpeaking = true; _speakingMessageId = msg.id; });
      final plain = msg.content.replaceAll(RegExp(r'[#*`_>]'), '');
      await _tts.speak(plain);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: Text('Clear chat?', style: GoogleFonts.syne(fontWeight: FontWeight.w700)),
      content: Text('This will delete the entire conversation.',
          style: GoogleFonts.dmSans()),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () { context.read<AppProvider>().clearChat(); Navigator.pop(context); },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          child: const Text('Clear'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final messages = provider.chatHistory;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.brand,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AI Tutor', style: GoogleFonts.syne(color: Colors.white,
              fontSize: 18, fontWeight: FontWeight.w800)),
          Text(
            provider.canUseAI
                ? '${provider.dailyQueriesRemaining} queries left today'
                : 'Limit reached — Upgrade to Pro',
            style: GoogleFonts.dmSans(color: Colors.white60, fontSize: 11),
          ),
        ]),
        actions: [
          if (messages.isNotEmpty)
            IconButton(icon: const Icon(Icons.refresh, color: Colors.white70),
                onPressed: _clearChat),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        // Subject selector
        Container(
          color: AppColors.brand,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: _subjects.map((s) {
              final selected = s == _selectedSubject;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedSubject = s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s,
                        style: GoogleFonts.dmSans(
                          fontSize: 12, fontWeight: FontWeight.w500,
                          color: selected ? AppColors.brand : Colors.white,
                        )),
                  ),
                ),
              );
            }).toList()),
          ),
        ),

        // Messages
        Expanded(
          child: messages.isEmpty
              ? _WelcomeScreen(onSuggestion: (q) {
                  _inputController.text = q;
                  _send();
                })
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final msg = messages[i];
                    return _MessageBubble(
                      message: msg,
                      isSpeaking: _speakingMessageId == msg.id && _isSpeaking,
                      onSpeak: () => _toggleSpeak(msg),
                    );
                  },
                ),
        ),

        // Input
        _InputBar(
          controller: _inputController,
          isLoading: _isLoading,
          onSend: _send,
          isDark: isDark,
        ),
      ]),
    );
  }
}

// ─── Welcome Screen ───────────────────────────────────────────────────────────

class _WelcomeScreen extends StatelessWidget {
  final Function(String) onSuggestion;
  const _WelcomeScreen({required this.onSuggestion});

  static const suggestions = [
    'Explain covalent vs ionic bonds',
    'What is the chain rule in calculus?',
    'Summarise photosynthesis for me',
    'How does gravity cause tides?',
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const SizedBox(height: 20),
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(color: AppColors.brandLight, shape: BoxShape.circle),
          child: const Icon(Icons.smart_toy_outlined, size: 36, color: AppColors.brand),
        ),
        const SizedBox(height: 14),
        Text('Your AI Tutor',
            style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Ask me anything about your studies.\nI\'ll explain concepts, solve problems, and help you understand.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textSecondary, height: 1.5)),
        const SizedBox(height: 28),
        Text('Try asking:', style: GoogleFonts.dmSans(fontSize: 12,
            color: AppColors.textHint, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        ...suggestions.map((s) => GestureDetector(
          onTap: () => onSuggestion(s),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Row(children: [
              const Icon(Icons.lightbulb_outline, size: 16, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(s, style: GoogleFonts.dmSans(fontSize: 13, color:
                  Theme.of(context).textTheme.bodyLarge?.color))),
              const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textHint),
            ]),
          ),
        )),
      ]),
    );
  }
}

// ─── Message Bubble ───────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isSpeaking;
  final VoidCallback onSpeak;

  const _MessageBubble({required this.message, required this.isSpeaking, required this.onSpeak});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 32, height: 32,
              decoration: const BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy_outlined, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.brand : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    border: isUser ? null : Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: message.isLoading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: LoadingDots(color: AppColors.textHint),
                        )
                      : isUser
                          ? Text(message.content,
                              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, height: 1.5))
                          : MarkdownBody(
                              data: message.content,
                              styleSheet: MarkdownStyleSheet(
                                p: GoogleFonts.dmSans(fontSize: 14, height: 1.5,
                                    color: Theme.of(context).textTheme.bodyLarge?.color),
                                strong: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14),
                                code: GoogleFonts.dmMono(fontSize: 12,
                                    backgroundColor: AppColors.brandLight),
                              ),
                            ),
                ),
                if (!isUser && !message.isLoading) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: onSpeak,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
                          size: 14, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(isSpeaking ? 'Stop' : 'Listen',
                          style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textHint)),
                    ]),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ─── Input Bar ────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSend;
  final bool isDark;

  const _InputBar({
    required this.controller, required this.isLoading,
    required this.onSend, required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, MediaQuery.of(context).padding.bottom + 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: const Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => onSend(),
            style: GoogleFonts.dmSans(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Ask anything about your studies…',
              filled: true,
              fillColor: isDark ? AppColors.darkBackground : AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: isLoading ? AppColors.textHint : AppColors.brand,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: isLoading ? null : onSend,
            icon: Icon(
              isLoading ? Icons.hourglass_empty : Icons.send_rounded,
              color: Colors.white, size: 18,
            ),
          ),
        ),
      ]),
    );
  }
}
