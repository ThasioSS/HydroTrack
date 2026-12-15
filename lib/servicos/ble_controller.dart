import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BleController extends ChangeNotifier {
  static final Guid _batteryServiceUuid = Guid('180f');
  static final Guid _batteryLevelCharUuid = Guid('2a19');
  static const int _txPowerAt1m = -59;
  static const double _pathLossExponent = 2.2;

  final Map<String, ScanResult> _devices = {};
  late final StreamSubscription<bool> _scanningSubscription;
  StreamSubscription<List<ScanResult>>? _scanResultsSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  Timer? _rssiPollingTimer;

  BluetoothDevice? _connectedDevice;
  BluetoothDevice? _connectingDevice;
  bool _isScanning = false;
  String? _errorMessage;
  int? _rssi;
  int? _batteryLevel;
  bool _disposed = false;
  bool _manualDisconnect = false;

  VoidCallback? onUnexpectedDisconnect;

  BleController() {
    _scanningSubscription = FlutterBluePlus.isScanning.listen((scanning) {
      _isScanning = scanning;
      _notifyListeners();
    });
  }

  BluetoothDevice? get connectedDevice => _connectedDevice;
  BluetoothDevice? get connectingDevice => _connectingDevice;
  bool get isScanning => _isScanning;
  String? get errorMessage => _errorMessage;
  int? get rssi => _rssi;
  int? get batteryLevel => _batteryLevel;

  /// Distância estimada em metros a partir do RSSI real medido via BLE.
  double? get distanceMeters {
    final currentRssi = _rssi;
    if (_connectedDevice == null || currentRssi == null) return null;
    final exponent = (_txPowerAt1m - currentRssi) / (10 * _pathLossExponent);
    return math.pow(10, exponent).toDouble().clamp(0.1, 50.0);
  }

  /// Faixa de proximidade baseada na distância real estimada.
  String get distanceRange {
    final meters = distanceMeters;
    if (meters == null) return 'Indisponível';
    if (meters <= 2.5) return 'Perto';
    if (meters <= 6.0) return 'Médio';
    return 'Longe';
  }

  List<ScanResult> get devices {
    final results = _devices.values.toList()
      ..sort((first, second) => second.rssi.compareTo(first.rssi));
    return results;
  }

  String deviceName(BluetoothDevice device) {
    final platformName = device.platformName.trim();
    if (platformName.isNotEmpty) return platformName;

    final advertisedName =
        _devices[device.remoteId.str]?.advertisementData.advName.trim() ?? '';
    return advertisedName.isNotEmpty ? advertisedName : 'Dispositivo BLE';
  }

  Future<void> startScan() async {
    _errorMessage = null;
    _devices.clear();
    _notifyListeners();

    try {
      await _requestPermissions();

      if (!await FlutterBluePlus.isSupported) {
        throw StateError('Este dispositivo não oferece suporte a Bluetooth.');
      }

      var adapterState = FlutterBluePlus.adapterStateNow;
      if (adapterState == BluetoothAdapterState.unknown) {
        adapterState = await FlutterBluePlus.adapterState
            .where((state) => state != BluetoothAdapterState.unknown)
            .first
            .timeout(const Duration(seconds: 5));
      }

      if (adapterState == BluetoothAdapterState.off &&
          !kIsWeb &&
          Platform.isAndroid) {
        await FlutterBluePlus.turnOn();
        adapterState = FlutterBluePlus.adapterStateNow;
      }

      if (adapterState != BluetoothAdapterState.on) {
        throw StateError(
          adapterState == BluetoothAdapterState.unauthorized
              ? 'Permissão de Bluetooth negada. Verifique os ajustes do app.'
              : 'Ative o Bluetooth do celular e tente novamente.',
        );
      }

      await _scanResultsSubscription?.cancel();
      _scanResultsSubscription = FlutterBluePlus.onScanResults.listen(
        (results) {
          for (final result in results) {
            _devices[result.device.remoteId.str] = result;
          }
          _notifyListeners();
        },
        onError: (Object error) {
          _errorMessage = 'Falha ao buscar dispositivos: $error';
          _notifyListeners();
        },
      );

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
    } on Object catch (error) {
      _errorMessage = error.toString();
      _notifyListeners();
      rethrow;
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } on Object catch (error) {
      _errorMessage = error.toString();
      _notifyListeners();
      rethrow;
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    if (_connectingDevice != null) {
      throw StateError('Já existe uma conexão em andamento.');
    }
    if (_connectedDevice?.remoteId == device.remoteId && device.isConnected) {
      return;
    }

    _errorMessage = null;
    _manualDisconnect = false;
    try {
      await stopScan();
      if (_connectedDevice != null) {
        await disconnect();
      }

      _connectingDevice = device;
      var hasConnected = false;
      final subscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.connected) {
          hasConnected = true;
          _connectedDevice = device;
          _connectingDevice = null;
        } else if (hasConnected &&
            _connectedDevice?.remoteId == device.remoteId) {
          final wasManual = _manualDisconnect;
          _clearConnectionState();
          if (!wasManual) {
            onUnexpectedDisconnect?.call();
          }
        }
        _notifyListeners();
      });
      _connectionSubscription = subscription;
      _notifyListeners();

      await device.connect(license: License.nonprofit);
      if (!device.isConnected) {
        throw StateError('Não foi possível estabelecer a conexão BLE.');
      }

      _connectedDevice = device;
      _connectingDevice = null;
      _rssi = _devices[device.remoteId.str]?.rssi;
      _notifyListeners();

      _startRssiPolling();
      unawaited(refreshRssi());
      unawaited(_readBatteryLevel(device));
    } on Object catch (error) {
      _errorMessage = error.toString();
      _clearConnectionState();
      _notifyListeners();
      rethrow;
    }
  }

  Future<void> disconnect() async {
    final device = _connectedDevice ?? _connectingDevice;
    if (device == null) return;

    _manualDisconnect = true;
    try {
      await device.disconnect();
    } on Object catch (error) {
      _errorMessage = error.toString();
      if (device.isConnected) {
        _connectedDevice = device;
        _connectingDevice = null;
      } else {
        _clearConnectionState();
      }
      _notifyListeners();
      rethrow;
    }

    _clearConnectionState();
    _notifyListeners();
  }

  /// Atualiza o RSSI real da garrafa conectada.
  Future<void> refreshRssi() async {
    final device = _connectedDevice;
    if (device == null || !device.isConnected) return;

    try {
      final measuredRssi = await device.readRssi();
      if (_connectedDevice?.remoteId == device.remoteId) {
        _rssi = measuredRssi;
        _notifyListeners();
      }
    } on Object {
      // Falha pontual de leitura RSSI não deve derrubar a conexão.
    }
  }

  Future<void> _readBatteryLevel(BluetoothDevice device) async {
    try {
      final services = await device.discoverServices();
      for (final service in services) {
        if (service.uuid == _batteryServiceUuid) {
          for (final characteristic in service.characteristics) {
            if (characteristic.uuid == _batteryLevelCharUuid &&
                characteristic.properties.read) {
              final value = await characteristic.read();
              if (value.isNotEmpty &&
                  _connectedDevice?.remoteId == device.remoteId) {
                _batteryLevel = value.first.clamp(0, 100);
                _notifyListeners();
              }
              return;
            }
          }
        }
      }
    } on Object {
      // Dispositivo pode não expor o serviço padrão de bateria (0x180F).
    }
  }

  void _startRssiPolling() {
    _rssiPollingTimer?.cancel();
    _rssiPollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(refreshRssi()),
    );
  }

  void _clearConnectionState() {
    _rssiPollingTimer?.cancel();
    _rssiPollingTimer = null;
    final currentSubscription = _connectionSubscription;
    _connectionSubscription = null;
    if (currentSubscription != null) {
      unawaited(currentSubscription.cancel());
    }
    _connectedDevice = null;
    _connectingDevice = null;
    _rssi = null;
    _batteryLevel = null;
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb || !Platform.isAndroid) return;

    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    final permissions = sdkInt >= 31
        ? [Permission.bluetoothScan, Permission.bluetoothConnect]
        : [Permission.locationWhenInUse];
    final statuses = await permissions.request();

    if (statuses.values.any((status) => !status.isGranted)) {
      throw StateError(
        'Permita o acesso ao Bluetooth para buscar sua garrafa. '
        'Confira as permissões do app nas configurações do celular.',
      );
    }
  }

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _rssiPollingTimer?.cancel();
    unawaited(_scanningSubscription.cancel());
    unawaited(_scanResultsSubscription?.cancel() ?? Future<void>.value());
    unawaited(_connectionSubscription?.cancel() ?? Future<void>.value());
    super.dispose();
  }
}
