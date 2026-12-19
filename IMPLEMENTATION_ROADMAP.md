# Phase-by-Phase Implementation Roadmap

## Table of Contents
1. [Phase 0: Project Setup](#phase-0-project-setup)
2. [Phase 1: Core Infrastructure](#phase-1-core-infrastructure)
3. [Phase 2: Device Discovery](#phase-2-device-discovery)
4. [Phase 3: Connection Management](#phase-3-connection-management)
5. [Phase 4: Messaging System](#phase-4-messaging-system)
6. [Phase 5: File Transfer](#phase-5-file-transfer)
7. [Phase 6: UI/UX Polish](#phase-6-uiux-polish)
8. [Phase 7: Testing & Optimization](#phase-7-testing--optimization)
9. [Phase 8: Deployment](#phase-8-deployment)
10. [Timeline & Effort](#timeline--effort)

---

## Phase 0: Project Setup

### Objectives
- [x] Initialize Flutter project
- [ ] Set up folder structure
- [ ] Configure development environment
- [ ] Set up version control

### Step 0.1: Create Project

```bash
# Create new Flutter project
flutter create --org com.p2pchat p2p_chat_app
cd p2p_chat_app

# Verify Flutter setup
flutter doctor

# Create analysis options
```

### Step 0.2: Update pubspec.yaml

```yaml
# Complete pubspec.yaml as per PACKAGES_GUIDE.md
```

### Step 0.3: Folder Structure

```bash
# Create folder structure
mkdir -p lib/core/{constants,utils,errors,network}
mkdir -p lib/domain/{entities,repositories,usecases}
mkdir -p lib/data/{models,datasources/{local,remote},repositories,services}
mkdir -p lib/presentation/{providers,viewmodels,pages,widgets,theme,routes}
mkdir -p assets/{images,animations,certs}
mkdir -p test/{unit,widget,integration}
```

### Step 0.4: First Commit

```bash
git init
git add .
git commit -m "Initial project setup with folder structure"
```

### Deliverables
- [ ] Project created with all folders
- [ ] pubspec.yaml configured
- [ ] Flutter doctor clean
- [ ] Git repository initialized

### Estimated Time: 30 minutes

---

## Phase 1: Core Infrastructure

### Objectives
- [ ] Create core utilities
- [ ] Set up error handling
- [ ] Implement logging system
- [ ] Create device ID management
- [ ] Set up dependency injection

### Step 1.1: Logger Setup

```dart
// lib/core/utils/logger.dart

import 'package:logger/logger.dart';

class AppLogger {
  static final _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 5,
      lineLength: 80,
      colors: true,
      printEmojis: true,
    ),
  );
  
  static void debug(String message) => _logger.d(message);
  static void info(String message) => _logger.i(message);
  static void warning(String message) => _logger.w(message);
  static void error(String message, [Object? error, StackTrace? trace]) {
    _logger.e(message, error: error, stackTrace: trace);
  }
}
```

### Step 1.2: Exception Handling

```dart
// lib/core/errors/exceptions.dart

abstract class AppException implements Exception {
  final String message;
  AppException(this.message);
  
  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException(String message) : super(message);
}

class ConnectionException extends AppException {
  ConnectionException(String message) : super(message);
}

class StorageException extends AppException {
  StorageException(String message) : super(message);
}

class ValidationException extends AppException {
  ValidationException(String message) : super(message);
}

class FileTransferException extends AppException {
  FileTransferException(String message) : super(message);
}
```

### Step 1.3: Constants

```dart
// lib/core/constants/app_constants.dart

class AppConstants {
  // App Info
  static const String APP_NAME = 'P2P Chat';
  static const String APP_VERSION = '1.0.0';
  
  // Network
  static const String BROADCAST_ADDRESS = '255.255.255.255';
  static const int BROADCAST_PORT = 5555;
  static const int TCP_PORT = 7777;
  static const int BROADCAST_INTERVAL = 3; // seconds
  static const Duration HANDSHAKE_TIMEOUT = Duration(seconds: 5);
  static const Duration CONNECTION_TIMEOUT = Duration(seconds: 10);
  static const Duration IDLE_TIMEOUT = Duration(seconds: 30);
  static const int DEVICE_STALE_TIMEOUT = 15; // seconds
  
  // File Transfer
  static const int CHUNK_SIZE = 65536; // 64 KB
  static const int MAX_FILE_SIZE = 5368709120; // 5 GB
  
  // Storage
  static const String HIVE_MESSAGES_BOX = 'messages';
  static const String HIVE_DEVICES_BOX = 'devices';
  static const String HIVE_SETTINGS_BOX = 'settings';
  
  // Protocols
  static const String PROTOCOL_VERSION = 'p2p_chat_v1';
  static const String DISCOVERY_PROTOCOL = 'p2p_discovery_v1';
  static const String FILE_PROTOCOL = 'p2p_file_v1';
}

// lib/core/constants/ui_constants.dart

class UIConstants {
  // Spacing
  static const double SPACING_XS = 4.0;
  static const double SPACING_SM = 8.0;
  static const double SPACING_MD = 16.0;
  static const double SPACING_LG = 24.0;
  static const double SPACING_XL = 32.0;
  
  // Border radius
  static const double BORDER_RADIUS_SM = 8.0;
  static const double BORDER_RADIUS_MD = 12.0;
  static const double BORDER_RADIUS_LG = 16.0;
  static const double BORDER_RADIUS_XL = 24.0;
  
  // Animation durations
  static const Duration DURATION_SHORT = Duration(milliseconds: 300);
  static const Duration DURATION_MEDIUM = Duration(milliseconds: 500);
  static const Duration DURATION_LONG = Duration(milliseconds: 800);
}
```

### Step 1.4: Extensions

```dart
// lib/core/utils/extensions.dart

extension StringExtension on String {
  bool get isValidIP {
    final parts = split('.');
    if (parts.length != 4) return false;
    
    return parts.every((part) {
      final num = int.tryParse(part);
      return num != null && num >= 0 && num <= 255;
    });
  }
  
  String get truncate {
    if (length <= 20) return this;
    return '${substring(0, 17)}...';
  }
}

extension DateTimeExtension on DateTime {
  String get formattedTime {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
  
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && 
           month == now.month && 
           day == now.day;
  }
}

extension IntExtension on int {
  String get sizeInMB {
    return '${(this / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
  
  String get bytesReadable {
    if (this < 1024) return '$this B';
    if (this < 1024 * 1024) return '${(this / 1024).toStringAsFixed(1)} KB';
    if (this < 1024 * 1024 * 1024) {
      return '${(this / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(this / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
```

### Step 1.5: Service Locator (Dependency Injection)

```dart
// lib/injection_container.dart

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

Future<void> setupServiceLocator() async {
  // External packages
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  
  // Services
  sl.registerSingleton<AppLogger>(AppLogger());
  
  // Phase 2+: Add more services as we progress
  // sl.registerSingleton<DeviceDiscoveryService>(...);
  // sl.registerSingleton<SocketManager>(...);
  // etc.
  
  // Repositories
  // sl.registerSingleton<DeviceDiscoveryRepository>(...);
  
  // UseCases
  // sl.registerSingleton<DiscoverDevicesUseCase>(...);
}
```

### Deliverables Checklist
- [ ] Logger system working
- [ ] Exception classes created
- [ ] Constants defined
- [ ] Extensions implemented
- [ ] Service locator configured
- [ ] All files organized

### Estimated Time: 1.5 hours

### Test Commands
```bash
flutter pub get
flutter analyze
```

---

## Phase 2: Device Discovery

### Objectives
- [ ] Implement UDP broadcast service
- [ ] Create device registry
- [ ] Build discovery UI screen
- [ ] Handle deduplication

### Step 2.1: Device Model

```dart
// lib/domain/entities/device_entity.dart

class DeviceEntity {
  final String id;
  final String name;
  final String type;
  final String ipAddress;
  final int tcpPort;
  final int timestamp;
  
  bool get isOnline {
    final elapsed = DateTime.now()
      .difference(DateTime.fromMillisecondsSinceEpoch(timestamp))
      .inSeconds;
    return elapsed < 15;
  }
  
  DeviceEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.ipAddress,
    required this.tcpPort,
    required this.timestamp,
  });
  
  @override
  bool operator ==(Object other) => identical(this, other) || 
    other is DeviceEntity && id == other.id;
  
  @override
  int get hashCode => id.hashCode;
}

// lib/data/models/device_model.dart

class DeviceModel extends DeviceEntity {
  DeviceModel({
    required String id,
    required String name,
    required String type,
    required String ipAddress,
    required int tcpPort,
    required int timestamp,
  }) : super(
    id: id,
    name: name,
    type: type,
    ipAddress: ipAddress,
    tcpPort: tcpPort,
    timestamp: timestamp,
  );
  
  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['deviceId'],
      name: json['deviceName'],
      type: json['deviceType'] ?? 'unknown',
      ipAddress: json['ipAddress'],
      tcpPort: json['tcpPort'] ?? 7777,
      timestamp: json['timestamp'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'deviceId': id,
      'deviceName': name,
      'deviceType': type,
      'ipAddress': ipAddress,
      'tcpPort': tcpPort,
      'timestamp': timestamp,
    };
  }
}
```

### Step 2.2: Discovery Service

```dart
// lib/data/services/device_discovery_service.dart

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:network_info_plus/network_info_plus.dart';
import '../models/device_model.dart';

class DeviceDiscoveryService {
  static const String BROADCAST_ADDRESS = '255.255.255.255';
  static const int BROADCAST_PORT = 5555;
  static const int BROADCAST_INTERVAL = 3;
  
  RawDatagramSocket? _broadcastSocket;
  RawDatagramSocket? _listenSocket;
  Timer? _broadcastTimer;
  
  late String _deviceId;
  late String _deviceName;
  late String _localIp;
  
  final _devicesController = StreamController<DeviceModel>.broadcast();
  final Map<String, DeviceModel> _discoveredDevices = {};
  final Map<String, Timer> _staleTimers = {};
  
  // Getters
  Stream<DeviceModel> get discoveredDevices => _devicesController.stream;
  List<DeviceModel> get allDevices => _discoveredDevices.values.toList();
  
  // Initialize
  Future<void> initialize(String deviceId, String deviceName) async {
    _deviceId = deviceId;
    _deviceName = deviceName;
    _localIp = await _getLocalIP();
    AppLogger.info('Discovery initialized: $_deviceName ($_localIp)');
  }
  
  // Start broadcasting
  Future<void> startBroadcasting() async {
    try {
      _broadcastSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
      );
      _broadcastSocket?.broadcastEnabled = true;
      
      _broadcastTimer = Timer.periodic(
        Duration(seconds: BROADCAST_INTERVAL),
        (_) => _sendBroadcast(),
      );
      
      AppLogger.info('Broadcasting started');
    } catch (e) {
      AppLogger.error('Broadcasting failed: $e');
      rethrow;
    }
  }
  
  // Send broadcast
  void _sendBroadcast() {
    try {
      final packet = {
        'protocol': 'p2p_discovery_v1',
        'action': 'availability',
        'deviceId': _deviceId,
        'deviceName': _deviceName,
        'deviceType': Platform.isAndroid ? 'android' : 'windows',
        'ipAddress': _localIp,
        'tcpPort': 7777,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      
      final data = jsonEncode(packet).codeUnits;
      _broadcastSocket?.send(
        data,
        InternetAddress(BROADCAST_ADDRESS),
        BROADCAST_PORT,
      );
    } catch (e) {
      AppLogger.error('Error sending broadcast: $e');
    }
  }
  
  // Start listening
  Future<void> startListening() async {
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
      
      AppLogger.info('Listening for broadcasts');
    } catch (e) {
      AppLogger.error('Listening failed: $e');
      rethrow;
    }
  }
  
  // Handle broadcast
  void _handleBroadcast(Datagram datagram) {
    try {
      final data = String.fromCharCodes(datagram.data);
      final json = jsonDecode(data) as Map<String, dynamic>;
      
      if (json['deviceId'] == _deviceId) return; // Ignore self
      
      final device = DeviceModel.fromJson(json);
      
      if (!_discoveredDevices.containsKey(device.id)) {
        _discoveredDevices[device.id] = device;
        _devicesController.add(device);
        AppLogger.info('✓ Device discovered: ${device.name}');
      } else {
        _discoveredDevices[device.id] = device;
        _devicesController.add(device);
      }
      
      // Refresh stale timer
      _staleTimers[device.id]?.cancel();
      _staleTimers[device.id] = Timer(Duration(seconds: 15), () {
        _removeStaleDevice(device.id);
      });
    } catch (e) {
      AppLogger.error('Error parsing broadcast: $e');
    }
  }
  
  void _removeStaleDevice(String deviceId) {
    _discoveredDevices.remove(deviceId);
    _staleTimers.remove(deviceId);
    AppLogger.info('✗ Device offline: $deviceId');
  }
  
  Future<String> _getLocalIP() async {
    try {
      final ip = await NetworkInfo().getWifiIP();
      return ip ?? '127.0.0.1';
    } catch (e) {
      return '127.0.0.1';
    }
  }
  
  Future<void> stop() async {
    _broadcastTimer?.cancel();
    _broadcastSocket?.close();
    _listenSocket?.close();
    
    for (var timer in _staleTimers.values) {
      timer.cancel();
    }
    
    await _devicesController.close();
  }
}
```

### Step 2.3: Discovery UI

```dart
// lib/presentation/pages/home_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize discovery
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nearby Devices'),
        centerTitle: true,
      ),
      body: Consumer<DeviceDiscoveryProvider>(
        builder: (context, provider, child) {
          if (provider.devices.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Searching for devices...'),
                ],
              ),
            );
          }
          
          return ListView.builder(
            itemCount: provider.devices.length,
            itemBuilder: (context, index) {
              final device = provider.devices[index];
              return DeviceCard(device: device);
            },
          );
        },
      ),
    );
  }
}

// lib/presentation/widgets/device_card.dart

class DeviceCard extends StatelessWidget {
  final DeviceEntity device;
  
  const DeviceCard({required this.device});
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.all(8),
      child: ListTile(
        leading: _getDeviceIcon(),
        title: Text(device.name),
        subtitle: Text(device.ipAddress),
        trailing: device.isOnline
          ? Icon(Icons.circle, color: Colors.green, size: 12)
          : Icon(Icons.circle, color: Colors.grey, size: 12),
        onTap: () {
          // Navigate to connection
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(device: device),
            ),
          );
        },
      ),
    );
  }
  
  Widget _getDeviceIcon() {
    switch (device.type) {
      case 'android':
        return Icon(Icons.phone_android);
      case 'ios':
        return Icon(Icons.phone_iphone);
      case 'windows':
        return Icon(Icons.laptop);
      default:
        return Icon(Icons.devices);
    }
  }
}
```

### Deliverables Checklist
- [ ] Device models created
- [ ] Discovery service implemented
- [ ] UDP broadcast working
- [ ] Device list updates in real-time
- [ ] UI displays discovered devices
- [ ] Deduplication working

### Estimated Time: 3 hours

---

## Phase 3: Connection Management

### Objectives
- [ ] Implement TCP socket manager
- [ ] Create handshake protocol
- [ ] Build connection state machine
- [ ] Implement auto-reconnection

### Step 3.1: Socket Manager

(See PACKAGES_GUIDE.md for complete implementation)

### Deliverables Checklist
- [ ] Socket manager created
- [ ] Handshake protocol working
- [ ] State machine implemented
- [ ] Auto-reconnection logic
- [ ] Connection UI indicators

### Estimated Time: 4 hours

---

## Phase 4: Messaging System

### Objectives
- [ ] Create message protocol
- [ ] Implement message storage
- [ ] Build chat UI
- [ ] Add typing indicators

### Step 4.1: Message Entity & Model

```dart
// lib/domain/entities/message_entity.dart

class MessageEntity {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final int timestamp;
  final String type; // 'text', 'image', 'file'
  final bool isRead;
  
  MessageEntity({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    required this.type,
    required this.isRead,
  });
}

// lib/data/models/message_model.dart

import 'package:hive/hive.dart';

part 'message_model.g.dart';

@HiveType(typeId: 1)
class MessageModel extends MessageEntity {
  MessageModel({
    required String id,
    required String senderId,
    required String senderName,
    required String content,
    required int timestamp,
    required String type,
    required bool isRead,
  }) : super(
    id: id,
    senderId: senderId,
    senderName: senderName,
    content: content,
    timestamp: timestamp,
    type: type,
    isRead: isRead,
  );
  
  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['messageId'],
      senderId: json['senderId'],
      senderName: json['senderName'],
      content: json['content'],
      timestamp: json['timestamp'],
      type: json['type'] ?? 'text',
      isRead: json['isRead'] ?? true,
    );
  }
}
```

### Step 4.2: Chat UI

```dart
// lib/presentation/pages/chat_screen.dart

class ChatScreen extends StatefulWidget {
  final DeviceEntity device;
  
  const ChatScreen({required this.device});
  
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name),
        subtitle: Text(
          widget.device.isOnline ? 'Online' : 'Offline',
          style: TextStyle(
            color: widget.device.isOnline ? Colors.green : Colors.grey,
          ),
        ),
      ),
      body: Column(
        children: [
          // Message list
          Expanded(
            child: Consumer<ChatProvider>(
              builder: (context, provider, child) {
                final messages = provider.messages;
                return ListView.builder(
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    return ChatBubble(message: messages[index]);
                  },
                );
              },
            ),
          ),
          
          // Input field
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      prefixIcon: Icon(Icons.attach_file),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                FloatingActionButton(
                  mini: true,
                  onPressed: _sendMessage,
                  child: Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    
    context.read<ChatProvider>().sendMessage(text);
    _messageController.clear();
    
    // Scroll to bottom
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }
  
  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

// lib/presentation/widgets/chat_bubble.dart

class ChatBubble extends StatelessWidget {
  final MessageEntity message;
  
  const ChatBubble({required this.message});
  
  @override
  Widget build(BuildContext context) {
    final isMe = message.senderId == _myDeviceId; // Get from provider
    
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? Colors.blue : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black,
              ),
            ),
            SizedBox(height: 4),
            Text(
              DateTime.fromMillisecondsSinceEpoch(message.timestamp)
                .formattedTime,
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
```

### Deliverables Checklist
- [ ] Message models created
- [ ] Hive storage configured
- [ ] Chat UI built
- [ ] Messages display correctly
- [ ] Send/receive working
- [ ] Message history persists

### Estimated Time: 4 hours

---

## Phase 5: File Transfer

### Objectives
- [ ] Implement file protocol
- [ ] Create file picker
- [ ] Add progress tracking
- [ ] Handle resumable transfers

### Step 5.1: File Transfer Service (Outline)

```dart
// lib/data/services/file_transfer_service.dart

class FileTransferService {
  static const int CHUNK_SIZE = 65536; // 64 KB
  
  Future<void> sendFile(File file, String toDeviceId) async {
    // 1. Validate file
    // 2. Send metadata
    // 3. Wait for ACK
    // 4. Read & send chunks
    // 5. Verify checksum
  }
  
  Stream<double> get progressStream => _progressController.stream;
}
```

### Deliverables Checklist
- [ ] File protocol implemented
- [ ] Chunked transfer working
- [ ] Progress tracking
- [ ] File picker UI
- [ ] Resume functionality

### Estimated Time: 3 hours

---

## Phase 6: UI/UX Polish

### Objectives
- [ ] Implement dark theme
- [ ] Add animations
- [ ] Polish transitions
- [ ] Error handling UI

### Step 6.1: Theme Setup

```dart
// lib/presentation/theme/app_theme.dart

class AppTheme {
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorSchemeSeed: Colors.blue,
    scaffoldBackgroundColor: Color(0xFF1A1A1A),
  );
}

// lib/main.dart
MaterialApp(
  theme: AppTheme.darkTheme,
  ...
)
```

### Deliverables Checklist
- [ ] Dark theme applied
- [ ] Animations implemented
- [ ] Loading states
- [ ] Error dialogs
- [ ] Smooth transitions

### Estimated Time: 3 hours

---

## Phase 7: Testing & Optimization

### Objectives
- [ ] Unit tests
- [ ] Widget tests
- [ ] Performance optimization
- [ ] Memory profiling

### Estimated Time: 4 hours

---

## Phase 8: Deployment

### Objectives
- [ ] Build APK/IPA
- [ ] Code signing
- [ ] Store setup
- [ ] Release

### Estimated Time: 2 hours

---

## Timeline & Effort

| Phase | Duration | Tasks | Status |
|-------|----------|-------|--------|
| 0: Setup | 0.5h | Folders, pubspec | ⏳ |
| 1: Core | 1.5h | Logger, errors, utils | ⏳ |
| 2: Discovery | 3h | UDP, devices, UI | ⏳ |
| 3: Connection | 4h | Sockets, handshake | ⏳ |
| 4: Messaging | 4h | Messages, storage, UI | ⏳ |
| 5: Files | 3h | Protocols, transfer | ⏳ |
| 6: Polish | 3h | Theme, animations | ⏳ |
| 7: Testing | 4h | Tests, optimization | ⏳ |
| 8: Deploy | 2h | Build, release | ⏳ |
| **TOTAL** | **~24.5h** | **All features** | ⏳ |

### Realistic Timeline
- **Professional Developer**: 2-3 weeks (with quality assurance)
- **Team (2-3 devs)**: 1-2 weeks
- **Learning as you go**: 4-6 weeks

### Recommended Approach
1. **Week 1**: Phases 0-2 (Setup + Discovery)
2. **Week 2**: Phases 3-4 (Connection + Messaging)
3. **Week 3**: Phases 5-6 (Files + Polish)
4. **Week 4**: Phases 7-8 (Testing + Deployment)

---

## Success Criteria

✅ **MVP Complete When:**
- [ ] Devices discover each other automatically
- [ ] One-tap connection works
- [ ] Real-time messaging functional
- [ ] File transfer works
- [ ] UI is modern and smooth
- [ ] No major crashes

✅ **Production Ready When:**
- [ ] 80%+ code coverage
- [ ] Zero memory leaks
- [ ] Tested on 3+ devices
- [ ] Performance optimized
- [ ] Security validated
- [ ] Documentation complete

---

## Quick Start Commands

```bash
# Phase 1
flutter pub get
flutter pub run build_runner build

# Run on device
flutter run -d windows

# Run on multiple devices
flutter run -d chrome
flutter run -d edge

# Testing
flutter test

# Build
flutter build windows
flutter build apk
```

---

This roadmap provides a complete path from zero to production! Follow it step-by-step, commit frequently, and test as you go.

Good luck! 🚀
