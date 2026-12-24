class AlertSettings {
  final String lmsIcsUrl;
  final int repeatIntervalMinutes;
  final bool escalationsEnabled;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final bool notifPermissionMock;
  final bool exactAlarmPermissionMock;
  final bool fullScreenPermissionMock;
  final bool batteryUnrestrictedMock;

  const AlertSettings({
    this.lmsIcsUrl = '',
    this.repeatIntervalMinutes = 15,
    this.escalationsEnabled = true,
    this.quietHoursEnabled = false,
    this.quietStartHour = 23,
    this.quietEndHour = 7,
    this.notifPermissionMock = true,
    this.exactAlarmPermissionMock = false,
    this.fullScreenPermissionMock = false,
    this.batteryUnrestrictedMock = false,
  });

  int get pendingPermissionsCount {
    var count = 0;
    if (!notifPermissionMock) count++;
    if (!exactAlarmPermissionMock) count++;
    if (!fullScreenPermissionMock) count++;
    if (!batteryUnrestrictedMock) count++;
    return count;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'lmsIcsUrl': lmsIcsUrl,
      'repeatIntervalMinutes': repeatIntervalMinutes,
      'escalationsEnabled': escalationsEnabled,
      'quietHoursEnabled': quietHoursEnabled,
      'quietStartHour': quietStartHour,
      'quietEndHour': quietEndHour,
    };
  }

  factory AlertSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const AlertSettings();
    return AlertSettings(
      lmsIcsUrl: (data['lmsIcsUrl'] as String?) ?? '',
      repeatIntervalMinutes:
          (data['repeatIntervalMinutes'] as num?)?.toInt() ?? 15,
      escalationsEnabled: (data['escalationsEnabled'] as bool?) ?? true,
      quietHoursEnabled: (data['quietHoursEnabled'] as bool?) ?? false,
      quietStartHour: (data['quietStartHour'] as num?)?.toInt() ?? 23,
      quietEndHour: (data['quietEndHour'] as num?)?.toInt() ?? 7,
    );
  }

  AlertSettings copyWith({
    String? lmsIcsUrl,
    int? repeatIntervalMinutes,
    bool? escalationsEnabled,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? notifPermissionMock,
    bool? exactAlarmPermissionMock,
    bool? fullScreenPermissionMock,
    bool? batteryUnrestrictedMock,
  }) {
    return AlertSettings(
      lmsIcsUrl: lmsIcsUrl ?? this.lmsIcsUrl,
      repeatIntervalMinutes:
          repeatIntervalMinutes ?? this.repeatIntervalMinutes,
      escalationsEnabled: escalationsEnabled ?? this.escalationsEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      notifPermissionMock: notifPermissionMock ?? this.notifPermissionMock,
      exactAlarmPermissionMock:
          exactAlarmPermissionMock ?? this.exactAlarmPermissionMock,
      fullScreenPermissionMock:
          fullScreenPermissionMock ?? this.fullScreenPermissionMock,
      batteryUnrestrictedMock:
          batteryUnrestrictedMock ?? this.batteryUnrestrictedMock,
    );
  }
}
