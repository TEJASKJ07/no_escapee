//Opens when you tap any card. Supports changing priority, quick snoozing (+15m, +1h, +3h, Tomorrow 9 AM), picking a custom due date/time, marking done in one tap, or deleting:
import 'package:flutter/material.dart';

import '../models/deadline.dart';

class DeadlineDetailResult {
  final Deadline? updated;
  final bool deleted;

  const DeadlineDetailResult.update(this.updated) : deleted = false;
  const DeadlineDetailResult.delete() : updated = null, deleted = true;
}

class DeadlineDetailSheet extends StatefulWidget {
  final Deadline deadline;
  final DateTime now;

  const DeadlineDetailSheet({
    super.key,
    required this.deadline,
    required this.now,
  });

  @override
  State<DeadlineDetailSheet> createState() => _DeadlineDetailSheetState();
}

class _DeadlineDetailSheetState extends State<DeadlineDetailSheet> {
  late Deadline _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.deadline;
  }

  Color _priorityColor(DeadlinePriority priority) {
    switch (priority) {
      case DeadlinePriority.critical:
        return const Color(0xFFFF5A5F);
      case DeadlinePriority.high:
        return const Color(0xFFF5A623);
      case DeadlinePriority.normal:
        return const Color(0xFF38BDF8);
    }
  }

  Color _sourceColor(DeadlineSource source) {
    switch (source) {
      case DeadlineSource.lms:
        return const Color(0xFF60A5FA);
      case DeadlineSource.teams:
        return const Color(0xFFA78BFA);
      case DeadlineSource.turnitin:
        return const Color(0xFFFB7185);
    }
  }

  void _snooze(Duration offset) {
    final now = DateTime.now();
    final base = _draft.dueAt.isBefore(now) ? now : _draft.dueAt;
    setState(() {
      _draft = _draft.copyWith(dueAt: base.add(offset), isDone: false);
    });
  }

  void _snoozeTomorrowMorning() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 9, 0);
    setState(() {
      _draft = _draft.copyWith(dueAt: tomorrow, isDone: false);
    });
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final minDate = now.subtract(const Duration(days: 7));
    final initial = _draft.dueAt.isBefore(minDate) ? now : _draft.dueAt;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_draft.dueAt),
    );
    if (!mounted || pickedTime == null) return;

    setState(() {
      _draft = _draft.copyWith(
        dueAt: DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        ),
      );
    });
  }

  void _toggleDoneAndClose() {
    Navigator.pop(
      context,
      DeadlineDetailResult.update(_draft.copyWith(isDone: !_draft.isDone)),
    );
  }

  void _saveAndClose() {
    Navigator.pop(context, DeadlineDetailResult.update(_draft));
  }

  void _deleteAndClose() {
    Navigator.pop(context, const DeadlineDetailResult.delete());
  }

  @override
  Widget build(BuildContext context) {
    final overdue = _draft.isOverdueAt(widget.now);
    final accent = _draft.isDone
        ? const Color(0xFF22C55E)
        : overdue
        ? const Color(0xFFFF5A5F)
        : _priorityColor(_draft.priority);
    final sourceTint = _sourceColor(_draft.source);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3E4556),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                _Pill(text: _draft.source.label, color: sourceTint),
                const SizedBox(width: 8),
                _Pill(text: _draft.remainingLabel(widget.now), color: accent),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _draft.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF3F4F6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_draft.course} • ${_draft.dueLabel}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 20),
            const Text(
              'Priority',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: DeadlinePriority.values.map((p) {
                return ChoiceChip(
                  label: Text(p.label),
                  selected: _draft.priority == p,
                  onSelected: (_) {
                    setState(() => _draft = _draft.copyWith(priority: p));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            const Text(
              'Snooze Reminder',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('+15m'),
                  onPressed: () => _snooze(const Duration(minutes: 15)),
                ),
                ActionChip(
                  label: const Text('+1h'),
                  onPressed: () => _snooze(const Duration(hours: 1)),
                ),
                ActionChip(
                  label: const Text('+3h'),
                  onPressed: () => _snooze(const Duration(hours: 3)),
                ),
                ActionChip(
                  label: const Text('Tomorrow 9 AM'),
                  onPressed: _snoozeTomorrowMorning,
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickDateTime,
                icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: Text('Change due date (${_draft.dueLabel})'),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _toggleDoneAndClose,
                icon: Icon(
                  _draft.isDone ? Icons.replay : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(_draft.isDone ? 'Reopen Task' : 'Mark Done'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _deleteAndClose,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFF5A5F),
                      side: const BorderSide(color: Color(0x66FF5A5F)),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _saveAndClose,
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;

  const _Pill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
