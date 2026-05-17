// lib/screens/library_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool _isSummarizing = false;
  String? _summarizingId;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt'],
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    const uuid = Uuid();
    final doc = PDFDocument(
      id: uuid.v4(),
      name: file.name,
      path: file.path ?? '',
      addedAt: DateTime.now(),
      pageCount: 0,
    );
    if (mounted) context.read<AppProvider>().addDocument(doc);
    showSuccess(context, '"${file.name}" added to library');
  }

  Future<void> _summarize(PDFDocument doc) async {
    final provider = context.read<AppProvider>();
    if (!provider.canUseAI) {
      showError(context, 'Daily limit reached. Upgrade to Premium!');
      return;
    }

    setState(() { _isSummarizing = true; _summarizingId = doc.id; });
    provider.incrementDailyQueries();

    try {
      // For demo: summarize the document name/title as sample text
      // In a real app, extract text from PDF using a PDF reader package
      final sampleContent = '''
This document covers the fundamental principles of ${doc.name.replaceAll('.pdf', '').replaceAll('_', ' ')}.
Key topics include theoretical foundations, practical applications, and case studies.
The material is structured to build understanding progressively from basic concepts to advanced topics.
Students should pay particular attention to the definitions, formulas, and worked examples throughout.
''';

      final summary = await AIService.summarizeText(
        text: sampleContent,
        title: doc.name,
      );

      final updated = PDFDocument(
        id: doc.id, name: doc.name, path: doc.path,
        addedAt: doc.addedAt, pageCount: doc.pageCount,
        summary: summary, isSummarized: true,
      );
      provider.updateDocument(updated);
      provider.addXP(AppConstants.xpPerSummary);
      if (mounted) showSuccess(context, 'Summary generated!');
    } catch (e) {
      if (mounted) showError(context, e.toString());
    }

    setState(() { _isSummarizing = false; _summarizingId = null; });
  }

  void _viewSummary(PDFDocument doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _SummarySheet(doc: doc),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = context.watch<AppProvider>().documents;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text('Library', style: GoogleFonts.syne(fontWeight: FontWeight.w800, fontSize: 20)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: AppColors.brand, size: 28),
            tooltip: 'Upload PDF or TXT',
            onPressed: _pickFile,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: docs.isEmpty
          ? EmptyState(
              icon: Icons.library_books_outlined,
              title: 'No documents yet',
              subtitle: 'Upload PDFs or text files\nto generate AI summaries',
              buttonLabel: 'Upload File',
              onButton: _pickFile,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final doc = docs[i];
                final loading = _summarizingId == doc.id && _isSummarizing;
                return _DocCard(
                  doc: doc,
                  isLoading: loading,
                  onSummarize: () => _summarize(doc),
                  onView: () => _viewSummary(doc),
                );
              },
            ),
    );
  }
}

class _DocCard extends StatelessWidget {
  final PDFDocument doc;
  final bool isLoading;
  final VoidCallback onSummarize;
  final VoidCallback onView;

  const _DocCard({
    required this.doc, required this.isLoading,
    required this.onSummarize, required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: AppColors.dangerLight,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.danger, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(doc.name, style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text(
            doc.isSummarized ? '✓ Summary ready' : 'Not summarized yet',
            style: GoogleFonts.dmSans(fontSize: 12,
                color: doc.isSummarized ? AppColors.success : AppColors.textSecondary),
          ),
        ])),
        const SizedBox(width: 8),
        if (isLoading)
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
        else if (doc.isSummarized)
          TextButton(onPressed: onView, child: Text('View', style: GoogleFonts.syne(
              color: AppColors.brand, fontWeight: FontWeight.w700)))
        else
          ElevatedButton(
            onPressed: onSummarize,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              textStyle: GoogleFonts.syne(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            child: const Text('Summarize'),
          ),
      ]),
    );
  }
}

class _SummarySheet extends StatelessWidget {
  final PDFDocument doc;
  const _SummarySheet({required this.doc});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, controller) => Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: Text(doc.name,
                style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700),
                maxLines: 2, overflow: TextOverflow.ellipsis)),
            const XPChip(20),
          ]),
        ),
        const SizedBox(height: 12),
        const Divider(height: 0),
        Expanded(
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.all(20),
            child: Text(doc.summary ?? '', style: GoogleFonts.dmSans(fontSize: 14, height: 1.7)),
          ),
        ),
      ]),
    );
  }
}
