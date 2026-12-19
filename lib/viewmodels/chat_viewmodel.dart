import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../models/message_model.dart';
import '../models/device_model.dart';
import '../services/socket_manager.dart';
import '../services/file_transfer_manager.dart';
import '../services/hive_service.dart';
import '../services/device_discovery_service.dart';

enum ConnectionStatus { disconnected, connecting, connected, hosting }

class ChatViewModel extends ChangeNotifier {
  final SocketManager _socketManager = SocketManager();
  late final FileTransferManager _fileTransferManager;
  final DeviceDiscoveryService _deviceDiscoveryService = DeviceDiscoveryService();

  List<Message> messages = [];
  String myName = "";
  String myId = "";
  List<DeviceModel> discoveredDevices = [];
  
  ConnectionStatus connectionStatus = ConnectionStatus.disconnected;
  String? hostIpAddress;
  String? _lastConnectedIp;
  int connectedClientsCount = 0;
  
  bool isPeerTyping = false;
  bool _amITyping = false;

  StreamSubscription? _eventsSub;
  StreamSubscription? _connSub;
  StreamSubscription? _clientsCountSub;
  StreamSubscription? _progressSub;
  StreamSubscription? _discoverySub;

  List<String> recentIps = [];
  Function(String)? onError;
  
  Map<String, double> fileProgress = {};

  ChatViewModel() {
    _fileTransferManager = FileTransferManager(_socketManager);
    _loadRecentIps();
    _loadMessagesFromHive();
    _wireRealtimeListeners();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    myName = prefs.getString('my_name') ?? "";
    myId = prefs.getString('my_id') ?? "";
    if (myId.isEmpty) {
      myId = const Uuid().v4();
      await prefs.setString('my_id', myId);
    }
    notifyListeners();
    if (myName.isNotEmpty) {
      await startDiscovery();
    }
  }

  Future<void> startDiscovery() async {
    if (myName.isEmpty) return;
    
    // Ensure servers are running in background to receive connection requests
    if (connectionStatus == ConnectionStatus.disconnected) {
      await startServer(); 
    }

    final localIp = await _socketManager.getLocalIP() ?? '127.0.0.1';
    await _deviceDiscoveryService.start(
      deviceId: myId,
      deviceName: myName,
      localIp: localIp,
    );
    
    _discoverySub?.cancel();
    _discoverySub = _deviceDiscoveryService.discoveredDevicesStream.listen((devices) {
      discoveredDevices = devices;
      notifyListeners();
    });
  }

  Future<void> stopDiscovery() async {
    await _deviceDiscoveryService.stop();
    _discoverySub?.cancel();
    _discoverySub = null;
  }

  void _loadMessagesFromHive() {
    messages = HiveService.getAllMessages();
    notifyListeners();
  }

  Future<void> setName(String name) async {
    myName = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('my_name', myName);
    notifyListeners();
    if (myName.isNotEmpty) {
      await startDiscovery();
    }
  }

  Future<void> _loadRecentIps() async {
    final prefs = await SharedPreferences.getInstance();
    recentIps = prefs.getStringList('recent_ips') ?? [];
    notifyListeners();
  }

