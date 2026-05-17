// lib/screens/schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDay = DateTime.now();

  List<StudySession> _sessionsForDay(List<StudySession> all, DateTime day) {
    return all.where((s) {
      final d = s.scheduledAt;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  void _addSession() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddSessionSheet(
        initialDate: _selectedDay,
        onAdd: (session) => context.read<AppProvider>().addSession(session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessions = context.watch<AppProvider>().sessions;
    final daySessions = _sessionsForDay(sessions, _selectedDay);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text('Schedule', style: GoogleFonts.syne(fontWeight: FontWeight.w800, fontSize: 20)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: AppColors.brand, size: 28),
            onPressed: _addSession,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        // Horizontal day picker
        _DayPicker(
          selected: _selectedDay,
          sessions: sessions,
          onSelect: (d) => setState(() => _selectedDay = d),
        ),
        const Divider(height: 0),
        // Sessions list
        Expanded(
          child: daySessions.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.event_available_outlined, size: 48, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  Text('No sessions on this day',
                      style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _addSession,
                    icon: const Icon(Icons.add),
                    label: const Text('Add session'),
                  ),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: daySessions.length,
                  itemBuilder: (_, i) => _SessionCard(
                    session: daySessions[i],
                    onComplete: () =>
                        context.read<AppProvider>().completeSession(daySessions[i].id),
                    onDelete: () =>
                        context.read<AppProvider>().deleteSession(daySessions[i].id),
                  ),
                ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSession,
        backgroundColor: AppColors.brand,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('Add Session', style: GoogleFonts.syne(color: Colors.white,
            fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ─── Day Picker ───────────────────────────────────────────────────────────────

class _DayPicker extends StatelessWidget {
  final DateTime selected;
  final List<StudySession> sessions;
  final Function(DateTime) onSelect;

  const _DayPicker({required this.selected, required this.sessions, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(14, (i) => DateTime(now.year, now.month, now.day + i - 2));

    return Container(
      color: Theme.of(context).cardColor,
      height: 88,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        itemCount: days.length,
        itemBuilder: (_, i) {
          final day = days[i];
          final isSelected = day.day == selected.day &&
              day.month == selected.month && day.year == selected.year;
          final isToday = day.day == now.day &&
              day.month == now.month && day.year == now.year;
          final hasSessions = sessions.any((s) =>
              s.scheduledAt.day == day.day &&
              s.scheduledAt.month == day.month &&
              s.scheduledAt.year == day.year);

          return GestureDetector(
            onTap: () => onSelect(day),
            child: Container(
              width: 52,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.brand : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: isToday && !isSelected
                    ? Border.all(color: AppColors.brand, width: 1.5)
                    : null,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(DateFormat('EEE').format(day),
                    style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.white70 : AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text('${day.day}',
                    style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color)),
                if (hasSessions)
                  Container(width: 5, height: 5, margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white70 : AppColors.brand,
                        shape: BoxShape.circle,
                      )),
              ]),
            ),
          );
        },
      ),
    );
  }
}

// ─── Session Card ─────────────────────────────────────────────────────────────

class _SessionCard extends StatelessWidget {
  final StudySession session;
  final VoidCallback onComplete;
  final VoidCallback onDelete;

  const _SessionCard({required this.session, required this.onComplete, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.subjectColors[session.colorIndex % AppColors.subjectColors.length];
    final timeStr = DateFormat('h:mm a').format(session.scheduledAt);

    return Dismissible(
      key: Key(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(children: [
          // Color bar
          Container(
            width: 5,
            height: 80,
            decoration: BoxDecoration(
              color: session.isCompleted ? AppColors.success : color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                bottomLeft: Radius.circular(18),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(session.subject,
                    style: GoogleFonts.syne(fontSize: 15, fontWeight: FontWeight.w700,
                        decoration: session.isCompleted ? TextDecoration.lineThrough : null,
                        color: session.isCompleted ? AppColors.textSecondary : null)),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.access_time_outlined, size: 13, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(timeStr, style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(width: 10),
                  Icon(Icons.timer_outlined, size: 13, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text('${session.durationMinutes} min',
                      style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary)),
                ]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(session.typeLabel,
                      style: GoogleFonts.dmSans(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: session.isCompleted
                ? const Icon(Icons.check_circle, color: AppColors.success, size: 28)
                : GestureDetector(
                    onTap: onComplete,
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.check, size: 18, color: AppColors.success),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

// ─── Add Session Sheet ────────────────────────────────────────────────────────

class _AddSessionSheet extends StatefulWidget {
  final DateTime initialDate;
  final Function(StudySession) onAdd;

  const _AddSessionSheet({required this.initialDate, required this.onAdd});

  @override
  State<_AddSessionSheet> createState() => _AddSessionSheetState();
}

class _AddSessionSheetState extends State<_AddSessionSheet> {
  final _subjectCtrl = TextEditingController();
  String _type = 'flashcards';
  int _duration = 30;
  late DateTime _date;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _time = TimeOfDay.now();
  }

  @override
  void dispose() { _subjectCtrl.dispose(); super.dispose(); }

  void _submit() {
    if (_subjectCtrl.text.trim().isEmpty) return;
    const uuid = Uuid();
    final scheduled = DateTime(
      _date.year, _date.month, _date.day, _time.hour, _time.minute,
    );
    final provider = context.read<AppProvider>();
    widget.onAdd(StudySession(
      id: uuid.v4(),
      subject: _subjectCtrl.text.trim(),
      type: _type,
      scheduledAt: scheduled,
      durationMinutes: _duration,
      colorIndex: provider.sessions.length % AppColors.subjectColors.length,
    ));
    Navigator.pop(context);
    showSuccess(context, 'Session added!');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        Text('Add Study Session', style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        TextField(
          controller: _subjectCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Subject (e.g. Organic Chemistry)'),
        ),
        const SizedBox(height: 12),
        // Type selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: ['flashcards', 'quiz', 'reading', 'revision', 'pdf'].map((t) {
            final sel = t == _type;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(t[0].toUpperCase() + t.substring(1)),
                selected: sel,
                onSelected: (_) => setState(() => _type = t),
                selectedColor: AppColors.brandLight,
                labelStyle: GoogleFonts.dmSans(
                    color: sel ? AppColors.brand : AppColors.textSecondary,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w400),
              ),
            );
          }).toList()),
        ),
        const SizedBox(height: 12),
        // Date/time/duration row
        Row(children: [
          Expanded(child: GestureDetector(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime.now().subtract(const Duration(days: 1)),
                lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (d != null) setState(() => _date = d);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today, size: 16, color: AppColors.brand),
                const SizedBox(width: 6),
                Text(DateFormat('MMM d').format(_date),
                    style: GoogleFonts.dmSans(color: AppColors.brand, fontWeight: FontWeight.w600)),
              ]),
            ),
          )),
          const SizedBox(width: 8),
          Expanded(child: GestureDetector(
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: _time);
              if (t != null) setState(() => _time = t);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.access_time, size: 16, color: AppColors.brand),
                const SizedBox(width: 6),
                Text(_time.format(context),
                    style: GoogleFonts.dmSans(color: AppColors.brand, fontWeight: FontWeight.w600)),
              ]),
            ),
          )),
          const SizedBox(width: 8),
          Expanded(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<int>(
              value: _duration,
              isExpanded: true,
              underline: const SizedBox(),
              style: GoogleFonts.dmSans(color: AppColors.brand, fontWeight: FontWeight.w600, fontSize: 14),
              items: [15, 30, 45, 60, 90, 120].map((m) =>
                  DropdownMenuItem(value: m, child: Text('${m}m'))).toList(),
              onChanged: (v) => setState(() => _duration = v!),
            ),
          )),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submit,
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            child: Text('Add Session', style: GoogleFonts.syne(fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}
