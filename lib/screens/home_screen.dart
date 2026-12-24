import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mock_deadlines.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';
import '../widgets/add_deadline_sheet.dart';
import '../widgets/deadline_card.dart';
import '../widgets/deadline_detail_sheet.dart';
import 'settings_screen.dart';

enum _Filter {
  all('All'),
  critical('Critical'),
  lms('LMS'),
  teams('Teams'),
  turnitin('Turnitin'),
  done('Done');

  final String label;
  const _Filter(this.label);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late List<Deadline> _deadlines;
  AlertSettings _settings = const AlertSettings();
  _Filter _filter = _Filter.all;
  DateTime _now = DateTime.now();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _deadlines = buildMockDeadlines();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  List<Deadline> get _visibleDeadlines {
    final filtered = _deadlines.where((d) {
      switch (_filter) {
        case _Filter.all:
          return true;
        case _Filter.critical:
          return !d.isDone &&
              (d.isOverdueAt(_now) || d.priority == DeadlinePriority.critical);
        case _Filter.lms:
          return d.source == DeadlineSource.lms;
        case _Filter.teams:
          return d.source == DeadlineSource.teams;
        case _Filter.turnitin:
          return d.source == DeadlineSource.turnitin;
        case _Filter.done:
          return d.isDone;
      }
    }).toList();

    filtered.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return a.dueAt.compareTo(b.dueAt);
    });
    return filtered;
  }

  Deadline? get _mostUrgent {
    final urgent =
        _deadlines
            .where(
              (d) =>
                  !d.isDone &&
                  (d.isOverdueAt(_now) ||
                      d.priority == DeadlinePriority.critical),
            )
            .toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return urgent.isEmpty ? null : urgent.first;
  }

  void _toggleDone(Deadline item) {
    final updated = item.copyWith(isDone: !item.isDone);
    setState(() {
      _deadlines = _deadlines
          .map((d) => d.id == item.id ? updated : d)
          .toList();
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(updated.isDone ? 'Marked done' : 'Reopened task'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() {
                _deadlines = _deadlines
                    .map((d) => d.id == item.id ? item : d)
                    .toList();
              });
            },
          ),
        ),
      );
  }

  void _delete(Deadline item) {
    setState(() {
      _deadlines = _deadlines.where((d) => d.id != item.id).toList();
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed "${item.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() => _deadlines = [..._deadlines, item]);
            },
          ),
        ),
      );
  }

  Future<void> _openAddSheet() async {
    final created = await showModalBottomSheet<Deadline>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171A21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddDeadlineSheet(),
    );
    if (!mounted || created == null) return;
    setState(() => _deadlines = [..._deadlines, created]);
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.push<AlertSettings>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(initialSettings: _settings),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _settings = updated);
  }

  Future<void> _openDetail(Deadline item) async {
    final result = await showModalBottomSheet<DeadlineDetailResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171A21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DeadlineDetailSheet(deadline: item, now: _now),
    );
    if (!mounted || result == null) return;

    if (result.deleted) {
      _delete(item);
      return;
    }

    final updated = result.updated;
    if (updated != null) {
      setState(() {
        _deadlines = _deadlines
            .map((d) => d.id == updated.id ? updated : d)
            .toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _deadlines.where((d) => !d.isDone).length;
    final overdueCount = _deadlines.where((d) => d.isOverdueAt(_now)).length;
    final doneCount = _deadlines.length - pendingCount;
    final urgent = _mostUrgent;
    final items = _visibleDeadlines;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NoEscapee',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
        backgroundColor: const Color(0xFF0E1015),
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: _openSettings,
            tooltip: 'Sources & Alerts',
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _UrgentBanner(
              urgent: urgent,
              now: _now,
              onMarkDone: urgent == null ? null : () => _toggleDone(urgent),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _StatTile(
                  label: 'Pending',
                  value: pendingCount,
                  color: const Color(0xFF38BDF8),
                ),
                const SizedBox(width: 10),
                _StatTile(
                  label: 'Overdue',
                  value: overdueCount,
                  color: const Color(0xFFFF5A5F),
                ),
                const SizedBox(width: 10),
                _StatTile(
                  label: 'Done',
                  value: doneCount,
                  color: const Color(0xFF22C55E),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _Filter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final f = _Filter.values[index];
                return ChoiceChip(
                  label: Text(f.label),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.task_alt,
                          size: 40,
                          color: Color(0xFF3E4556),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'No deadlines in this view',
                          style: TextStyle(color: Color(0xFF9CA3AF)),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _delete(item),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7F1D1D),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                        child: DeadlineCard(
                          deadline: item,
                          now: _now,
                          onToggleDone: () => _toggleDone(item),
                          onTap: () => _openDetail(item),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _UrgentBanner extends StatelessWidget {
  final Deadline? urgent;
  final DateTime now;
  final VoidCallback? onMarkDone;

  const _UrgentBanner({
    required this.urgent,
    required this.now,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final item = urgent;
    if (item == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x1F22C55E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x4D22C55E)),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_outlined, color: Color(0xFF22C55E), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'All critical alerts clear',
                style: TextStyle(
                  color: Color(0xFF86EFAC),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: const Color(0x24FF5A5F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x66FF5A5F)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active,
            color: Color(0xFFFF5A5F),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFECACA),
                  ),
                ),
                Text(
                  '${item.remainingLabel(now)} • Active alert',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFFCA5A5),
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onMarkDone, child: const Text('Done')),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF171A21),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF262B38)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF9CA3AF)),
            ),
          ],
        ),
      ),
    );
  }
}