  Future<void> _saveRecentIp(String ip) async {
    if (ip.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    recentIps.remove(ip);
    recentIps.insert(0, ip);
    if (recentIps.length > 5) recentIps = recentIps.sublist(0, 5);
    await prefs.setStringList('recent_ips', recentIps);
    notifyListeners();
  }

  Future<void> startServer() async {
    _setConnectionStatus(ConnectionStatus.connecting);
    try {
      await _socketManager.startServer();
      await _fileTransferManager.startServer();
      hostIpAddress = await _socketManager.getLocalIP();
      _setConnectionStatus(ConnectionStatus.hosting);
    } catch (e) {
      _setConnectionStatus(ConnectionStatus.disconnected);
      _showError("Failed to start server. Try turning Wi-Fi off and on.");
    }
  }

  Future<void> connect(String ip) async {
    if (ip.trim().isEmpty) return;
    _setConnectionStatus(ConnectionStatus.connecting);
    _lastConnectedIp = ip.trim();
    int maxRetries = 2;
    int attempt = 0;
    bool success = false;

    await stopDiscovery();

    while (attempt <= maxRetries && !success) {
      try {
        await _socketManager.connectToServer(ip.trim());
        await _fileTransferManager.connectToPeer(ip.trim());
        success = true;
        _saveRecentIp(ip.trim());
        _setConnectionStatus(ConnectionStatus.connected);
      } catch (e) {
        attempt++;
        if (attempt <= maxRetries) {
          _showError("Connection failed. Retrying ($attempt/$maxRetries)...");
          await Future.delayed(const Duration(seconds: 2));
        } else {
          _setConnectionStatus(ConnectionStatus.disconnected);
          _showError("Check if both devices are on the same WiFi network.");
          await startDiscovery();
        }
      }
    }
  }

  void disconnect() {
    _socketManager.disconnect();
    _fileTransferManager.disconnect();
    _setConnectionStatus(ConnectionStatus.disconnected);
    hostIpAddress = null;
    startDiscovery();
  }

  void _setConnectionStatus(ConnectionStatus status) {
    connectionStatus = status;
    if (status == ConnectionStatus.disconnected) isPeerTyping = false;
    notifyListeners();
  }

  void _showError(String message) {
    if (onError != null) onError!(message);
  }

  Future<void> sendMessage(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty || myName.isEmpty) return;

    final sent = _socketManager.sendMessage(myName, cleaned);
    final msg = Message(
      id: sent.messageId,
      sender: myName,
      text: cleaned,
      timestamp: sent.timestamp,
      isSent: true,
      isDelivered: false,
      messageType: 'text',
      status: 'sent',
    );
    messages.add(msg);
    await HiveService.saveMessage(msg);
    notifyListeners();
  }

  Future<void> sendFile(String filePath, String messageType) async {
    if (myName.isEmpty) return;
    
    final file = File(filePath);
    if (!await file.exists()) return;
    
    final fileName = p.basename(filePath);
    final fileSize = await file.length();
    final messageId = '${myName}_${DateTime.now().millisecondsSinceEpoch}_${const Uuid().v4()}';
    
    final msg = Message(
      id: messageId,
      sender: myName,
      text: '',
      timestamp: DateTime.now(),
      isSent: true,
      isDelivered: false,
      messageType: messageType,
      fileName: fileName,
      filePath: filePath,
      fileSize: fileSize,
      status: 'sending',
    );
    messages.add(msg);
    await HiveService.saveMessage(msg);
    notifyListeners();

    _fileTransferManager.sendFileRequest(messageId, filePath, fileName, fileSize, messageType);
  }

  void onTypingChanged(String currentText) {
    if (myName.isEmpty) return;
    final isTypingNow = currentText.trim().isNotEmpty;
    if (_amITyping != isTypingNow) {
      _amITyping = isTypingNow;
      _socketManager.sendTyping(myName, isTypingNow);
    }
  }

