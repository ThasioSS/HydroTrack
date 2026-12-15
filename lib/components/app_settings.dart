/// Perfil do usuário persistido localmente.
class UserProfile {
  final String userName;
  final int dailyGoalMl;

  const UserProfile({
    this.userName = 'Usuário HydroTrack',
    this.dailyGoalMl = 2000,
  });

  UserProfile copyWith({
    String? userName,
    int? dailyGoalMl,
  }) {
    final nextName = (userName ?? this.userName).trim();
    final nextGoal = dailyGoalMl ?? this.dailyGoalMl;
    return UserProfile(
      userName: nextName.isEmpty ? this.userName : nextName,
      dailyGoalMl: nextGoal > 0 ? nextGoal : this.dailyGoalMl,
    );
  }

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'dailyGoalMl': dailyGoalMl,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final name = json['userName'];
    final goal = json['dailyGoalMl'];
    return UserProfile(
      userName: name is String && name.trim().isNotEmpty
          ? name.trim()
          : 'Usuário HydroTrack',
      dailyGoalMl: goal is int && goal > 0 ? goal : 2000,
    );
  }
}

/// Configurações de alerta de proximidade e desconexão BLE.
class AlertSettings {
  final bool distanceAlertEnabled;
  final bool disconnectAlertEnabled;
  final double alertRadiusMeters;

  const AlertSettings({
    this.distanceAlertEnabled = true,
    this.disconnectAlertEnabled = true,
    this.alertRadiusMeters = 5.0,
  });

  AlertSettings copyWith({
    bool? distanceAlertEnabled,
    bool? disconnectAlertEnabled,
    double? alertRadiusMeters,
  }) {
    final nextRadius = alertRadiusMeters ?? this.alertRadiusMeters;
    return AlertSettings(
      distanceAlertEnabled: distanceAlertEnabled ?? this.distanceAlertEnabled,
      disconnectAlertEnabled:
          disconnectAlertEnabled ?? this.disconnectAlertEnabled,
      alertRadiusMeters: nextRadius.clamp(2.0, 15.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'distanceAlertEnabled': distanceAlertEnabled,
        'disconnectAlertEnabled': disconnectAlertEnabled,
        'alertRadiusMeters': alertRadiusMeters,
      };

  factory AlertSettings.fromJson(Map<String, dynamic> json) {
    final dist = json['distanceAlertEnabled'];
    final disc = json['disconnectAlertEnabled'];
    final radius = json['alertRadiusMeters'];
    return AlertSettings(
      distanceAlertEnabled: dist is bool ? dist : true,
      disconnectAlertEnabled: disc is bool ? disc : true,
      alertRadiusMeters:
          radius is num ? radius.toDouble().clamp(2.0, 15.0) : 5.0,
    );
  }
}

/// Preferências de notificação do aplicativo.
class NotificationPreferences {
  final bool muteAll;
  final bool hydrationReminder;
  final bool distanceAndDisconnect;
  final bool lowBattery;

  const NotificationPreferences({
    this.muteAll = false,
    this.hydrationReminder = true,
    this.distanceAndDisconnect = true,
    this.lowBattery = true,
  });

  NotificationPreferences copyWith({
    bool? muteAll,
    bool? hydrationReminder,
    bool? distanceAndDisconnect,
    bool? lowBattery,
  }) {
    return NotificationPreferences(
      muteAll: muteAll ?? this.muteAll,
      hydrationReminder: hydrationReminder ?? this.hydrationReminder,
      distanceAndDisconnect:
          distanceAndDisconnect ?? this.distanceAndDisconnect,
      lowBattery: lowBattery ?? this.lowBattery,
    );
  }

  Map<String, dynamic> toJson() => {
        'muteAll': muteAll,
        'hydrationReminder': hydrationReminder,
        'distanceAndDisconnect': distanceAndDisconnect,
        'lowBattery': lowBattery,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final mute = json['muteAll'];
    final hydration = json['hydrationReminder'];
    final distance = json['distanceAndDisconnect'];
    final battery = json['lowBattery'];
    return NotificationPreferences(
      muteAll: mute is bool ? mute : false,
      hydrationReminder: hydration is bool ? hydration : true,
      distanceAndDisconnect: distance is bool ? distance : true,
      lowBattery: battery is bool ? battery : true,
    );
  }
}
