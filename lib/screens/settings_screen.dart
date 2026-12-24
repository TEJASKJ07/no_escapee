import 'package:flutter/material.dart';

import '../models/alert_settings.dart';

class SettingsScreen extends StatefulWidget {
  final AlertSettings initialSettings;

  const SettingsScreen({super.key, required this.initialSettings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const List<int> _intervals = [5, 15, 30, 60];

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
    final updated = _draft.copyWith(lmsIcsUrl: _icsController.text.trim());
    Navigator.pop(context, updated);
  }

  String _formatHour(int hour) {
    final normalized = hour % 24;
    final h = normalized % 12 == 0 ? 12 : normalized % 12;
    final period = normalized >= 12 ? 'PM' : 'AM';
    return '$h:00 $period';
  }

  Future<void> _pickHour({required bool isStart}) async {
    final current = isStart ? _draft.quietStartHour : _draft.quietEndHour;
    final picked = await showTimePicker(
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
    final pending = _draft.pendingPermissionsCount;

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
          backgroundColor: const Color(0xFF0E1015),
          surfaceTintColor: Colors.transparent,
          actions: [
            TextButton(onPressed: _closeWithResult, child: const Text('Save')),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (pending > 0)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x1FF5A623),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x4DF5A623)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFF5A623),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$pending of 4 alert permissions pending',
                        style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const _SectionLabel(title: 'DEADLINE SOURCES'),
            const SizedBox(height: 8),
            _Panel(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _icsController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'LMS .ics Feed URL',
                        hintText: 'https://.../calendar/export_execute.php',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.link, size: 20),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Moodle/Canvas subscription link polled by Cloud Functions once backend sync is connected.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                    ),
                    const Divider(height: 24, color: Color(0xFF262B38)),
                    const Row(
                      children: [
                        Icon(
                          Icons.mark_email_read_outlined,
                          size: 20,
                          color: Color(0xFFA78BFA),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Teams & Turnitin Webhook',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Forwards assignment emails to Firestore',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF9CA3AF),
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
                  const Divider(height: 1, color: Color(0xFF262B38)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Repeat interval (under 2h remaining)',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: _intervals.map((mins) {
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
                  const Divider(height: 1, color: Color(0xFF262B38)),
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
                  const Divider(height: 1, color: Color(0xFF262B38)),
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
                  const Divider(height: 1, color: Color(0xFF262B38)),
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
                  const Divider(height: 1, color: Color(0xFF262B38)),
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
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Color(0xFF6B7280),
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
        color: const Color(0xFF171A21),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF262B38)),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(13), child: child),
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
        color: granted ? const Color(0xFF22C55E) : const Color(0xFFF5A623),
        size: 22,
      ),
      title: Text(title, style: const TextStyle(fontSize: 14.5)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF262B38),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF9CA3AF),
        ),
      ),
    );
  }
}
