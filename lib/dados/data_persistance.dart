import 'dart:convert';

import 'package:hydrotrack/components/app_settings.dart';
import 'package:hydrotrack/components/gole_struct.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrato da camada de persistência local do HydroTrack.
abstract class DataPersistence {
  Future<UserProfile> loadUserProfile();
  Future<void> saveUserProfile(UserProfile profile);

  Future<AlertSettings> loadAlertSettings();
  Future<void> saveAlertSettings(AlertSettings settings);

  Future<NotificationPreferences> loadNotificationPreferences();
  Future<void> saveNotificationPreferences(NotificationPreferences preferences);

  Future<List<SipRecord>> loadSipHistory();
  Future<void> saveSipHistory(List<SipRecord> records);
}

/// Implementação da persistência local utilizando [SharedPreferences].
class SharedPreferencesDataPersistence implements DataPersistence {
  static const String _userProfileKey = 'hydrotrack.user_profile.v1';
  static const String _alertSettingsKey = 'hydrotrack.alert_settings.v1';
  static const String _notificationPrefsKey =
      'hydrotrack.notification_prefs.v1';
  static const String _sipHistoryKey = 'hydrotrack.sip_history.v1';

  final SharedPreferences? _injectedPreferences;

  SharedPreferencesDataPersistence({SharedPreferences? preferences})
      : _injectedPreferences = preferences;

  Future<SharedPreferences> get _prefs async =>
      _injectedPreferences ?? await SharedPreferences.getInstance();

  @override
  Future<UserProfile> loadUserProfile() async {
    final jsonMap = await _readJsonMap(_userProfileKey);
    if (jsonMap == null) return const UserProfile();
    return UserProfile.fromJson(jsonMap);
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    final prefs = await _prefs;
    await prefs.setString(_userProfileKey, jsonEncode(profile.toJson()));
  }

  @override
  Future<AlertSettings> loadAlertSettings() async {
    final jsonMap = await _readJsonMap(_alertSettingsKey);
    if (jsonMap == null) return const AlertSettings();
    return AlertSettings.fromJson(jsonMap);
  }

  @override
  Future<void> saveAlertSettings(AlertSettings settings) async {
    final prefs = await _prefs;
    await prefs.setString(_alertSettingsKey, jsonEncode(settings.toJson()));
  }

  @override
  Future<NotificationPreferences> loadNotificationPreferences() async {
    final jsonMap = await _readJsonMap(_notificationPrefsKey);
    if (jsonMap == null) return const NotificationPreferences();
    return NotificationPreferences.fromJson(jsonMap);
  }

  @override
  Future<void> saveNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    final prefs = await _prefs;
    await prefs.setString(
      _notificationPrefsKey,
      jsonEncode(preferences.toJson()),
    );
  }

  @override
  Future<List<SipRecord>> loadSipHistory() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_sipHistoryKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];

      final records = <SipRecord>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          records.add(SipRecord.fromJson(item));
        } else if (item is Map) {
          records.add(SipRecord.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return records;
    } on Object {
      return [];
    }
  }

  @override
  Future<void> saveSipHistory(List<SipRecord> records) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(records.map((r) => r.toJson()).toList());
    await prefs.setString(_sipHistoryKey, encoded);
  }

  Future<Map<String, dynamic>?> _readJsonMap(String key) async {
    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } on Object {
      return null;
    }
  }
}