  void _wireRealtimeListeners() {
    _clientsCountSub = _socketManager.clientsCountStream.listen((count) {
      connectedClientsCount = count;
      notifyListeners();
    });

    _connSub?.cancel();
    _connSub = _socketManager.connectionStream.listen((connected) async {
      if (!connected) {
        if (connectionStatus == ConnectionStatus.disconnected) return;
        if (hostIpAddress != null) {
          _setConnectionStatus(ConnectionStatus.hosting);
          _showError("Client disconnected. Waiting for them to reconnect...");
        } else {
          _setConnectionStatus(ConnectionStatus.connecting);
          _showError("Connection lost. Reconnecting...");
          bool reconnected = false;
          for (int i = 0; i < 5; i++) {
            await Future.delayed(const Duration(seconds: 2));
            if (connectionStatus == ConnectionStatus.disconnected) break;
            try {
              if (_lastConnectedIp != null) {
                await _socketManager.connectToServer(_lastConnectedIp!);
                await _fileTransferManager.connectToPeer(_lastConnectedIp!);
                reconnected = true;
                _setConnectionStatus(ConnectionStatus.connected);
                _showError("Reconnected successfully!");
                break;
              }
            } catch (_) {}
          }
          if (!reconnected && connectionStatus == ConnectionStatus.connecting) {
             _setConnectionStatus(ConnectionStatus.disconnected);
             _showError("Connection lost.");
          }
        }
      } else {
        if (connectionStatus == ConnectionStatus.hosting || connectionStatus == ConnectionStatus.connecting) {
          _setConnectionStatus(ConnectionStatus.connected);
        }
      }
    });

    _eventsSub?.cancel();
    _eventsSub = _socketManager.eventsStream.listen((event) async {
      switch (event.type) {
        case SocketEventType.message:
          final sender = event.sender;
          final text = event.text ?? '';
          final ts = event.timestamp ?? DateTime.now();
          final id = event.messageId ?? '';

          final msg = Message(
            id: id,
            sender: sender,
            text: text,
            timestamp: ts,
            isSent: sender == myName,
            isDelivered: false,
            messageType: 'text',
            status: 'received',
          );
          messages.add(msg);
          await HiveService.saveMessage(msg);
          isPeerTyping = false;
          notifyListeners();
          break;

        case SocketEventType.ackDelivered:
          final id = event.messageId ?? '';
          if (id.isEmpty) return;
          final idx = messages.lastIndexWhere((m) => m.isSent && m.id == id);
          if (idx != -1) {
            messages[idx] = messages[idx].copyWith(isDelivered: true, status: 'delivered');
            await HiveService.saveMessage(messages[idx]);
            notifyListeners();
          }
          break;

        case SocketEventType.typing:
          if (event.sender == myName) return;
          isPeerTyping = event.isTyping ?? false;
          notifyListeners();
          break;
          
        case SocketEventType.fileSignal:
          // Incoming file metadata is handled mostly by FileTransferManager.
          // We can show it in the UI as 'receiving'
          if (event.fileSignalPayload != null && event.fileSignalPayload!['action'] == 'offer') {
            final payload = event.fileSignalPayload!;
            final msg = Message(
              id: payload['messageId'],
              sender: isPeerTyping ? "Peer" : "Friend", // Sender not strictly in signal, we know it's peer
              text: '',
              timestamp: DateTime.now(),
              isSent: false,
              isDelivered: false,
              messageType: payload['messageType'],
              fileName: payload['fileName'],
              fileSize: payload['fileSize'],
              status: 'receiving',
            );
            messages.add(msg);
            await HiveService.saveMessage(msg);
            notifyListeners();
          }
          break;

        case SocketEventType.sessionInit:
          break;
      }
    });

    _progressSub?.cancel();
    _progressSub = _fileTransferManager.progressStream.listen((progressMap) {
      fileProgress = Map.from(progressMap);
      notifyListeners();
    });

    _fileTransferManager.onFileReceived = (messageId, filePath) async {
      final idx = messages.indexWhere((m) => m.id == messageId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(status: 'received', filePath: filePath);
        await HiveService.saveMessage(messages[idx]);
        notifyListeners();
        
        // Acknowledge file receipt for double tick
        _socketManager.sendDeliveredAck(messageId);
      }
    };

    _fileTransferManager.onTransferError = (messageId, error) async {
      final idx = messages.indexWhere((m) => m.id == messageId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(status: 'failed');
        await HiveService.saveMessage(messages[idx]);
        notifyListeners();
      }
      _showError("Transfer failed: $error");
    };
  }

  void cancelTransfer(String messageId) {
    _fileTransferManager.cancelTransfer(messageId);
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      messages[idx] = messages[idx].copyWith(status: 'failed');
      HiveService.saveMessage(messages[idx]);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _eventsSub?.cancel();
    _connSub?.cancel();
    _clientsCountSub?.cancel();
    _progressSub?.cancel();
    _discoverySub?.cancel();
    _deviceDiscoveryService.dispose();
    _socketManager.dispose();
    _fileTransferManager.disconnect();
    super.dispose();
  }
}