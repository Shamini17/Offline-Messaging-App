// ignore_for_file: avoid_print, constant_identifier_names

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import '../models/device_model.dart';

class DeviceDiscoveryService {
  static const String BROADCAST_ADDRESS = '255.255.255.255';
  static const int BROADCAST_PORT = 5555;
  static const int BROADCAST_INTERVAL = 3; // seconds

  RawDatagramSocket? _broadcastSocket;
  RawDatagramSocket? _listenSocket;
  Timer? _broadcastTimer;

  late String _deviceId;
  late String _deviceName;
  late String _localIp;

  final StreamController<List<DeviceModel>> _devicesController =
      StreamController<List<DeviceModel>>.broadcast();
  final Map<String, DeviceModel> _discoveredDevices = {};
  final Map<String, Timer> _staleTimers = {};

  Stream<List<DeviceModel>> get discoveredDevicesStream => _devicesController.stream;
  List<DeviceModel> get activeDevices => _discoveredDevices.values.toList();

  Future<void> start({
    required String deviceId,
    required String deviceName,
    required String localIp,
  }) async {
    _deviceId = deviceId;
    _deviceName = deviceName;
    _localIp = localIp;

    await stop(); // Clean up first if already running

    await _startListening();
    await _startBroadcasting();
  }

  Future<void> _startBroadcasting() async {
    try {
      _broadcastSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
      );
      _broadcastSocket?.broadcastEnabled = true;

      _broadcastTimer = Timer.periodic(
        const Duration(seconds: BROADCAST_INTERVAL),
        (_) => _sendBroadcast(),
      );

      // Send immediately on start
      _sendBroadcast();
      print("DeviceDiscoveryService: Broadcasting started on port ${_broadcastSocket?.port}");
    } catch (e) {
      print("DeviceDiscoveryService: Broadcasting failed to start: $e");
    }
  }

  void _sendBroadcast() {
    if (_broadcastSocket == null) return;
    try {
      final packet = {
        'protocol': 'p2p_discovery_v1',
        'action': 'availability',
        'deviceId': _deviceId,
        'deviceName': _deviceName,
        'deviceType': Platform.isAndroid ? 'android' : 'windows',
        'ipAddress': _localIp,
        'tcpPort': 3000,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      final data = utf8.encode(jsonEncode(packet));
      _broadcastSocket?.send(
        data,
        InternetAddress(BROADCAST_ADDRESS),
        BROADCAST_PORT,
      );
    } catch (e) {
      print("DeviceDiscoveryService: Error sending broadcast: $e");
    }
  }

  Future<void> _startListening() async {
    try {
      _listenSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        BROADCAST_PORT,
        reuseAddress: true,
      );
      _listenSocket?.broadcastEnabled = true;

      _listenSocket?.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final datagram = _listenSocket?.receive();
          if (datagram != null) {
            _handleBroadcast(datagram);
          }
        }
      });

      print("DeviceDiscoveryService: Listening for broadcasts on port $BROADCAST_PORT");
    } catch (e) {
      print("DeviceDiscoveryService: Listening failed to start: $e");
    }
  }

  void _handleBroadcast(Datagram datagram) {
    try {
      final data = utf8.decode(datagram.data);
      final json = jsonDecode(data) as Map<String, dynamic>;

      if (json['protocol'] != 'p2p_discovery_v1') return;
      final peerId = json['deviceId'] as String?;
      if (peerId == null || peerId == _deviceId) return; // Ignore self

      final device = DeviceModel.fromJson(json);

      // Update the list of discovered devices
      _discoveredDevices[device.id] = device;
      _devicesController.add(activeDevices);

      // Reset stale timer
      _staleTimers[device.id]?.cancel();
      _staleTimers[device.id] = Timer(const Duration(seconds: 15), () {
        _removeStaleDevice(device.id);
      });
    } catch (e) {
      // Silently ignore malformed packets
    }
  }

  void _removeStaleDevice(String id) {
    _discoveredDevices.remove(id);
    _staleTimers.remove(id)?.cancel();
    if (!_devicesController.isClosed) {
      _devicesController.add(activeDevices);
    }
    print("DeviceDiscoveryService: Stale device removed: $id");
  }

  Future<void> stop() async {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;

    _broadcastSocket?.close();
    _broadcastSocket = null;

    _listenSocket?.close();
    _listenSocket = null;

    for (var timer in _staleTimers.values) {
      timer.cancel();
    }
    _staleTimers.clear();
    _discoveredDevices.clear();
    if (!_devicesController.isClosed) {
      _devicesController.add(activeDevices);
    }
  }

  void dispose() {
    stop();
    _devicesController.close();
  }
}
