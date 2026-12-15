import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:hydrotrack/components/app_settings.dart';
import 'package:hydrotrack/components/gole_struct.dart';
import 'package:hydrotrack/dados/data_persistance.dart';
import 'package:hydrotrack/front/alert_settings_screen.dart';
import 'package:hydrotrack/front/dashboard_screen.dart';
import 'package:hydrotrack/front/find_bottle_screen.dart';
import 'package:hydrotrack/front/history_screen.dart';
import 'package:hydrotrack/front/hydration_screen.dart';
import 'package:hydrotrack/front/profile_screen.dart';
import 'package:hydrotrack/servicos/ble_controller.dart';
import 'package:hydrotrack/servicos/hydration_controller.dart';
import 'package:material_ui/material_ui.dart';

class HydroTrackApp extends StatelessWidget {
  final DataPersistence? persistence;

  const HydroTrackApp({super.key, this.persistence});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HydroTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0288D1),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: MainScaffold(persistence: persistence),
    );
  }
}

class MainScaffold extends StatefulWidget {
  final DataPersistence? persistence;

  const MainScaffold({super.key, this.persistence});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  static const Duration _alertCooldown = Duration(seconds: 30);

  int _selectedIndex = 0;
  DateTime? _lastDistanceAlertAt;
  bool _lowBatteryNotified = false;

  late final BleController _bleController;
  late final HydrationController _hydrationController;

  final List<String> _screenTitles = const [
    'Painel',
    'Hidratação',
    'Encontrar Garrafa',
    'Histórico',
    'Perfil',
  ];

  bool get _isConnected => _bleController.connectedDevice != null;

  String get _deviceName {
    final device = _bleController.connectedDevice;
    return device == null
        ? 'Nenhuma garrafa conectada'
        : _bleController.deviceName(device);
  }

  @override
  void initState() {
    super.initState();
    _bleController = BleController()
      ..onUnexpectedDisconnect = _handleUnexpectedDisconnect
      ..addListener(_onControllersChanged);

    _hydrationController = HydrationController(
      widget.persistence ?? SharedPreferencesDataPersistence(),
    )..addListener(_onControllersChanged);

    unawaited(_hydrationController.load());
  }

  @override
  void dispose() {
    _bleController
      ..removeListener(_onControllersChanged)
      ..dispose();
    _hydrationController
      ..removeListener(_onControllersChanged)
      ..dispose();
    super.dispose();
  }

  void _onControllersChanged() {
    if (!mounted) return;
    _checkBleAlerts();
    setState(() {});
  }

