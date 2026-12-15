import 'package:flutter_test/flutter_test.dart';
import 'package:hydrotrack/components/app_settings.dart';
import 'package:hydrotrack/components/gole_struct.dart';
import 'package:hydrotrack/dados/data_persistance.dart';
import 'package:hydrotrack/servicos/hydration_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SipRecord', () {
    test('rejects non-positive volume', () {
      expect(() => SipRecord(volumeMl: 0), throwsArgumentError);
      expect(() => SipRecord(volumeMl: -100), throwsArgumentError);
    });

    test('serializes and deserializes preserving timestamp and volume', () {
      final timestamp = DateTime(2026, 12, 11, 9, 5);
      final record = SipRecord(volumeMl: 300, timestamp: timestamp);

      final restored = SipRecord.fromJson(record.toJson());
      expect(restored.volumeMl, 300);
      expect(restored.timestamp, timestamp);
      expect(restored.formattedTime, '09:05');
    });

    test('computes period labels relative to reference date', () {
      final reference = DateTime(2026, 12, 11, 14, 0);
      final today = SipRecord(volumeMl: 250, timestamp: DateTime(2026, 12, 11, 8, 30));
      final yesterday = SipRecord(volumeMl: 400, timestamp: DateTime(2026, 12, 10, 19, 0));
      final older = SipRecord(volumeMl: 200, timestamp: DateTime(2026, 12, 8, 10, 0));

      expect(today.periodLabel(reference), 'Hoje');
      expect(yesterday.periodLabel(reference), 'Ontem');
      expect(older.periodLabel(reference), '08/12');
      expect(older.isWithinLast7Days(reference), isTrue);
    });
  });

  group('SharedPreferencesDataPersistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('returns defaults when storage is empty', () async {
      final persistence = SharedPreferencesDataPersistence();

      final profile = await persistence.loadUserProfile();
      final alerts = await persistence.loadAlertSettings();
      final notif = await persistence.loadNotificationPreferences();
      final history = await persistence.loadSipHistory();

      expect(profile.userName, 'Usuário HydroTrack');
      expect(profile.dailyGoalMl, 2000);
      expect(alerts.distanceAlertEnabled, isTrue);
      expect(alerts.alertRadiusMeters, 5.0);
      expect(notif.muteAll, isFalse);
      expect(history, isEmpty);
    });

    test('persists and reloads profile, settings, and sip history', () async {
      final persistence = SharedPreferencesDataPersistence();

      await persistence.saveUserProfile(
        const UserProfile(userName: 'Nicolas', dailyGoalMl: 2500),
      );
      await persistence.saveAlertSettings(
        const AlertSettings(
          distanceAlertEnabled: false,
          disconnectAlertEnabled: true,
          alertRadiusMeters: 8.0,
        ),
      );
      await persistence.saveNotificationPreferences(
        const NotificationPreferences(
          muteAll: true,
          hydrationReminder: false,
          distanceAndDisconnect: true,
          lowBattery: false,
        ),
      );
      await persistence.saveSipHistory([
        SipRecord(volumeMl: 250, timestamp: DateTime(2026, 12, 11, 10, 0)),
        SipRecord(volumeMl: 500, timestamp: DateTime(2026, 12, 10, 15, 30)),
      ]);

      final reloadedProfile = await persistence.loadUserProfile();
      final reloadedAlerts = await persistence.loadAlertSettings();
      final reloadedNotif = await persistence.loadNotificationPreferences();
      final reloadedHistory = await persistence.loadSipHistory();

      expect(reloadedProfile.userName, 'Nicolas');
      expect(reloadedProfile.dailyGoalMl, 2500);
      expect(reloadedAlerts.distanceAlertEnabled, isFalse);
      expect(reloadedAlerts.alertRadiusMeters, 8.0);
      expect(reloadedNotif.muteAll, isTrue);
      expect(reloadedNotif.hydrationReminder, isFalse);
      expect(reloadedHistory.length, 2);
      expect(reloadedHistory.first.volumeMl, 250);
    });

    test('recovers gracefully from corrupted stored JSON', () async {
      SharedPreferences.setMockInitialValues({
        'hydrotrack.user_profile.v1': '{invalid json',
        'hydrotrack.sip_history.v1': 'not a list',
      });
      final persistence = SharedPreferencesDataPersistence();

      final profile = await persistence.loadUserProfile();
      final history = await persistence.loadSipHistory();

      expect(profile.userName, 'Usuário HydroTrack');
      expect(history, isEmpty);
    });
  });

  group('HydrationController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('starts with zero real consumption and persists added sips', () async {
      final persistence = SharedPreferencesDataPersistence();
      final controller = HydrationController(persistence);
      await controller.load();

      expect(controller.isLoaded, isTrue);
      expect(controller.consumedTodayMl, 0);
      expect(controller.sipHistory, isEmpty);

      final now = DateTime.now();
      await controller.addSip(250, at: now);
      await controller.addSip(
        500,
        at: DateTime(now.year, now.month, now.day - 1, 12, 0),
      );

      expect(controller.consumedTodayMl, 250);
      expect(controller.sipHistory.length, 2);
      expect(
        () => controller.sipHistory.add(SipRecord(volumeMl: 100)),
        throwsUnsupportedError,
      );

      final weekly = controller.getWeeklyConsumption(reference: now);
      expect(weekly.length, 7);
      expect(weekly.last.isToday, isTrue);
      expect(weekly.last.totalMl, 250);
      expect(weekly[5].totalMl, 500);
      expect(weekly[0].totalMl, 0);

      // Reload from a fresh controller instance to verify persistence
      final secondController = HydrationController(persistence);
      await secondController.load();
      expect(secondController.consumedTodayMl, 250);
      expect(secondController.sipHistory.length, 2);
    });

    test('removes sip and updates persisted history', () async {
      final persistence = SharedPreferencesDataPersistence();
      final controller = HydrationController(persistence);
      await controller.load();

      await controller.addSip(300);
      expect(controller.consumedTodayMl, 300);

      await controller.removeSip(controller.sipHistory.first);
      expect(controller.consumedTodayMl, 0);
      expect(controller.sipHistory, isEmpty);

      final reloaded = HydrationController(persistence);
      await reloaded.load();
      expect(reloaded.sipHistory, isEmpty);
    });
  });
}
