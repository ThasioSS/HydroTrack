import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:hydrotrack/components/app_settings.dart';
import 'package:hydrotrack/components/gole_struct.dart';
import 'package:hydrotrack/dados/data_persistance.dart';

enum HistoryFilter {
  today('Hoje'),
  yesterday('Ontem'),
  last7Days('Últimos 7 dias');

  final String label;
  const HistoryFilter(this.label);
}

/// Controlador de domínio responsável pelo estado de hidratação, perfil,
/// preferências e coordenação com a camada de persistência.
class HydrationController extends ChangeNotifier {
  static const List<String> _weekdayLabels = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  final DataPersistence _persistence;

  UserProfile _userProfile = const UserProfile();
  AlertSettings _alertSettings = const AlertSettings();
  NotificationPreferences _notificationPrefs = const NotificationPreferences();
  final List<SipRecord> _sipHistory = [];

  bool _isLoaded = false;
  bool _disposed = false;

  HydrationController(this._persistence);

  bool get isLoaded => _isLoaded;
  UserProfile get userProfile => _userProfile;
  String get userName => _userProfile.userName;
  int get dailyGoalMl => _userProfile.dailyGoalMl;

  AlertSettings get alertSettings => _alertSettings;
  NotificationPreferences get notificationPreferences => _notificationPrefs;

  UnmodifiableListView<SipRecord> get sipHistory =>
      UnmodifiableListView(_sipHistory);

  /// Soma real dos goles registrados no dia atual.
  int consumedMlForDay([DateTime? reference]) {
    final target = reference ?? DateTime.now();
    return _sipHistory
        .where((record) => record.isSameDay(target))
        .fold(0, (sum, record) => sum + record.volumeMl);
  }

  int get consumedTodayMl => consumedMlForDay();

  /// Carrega todos os dados persistidos localmente.
  Future<void> load() async {
    final results = await Future.wait([
      _persistence.loadUserProfile(),
      _persistence.loadAlertSettings(),
      _persistence.loadNotificationPreferences(),
      _persistence.loadSipHistory(),
    ]);

    _userProfile = results[0] as UserProfile;
    _alertSettings = results[1] as AlertSettings;
    _notificationPrefs = results[2] as NotificationPreferences;

    final loadedHistory = results[3] as List<SipRecord>;
    _sipHistory
      ..clear()
      ..addAll(loadedHistory)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    _isLoaded = true;
    _notifyListeners();
  }

  /// Registra um novo gole real e persiste o histórico.
  Future<void> addSip(int volumeMl, {DateTime? at}) async {
    final record = SipRecord(volumeMl: volumeMl, timestamp: at);
    _sipHistory
      ..insert(0, record)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _notifyListeners();
    await _persistence.saveSipHistory(_sipHistory);
  }

  /// Remove um registro de gole e atualiza a persistência.
  Future<void> removeSip(SipRecord record) async {
    final removed = _sipHistory.remove(record);
    if (!removed) return;
    _notifyListeners();
    await _persistence.saveSipHistory(_sipHistory);
  }

  Future<void> updateUserName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed == _userProfile.userName) return;
    _userProfile = _userProfile.copyWith(userName: trimmed);
    _notifyListeners();
    await _persistence.saveUserProfile(_userProfile);
  }

  Future<void> updateDailyGoal(int newGoalMl) async {
    if (newGoalMl <= 0 || newGoalMl == _userProfile.dailyGoalMl) return;
    _userProfile = _userProfile.copyWith(dailyGoalMl: newGoalMl);
    _notifyListeners();
    await _persistence.saveUserProfile(_userProfile);
  }

  Future<void> updateAlertSettings(AlertSettings settings) async {
    _alertSettings = settings;
    _notifyListeners();
    await _persistence.saveAlertSettings(_alertSettings);
  }

  Future<void> updateNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    _notificationPrefs = preferences;
    _notifyListeners();
    await _persistence.saveNotificationPreferences(_notificationPrefs);
  }

  /// Retorna o consumo real dos últimos 7 dias (ordenado do mais antigo ao atual).
  List<DailyConsumption> getWeeklyConsumption({DateTime? reference}) {
    final now = reference ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return List.generate(7, (index) {
      final offset = 6 - index;
      final day = DateTime(today.year, today.month, today.day - offset);
      final isToday = offset == 0;
      final label = isToday ? 'Hoje' : _weekdayLabels[day.weekday - 1];
      return DailyConsumption(
        date: day,
        label: label,
        totalMl: consumedMlForDay(day),
        isToday: isToday,
      );
    });
  }

  /// Filtra os registros reais de acordo com o período selecionado.
  List<SipRecord> filterHistory(HistoryFilter filter, {DateTime? reference}) {
    final now = reference ?? DateTime.now();
    return _sipHistory.where((record) {
      switch (filter) {
        case HistoryFilter.today:
          return record.isToday(now);
        case HistoryFilter.yesterday:
          return record.isYesterday(now);
        case HistoryFilter.last7Days:
          return record.isWithinLast7Days(now);
      }
    }).toList(growable: false);
  }

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
