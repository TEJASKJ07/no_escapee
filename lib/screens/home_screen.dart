import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mock_deadlines.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';
import '../theme/horizon_theme.dart';
import '../widgets/add_deadline_sheet.dart';
import '../widgets/deadline_card.dart';
import '../widgets/deadline_detail_sheet.dart';
import '../widgets/horizon_backdrop.dart';
import '../widgets/horizon_timeline.dart';
import '../widgets/urgency_dial.dart';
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
  bool _timelineView = false;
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
    final List<Deadline> filtered = _deadlines.where((Deadline d) {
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

    filtered.sort((Deadline a, Deadline b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return a.dueAt.compareTo(b.dueAt);
    });
    return filtered;
  }

  bool get _hasUrgent {
    return _deadlines.any(
      (Deadline d) =>
          !d.isDone &&
          (d.isOverdueAt(_now) || d.priority == DeadlinePriority.critical),
    );
  }

  void _toggleDone(Deadline item) {
    final Deadline updated = item.copyWith(isDone: !item.isDone);
    setState(() {
      _deadlines = _deadlines
          .map((Deadline d) => d.id == item.id ? updated : d)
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
                    .map((Deadline d) => d.id == item.id ? item : d)
                    .toList();
              });
            },
          ),
        ),
      );
  }

  void _delete(Deadline item) {
    setState(() {
      _deadlines = _deadlines.where((Deadline d) => d.id != item.id).toList();
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed "${item.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() => _deadlines = <Deadline>[..._deadlines, item]);
            },
          ),
        ),
      );
  }

  Future<void> _openAddSheet() async {
    final Deadline? created = await showModalBottomSheet<Deadline>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HorizonColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const AddDeadlineSheet(),
    );
    if (!mounted || created == null) return;
    setState(() => _deadlines = <Deadline>[..._deadlines, created]);
  }

  Future<void> _openSettings() async {
    final AlertSettings? updated = await Navigator.push<AlertSettings>(
      context,
      MaterialPageRoute<AlertSettings>(
        builder: (_) => SettingsScreen(initialSettings: _settings),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _settings = updated);
  }

  Future<void> _openDetail(Deadline item) async {
    final DeadlineDetailResult? result =
        await showModalBottomSheet<DeadlineDetailResult>(
          context: context,
          isScrollControlled: true,
          backgroundColor: HorizonColors.cream,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (_) => DeadlineDetailSheet(deadline: item, now: _now),
        );
    if (!mounted || result == null) return;

    if (result.deleted) {
      _delete(item);
      return;
    }

    final Deadline? updated = result.updated;
    if (updated != null) {
      setState(() {
        _deadlines = _deadlines
            .map((Deadline d) => d.id == updated.id ? updated : d)
            .toList();
      });
    }
  }

  Widget _buildDismissibleCard(Deadline item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey<String>(item.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _delete(item),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 22),
          decoration: BoxDecoration(
            color: HorizonColors.umber.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.delete_outline,
            color: HorizonColors.inkLight,
          ),
        ),
        child: DeadlineCard(
          deadline: item,
          now: _now,
          onToggleDone: () => _toggleDone(item),
          onTap: () => _openDetail(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int pendingCount = _deadlines.where((Deadline d) => !d.isDone).length;
    final int overdueCount = _deadlines
        .where((Deadline d) => d.isOverdueAt(_now))
        .length;
    final int doneCount = _deadlines.length - pendingCount;
    final bool hasUrgent = _hasUrgent;
    final List<Deadline> items = _visibleDeadlines;
    final List<Deadline> pendingItems = items
        .where((Deadline d) => !d.isDone)
        .toList();
    final List<Deadline> doneItems = items
        .where((Deadline d) => d.isDone)
        .toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'NoEscapee',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() => _timelineView = !_timelineView),
            tooltip: _timelineView ? 'Card view' : 'Timeline view',
            icon: Icon(
              _timelineView ? Icons.view_agenda_outlined : Icons.timeline,
              color: HorizonColors.inkDark,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: _openSettings,
              tooltip: 'Sources & Alerts',
              icon: const Icon(Icons.tune, color: HorizonColors.inkDark),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        backgroundColor: HorizonColors.terracotta,
        foregroundColor: HorizonColors.inkLight,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add',
          style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: HorizonBackdrop(
              mood: hasUrgent ? HorizonMood.sunset : HorizonMood.calm,
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: hasUrgent
                                            ? HorizonColors.terracotta
                                            : HorizonColors.slate,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      hasUrgent ? 'ACTIVE ALERTS' : 'ALL CLEAR',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.3,
                                        color: HorizonColors.inkDark,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  pendingCount == 0
                                      ? 'All work done'
                                      : '$pendingCount pending',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                    height: 1.1,
                                    color: HorizonColors.inkDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  overdueCount > 0
                                      ? '$overdueCount overdue  ·  $doneCount completed'
                                      : '$doneCount completed',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: HorizonColors.slateMid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          UrgencyDial(
                            done: doneCount,
                            total: _deadlines.length,
                            hasUrgent: hasUrgent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _Filter.values.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, int index) {
                          final _Filter f = _Filter.values[index];
                          return _FilterPill(
                            label: f.label,
                            selected: _filter == f,
                            onTap: () => setState(() => _filter = f),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (items.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 42,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: HorizonColors.creamLight.withValues(
                            alpha: 0.64,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.50),
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.landscape_outlined,
                              size: 36,
                              color: HorizonColors.slateSoft,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Nothing due in this view',
                              style: TextStyle(
                                color: HorizonColors.inkDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_timelineView)
                      HorizonTimeline(
                        items: items,
                        now: _now,
                        onToggleDone: _toggleDone,
                        onTap: _openDetail,
                      )
                    else ...[
                      if (pendingItems.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            'PENDING',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: HorizonColors.inkDark,
                            ),
                          ),
                        ),
                        ...pendingItems.map(_buildDismissibleCard),
                      ],
                      if (doneItems.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.only(
                            left: 4,
                            top: pendingItems.isEmpty ? 0 : 12,
                            bottom: 8,
                          ),
                          child: Text(
                            'COMPLETED',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: HorizonColors.inkLight.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                        ...doneItems.map(_buildDismissibleCard),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? HorizonColors.slate
          : HorizonColors.creamLight.withValues(alpha: 0.68),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? HorizonColors.slate
                  : Colors.white.withValues(alpha: 0.56),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? HorizonColors.inkLight : HorizonColors.inkDark,
            ),
          ),
        ),
      ),
    );
  }
}
