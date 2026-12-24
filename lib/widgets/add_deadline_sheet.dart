import 'package:flutter/material.dart';

import '../models/deadline.dart';
import '../theme/horizon_theme.dart';

class AddDeadlineSheet extends StatefulWidget {
  const AddDeadlineSheet({super.key});

  @override
  State<AddDeadlineSheet> createState() => _AddDeadlineSheetState();
}

class _AddDeadlineSheetState extends State<AddDeadlineSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  DeadlineSource _source = DeadlineSource.lms;
  DeadlinePriority _priority = DeadlinePriority.high;
  late DateTime _dueAt;
  String? _error;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now().add(const Duration(hours: 3));
    _dueAt = DateTime(now.year, now.month, now.day, now.hour, 0);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || pickedDate == null) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (!mounted || pickedTime == null) return;

    setState(() {
      _dueAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _submit() {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a task title');
      return;
    }
    final String course = _courseController.text.trim();
    final Deadline deadline = Deadline(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      course: course.isEmpty ? 'General' : course,
      source: _source,
      dueAt: _dueAt,
      priority: _priority,
      notificationId: DateTime.now().millisecondsSinceEpoch % 2000000,
    );
    Navigator.pop(context, deadline);
  }

  String _formatDue(DateTime dt) {
    final String m = dt.minute.toString().padLeft(2, '0');
    final int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final String period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} • $h:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 22),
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
            const Text(
              'NEW DEADLINE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: HorizonColors.slateSoft,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Title',
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _courseController,
              decoration: const InputDecoration(labelText: 'Course (optional)'),
            ),
            const SizedBox(height: 16),
            const Text(
              'SOURCE',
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
              children: DeadlineSource.values.map((DeadlineSource s) {
                return ChoiceChip(
                  label: Text(s.label),
                  selected: _source == s,
                  onSelected: (_) => setState(() => _source = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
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
                  selected: _priority == p,
                  onSelected: (_) => setState(() => _priority = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickDateTime,
                icon: const Icon(Icons.schedule, size: 18),
                label: Text(_formatDue(_dueAt)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: HorizonColors.terracotta,
                ),
                child: const Text('Add Deadline'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
