import 'dart:async';

import 'package:flutter/material.dart';

import '../models/alert_settings.dart';
import '../services/notification_service.dart';
import '../theme/horizon_theme.dart';
import '../widgets/horizon_backdrop.dart';

class SettingsScreen extends StatefulWidget {
  final AlertSettings initialSettings;

  const SettingsScreen({super.key, required this.initialSettings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const List<int> _intervals = <int>[5, 15, 30, 60];

  late AlertSettings _draft;
  late final TextEditingController _icsController;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
    _icsController = TextEditingController(text: _draft.lmsIcsUrl);
  }

  @override
  void dispose() {
    _icsController.dispose();
    super.dispose();
  }

  void _closeWithResult() {
    final AlertSettings updated = _draft.copyWith(
      lmsIcsUrl: _icsController.text.trim(),
    );
    Navigator.pop(context, updated);
  }

  String _formatHour(int hour) {
    final int normalized = hour % 24;
    final int h = normalized % 12 == 0 ? 12 : normalized % 12;
    final String period = normalized >= 12 ? 'PM' : 'AM';
    return '$h:00 $period';
  }

  Future<void> _pickHour({required bool isStart}) async {
    final int current = isStart ? _draft.quietStartHour : _draft.quietEndHour;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current, minute: 0),
    );
    if (!mounted || picked == null) return;

    setState(() {
      _draft = isStart
          ? _draft.copyWith(quietStartHour: picked.hour)
          : _draft.copyWith(quietEndHour: picked.hour);
    });
  }

  @override
  Widget build(BuildContext context) {
    final int pending = _draft.pendingPermissionsCount;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _closeWithResult();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Sources & Alerts',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _closeWithResult,
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 112,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: HorizonBackdrop(
                        mood: pending > 0
                            ? HorizonMood.sunset
                            : HorizonMood.calm,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            pending > 0
                                ? '$pending OF 4 PERMISSIONS PENDING'
                                : 'SYSTEM READY',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: HorizonColors.inkDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            pending > 0
                                ? 'Finish alert setup before exams'
                                : 'All alert permissions granted',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: HorizonColors.inkDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  unawaited(NotificationService.instance.scheduleTestAlert());
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Test alert scheduled in 10 seconds'),
                      ),
                    );
                },
                icon: const Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                ),
                label: const Text('Send 10s Test Alert'),
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel(title: 'DEADLINE SOURCES'),
            const SizedBox(height: 8),
            _Panel(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _icsController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'LMS .ics Feed URL',
                        hintText: 'https://.../calendar/export_execute.php',
                        prefixIcon: Icon(Icons.link, size: 20),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Moodle or Canvas subscription link polled by Cloud Functions once backend sync is connected.',
                      style: TextStyle(
                        fontSize: 12,
                        color: HorizonColors.inkMuted,
                      ),
                    ),
                    const Divider(height: 24, color: HorizonColors.creamLine),
                    const Row(
                      children: [
                        Icon(
                          Icons.mark_email_read_outlined,
                          size: 20,
                          color: HorizonColors.slate,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Teams & Turnitin Webhook',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: HorizonColors.inkDark,
                                ),
                              ),
                              Text(
                                'Forwards assignment emails to Firestore',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: HorizonColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _StatusBadge(text: 'Backend step'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const _SectionLabel(title: 'ESCALATION ENGINE'),
            const SizedBox(height: 8),
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    value: _draft.escalationsEnabled,
                    onChanged: (bool value) {
                      setState(
                        () =>
                            _draft = _draft.copyWith(escalationsEnabled: value),
                      );
                    },
                    title: const Text('Persistent reminders'),
                    subtitle: const Text('Keep re-posting until marked done'),
                  ),
                  const Divider(height: 1, color: HorizonColors.creamLine),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Repeat interval (under 2h remaining)',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: HorizonColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: _intervals.map((int mins) {
                            return ChoiceChip(
                              label: Text('${mins}m'),
                              selected: _draft.repeatIntervalMinutes == mins,
                              onSelected: _draft.escalationsEnabled
                                  ? (_) {
                                      setState(
                                        () => _draft = _draft.copyWith(
                                          repeatIntervalMinutes: mins,
                                        ),
                                      );
                                    }
                                  : null,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: HorizonColors.creamLine),
                  SwitchListTile(
                    value: _draft.quietHoursEnabled,
                    onChanged: (bool value) {
                      setState(
                        () =>
                            _draft = _draft.copyWith(quietHoursEnabled: value),
                      );
                    },
                    title: const Text('Quiet hours'),
                    subtitle: const Text(
                      'Pause normal-priority alerts overnight',
                    ),
                  ),
                  if (_draft.quietHoursEnabled)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickHour(isStart: true),
                              child: Text(
                                'From ${_formatHour(_draft.quietStartHour)}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickHour(isStart: false),
                              child: Text(
                                'To ${_formatHour(_draft.quietEndHour)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _SectionLabel(title: 'ANDROID PERMISSIONS (MOCK PREVIEW)'),
            const SizedBox(height: 8),
            _Panel(
              child: Column(
                children: [
                  _PermissionTile(
                    title: 'Notifications',
                    subtitle: 'POST_NOTIFICATIONS',
                    granted: _draft.notifPermissionMock,
                    onChanged: (bool v) {
                      setState(
                        () => _draft = _draft.copyWith(notifPermissionMock: v),
                      );
                    },
                  ),
                  const Divider(height: 1, color: HorizonColors.creamLine),
                  _PermissionTile(
                    title: 'Exact Alarms',
                    subtitle: 'SCHEDULE_EXACT_ALARM',
                    granted: _draft.exactAlarmPermissionMock,
                    onChanged: (bool v) {
                      setState(
                        () => _draft = _draft.copyWith(
                          exactAlarmPermissionMock: v,
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: HorizonColors.creamLine),
                  _PermissionTile(
                    title: 'Full-Screen Alerts',
                    subtitle: 'USE_FULL_SCREEN_INTENT',
                    granted: _draft.fullScreenPermissionMock,
                    onChanged: (bool v) {
                      setState(
                        () => _draft = _draft.copyWith(
                          fullScreenPermissionMock: v,
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: HorizonColors.creamLine),
                  _PermissionTile(
                    title: 'Unrestricted Battery',
                    subtitle: 'Ignore battery optimizations',
                    granted: _draft.batteryUnrestrictedMock,
                    onChanged: (bool v) {
                      setState(
                        () => _draft = _draft.copyWith(
                          batteryUnrestrictedMock: v,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: HorizonColors.slateSoft,
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HorizonColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HorizonColors.creamLine),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x12243841),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(19), child: child),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool granted;
  final ValueChanged<bool> onChanged;

  const _PermissionTile({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: granted,
      onChanged: onChanged,
      secondary: Icon(
        granted ? Icons.check_circle : Icons.error_outline,
        color: granted ? HorizonColors.slate : HorizonColors.terracotta,
        size: 22,
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, color: HorizonColors.inkDark),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5, color: HorizonColors.inkMuted),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String text;

  const _StatusBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: HorizonColors.creamDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HorizonColors.creamLine),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: HorizonColors.slateSoft,
        ),
      ),
    );
  }
}
