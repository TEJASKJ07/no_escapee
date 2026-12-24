import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../firebase_options.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';
import 'firestore_service.dart';

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (response.actionId != NotificationService.markDoneActionId) return;
  final String? payload = response.payload;
  if (payload == null || payload.isEmpty) return;

  try {
    final Map<String, dynamic> data =
        jsonDecode(payload) as Map<String, dynamic>;
    final String? deadlineId = data['deadlineId'] as String?;
    final int? notifId = (data['notificationId'] as num?)?.toInt();
    if (deadlineId == null || notifId == null) return;

    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    await NotificationService.cancelSlots(plugin, notifId);

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirestoreService().setDone(uid, deadlineId, true);
  } catch (_) {}
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'no_escapee_urgent';
  static const String channelName = 'Priority Deadlines';
  static const String channelDesc =
      'Persistent escalating reminders for upcoming and overdue deadlines';
  static const String markDoneActionId = 'mark_done';
  static const int _slotsPerDeadline = 20;
  static const int _maxWindowDays = 14;
  static const int _maxTotalAlarms = 400;
  static const int _testAlarmId = 900001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _lastFingerprint;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static int _baseSlot(int notificationId) {
    return ((notificationId.abs() % 40000) + 1) * _slotsPerDeadline;
  }

  static Future<void> cancelSlots(
    FlutterLocalNotificationsPlugin plugin,
    int notificationId,
  ) async {
    final int base = _baseSlot(notificationId);
    for (int offset = 0; offset < _slotsPerDeadline; offset++) {
      await plugin.cancel(id: base + offset);
    }
  }

  Future<void> init() async {
    if (!_isSupported || _initialized) return;

    tz_data.initializeTimeZones();
    try {
      final dynamic tzResult = await FlutterTimezone.getLocalTimezone();
      final String tzName =
          tzResult is String ? tzResult : tzResult.identifier as String;
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings =
        InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        unawaited(notificationTapBackground(response));
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );

    _initialized = true;
  }

  Future<Map<String, bool>> checkPermissions() async {
    if (!_isSupported) {
      return const <String, bool>{
        'notifications': false,
        'exactAlarms': false,
      };
    }
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final bool notif = (await android?.areNotificationsEnabled()) ?? false;
    final bool exact = (await android?.canScheduleExactNotifications()) ?? false;
    return <String, bool>{
      'notifications': notif,
      'exactAlarms': exact,
    };
  }

  Future<void> requestPermissions() async {
    if (!_isSupported) return;
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  Future<void> cancelForDeadline(int notificationId) async {
    if (!_isSupported) return;
    await init();
    await cancelSlots(_plugin, notificationId);
  }

  Future<void> scheduleTestAlert() async {
    if (!_isSupported) return;
    await init();
    final bool exact = (await checkPermissions())['exactAlarms'] ?? false;
    final tz.TZDateTime when =
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));
    await _plugin.zonedSchedule(
      id: _testAlarmId,
      title: 'NoEscapee Test Alert',
      body: 'Persistent alarm channel is active',
      scheduledDate: when,
      notificationDetails: _buildDetails(
        ongoing: true,
        fullScreen: false,
        includeMarkDone: false,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> syncAll(
    List<Deadline> deadlines,
    AlertSettings settings,
  ) async {
    if (!_isSupported) return;
    await init();

    final DateTime now = DateTime.now();
    final DateTime horizon = now.add(const Duration(days: _maxWindowDays));
    final List<Deadline> active = deadlines
        .where((Deadline d) => !d.isDone && d.dueAt.isBefore(horizon))
        .toList()
      ..sort((Deadline a, Deadline b) => a.dueAt.compareTo(b.dueAt));

    final String fingerprint = _buildFingerprint(active, settings, now);
    if (fingerprint == _lastFingerprint) return;
    _lastFingerprint = fingerprint;

    await _plugin.cancelAll();
    if (!settings.escalationsEnabled || active.isEmpty) return;

    final bool exact = (await checkPermissions())['exactAlarms'] ?? false;
    final AndroidScheduleMode mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final int intervalMins = settings.repeatIntervalMinutes.clamp(5, 120);
    int scheduledCount = 0;

    for (final Deadline d in active) {
      if (scheduledCount >= _maxTotalAlarms) break;
      final int base = _baseSlot(d.notificationId);
      final String payload = jsonEncode(<String, dynamic>{
        'deadlineId': d.id,
        'notificationId': d.notificationId,
      });
      final bool isUrgent =
          d.isOverdueAt(now) || d.priority == DeadlinePriority.critical;

      if (d.isOverdueAt(now)) {
        await _plugin.show(
          id: base,
          title: 'OVERDUE: ${d.title}',
          body: '${d.course} · ${d.source.label}',
          notificationDetails: _buildDetails(
            ongoing: true,
            fullScreen: true,
            includeMarkDone: true,
          ),
          payload: payload,
        );
        scheduledCount++;

        for (int i = 1; i <= 8 && scheduledCount < _maxTotalAlarms; i++) {
          final DateTime fireAt =
              now.add(Duration(minutes: intervalMins * i));
          if (!isUrgent && _isQuietHour(fireAt, settings)) continue;
          await _scheduleOne(
            id: base + i,
            title: 'OVERDUE: ${d.title}',
            body: 'Still pending · ${d.course}',
            when: fireAt,
            mode: mode,
            ongoing: true,
            fullScreen: true,
            payload: payload,
          );
          scheduledCount++;
        }
        continue;
      }

      int offset = 1;
      final List<Duration> leadTimes = d.priority == DeadlinePriority.normal
          ? const <Duration>[Duration(hours: 24), Duration(hours: 2)]
          : const <Duration>[
              Duration(hours: 24),
              Duration(hours: 6),
              Duration(hours: 2),
              Duration(hours: 1),
            ];

      for (final Duration lead in leadTimes) {
        if (offset >= _slotsPerDeadline || scheduledCount >= _maxTotalAlarms) {
          break;
        }
        final DateTime fireAt = d.dueAt.subtract(lead);
        if (!fireAt.isAfter(now)) continue;
        if (!isUrgent && _isQuietHour(fireAt, settings)) continue;
        await _scheduleOne(
          id: base + offset,
          title: d.title,
          body: '${d.remainingLabel(fireAt)} · ${d.course}',
          when: fireAt,
          mode: mode,
          ongoing: lead <= const Duration(hours: 2),
          fullScreen: lead <= const Duration(hours: 1) && isUrgent,
          payload: payload,
        );
        offset++;
        scheduledCount++;
      }

      final DateTime repeatStart = d.priority == DeadlinePriority.critical
          ? d.dueAt.subtract(const Duration(minutes: 45))
          : d.dueAt;
      DateTime cursor = repeatStart.isAfter(now)
          ? repeatStart
          : now.add(Duration(minutes: intervalMins));

      while (offset < _slotsPerDeadline && scheduledCount < _maxTotalAlarms) {
        if (!isUrgent && _isQuietHour(cursor, settings)) {
          cursor = cursor.add(Duration(minutes: intervalMins));
          continue;
        }
        await _scheduleOne(
          id: base + offset,
          title: cursor.isBefore(d.dueAt) ? 'URGENT: ${d.title}' : 'DUE: ${d.title}',
          body: '${d.course} · Tap Mark Done to silence',
          when: cursor,
          mode: mode,
          ongoing: true,
          fullScreen: isUrgent,
          payload: payload,
        );
        offset++;
        scheduledCount++;
        cursor = cursor.add(Duration(minutes: intervalMins));
      }
    }
  }

  Future<void> _scheduleOne({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required AndroidScheduleMode mode,
    required bool ongoing,
    required bool fullScreen,
    required String payload,
  }) {
    final tz.TZDateTime tzWhen = tz.TZDateTime.from(when, tz.local);
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzWhen,
      notificationDetails: _buildDetails(
        ongoing: ongoing,
        fullScreen: fullScreen,
        includeMarkDone: true,
      ),
      androidScheduleMode: mode,
      payload: payload,
    );
  }

  NotificationDetails _buildDetails({
    required bool ongoing,
    required bool fullScreen,
    required bool includeMarkDone,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        ongoing: ongoing,
        autoCancel: false,
        fullScreenIntent: fullScreen,
        category: AndroidNotificationCategory.alarm,
        actions: includeMarkDone
            ? const <AndroidNotificationAction>[
                AndroidNotificationAction(
                  markDoneActionId,
                  'Mark Done',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
              ]
            : null,
      ),
    );
  }

  bool _isQuietHour(DateTime dt, AlertSettings settings) {
    if (!settings.quietHoursEnabled) return false;
    final int h = dt.hour;
    final int start = settings.quietStartHour % 24;
    final int end = settings.quietEndHour % 24;
    if (start == end) return false;
    if (start < end) return h >= start && h < end;
    return h >= start || h < end;
  }

  String _buildFingerprint(
    List<Deadline> active,
    AlertSettings settings,
    DateTime now,
  ) {
    final List<String> parts = <String>[
      settings.escalationsEnabled.toString(),
      settings.repeatIntervalMinutes.toString(),
      settings.quietHoursEnabled.toString(),
      settings.quietStartHour.toString(),
      settings.quietEndHour.toString(),
      ...active.map(
        (Deadline d) =>
            '${d.id}:${d.dueAt.millisecondsSinceEpoch}:${d.priority.name}:${d.notificationId}:${d.isOverdueAt(now)}',
      ),
    ];
    return parts.join('|');
  }
}