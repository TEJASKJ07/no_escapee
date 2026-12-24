import 'package:flutter/material.dart';

import '../models/deadline.dart';
import '../theme/horizon_theme.dart';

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

  Color _accentFor(Deadline d) {
    if (d.isDone) return HorizonColors.sage;
    if (d.isOverdueAt(widget.now) || d.priority == DeadlinePriority.critical) {
      return HorizonColors.terracotta;
    }
    if (d.priority == DeadlinePriority.high) return HorizonColors.apricot;
    return HorizonColors.slateSoft;
  }

  void _snooze(Duration offset) {
    final DateTime now = DateTime.now();
    final DateTime base = _draft.dueAt.isBefore(now) ? now : _draft.dueAt;
    setState(() {
      _draft = _draft.copyWith(dueAt: base.add(offset), isDone: false);
    });
  }

  void _snoozeTomorrowMorning() {
    final DateTime now = DateTime.now();
    final DateTime tomorrow = DateTime(now.year, now.month, now.day + 1, 9, 0);
    setState(() {
      _draft = _draft.copyWith(dueAt: tomorrow, isDone: false);
    });
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime minDate = now.subtract(const Duration(days: 7));
    final DateTime initial = _draft.dueAt.isBefore(minDate)
        ? now
        : _draft.dueAt;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || pickedDate == null) return;

    final TimeOfDay? pickedTime = await showTimePicker(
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

  @override
  Widget build(BuildContext context) {
    final Color accent = _accentFor(_draft);
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: HorizonColors.creamLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                _TagPill(
                  text: _draft.source.label.toUpperCase(),
                  color: HorizonColors.slate,
                ),
                const SizedBox(width: 8),
                _TagPill(
                  text: _draft.remainingLabel(widget.now),
                  color: accent,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _draft.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: HorizonColors.inkDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_draft.course}  •  ${_draft.dueLabel}',
              style: const TextStyle(
                fontSize: 13,
                color: HorizonColors.inkMuted,
              ),
            ),
            const Divider(height: 28, color: HorizonColors.creamLine),
            const Text(
              'PRIORITY',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: HorizonColors.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: DeadlinePriority.values.map((DeadlinePriority p) {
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
              'SNOOZE REMINDER',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: HorizonColors.inkMuted,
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
                onPressed: () => Navigator.pop(
                  context,
                  DeadlineDetailResult.update(
                    _draft.copyWith(isDone: !_draft.isDone),
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _draft.isDone
                      ? HorizonColors.slate
                      : HorizonColors.terracotta,
                ),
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
                    onPressed: () => Navigator.pop(
                      context,
                      const DeadlineDetailResult.delete(),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HorizonColors.terracotta,
                      side: BorderSide(
                        color: HorizonColors.terracotta.withValues(alpha: 0.45),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      DeadlineDetailResult.update(_draft),
                    ),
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

class _TagPill extends StatelessWidget {
  final String text;
  final Color color;

  const _TagPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}
