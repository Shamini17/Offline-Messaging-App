import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';

class SocketManager {
  SecureServerSocket? _server;
  final List<Socket> _connections = [];
  bool _isHost = false;

  Function(String sender, String message)? onMessageReceived;

  final StreamController<SocketEvent> _eventsController = StreamController<SocketEvent>.broadcast();
  final StreamController<bool> _connectionController = StreamController<bool>.broadcast();
  final StreamController<int> _clientsCountController = StreamController<int>.broadcast();

  Stream<SocketEvent> get eventsStream => _eventsController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<int> get clientsCountStream => _clientsCountController.stream;

  // Buffer per connection
  final Map<Socket, String> _buffers = {};

  Future<SecurityContext> getSecurityContext() async {
    final context = SecurityContext(withTrustedRoots: false);
    final ByteData data = await rootBundle.load('assets/certs/p2p.p12');
    final bytes = data.buffer.asUint8List();
    context.useCertificateChainBytes(bytes, password: '123456');
    context.usePrivateKeyBytes(bytes, password: '123456');
    return context;
  }

  /// Detects the local IP address of the device (Wi-Fi)
  Future<String?> getLocalIP() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      
      // 1. Prioritize Wi-Fi and Hotspot interfaces
      for (var interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('wlan') || name.contains('ap') || name.contains('wifi')) {
          for (var addr in interface.addresses) {
            if (!addr.isLoopback) {
              return addr.address;
            }
          }
        }
      }

      // 2. Fallback to any non-cellular interface
      for (var interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('rmnet') || name.contains('pdp') || name.contains('ccmni')) {
          continue; // Skip cellular
        }
        for (var addr in interface.addresses) {
          if (!addr.isLoopback) {
            return addr.address;
          }
        }
      }

      // 3. Absolute fallback
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.isLoopback) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      developer.log('Error getting local IP', name: 'SocketManager', error: e);
    }
    return null;
  }

  Future<void> startServer() async {
    try {
      final localIp = await getLocalIP();
      final context = await getSecurityContext();
      _server = await SecureServerSocket.bind(localIp ?? InternetAddress.anyIPv4, 3000, context);
      _isHost = true;
      developer.log(
        'Secure Server started on port 3000, bound to ${localIp ?? 'anyIPv4'}',
        name: 'SocketManager',
      );

      _server!.listen((client) {
        _connections.add(client);
        _buffers[client] = '';
        developer.log(
          'Client connected: ${client.remoteAddress.address}',
          name: 'SocketManager',
        );
        _connectionController.add(true);
        _clientsCountController.add(_connections.length);

        client.listen(
          (data) => _handleIncomingBytes(data, client),
          onError: (_) => _handleDisconnect(client),
          onDone: () => _handleDisconnect(client),
          cancelOnError: true,
        );
      });
    } catch (e) {
      developer.log('Server start error', name: 'SocketManager', error: e);
      rethrow; 
    }
  }

  Future<void> connectToServer(String ip) async {
    try {
      final localIp = await getLocalIP();
      final context = await getSecurityContext();
      final socket = await SecureSocket.connect(
        ip, 
        3000, 
        context: context,
        timeout: const Duration(seconds: 5),
        onBadCertificate: (cert) => true,
      );
      
      _connections.add(socket);
      _buffers[socket] = '';
      _isHost = false;
      developer.log(
        'Connected to secure server at $ip from $localIp',
        name: 'SocketManager',
      );
      _connectionController.add(true);

      socket.listen(
        (data) => _handleIncomingBytes(data, socket),
        onError: (_) => _handleDisconnect(socket),
        onDone: () => _handleDisconnect(socket),
        cancelOnError: true,
      );
    } catch (e) {
      developer.log('Connection error', name: 'SocketManager', error: e);
      rethrow; 
    }
  }

  void _handleDisconnect(Socket client) {
    client.destroy();
    _connections.remove(client);
    _buffers.remove(client);
    if (_isHost) {
      _clientsCountController.add(_connections.length);
    }
    if (_connections.isEmpty) {
      _connectionController.add(false);
    }
  }

  /// Safely disconnects everything and stops the server
  void disconnect() {
    for (var client in _connections) {
      client.destroy();
    }
    _connections.clear();
    _buffers.clear();
    _server?.close();
    _server = null;
    _connectionController.add(false);
    _clientsCountController.add(0);
  }

  ({String messageId, DateTime timestamp}) sendMessage(String sender, String message) {
    final now = DateTime.now();
    final messageId = '${sender}_${now.millisecondsSinceEpoch}_${message.hashCode}';

    final payload = jsonEncode({
      'type': 'msg',
      'id': messageId,
      'sender': sender,
      'text': message,
      'timestamp': now.toIso8601String(),
    });
    for (var client in _connections) {
      client.write('$payload\n');
    }
    return (messageId: messageId, timestamp: now);
  }

  void sendTyping(String sender, bool isTyping) {
    final payload = jsonEncode({
      'type': 'typing',
      'sender': sender,
      'isTyping': isTyping,
    });
    for (var client in _connections) {
      client.write('$payload\n');
    }
  }

  void sendDeliveredAck(String messageId) {
    final payload = jsonEncode({
      'type': 'ack',
      'id': messageId,
    });
    for (var client in _connections) {
      client.write('$payload\n');
    }
  }

  void sendSessionInit(String sessionId) {
    final payload = jsonEncode({
      'type': 'sessionInit',
      'sessionId': sessionId,
    });
    for (var client in _connections) {
      client.write('$payload\n');
    }
  }

  void _handleIncomingBytes(List<int> data, Socket sourceClient) {
    final chunk = utf8.decode(data);
    String currentBuffer = _buffers[sourceClient] ?? '';
    currentBuffer += chunk;

    // Prefer newline-delimited frames (new protocol).
    while (currentBuffer.contains('\n')) {
      final idx = currentBuffer.indexOf('\n');
      final frame = currentBuffer.substring(0, idx).trim();
      currentBuffer = currentBuffer.substring(idx + 1);
      if (frame.isEmpty) continue;
      _handleFrame(frame, sourceClient);
    }

    // Fallback: legacy protocol often arrives as a whole chunk without '\n'.
    final trimmed = currentBuffer.trim();
    final looksLikeJson = trimmed.startsWith('{') && trimmed.endsWith('}');
    final looksLikeLegacy = trimmed.isNotEmpty && !trimmed.startsWith('{') && trimmed.split('|').length == 2;
    if (looksLikeJson || looksLikeLegacy) {
      currentBuffer = '';
      _handleFrame(trimmed, sourceClient);
    }
    
    _buffers[sourceClient] = currentBuffer;
  }

  void sendFileSignal(String action, String messageId, Map<String, dynamic> payload) {
    final data = jsonEncode({
      'type': 'fileSignal',
      'action': action,
      'messageId': messageId,
      'payload': payload,
    });
    for (var client in _connections) {
      client.write('$data\n');
    }
  }

  void _relayFrame(String frame, Socket sourceClient) {
    if (!_isHost) return;
    for (var client in _connections) {
      if (client != sourceClient) {
        client.write('$frame\n');
      }
    }
  }

  void _handleFrame(String frame, Socket sourceClient) {
    _relayFrame(frame, sourceClient); // Host relays to everyone else

    if (frame.startsWith('{')) {
      try {
        final map = jsonDecode(frame) as Map<String, dynamic>;
        final type = map['type'];

        if (type == 'msg') {
          final sender = (map['sender'] as String?) ?? '';
          final text = (map['text'] as String?) ?? '';
          final id = (map['id'] as String?) ?? '';
          final ts = DateTime.tryParse((map['timestamp'] as String?) ?? '') ?? DateTime.now();

          if (onMessageReceived != null) {
            onMessageReceived!(sender, text);
          }

          final resolvedId = id.isEmpty ? '${sender}_${ts.millisecondsSinceEpoch}_${text.hashCode}' : id;

          _eventsController.add(SocketEvent.message(
            sender: sender,
            text: text,
            timestamp: ts,
            messageId: resolvedId,
          ));

          sendDeliveredAck(resolvedId);
          return;
        }

        if (type == 'sessionInit') {
          _eventsController.add(SocketEvent(
            type: SocketEventType.sessionInit,
            sessionId: map['sessionId'],
          ));
          return;
        }

        if (type == 'ack') {
          final id = (map['id'] as String?) ?? '';
          if (id.isNotEmpty) {
            _eventsController.add(SocketEvent.ackDelivered(messageId: id));
          }
          return;
        }

        if (type == 'typing') {
          final sender = (map['sender'] as String?) ?? '';
          final isTyping = (map['isTyping'] as bool?) ?? false;
          _eventsController.add(SocketEvent.typing(sender: sender, isTyping: isTyping));
          return;
        }

        if (type == 'fileSignal') {
          final action = map['action'] as String;
          final messageId = map['messageId'] as String;
          final payload = map['payload'] as Map<String, dynamic>;
          _eventsController.add(SocketEvent.fileSignal(
            action: action,
            messageId: messageId,
            payload: payload,
          ));
          return;
        }
      } catch (_) {
        // Fall through to legacy parsing
      }
    }

    // Legacy fallback
    final parts = frame.split("|");
    if (parts.length == 2) {
      final sender = parts[0];
      final text = parts[1];
      if (onMessageReceived != null) {
        onMessageReceived!(sender, text);
      }
      final ts = DateTime.now();
      final id = '${sender}_${ts.millisecondsSinceEpoch}_${text.hashCode}';
      _eventsController.add(SocketEvent.message(
        sender: sender,
        text: text,
        timestamp: ts,
        messageId: id,
      ));
      sendDeliveredAck(id);
    }
  }

  void dispose() {
    disconnect();
    _eventsController.close();
    _connectionController.close();
    _clientsCountController.close();
  }
}

