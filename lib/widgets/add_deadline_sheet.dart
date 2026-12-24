import 'package:flutter/material.dart';

import '../models/deadline.dart';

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
    final now = DateTime.now().add(const Duration(hours: 3));
    _dueAt = DateTime(now.year, now.month, now.day, now.hour, 0);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || pickedDate == null) return;

    final pickedTime = await showTimePicker(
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
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a task title');
      return;
    }
    final course = _courseController.text.trim();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final deadline = Deadline(
      id: id,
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
    final m = dt.minute.toString().padLeft(2, '0');
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} • $h:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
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
            const Text(
              'New Deadline',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Title',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _courseController,
              decoration: const InputDecoration(
                labelText: 'Course (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Source',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: DeadlineSource.values.map((s) {
                return ChoiceChip(
                  label: Text(s.label),
                  selected: _source == s,
                  onSelected: (_) => setState(() => _source = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Priority',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: DeadlinePriority.values.map((p) {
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
                child: const Text('Add Deadline'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
