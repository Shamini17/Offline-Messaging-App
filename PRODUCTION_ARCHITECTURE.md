# P2P Messaging & File Sharing App - Production Architecture

## Table of Contents
1. [System Overview](#system-overview)
2. [Technology Stack](#technology-stack)
3. [Folder Structure](#folder-structure)
4. [Architecture Layers](#architecture-layers)
5. [Networking Strategy](#networking-strategy)
6. [Device Discovery Flow](#device-discovery-flow)
7. [Implementation Roadmap](#implementation-roadmap)
8. [Best Practices](#best-practices)

---

## System Overview

### Core Components
```
┌─────────────────────────────────────────────────────┐
│         PRESENTATION LAYER (UI/UX)                  │
│  - Device Discovery Screen                          │
│  - Chat Screen                                       │
│  - File Transfer Screen                             │
│  - Settings Screen                                  │
└──────────────────┬──────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────┐
│     STATE MANAGEMENT (Provider/Riverpod)            │
│  - DeviceDiscoveryViewModel                         │
│  - ChatViewModel                                    │
│  - FileTransferViewModel                           │
│  - ConnectionViewModel                             │
└──────────────────┬──────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────┐
│        DOMAIN LAYER (Business Logic)                │
│  - UseCases (Connect, SendMessage, etc.)           │
│  - Entities (Device, Message, FileTransfer)        │
│  - Repositories (Contracts)                        │
└──────────────────┬──────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────┐
│        DATA/NETWORKING LAYER                        │
│  - Device Discovery Service (UDP)                  │
│  - Socket Connection Manager (TCP)                 │
│  - Message Service                                 │
│  - File Transfer Service                           │
│  - Local Storage Service (Hive)                    │
└──────────────────┬──────────────────────────────────┘
                   │
┌──────────────────▼──────────────────────────────────┐
│         INFRASTRUCTURE LAYER                        │
│  - Network Interface Manager                       │
│  - Certificate Management                          │
│  - Async Event System                              │
│  - Platform Channels                               │
└─────────────────────────────────────────────────────┘
```

---

## Technology Stack

### Frontend
- **Flutter 3.19+** - Cross-platform UI framework
- **Dart 3.3+** - Programming language
- **Provider 6.0+** - State management
- **Riverpod 2.4+** - (Alternative) Advanced state management

### Networking
- **dart:io** - Native sockets (TCP/UDP)
- **mdns_sd** - mDNS/Zeroconf device discovery
- **multicast_dns** - Alternative mDNS implementation
- **network_info_plus** - Get device IP/network info

### Local Storage
- **hive 2.2+** - Fast local database
- **hive_flutter** - Flutter integration
- **path_provider** - File system access

### State & Async
- **stream_controller** - Real-time event streaming
- **async** - Future utilities

### Security
- **pointycastle** - Encryption
- **crypto** - Hashing

### Development
- **uuid 4.0+** - Device ID generation
- **logger 1.4+** - Logging
- **freezed** - Code generation for models
- **json_serializable** - JSON serialization

### Testing
- **mockito** - Mocking framework
- **flutter_test** - Flutter testing

---

## Folder Structure

```
p2p_chat_app/
├── lib/
│   ├── main.dart
│   │
│   ├── core/
│   │   ├── constants/
│   │   │   ├── network_constants.dart
│   │   │   ├── ui_constants.dart
│   │   │   └── app_constants.dart
│   │   ├── utils/
│   │   │   ├── logger.dart
│   │   │   ├── extensions.dart
│   │   │   ├── validators.dart
│   │   │   └── device_utils.dart
│   │   ├── errors/
│   │   │   ├── exceptions.dart
│   │   │   └── failures.dart
│   │   └── network/
│   │       ├── network_info.dart
│   │       └── connectivity_manager.dart
│   │
│   ├── domain/
│   │   ├── entities/
│   │   │   ├── device_entity.dart
│   │   │   ├── message_entity.dart
│   │   │   ├── file_entity.dart
│   │   │   └── connection_entity.dart
│   │   ├── repositories/
│   │   │   ├── device_discovery_repository.dart
│   │   │   ├── chat_repository.dart
│   │   │   ├── file_transfer_repository.dart
│   │   │   └── connection_repository.dart
│   │   └── usecases/
│   │       ├── discover_devices_usecase.dart
│   │       ├── connect_to_device_usecase.dart
│   │       ├── send_message_usecase.dart
│   │       ├── send_file_usecase.dart
│   │       └── disconnect_usecase.dart
│   │
│   ├── data/
│   │   ├── models/
│   │   │   ├── device_model.dart
│   │   │   ├── message_model.dart
│   │   │   ├── file_model.dart
│   │   │   └── connection_model.dart
│   │   ├── datasources/
│   │   │   ├── local/
│   │   │   │   ├── hive_local_datasource.dart
│   │   │   │   └── message_hive_datasource.dart
│   │   │   └── remote/
│   │   │       ├── device_discovery_datasource.dart
│   │   │       ├── socket_datasource.dart
│   │   │       └── file_transfer_datasource.dart
│   │   ├── repositories/
│   │   │   ├── device_discovery_repository_impl.dart
│   │   │   ├── chat_repository_impl.dart
│   │   │   ├── file_transfer_repository_impl.dart
│   │   │   └── connection_repository_impl.dart
│   │   └── services/
│   │       ├── device_discovery_service.dart
│   │       ├── socket_manager.dart
│   │       ├── message_service.dart
│   │       ├── file_transfer_service.dart
│   │       ├── hive_service.dart
│   │       └── device_info_service.dart
│   │
│   ├── presentation/
│   │   ├── providers/
│   │   │   ├── device_discovery_provider.dart
│   │   │   ├── chat_provider.dart
│   │   │   ├── file_transfer_provider.dart
│   │   │   └── connection_provider.dart
│   │   ├── viewmodels/
│   │   │   ├── device_discovery_viewmodel.dart
│   │   │   ├── chat_viewmodel.dart
│   │   │   ├── file_transfer_viewmodel.dart
│   │   │   └── connection_viewmodel.dart
│   │   ├── pages/
│   │   │   ├── home_screen.dart
│   │   │   ├── chat_screen.dart
│   │   │   ├── file_transfer_screen.dart
│   │   │   ├── settings_screen.dart
│   │   │   └── splash_screen.dart
│   │   ├── widgets/
│   │   │   ├── device_card.dart
│   │   │   ├── chat_bubble.dart
│   │   │   ├── connection_indicator.dart
│   │   │   ├── loading_animation.dart
│   │   │   ├── file_preview.dart
│   │   │   └── bottom_sheet_widgets.dart
│   │   ├── theme/
│   │   │   ├── app_theme.dart
│   │   │   ├── colors.dart
│   │   │   └── text_styles.dart
│   │   └── routes/
│   │       └── app_router.dart
│   │
│   └── injection_container.dart
│
├── assets/
│   ├── images/
│   ├── icons/
│   ├── animations/
│   └── certs/
│       └── p2p.p12
│
├── test/
│   ├── unit/
│   │   ├── services/
│   │   ├── viewmodels/
│   │   └── usecases/
│   ├── widget/
│   │   └── screens/
│   └── integration/
│
├── pubspec.yaml
├── analysis_options.yaml
├── ARCHITECTURE.md
└── README.md
```

---

## Architecture Layers

### 1. **Presentation Layer**
Handles UI/UX and user interactions.

**Responsibilities:**
- Render UI components
- Handle user input
- Display state changes
- Show loading/error states

**Key Files:**
- `Pages/` - Full screen widgets
- `Widgets/` - Reusable components
- `ViewModels/` - Business logic for UI
- `Theme/` - Design tokens

**Example:**
```dart
// presentation/pages/home_screen.dart
class HomeScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discoveredDevices = ref.watch(deviceDiscoveryProvider);
    final connectionStatus = ref.watch(connectionProvider);
    
    return Scaffold(
      body: discoveredDevices.when(
        data: (devices) => DeviceList(devices: devices),
        loading: () => LoadingAnimation(),
        error: (err, stack) => ErrorWidget(error: err),
      ),
    );
  }
}
```

### 2. **Domain Layer**
Pure business logic (independent of framework).

**Responsibilities:**
- Define entities (pure data objects)
- Define repository interfaces
- Define use cases (business rules)

**Key Files:**
- `Entities/` - Data objects
- `Repositories/` - Contracts
- `UseCases/` - Business operations

**Example:**
```dart
// domain/entities/device_entity.dart
class DeviceEntity {
  final String id;
  final String name;
  final String type;
  final String ipAddress;
  final bool isOnline;
  final DateTime discoveredAt;
}

// domain/repositories/device_discovery_repository.dart
abstract class DeviceDiscoveryRepository {
  Stream<DeviceEntity> discoverDevices();
  Future<void> broadcastAvailability();
  Future<void> stopBroadcasting();
}
```

### 3. **Data Layer**
Handles data sources and repositories.

**Responsibilities:**
- Implement repository contracts
- Manage local/remote data sources
- Transform models to entities

**Key Files:**
- `Models/` - Data transfer objects
- `DataSources/` - Local and remote
- `Repositories/` - Implementation
- `Services/` - Network/storage

**Example:**
```dart
// data/repositories/device_discovery_repository_impl.dart
class DeviceDiscoveryRepositoryImpl implements DeviceDiscoveryRepository {
  final DeviceDiscoveryService _discoveryService;
  
  @override
  Stream<DeviceEntity> discoverDevices() {
    return _discoveryService.discoverDevices().map(
      (model) => model.toEntity(),
    );
  }
}

// data/services/device_discovery_service.dart
class DeviceDiscoveryService {
  final RawDatagramSocket? _broadcastSocket;
  final RawDatagramSocket? _listenSocket;
  
  Stream<DeviceModel> discoverDevices() async* {
    // UDP broadcast logic
    // Listen for nearby devices
  }
}
```

### 4. **Networking Layer**
Low-level socket and protocol management.

**Responsibilities:**
- UDP broadcast/listen
- TCP socket connections
- Protocol handling
- Connection lifecycle

**Key Files:**
- `SocketManager` - TCP connections
- `DeviceDiscoveryService` - UDP broadcast
- `MessageService` - Protocol
- `FileTransferService` - Large data

---

## Networking Strategy

### Device Discovery (UDP Broadcast)

**Flow:**
```
Device A                          Device B
┌──────────────┐                 ┌──────────────┐
│ Start Broadcast               │ Listen
│ UDP Port 5555│                 │ UDP Port 5555│
└──────┬───────┘                 └──────┬───────┘
       │                                 │
       │──── Broadcast Packet ─────────>│
       │  {"id": "...",                  │
       │   "name": "...",                │
       │   "type": "..."}                │
       │                                 │
       │<──── Add to Device List ────────│
       │                                 │
```

**Broadcast Packet Format:**
```json
{
  "protocol": "p2p_discovery_v1",
  "action": "availability",
  "deviceId": "uuid-xxx-xxx",
  "deviceName": "Baby's Laptop",
  "deviceType": "laptop",
  "ipAddress": "192.168.1.100",
  "tcpPort": 7777,
  "timestamp": 1685123456789,
  "batteryLevel": 85,
  "isOnline": true
}
```

**Implementation:**
```dart
// data/services/device_discovery_service.dart
class DeviceDiscoveryService {
  static const String BROADCAST_ADDRESS = '255.255.255.255';
  static const int BROADCAST_PORT = 5555;
  static const int BROADCAST_INTERVAL = 3; // seconds
  
  final _devicesController = StreamController<DeviceModel>.broadcast();
  final Map<String, DeviceModel> _discoveredDevices = {};
  
  RawDatagramSocket? _broadcastSocket;
  RawDatagramSocket? _listenSocket;
  Timer? _broadcastTimer;
  
  Future<void> startBroadcasting(String deviceId, String deviceName) async {
    _broadcastSocket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      0, // Let OS choose port
      reuseAddress: true,
    );
    _broadcastSocket?.broadcastEnabled = true;
    
    _broadcastTimer = Timer.periodic(
      Duration(seconds: BROADCAST_INTERVAL),
      (_) => _sendBroadcast(deviceId, deviceName),
    );
  }
  
  void _sendBroadcast(String deviceId, String deviceName) async {
    final packet = {
      'protocol': 'p2p_discovery_v1',
      'action': 'availability',
      'deviceId': deviceId,
      'deviceName': deviceName,
      'deviceType': Platform.isAndroid ? 'android' : 'windows',
      'ipAddress': await _getLocalIP(),
      'tcpPort': 7777,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    
    final data = jsonEncode(packet).codeUnits;
    _broadcastSocket?.send(
      data,
      InternetAddress(BROADCAST_ADDRESS),
      BROADCAST_PORT,
    );
  }
  
  Future<void> startListening() async {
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
          _handleIncomingBroadcast(datagram);
        }
      }
    });
  }
  
  void _handleIncomingBroadcast(Datagram datagram) {
    try {
      final data = String.fromCharCodes(datagram.data);
      final json = jsonDecode(data) as Map<String, dynamic>;
      
      final device = DeviceModel.fromJson(json);
      
      if (!_discoveredDevices.containsKey(device.id)) {
        _discoveredDevices[device.id] = device;
      } else {
        _discoveredDevices[device.id] = device;
      }
      
      _devicesController.add(device);
    } catch (e) {
      AppLogger.error('Error parsing broadcast: $e');
    }
  }
  
  Stream<DeviceModel> get discoveredDevices => _devicesController.stream;
  
  Future<void> stopBroadcasting() async {
    _broadcastTimer?.cancel();
    _broadcastSocket?.close();
  }
  
  Future<void> stopListening() async {
    _listenSocket?.close();
  }
}
```

### TCP Connection (Message & File Transfer)

**Flow:**
```
Client (Device A)              Server (Device B)
┌──────────────┐              ┌──────────────┐
│ TCP Connect  │              │ TCP Listen
│ Port 7777    │              │ Port 7777
└──────┬───────┘              └──────┬───────┘
       │                             │
       │───── SYN ───────────────>│
       │                             │
       │<───── SYN-ACK ──────────────│
       │                             │
       │────── ACK ───────────────>│
       │                             │
       │ Connection Established      │
       │                             │
       │── Handshake Message ────>│
       │   {"action": "join", ...}   │
       │                             │
       │<─ Handshake Response ─────│
       │   {"status": "accepted"}    │
       │                             │
```

**Handshake Protocol:**
```dart
// Client sends
{
  "protocol": "p2p_chat_v1",
  "action": "join",
  "deviceId": "uuid-xxx",
  "deviceName": "Baby's Laptop",
  "timestamp": 1685123456789
}

// Server responds
{
  "protocol": "p2p_chat_v1",
  "status": "accepted",
  "serverId": "uuid-yyy",
  "serverName": "Arun Phone",
  "timestamp": 1685123456790
}
```

**Implementation:**
```dart
// data/services/socket_manager.dart
class SocketManager {
  static const int TCP_PORT = 7777;
  
  SecureServerSocket? _serverSocket;
  SecureSocket? _clientSocket;
  List<SecureSocket> _connectedClients = [];
  
  final _messageController = StreamController<SocketMessage>.broadcast();
  final _connectionController = StreamController<ConnectionEvent>.broadcast();
  
  Future<void> startServer() async {
    final context = await _getSecurityContext();
    _serverSocket = await SecureServerSocket.bind(
      InternetAddress.anyIPv4,
      TCP_PORT,
      context,
    );
    
    _serverSocket?.listen((SecureSocket socket) {
      _handleNewConnection(socket);
    });
  }
  
  void _handleNewConnection(SecureSocket socket) async {
    try {
      // Receive handshake
      final handshakeData = await socket.first;
      final handshake = jsonDecode(utf8.decode(handshakeData));
      
      final clientId = handshake['deviceId'];
      final clientName = handshake['deviceName'];
      
      _connectedClients.add(socket);
      _connectionController.add(
        ConnectionEvent(
          type: ConnectionEventType.connected,
          deviceId: clientId,
          deviceName: clientName,
        ),
      );
      
      // Send response
      socket.add(utf8.encode(jsonEncode({
        'protocol': 'p2p_chat_v1',
        'status': 'accepted',
        'serverId': _myDeviceId,
        'serverName': _myDeviceName,
      })));
      
      // Listen for messages
      socket.listen(
        (data) => _handleIncomingMessage(socket, data),
        onDone: () => _handleClientDisconnect(socket, clientId),
        onError: (error) => _handleConnectionError(socket, error),
      );
    } catch (e) {
      AppLogger.error('Error in handshake: $e');
      socket.close();
    }
  }
  
  Future<void> connectToServer(String ipAddress) async {
    try {
      final context = await _getSecurityContext();
      _clientSocket = await SecureSocket.connect(
        ipAddress,
        TCP_PORT,
        onBadCertificate: (_) => true, // For development
        context: context,
      );
      
      // Send handshake
      _clientSocket?.add(utf8.encode(jsonEncode({
        'protocol': 'p2p_chat_v1',
        'action': 'join',
        'deviceId': _myDeviceId,
        'deviceName': _myDeviceName,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      })));
      
      // Listen for messages
      _clientSocket?.listen(
        (data) => _handleIncomingMessage(_clientSocket!, data),
        onDone: () => _handleDisconnect(),
        onError: (error) => _handleConnectionError(_clientSocket!, error),
      );
      
      _connectionController.add(
        ConnectionEvent(type: ConnectionEventType.connected),
      );
    } catch (e) {
      AppLogger.error('Connection failed: $e');
      throw ConnectionException('Failed to connect: $e');
    }
  }
  
  void _handleIncomingMessage(SecureSocket socket, Uint8List data) {
    try {
      final jsonStr = utf8.decode(data);
      final json = jsonDecode(jsonStr);
      
      final message = SocketMessage.fromJson(json);
      _messageController.add(message);
    } catch (e) {
      AppLogger.error('Error parsing message: $e');
    }
  }
  
  void sendMessage(String content) {
    final message = {
      'protocol': 'p2p_chat_v1',
      'action': 'message',
      'messageId': Uuid().v4(),
      'senderId': _myDeviceId,
      'content': content,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'type': 'text',
    };
    
    final data = utf8.encode(jsonEncode(message));
    
    if (_clientSocket != null) {
      _clientSocket?.add(data);
    } else {
      for (var client in _connectedClients) {
        client.add(data);
      }
    }
  }
  
  Stream<SocketMessage> get messagesStream => _messageController.stream;
  Stream<ConnectionEvent> get connectionStream => _connectionController.stream;
}
```

---

## Device Discovery Flow

### Complete Discovery Lifecycle

```
┌─────────────────────────────────────────────────────────────┐
│ User Opens App                                              │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ Initialize Services                                         │
│ - Load device ID from storage                              │
│ - Get device name & type                                   │
│ - Get local IP address                                     │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ Start Discovery                                             │
│ - Start UDP broadcast listener                             │
│ - Start self-broadcast (every 3s)                          │
│ - UI shows "Searching for devices..."                      │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ Receive Broadcasts                                          │
│ - Listen on UDP 5555                                       │
│ - Parse device info                                        │
│ - Deduplicate (prevent duplicates)                         │
│ - Add to "Discovered Devices" list                         │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ User Taps Device                                            │
│ - Trigger TCP connection                                   │
│ - Show "Connecting..." state                               │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ TCP Handshake                                               │
│ - Client connects to server TCP port                       │
│ - Exchange device info                                     │
│ - Establish secure connection                             │
│ - Update status to "Connected"                            │
└────────────────┬────────────────────────────────────────────┘
                 │
┌────────────────▼────────────────────────────────────────────┐
│ Chat Interface Active                                       │
│ - Send/receive messages                                    │
│ - Send/receive files                                       │
│ - Show connection status                                   │
└─────────────────────────────────────────────────────────────┘
```

### Deduplication Logic

```dart
class DeviceRegistry {
  final Map<String, DeviceModel> _devices = {};
  final StreamController<DeviceModel> _updateController = 
    StreamController.broadcast();
  
  void addOrUpdate(DeviceModel device) {
    final existing = _devices[device.id];
    
    if (existing == null) {
      // New device
      _devices[device.id] = device;
      _updateController.add(device);
      print('✓ Device discovered: ${device.name}');
    } else {
      // Update existing
      if (existing.timestamp.isBefore(device.timestamp)) {
        _devices[device.id] = device;
        _updateController.add(device);
        print('✓ Device updated: ${device.name}');
      }
    }
  }
  
  void removeIfStale(Duration timeout) {
    final now = DateTime.now();
    final staleDevices = _devices.entries
      .where((e) => now.difference(e.value.timestamp).inSeconds > timeout.inSeconds)
      .map((e) => e.key)
      .toList();
    
    for (var id in staleDevices) {
      _devices.remove(id);
      print('✗ Device offline: $id');
    }
  }
  
  Stream<DeviceModel> get updates => _updateController.stream;
  List<DeviceModel> get allDevices => _devices.values.toList();
}
```

---

## Implementation Roadmap

### Phase 1: Core Infrastructure (Week 1)
- [x] Project setup & folder structure
- [ ] Core utilities (logger, extensions, constants)
- [ ] Error handling framework
- [ ] Device ID generation & storage
- [ ] Network info utilities

**Deliverable:** Basic project skeleton with utilities

### Phase 2: Device Discovery (Week 2)
- [ ] UDP broadcast service
- [ ] Device registry & deduplication
- [ ] Device discovery UI screen
- [ ] Device card widgets
- [ ] Real-time device list updates

**Deliverable:** Devices automatically discover each other

### Phase 3: Connection Management (Week 3)
- [ ] TCP socket manager
- [ ] SSL/TLS certificate generation
- [ ] Handshake protocol implementation
- [ ] Connection state management
- [ ] Reconnection logic

**Deliverable:** One-tap connection between devices

### Phase 4: Messaging System (Week 4)
- [ ] Message protocol & serialization
- [ ] Real-time message delivery
- [ ] Chat screen UI
- [ ] Chat bubbles & animations
- [ ] Local message storage (Hive)
- [ ] Typing indicators
- [ ] Delivery status

**Deliverable:** Real-time messaging works

### Phase 5: File Transfer (Week 5)
- [ ] File transfer protocol
- [ ] Progress tracking
- [ ] File picker integration
- [ ] File preview UI
- [ ] Background transfer support
- [ ] Resume on disconnect

**Deliverable:** File sharing works with progress

### Phase 6: UI/UX Polish (Week 6)
- [ ] Dark theme implementation
- [ ] Animations & transitions
- [ ] Loading states
- [ ] Error handling UI
- [ ] Settings screen
- [ ] Onboarding flow

**Deliverable:** Production-ready UI

### Phase 7: Testing & Optimization (Week 7)
- [ ] Unit tests
- [ ] Widget tests
- [ ] Integration tests
- [ ] Performance optimization
- [ ] Memory leak fixes
- [ ] Battery optimization

**Deliverable:** Tested & optimized app

### Phase 8: Deployment (Week 8)
- [ ] Build release APK/IPA
- [ ] Code signing
- [ ] Play Store/App Store setup
- [ ] Documentation
- [ ] Release notes

**Deliverable:** App available on stores

---

## Best Practices

### 1. **Error Handling**
```dart
// domain/errors/exceptions.dart
abstract class AppException implements Exception {
  final String message;
  AppException(this.message);
}

class NetworkException extends AppException {
  NetworkException(String message) : super(message);
}

class ConnectionException extends AppException {
  ConnectionException(String message) : super(message);
}

class FileTransferException extends AppException {
  FileTransferException(String message) : super(message);
}

// Always wrap with try-catch
try {
  await repository.connectToDevice(ipAddress);
} on ConnectionException catch (e) {
  showError('Connection failed: ${e.message}');
} on NetworkException catch (e) {
  showError('Network error: ${e.message}');
} catch (e) {
  showError('Unknown error: $e');
}
```

### 2. **Logging**
```dart
// core/utils/logger.dart
class AppLogger {
  static void debug(String message) {
    print('🔵 DEBUG: $message');
  }
  
  static void info(String message) {
    print('🟢 INFO: $message');
  }
  
  static void warning(String message) {
    print('🟡 WARNING: $message');
  }
  
  static void error(String message, [Object? error, StackTrace? trace]) {
    print('🔴 ERROR: $message');
    if (error != null) print('   Error: $error');
    if (trace != null) print('   Trace: $trace');
  }
}
```

### 3. **Resource Management**
```dart
// Always cleanup resources
@override
void dispose() {
  _broadcastTimer?.cancel();
  _broadcastSocket?.close();
  _listenSocket?.close();
  _messageController.close();
  _connectionController.close();
  super.dispose();
}
```

### 4. **State Management**
```dart
// Use streams for real-time updates
Stream<List<DeviceModel>> get devicesStream => 
  _devicesController.stream
    .debounceTime(Duration(milliseconds: 300))
    .distinct();

// Provider pattern for easy access
final deviceProvider = StreamProvider<List<DeviceModel>>((ref) {
  return ref.watch(deviceDiscoveryProvider).devicesStream;
});
```

### 5. **Testing**
```dart
// Always test critical paths
test('Device discovery handles duplicate broadcasts', () async {
  final service = DeviceDiscoveryService();
  
  final device = DeviceModel(
    id: 'test-id',
    name: 'Test Device',
  );
  
  service.addDevice(device);
  service.addDevice(device); // Duplicate
  
  expect(service.allDevices.length, 1);
});
```

### 6. **Security**
```dart
// Generate certificates for SSL/TLS
// Store securely in assets/certs/
// Use password protection
// Validate certificates (development vs production)

// Recommended: Use Let's Encrypt for production
// Development: Self-signed certificates acceptable

// Always validate incoming data
if (!_isValidMessage(json)) {
  throw ValidationException('Invalid message format');
}
```

### 7. **Performance**
```dart
// Batch updates instead of individual
_devicesController.addStream(
  _deviceUpdates.debounceTime(Duration(milliseconds: 300))
);

// Use const constructors
const class DeviceCard extends StatelessWidget { ... }

// Lazy load data
FutureBuilder(
  future: _loadMessageHistory(),
  builder: (context, snapshot) { ... }
)
```

---

## Summary

This architecture provides:

✅ **Scalability** - Clean separation of concerns  
✅ **Maintainability** - Clear folder structure  
✅ **Testability** - Repository pattern enables mocking  
✅ **Performance** - Efficient async handling  
✅ **Security** - SSL/TLS encryption  
✅ **Real-time** - Stream-based architecture  
✅ **Offline-first** - Local storage with Hive  
✅ **User Experience** - Modern animations & UI  

Next steps:
1. Create folder structure
2. Implement core utilities
3. Build device discovery service
4. Add UI screens
5. Implement messaging
6. Add file transfer
7. Polish & optimize

Good luck! 🚀