enum SocketEventType { message, ackDelivered, typing, fileSignal, sessionInit }

class SocketEvent {
  final SocketEventType type;
  final String sender;
  final String? text;
  final DateTime? timestamp;
  final String? messageId;
  final bool? isTyping;
  final Map<String, dynamic>? fileSignalPayload;
  final String? sessionId;

  SocketEvent({
    required this.type,
    this.sender = '',
    this.text,
    this.timestamp,
    this.messageId,
    this.isTyping,
    this.fileSignalPayload,
    this.sessionId,
  });

  factory SocketEvent.message({
    required String sender,
    required String text,
    required DateTime timestamp,
    required String messageId,
  }) {
    return SocketEvent(
      type: SocketEventType.message,
      sender: sender,
      text: text,
      timestamp: timestamp,
      messageId: messageId,
    );
  }

  factory SocketEvent.ackDelivered({
    required String messageId,
  }) {
    return SocketEvent(
      type: SocketEventType.ackDelivered,
      sender: '',
      messageId: messageId,
    );
  }

  factory SocketEvent.typing({
    required String sender,
    required bool isTyping,
  }) {
    return SocketEvent(
      type: SocketEventType.typing,
      sender: sender,
      isTyping: isTyping,
    );
  }

  factory SocketEvent.fileSignal({
    required String action,
    required String messageId,
    required Map<String, dynamic> payload,
  }) {
    final Map<String, dynamic> fullPayload = {'action': action, 'messageId': messageId, ...payload};
    return SocketEvent(
      type: SocketEventType.fileSignal,
      sender: '',
      messageId: messageId,
      fileSignalPayload: fullPayload,
    );
  }
}