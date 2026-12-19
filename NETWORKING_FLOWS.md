# Networking Flow Diagrams & Protocol Specifications

## Table of Contents
1. [Complete Message Flow](#complete-message-flow)
2. [File Transfer Flow](#file-transfer-flow)
3. [Connection Lifecycle](#connection-lifecycle)
4. [Protocol Specifications](#protocol-specifications)
5. [Error Handling & Recovery](#error-handling--recovery)

---

## Complete Message Flow

### Scenario: Device A sends message to Device B

```
DEVICE A (Client)                    DEVICE B (Server)
─────────────────────────────────────────────────────

[User types message]
        │
        ├─> UI validates input
        │
        ├─> ViewModel triggers SendMessageUseCase
        │
        ├─> Repository.sendMessage()
        │
        ├─> SocketManager.sendMessage()
        │
        └─> Create message envelope:
            {
              "id": "msg-123",
              "protocol": "p2p_chat_v1",
              "action": "message",
              "senderId": "device-a-id",
              "senderName": "Baby's Laptop",
              "content": "Hello!",
              "timestamp": 1685123456789,
              "type": "text",
              "encrypted": true,
              "checksum": "abc123"
            }
                 │
                 │──────────────────── Encrypted over TCP ────────────────>
                                                              │
                                                   [Receive on TCP socket]
                                                              │
                                                   ├─> Validate checksum
                                                   │
                                                   ├─> Decrypt message
                                                   │
                                                   ├─> Parse JSON
                                                   │
                                                   ├─> Save to Hive DB
                                                   │
                                                   ├─> Emit via Stream
                                                   │
                                                   ├─> Update ViewModel
                                                   │
                                                   └─> Render in Chat UI
                                                              │
                                          [Send delivery ACK]
                                          {
                                            "id": "ack-456",
                                            "protocol": "p2p_chat_v1",
                                            "action": "delivery",
                                            "messageId": "msg-123",
                                            "status": "received"
                                          }
                 │
                 │<───────────────── Acknowledgement ────────────────────
                 │
        [Update message status to "delivered"]
        │
        └─> Display checkmark in UI
```

### Message States

```
┌─────────┐
│ Created │
└────┬────┘
     │
     ▼
┌─────────────┐
│   Sending   │ (Attempting delivery)
└────┬────────┘
     │
     ├─> Success ─────┐
     │                │
     │                ▼
     │           ┌──────────┐
     │           │   Sent   │ (Server received)
     │           └────┬─────┘
     │                │
     │                ▼
     │           ┌───────────┐
     │           │ Delivered │ (User can see)
     │           └───────────┘
     │
     └─> Failure ─────┐
                      │
                      ▼
                ┌──────────────┐
                │ Failed       │ (Retry or manual resend)
                └──────────────┘
```

### Handling Multiple Connected Clients (Server Broadcasting)

```
                         DEVICE A (Server)
                         ┌──────────────┐
                         │  Has Clients │
                         │   B, C, D    │
                         └──────┬───────┘
                                │
                    [Receive message from Client B]
                                │
                                ├─> Save locally
                                │
                                ├─> Broadcast to all connected clients
                                │
        ┌───────────┬──────────┴──────────┬───────────┐
        │           │                     │           │
        ▼           ▼                     ▼           ▼
   [Client B]  [Client C]           [Client D]  [Not Connected]
   (sender)    (broadcast)          (broadcast) (offline)
      │            │                    │           │
      │            │                    │           │
   ACK send     Receive &           Receive &    Store locally
                 ACK                  ACK      (on next connect)
```

---

## File Transfer Flow

### Scenario: Device A sends file to Device B

```
DEVICE A                                    DEVICE B
─────────────────────────────────────────────────────

[User selects file]
  │
  ├─> Show file preview
  │
  ├─> Create FileTransferJob
  │   {
  │     "id": "file-456",
  │     "filename": "photo.jpg",
  │     "size": 2048576,
  │     "checksum": "sha256:...",
  │     "mimeType": "image/jpeg"
  │   }
  │
  └─> Send file metadata
           │
           │──── TCP: File Metadata ────>
                                           │
                                    [Receive metadata]
                                           │
                                    ├─> Validate
                                    │
                                    ├─> Check storage space
                                    │
                                    ├─> Send ACK to start transfer
                                    │
           <──── TCP: Accept ACK ────────┤
           │
     [Start reading file in chunks]
     │
     ├─> Read 64KB chunks
     │
     └─> Send each chunk over TCP
         Chunk 1: 64KB ─────────────────>
         Chunk 2: 64KB ─────────────────>
         Chunk 3: 32KB ─────────────────>
                                           │
                                    [Receive chunks]
                                           │
                                    ├─> Write to temp file
                                    │
                                    ├─> Emit progress: 60%
                                    │
                                    └─> Update UI progress bar
                                           │
                                    [All chunks received]
                                           │
                                    ├─> Verify checksum
                                    │
                                    ├─> Move to final location
                                    │
                                    └─> Send completion ACK
           │
           <──── TCP: Completion ACK ────
           │
        [Close file handles]
        │
        └─> Show "Transfer complete"

[Timeline visualization]
Device A                              Device B
  │                                      │
  ├─ Send metadata ────────────────────>│
  │                                      │
  │<───────── ACK for metadata ─────────┤
  │                                      │
  ├─ Chunk 1 (64KB) ──────────────────>│
  │                                      ├─ Write
  ├─ Chunk 2 (64KB) ──────────────────>│
  │                                      ├─ Write
  ├─ Chunk 3 (32KB) ──────────────────>│
  │                                      ├─ Write & Verify
  │                                      │
  │<───────── Completion ACK ──────────┤
  │                                      │
  ├─ [Done - 100%] ────────────────────┤
```

### File Transfer Protocol

```dart
// Metadata packet
{
  "id": "file-456",
  "protocol": "p2p_file_v1",
  "action": "transfer_start",
  "filename": "photo.jpg",
  "size": 2048576,
  "mimeType": "image/jpeg",
  "checksum": "sha256:abc123def456",
  "chunkSize": 65536,
  "timestamp": 1685123456789
}

// Chunk packet
{
  "id": "file-456",
  "protocol": "p2p_file_v1",
  "action": "chunk",
  "chunkNumber": 1,
  "totalChunks": 32,
  "size": 65536,
  "data": "base64encodeddata..."
}

// Completion packet
{
  "id": "file-456",
  "protocol": "p2p_file_v1",
  "action": "transfer_complete",
  "status": "success",
  "checksum": "sha256:abc123def456",
  "timestamp": 1685123456789
}
```

---

## Connection Lifecycle

### Full Connection State Machine

```
┌─────────────────────────────────────────────────────┐
│                   DISCONNECTED                       │
│  (No active connection, listening for discoveries)  │
└──────────────────────┬────────────────────────────────┘
                       │
              User taps discovered device
                       │
                       ▼
         ┌────────────────────────────┐
         │    CONNECTING (TCP)        │
         │  - Socket connection...    │
         │  - Handshake exchange...   │
         └────┬──────────────┬────────┘
              │              │
         Success         Failure
              │              │
              ▼              ▼
        ┌──────────┐   ┌─────────────────┐
        │ CONNECTED│   │ CONNECTION_FAILED│
        └─┬────────┘   └────────┬────────┘
          │                     │
          │         [Retry or manual reconnect]
          │                     │
          │                     └──────┐
          │                            │
    [Chat active]            [Back to DISCONNECTED]
          │                            │
          └────────────────┬───────────┘
                           │
                    Unexpected disconnect
                    Network error
                    Device goes offline
                           │
                           ▼
                  ┌──────────────────┐
                  │  RECONNECTING    │
                  │ (Auto-retry: 3x) │
                  └────┬─────────┬───┘
                       │         │
                   Success    Failed
                       │         │
                       ▼         ▼
                    ┌──────┐  ┌──────────┐
                    │ CONN │  │ DISC.    │
                    └──────┘  └──────────┘
```

### State Transitions with Timeouts

```dart
class ConnectionStateManager {
  static const HANDSHAKE_TIMEOUT = Duration(seconds: 5);
  static const IDLE_TIMEOUT = Duration(seconds: 30);
  static const RECONNECT_TIMEOUT = Duration(seconds: 5);
  static const MAX_RECONNECT_ATTEMPTS = 3;
  
  enum ConnectionState {
    disconnected,
    connecting,
    connected,
    reconnecting,
    failed,
    timeout,
  }
  
  Future<void> connect(String ipAddress) async {
    _setState(ConnectionState.connecting);
    
    try {
      await Future.wait([
        _establishSocketConnection(ipAddress),
        _performHandshake(),
      ]).timeout(
        HANDSHAKE_TIMEOUT,
        onTimeout: () => throw TimeoutException('Handshake timeout'),
      );
      
      _setState(ConnectionState.connected);
      _startIdleTimer();
    } catch (e) {
      _setState(ConnectionState.failed);
      _attemptReconnect(ipAddress);
    }
  }
  
  Future<void> _attemptReconnect(String ipAddress) async {
    for (int attempt = 1; attempt <= MAX_RECONNECT_ATTEMPTS; attempt++) {
      _setState(ConnectionState.reconnecting);
      
      try {
        await Future.delayed(RECONNECT_TIMEOUT);
        await connect(ipAddress);
        return;
      } catch (e) {
        AppLogger.warning('Reconnect attempt $attempt failed');
      }
    }
    
    _setState(ConnectionState.disconnected);
  }
  
  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(IDLE_TIMEOUT, () {
      AppLogger.warning('Connection idle timeout');
      _disconnect();
    });
  }
}
```

---

## Protocol Specifications

### Message Protocol v1

```
┌─────────────────────────────────────────────────────┐
│         MESSAGE ENVELOPE FORMAT (JSON)              │
├─────────────────────────────────────────────────────┤
│ Field           │ Type     │ Required │ Description │
├─────────────────┼──────────┼──────────┼─────────────┤
│ id              │ String   │ Yes      │ Unique msg ID│
│ protocol        │ String   │ Yes      │ Version     │
│ action          │ String   │ Yes      │ message/ack │
│ senderId        │ String   │ Yes      │ Sender ID   │
│ senderName      │ String   │ Yes      │ Sender name │
│ content         │ String   │ Yes      │ Message     │
│ timestamp       │ Long     │ Yes      │ Unix ms     │
│ type            │ String   │ Yes      │ text/file   │
│ encrypted       │ Boolean  │ Yes      │ Encrypted?  │
│ checksum        │ String   │ Yes      │ SHA256      │
│ replyTo         │ String   │ No       │ Reply msg   │
│ mentions        │ Array    │ No       │ @mentions   │
└─────────────────┴──────────┴──────────┴─────────────┘

Example:
{
  "id": "msg-7f9e2a1b",
  "protocol": "p2p_chat_v1",
  "action": "message",
  "senderId": "dev-baby-laptop",
  "senderName": "Baby's Laptop",
  "content": "Hey, check this out!",
  "timestamp": 1685123456789,
  "type": "text",
  "encrypted": true,
  "checksum": "sha256:abc123def456ghi789",
  "replyTo": "msg-prev-id"
}
```

### Typing Indicator Protocol

```
When user types:
{
  "id": "typing-123",
  "protocol": "p2p_chat_v1",
  "action": "typing_start",
  "senderId": "dev-baby-laptop",
  "senderName": "Baby's Laptop",
  "timestamp": 1685123456789
}

When user stops typing (30s inactivity):
{
  "id": "typing-456",
  "protocol": "p2p_chat_v1",
  "action": "typing_stop",
  "senderId": "dev-baby-laptop",
  "senderName": "Baby's Laptop",
  "timestamp": 1685123456789
}
```

### Heartbeat/Keep-Alive Protocol

```
Every 30 seconds on idle connection:

{
  "id": "heartbeat-123",
  "protocol": "p2p_chat_v1",
  "action": "ping",
  "timestamp": 1685123456789
}

Response:
{
  "id": "heartbeat-123",
  "protocol": "p2p_chat_v1",
  "action": "pong",
  "timestamp": 1685123456789
}

Purpose:
- Keep connection alive
- Detect dead connections
- Prevent firewall timeouts
```

---

## Error Handling & Recovery

### Comprehensive Error Categories

```
NETWORK ERRORS
├── No Internet Connection
│   ├── WiFi disconnected
│   └── Hotspot disabled
├── DNS Resolution Failed
├── Connection Refused
├── Connection Timeout
├── Socket Error
├── SSL/TLS Handshake Failed
└── Network Interface Not Found

PROTOCOL ERRORS
├── Invalid Message Format
├── Checksum Mismatch
├── Encryption/Decryption Failed
├── Version Mismatch
├── Unknown Action
└── Malformed JSON

DEVICE ERRORS
├── Device Not Found
├── Device Offline
├── Device Busy
├── Insufficient Storage (file transfer)
├── Invalid File
└── Permission Denied

USER ERRORS
├── Invalid Input
├── Device Already Connected
├── No Recent Connections
└── Invalid Device Selection
```

### Recovery Strategies

```dart
class ErrorRecoveryStrategy {
  // 1. Automatic Reconnection
  Future<void> handleConnectionLost() async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        await reconnect(exponentialBackoff: attempt);
        return; // Success
      } catch (e) {
        if (attempt == 3) {
          showUserError('Failed to reconnect. Please try again.');
          resetToDiscoveryMode();
        }
      }
    }
  }
  
  // 2. Graceful Degradation
  void handleFileTransferFailed(File file) {
    // Save file metadata for retry
    _saveFailedTransfer(file);
    
    // Show UI notification
    showSnackbar('File transfer failed. Tap to retry.');
    
    // Offer manual retry option
  }
  
  // 3. Circuit Breaker Pattern
  CircuitBreaker _connectionBreaker = CircuitBreaker(
    failureThreshold: 3,
    successThreshold: 2,
    timeout: Duration(seconds: 30),
  );
  
  Future<void> sendMessage(String content) async {
    try {
      if (_connectionBreaker.isOpen) {
        throw CircuitBreakerOpenException('Too many failures');
      }
      
      await _socket.send(content);
      _connectionBreaker.recordSuccess();
    } catch (e) {
      _connectionBreaker.recordFailure();
      rethrow;
    }
  }
  
  // 4. User-Friendly Error Messages
  String getUserFriendlyMessage(Exception e) {
    if (e is ConnectionException) {
      return 'Could not connect. Is the device online?';
    } else if (e is TimeoutException) {
      return 'Connection timed out. Try again.';
    } else if (e is FileTransferException) {
      return 'File transfer failed. Check available space.';
    }
    return 'Something went wrong. Please try again.';
  }
}
```

### Logging & Debugging

```dart
class DebugLogger {
  static void logNetworkEvent(String event, Map data) {
    print('''
    ╔════════════════════════════════════════════╗
    ║ NETWORK EVENT: $event
    ╠════════════════════════════════════════════╣
    ${data.entries.map((e) => '║ ${e.key}: ${e.value}').join('\n')}
    ║ Timestamp: ${DateTime.now()}
    ╚════════════════════════════════════════════╝
    ''');
  }
  
  static void logMessageFlow(String phase, Map message) {
    logNetworkEvent('MESSAGE_$phase', {
      'id': message['id'],
      'action': message['action'],
      'size': jsonEncode(message).length,
      'timestamp': message['timestamp'],
    });
  }
}

// Usage:
DebugLogger.logMessageFlow('SEND', messageData);
DebugLogger.logMessageFlow('RECEIVE', incomingMessage);
```

---

## Summary

This comprehensive networking flow documentation covers:

✅ **Message Exchange** - How messages flow between devices  
✅ **File Transfer** - Chunked transfer with progress  
✅ **Connection Management** - State machine & lifecycle  
✅ **Protocol Details** - Exact JSON formats  
✅ **Error Handling** - Comprehensive strategies  
✅ **Recovery Mechanisms** - Auto-reconnect, graceful degradation  
✅ **Debugging** - Logging and monitoring  

Key Takeaways:
- UDP for discovery (broadcast)
- TCP for reliable messaging & file transfer
- Stream-based async architecture
- Automatic reconnection with exponential backoff
- User-friendly error handling
- Comprehensive logging for debugging
