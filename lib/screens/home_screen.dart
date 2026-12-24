import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mock_deadlines.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';
import '../services/firestore_service.dart';
import '../theme/horizon_theme.dart';
import '../widgets/add_deadline_sheet.dart';
import '../widgets/deadline_card.dart';
import '../widgets/deadline_detail_sheet.dart';
import '../widgets/horizon_backdrop.dart';
import '../widgets/horizon_timeline.dart';
import '../widgets/urgency_dial.dart';
import '../services/notification_service.dart';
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
  final String uid;

  const HomeScreen({super.key, required this.uid});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestore = FirestoreService();
  List<Deadline> _deadlines = const <Deadline>[];
  AlertSettings _settings = const AlertSettings();
  _Filter _filter = _Filter.all;
  bool _timelineView = false;
  bool _loading = true;
  bool _seeding = false;
  String? _error;
  DateTime _now = DateTime.now();
  Timer? _ticker;
  StreamSubscription<List<Deadline>>? _deadlinesSub;
  StreamSubscription<AlertSettings>? _settingsSub;

  @override
  void initState() {
    super.initState();
    _subscribe();
    unawaited(NotificationService.instance.requestPermissions());
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  void _subscribe() {
    _deadlinesSub = _firestore
        .watchDeadlines(widget.uid)
        .listen(
          (List<Deadline> list) {
            if (!mounted) return;
            setState(() {
              _deadlines = list;
              _loading = false;
              _error = null;
            });
            unawaited(NotificationService.instance.syncAll(list, _settings));
          },
          onError: (Object err) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = err.toString();
            });
          },
        );

    _settingsSub = _firestore
        .watchSettings(widget.uid)
        .listen(
          (AlertSettings loaded) {
            if (!mounted) return;
            setState(() => _settings = loaded);
            unawaited(NotificationService.instance.syncAll(_deadlines, loaded));
          },
          onError: (Object err) {
            if (!mounted) return;
            _showError('Could not load settings: $err');
          },
        );
  }

  void _retry() {
    unawaited(_deadlinesSub?.cancel());
    unawaited(_settingsSub?.cancel());
    setState(() {
      _loading = true;
      _error = null;
    });
    _subscribe();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_deadlinesSub?.cancel());
    unawaited(_settingsSub?.cancel());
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

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleDone(Deadline item) async {
    final bool nextDone = !item.isDone;
    try {
      await _firestore.setDone(widget.uid, item.id, nextDone);
      if (nextDone) {
        unawaited(
          NotificationService.instance.cancelForDeadline(
            item.notificationId,
            deadlineId: item.id,
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(nextDone ? 'Marked done' : 'Reopened task'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                unawaited(_firestore.setDone(widget.uid, item.id, item.isDone));
              },
            ),
          ),
        );
    } catch (err) {
      _showError('Update failed: $err');
    }
  }

  Future<void> _delete(Deadline item) async {
    final List<Deadline> previous = _deadlines;
    setState(() {
      _deadlines = _deadlines.where((Deadline d) => d.id != item.id).toList();
    });
    try {
      await _firestore.deleteDeadline(widget.uid, item.id);
      unawaited(
        NotificationService.instance.cancelForDeadline(
          item.notificationId,
          deadlineId: item.id,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Removed "${item.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                unawaited(_firestore.upsertDeadline(widget.uid, item));
              },
            ),
          ),
        );
    } catch (err) {
      if (mounted) setState(() => _deadlines = previous);
      _showError('Delete failed: $err');
    }
  }

  Future<void> _seedSamples() async {
    if (_seeding) return;
    setState(() => _seeding = true);
    try {
      final List<Deadline> samples = buildMockDeadlines();
      await Future.wait(
        samples.map((Deadline d) => _firestore.upsertDeadline(widget.uid, d)),
      );
    } catch (err) {
      _showError('Could not seed sample deadlines: $err');
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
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
    try {
      await _firestore.upsertDeadline(widget.uid, created);
    } catch (err) {
      _showError('Could not save deadline: $err');
    }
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
    try {
      await _firestore.saveSettings(widget.uid, updated);
    } catch (err) {
      _showError('Could not save settings: $err');
    }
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
      await _delete(item);
      return;
    }

    final Deadline? updated = result.updated;
    if (updated != null) {
      try {
        await _firestore.upsertDeadline(widget.uid, updated);
      } catch (err) {
        _showError('Could not update deadline: $err');
      }
    }
  }

  Widget _buildDismissibleCard(Deadline item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey<String>(item.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => unawaited(_delete(item)),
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
          onToggleDone: () => unawaited(_toggleDone(item)),
          onTap: () => unawaited(_openDetail(item)),
        ),
      ),
    );
  }

  Widget _buildStateCard(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: HorizonColors.creamLight.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.52)),
      ),
      child: child,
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
                    if (_loading)
                      _buildStateCard(
                        const Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      _buildStateCard(
                        Column(
                          children: [
                            const Icon(
                              Icons.cloud_off_outlined,
                              size: 36,
                              color: HorizonColors.terracotta,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Could not sync with Firestore',
                              style: TextStyle(
                                color: HorizonColors.inkDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: HorizonColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: _retry,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (items.isEmpty)
                      _buildStateCard(
                        Column(
                          children: [
                            const Icon(
                              Icons.landscape_outlined,
                              size: 36,
                              color: HorizonColors.slateSoft,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _deadlines.isEmpty
                                  ? 'No deadlines synced yet'
                                  : 'Nothing due in this view',
                              style: const TextStyle(
                                color: HorizonColors.inkDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_deadlines.isEmpty) ...[
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _seeding
                                    ? null
                                    : () => unawaited(_seedSamples()),
                                style: FilledButton.styleFrom(
                                  backgroundColor: HorizonColors.terracotta,
                                ),
                                icon: const Icon(Icons.auto_fix_high, size: 18),
                                label: Text(
                                  _seeding
                                      ? 'Adding samples...'
                                      : 'Seed sample deadlines',
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else if (_timelineView)
                      HorizonTimeline(
                        items: items,
                        now: _now,
                        onToggleDone: (Deadline d) => unawaited(_toggleDone(d)),
                        onTap: (Deadline d) => unawaited(_openDetail(d)),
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
