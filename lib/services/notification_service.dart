import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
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
    if (deadlineId == null) return;

    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    final int stableId =
        notifId ?? NotificationService.notificationIdFor(deadlineId);
    await NotificationService.cancelSlots(plugin, stableId);

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirestoreService().setDone(uid, deadlineId, true);

    final FirebaseFirestore db = FirebaseFirestore.instance;
    final DocumentSnapshot<Map<String, dynamic>> userDoc =
        await db.collection('users').doc(uid).get();
    final AlertSettings settings = AlertSettings.fromMap(userDoc.data());
    final QuerySnapshot<Map<String, dynamic>> snap =
        await db.collection('users').doc(uid).collection('deadlines').get();
    final List<Deadline> deadlines =
        snap.docs.map(Deadline.fromFirestore).toList();

    await NotificationService.instance.init();
    await NotificationService.instance.syncAll(
      deadlines,
      settings,
      force: true,
    );
  } catch (err) {
    debugPrint('notificationTapBackground error: $err');
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'no_escapee_persistent_v2';
  static const String channelName = 'Priority Deadlines';
  static const String channelDesc =
      'Grouped persistent reminders for all pending and overdue deadlines';
  static const String groupKey = 'no_escapee_pending';
  static const String markDoneActionId = 'mark_done';

  static const int _summaryId = 0;
  static const int _summaryWaveBase = 800000;
  static const int _slotsPerDeadline = 12;
  static const int _maxRepeatWaves = 8;
  static const int _maxTotalAlarms = 400;
  static const int _testAlarmId = 900001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _lastFingerprint;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static int notificationIdFor(String key) {
    int hash = 17;
    for (final int unit in key.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static int _baseSlot(int stableId) {
    return ((stableId.abs() % 40000) + 1) * _slotsPerDeadline;
  }

  static Future<void> cancelSlots(
    FlutterLocalNotificationsPlugin plugin,
    int stableId,
  ) async {
    final int base = _baseSlot(stableId);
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

  Future<void> cancelForDeadline(
    int notificationId, {
    String? deadlineId,
  }) async {
    if (!_isSupported) return;
    await init();
    final int stableId =
        deadlineId != null ? notificationIdFor(deadlineId) : notificationId;
    await cancelSlots(_plugin, stableId);
    _lastFingerprint = null;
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
      notificationDetails: _buildItemDetails(
        ongoing: true,
        fullScreen: false,
        includeMarkDone: false,
        useGroup: false,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> syncAll(
    List<Deadline> deadlines,
    AlertSettings settings, {
    bool force = false,
  }) async {
    if (!_isSupported) return;
    await init();

    final DateTime now = DateTime.now();
    final List<Deadline> active = deadlines
        .where((Deadline d) => !d.isDone)
        .toList()
      ..sort((Deadline a, Deadline b) => a.dueAt.compareTo(b.dueAt));

    final String fingerprint = _buildFingerprint(active, settings, now);
    if (!force && fingerprint == _lastFingerprint) return;
    _lastFingerprint = fingerprint;

    await _plugin.cancelAll();
    if (!settings.escalationsEnabled || active.isEmpty) return;

    final bool exact = (await checkPermissions())['exactAlarms'] ?? false;
    final AndroidScheduleMode mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final int intervalMins = settings.repeatIntervalMinutes.clamp(5, 120);
    final int overdueCount =
        active.where((Deadline d) => d.isOverdueAt(now)).length;
    final bool hasUrgent = active.any(
      (Deadline d) =>
          d.isOverdueAt(now) || d.priority == DeadlinePriority.critical,
    );

    final String summaryTitle = overdueCount > 0
        ? '${active.length} pending ($overdueCount overdue)'
        : '${active.length} pending deadline${active.length == 1 ? '' : 's'}';
    final List<String> summaryLines = active.map((Deadline d) {
      final bool isOverdue = d.isOverdueAt(now);
      final String prefix = isOverdue ? 'OVERDUE: ' : '';
      return '$prefix${d.title} · ${d.remainingLabel(now)}';
    }).toList();
    final String summaryBody = active.map((Deadline d) => d.title).join(', ');

    // 1. Post every pending deadline immediately in the same batch.
    for (final Deadline d in active) {
      final int stableId = notificationIdFor(d.id);
      final int base = _baseSlot(stableId);
      final bool isOverdue = d.isOverdueAt(now);
      final String payload = jsonEncode(<String, dynamic>{
        'deadlineId': d.id,
        'notificationId': stableId,
      });

      await _plugin.show(
        id: base,
        title: isOverdue ? 'OVERDUE: ${d.title}' : d.title,
        body: '${d.remainingLabel(now)} · ${d.course} · ${d.source.label}',
        notificationDetails: _buildItemDetails(
          ongoing: true,
          fullScreen: false,
          includeMarkDone: true,
          useGroup: true,
        ),
        payload: payload,
      );
    }

    // 2. Post companion group summary (alerts once for the whole batch).
    await _plugin.show(
      id: _summaryId,
      title: summaryTitle,
      body: summaryBody,
      notificationDetails: _buildSummaryDetails(
        title: summaryTitle,
        lines: summaryLines,
        summaryText: '${active.length} pending · Tap to expand',
        fullScreen: hasUrgent,
      ),
    );

    // 3. Schedule shared repeat waves so swiped-away batches come back together.
    int scheduledCount = 0;
    final int maxWaves = ((_maxTotalAlarms - 1) ~/ (active.length + 1))
        .clamp(0, _maxRepeatWaves)
        .clamp(0, _slotsPerDeadline - 1);

    for (int wave = 1; wave <= maxWaves; wave++) {
      final DateTime fireAt = now.add(Duration(minutes: intervalMins * wave));
      if (!hasUrgent && _isQuietHour(fireAt, settings)) continue;
      final tz.TZDateTime tzWhen = tz.TZDateTime.from(fireAt, tz.local);

      final List<String> waveLines = active.map((Deadline d) {
        final bool isOverdue = d.isOverdueAt(fireAt);
        final String prefix = isOverdue ? 'OVERDUE: ' : '';
        return '$prefix${d.title} · ${d.remainingLabel(fireAt)}';
      }).toList();
      final int waveOverdue =
          active.where((Deadline d) => d.isOverdueAt(fireAt)).length;
      final String waveSummaryTitle = waveOverdue > 0
          ? '${active.length} pending ($waveOverdue overdue)'
          : '${active.length} pending deadline${active.length == 1 ? '' : 's'}';

      for (final Deadline d in active) {
        if (scheduledCount >= _maxTotalAlarms) break;
        final int stableId = notificationIdFor(d.id);
        final int base = _baseSlot(stableId);
        final bool isOverdue = d.isOverdueAt(fireAt);
        final String payload = jsonEncode(<String, dynamic>{
          'deadlineId': d.id,
          'notificationId': stableId,
        });

        await _plugin.zonedSchedule(
          id: base + wave,
          title: isOverdue ? 'OVERDUE: ${d.title}' : d.title,
          body: '${d.remainingLabel(fireAt)} · ${d.course} · ${d.source.label}',
          scheduledDate: tzWhen,
          notificationDetails: _buildItemDetails(
            ongoing: true,
            fullScreen: false,
            includeMarkDone: true,
            useGroup: true,
          ),
          androidScheduleMode: mode,
          payload: payload,
        );
        scheduledCount++;
      }

      if (scheduledCount < _maxTotalAlarms) {
        await _plugin.zonedSchedule(
          id: _summaryWaveBase + wave,
          title: waveSummaryTitle,
          body: summaryBody,
          scheduledDate: tzWhen,
          notificationDetails: _buildSummaryDetails(
            title: waveSummaryTitle,
            lines: waveLines,
            summaryText: '${active.length} pending · Tap to expand',
            fullScreen: hasUrgent,
          ),
          androidScheduleMode: mode,
        );
        scheduledCount++;
      }
    }
  }

  NotificationDetails _buildItemDetails({
    required bool ongoing,
    required bool fullScreen,
    required bool includeMarkDone,
    required bool useGroup,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        ongoing: ongoing,
        autoCancel: false,
        fullScreenIntent: fullScreen,
        category: AndroidNotificationCategory.alarm,
        groupKey: useGroup ? groupKey : null,
        groupAlertBehavior: useGroup
            ? GroupAlertBehavior.summary
            : GroupAlertBehavior.all,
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

  NotificationDetails _buildSummaryDetails({
    required String title,
    required List<String> lines,
    required String summaryText,
    required bool fullScreen,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        ongoing: true,
        autoCancel: false,
        fullScreenIntent: fullScreen,
        category: AndroidNotificationCategory.alarm,
        groupKey: groupKey,
        setAsGroupSummary: true,
        groupAlertBehavior: GroupAlertBehavior.summary,
        styleInformation: InboxStyleInformation(
          lines,
          contentTitle: title,
          summaryText: summaryText,
        ),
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
            '${d.id}:${d.dueAt.millisecondsSinceEpoch}:${d.priority.name}:${d.isOverdueAt(now)}',
      ),
    ];
    return parts.join('|');
  }
}