  void _handleUnexpectedDisconnect() {
    if (!mounted) return;
    final alerts = _hydrationController.alertSettings;
    final prefs = _hydrationController.notificationPreferences;
    if (!prefs.muteAll &&
        prefs.distanceAndDisconnect &&
        alerts.disconnectAlertEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Atenção: A garrafa foi desconectada via Bluetooth.'),
        ),
      );
    }
  }

  void _checkBleAlerts() {
    final prefs = _hydrationController.notificationPreferences;
    if (prefs.muteAll) return;

    final alerts = _hydrationController.alertSettings;
    final distance = _bleController.distanceMeters;

    if (_isConnected &&
        distance != null &&
        prefs.distanceAndDisconnect &&
        alerts.distanceAlertEnabled &&
        distance > alerts.alertRadiusMeters) {
      final now = DateTime.now();
      if (_lastDistanceAlertAt == null ||
          now.difference(_lastDistanceAlertAt!) >= _alertCooldown) {
        _lastDistanceAlertAt = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Garrafa fora do raio configurado (${distance.toStringAsFixed(1)} m > ${alerts.alertRadiusMeters.round()} m).',
            ),
          ),
        );
      }
    }

    final battery = _bleController.batteryLevel;
    if (_isConnected &&
        battery != null &&
        battery <= 20 &&
        prefs.lowBattery &&
        !_lowBatteryNotified) {
      _lowBatteryNotified = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Aviso: Bateria da garrafa baixa ($battery%).'),
        ),
      );
    } else if (!_isConnected || (battery != null && battery > 20)) {
      _lowBatteryNotified = false;
    }
  }

  void _handlePairOrDisconnect() {
    if (_isConnected) {
      unawaited(_disconnectDevice());
    } else {
      unawaited(_showPairingBottomSheet());
    }
  }

  Future<void> _disconnectDevice() async {
    try {
      await _bleController.disconnect();
    } on Object catch (error) {
      _showBleError(error);
    }
  }

  void _showBleError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Falha na operação Bluetooth: $error')),
    );
  }

  // Única funcionalidade intencionalmente não operacional (stub de hardware).
  void _triggerBuzzer() {
    if (!_isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Garrafa desconectada. Conecte via Bluetooth primeiro.',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Comando enviado: Tocando buzzer na garrafa...'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _addSip(int ml) async {
    await _hydrationController.addSip(ml);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gole de $ml ml registrado!'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _removeSip(SipRecord record) async {
    await _hydrationController.removeSip(record);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Registro de ${record.volumeMl} ml removido.'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _showPairingBottomSheet() async {
    try {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => _BleDevicePicker(controller: _bleController),
      );
      if (_bleController.isScanning) {
        await _bleController.stopScan();
      }
    } on Object catch (error) {
      _showBleError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hydrationController.isLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final alertSettings = _hydrationController.alertSettings;
    final notifPrefs = _hydrationController.notificationPreferences;

    final screens = [
      DashboardScreen(
        isConnected: _isConnected,
        deviceName: _deviceName,
        batteryLevel: _bleController.batteryLevel,
        consumedTodayMl: _hydrationController.consumedTodayMl,
        dailyGoalMl: _hydrationController.dailyGoalMl,
        distanceRange: _bleController.distanceRange,
        distanceMeters: _bleController.distanceMeters,
        onPairPressed: _handlePairOrDisconnect,
        onLocatePressed: _triggerBuzzer,
      ),
      HydrationScreen(
        consumedTodayMl: _hydrationController.consumedTodayMl,
        dailyGoalMl: _hydrationController.dailyGoalMl,
        weeklyData: _hydrationController.getWeeklyConsumption(),
        onAddSip: (ml) => unawaited(_addSip(ml)),
      ),
      FindBottleScreen(
        isConnected: _isConnected,
        distanceRange: _bleController.distanceRange,
        distanceMeters: _bleController.distanceMeters,
        onPlayBuzzer: _triggerBuzzer,
        onRefreshSignal: () => unawaited(_bleController.refreshRssi()),
        onOpenAlertSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AlertSettingsScreen(
                distanceAlertEnabled: alertSettings.distanceAlertEnabled,
                disconnectAlertEnabled: alertSettings.disconnectAlertEnabled,
                alertRadiusMeters: alertSettings.alertRadiusMeters,
                onSave: (distAlert, discAlert, radius) {
                  unawaited(
                    _hydrationController.updateAlertSettings(
                      AlertSettings(
                        distanceAlertEnabled: distAlert,
                        disconnectAlertEnabled: discAlert,
                        alertRadiusMeters: radius,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
      HistoryScreen(
        records: _hydrationController.sipHistory,
        onDeleteRecord: (record) => unawaited(_removeSip(record)),
      ),
      ProfileScreen(
        userName: _hydrationController.userName,
        dailyGoalMl: _hydrationController.dailyGoalMl,
        deviceName: _deviceName,
        isConnected: _isConnected,
        muteAllNotifications: notifPrefs.muteAll,
        hydrationReminder: notifPrefs.hydrationReminder,
        distanceAndDisconnectNotif: notifPrefs.distanceAndDisconnect,
        lowBatteryNotif: notifPrefs.lowBattery,
        onEditName: (newName) =>
            unawaited(_hydrationController.updateUserName(newName)),
        onEditGoal: (newGoal) =>
            unawaited(_hydrationController.updateDailyGoal(newGoal)),
        onUnpairOrSearch: _handlePairOrDisconnect,
        onToggleMuteAll: (val) => unawaited(
          _hydrationController.updateNotificationPreferences(
            notifPrefs.copyWith(muteAll: val),
          ),
        ),
        onToggleHydration: (val) => unawaited(
          _hydrationController.updateNotificationPreferences(
            notifPrefs.copyWith(hydrationReminder: val),
          ),
        ),
        onToggleDistance: (val) => unawaited(
          _hydrationController.updateNotificationPreferences(
            notifPrefs.copyWith(distanceAndDisconnect: val),
          ),
        ),
        onToggleBattery: (val) => unawaited(
          _hydrationController.updateNotificationPreferences(
            notifPrefs.copyWith(lowBattery: val),
          ),
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_screenTitles[_selectedIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ActionChip(
              avatar: Icon(
                _isConnected
                    ? Icons.bluetooth_connected
                    : Icons.bluetooth_disabled,
                size: 18,
                color: _isConnected ? Colors.green : Colors.red,
              ),
              label: Text(_isConnected ? 'Conectado' : 'Offline'),
              tooltip: _isConnected ? 'Desconectar' : 'Buscar dispositivos BLE',
              onPressed: _handlePairOrDisconnect,
            ),
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Painel',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Hidratação',
          ),
          NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar),
            label: 'Encontrar',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Histórico',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _BleDevicePicker extends StatefulWidget {
  final BleController controller;

  const _BleDevicePicker({required this.controller});

  @override
  State<_BleDevicePicker> createState() => _BleDevicePickerState();
}

class _BleDevicePickerState extends State<_BleDevicePicker> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  Future<void> _startScan() async {
    try {
      await widget.controller.startScan();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível buscar dispositivos: $error'),
          ),
        );
      }
    }
  }

  Future<void> _connect(BluetoothDevice device) async {
    try {
      await widget.controller.connect(device);
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível conectar: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final devices = widget.controller.devices;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Dispositivos BLE próximos',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Buscar novamente',
                        onPressed: widget.controller.isScanning
                            ? null
                            : _startScan,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  if (widget.controller.isScanning)
                    const LinearProgressIndicator(),
                  if (widget.controller.errorMessage case final message?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        message,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: devices.isEmpty
                        ? Center(
                            child: Text(
                              widget.controller.isScanning
                                  ? 'Procurando dispositivos BLE...'
                                  : 'Nenhum dispositivo encontrado. Tente buscar novamente.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            itemCount: devices.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final result = devices[index];
                              final device = result.device;
                              return ListTile(
                                leading: const Icon(Icons.bluetooth),
                                title: Text(
                                  widget.controller.deviceName(device),
                                ),
                                subtitle: Text(
                                  '${device.remoteId} · ${result.rssi} dBm',
                                ),
                                trailing:
                                    widget
                                            .controller
                                            .connectingDevice
                                            ?.remoteId ==
                                        device.remoteId
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.chevron_right),
                                enabled:
                                    widget.controller.connectingDevice == null,
                                onTap: () => _connect(device),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
