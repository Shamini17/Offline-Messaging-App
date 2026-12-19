import 'dart:io';
import 'dart:async';
import 'file_storage_service.dart';
import '../services/socket_manager.dart';

class FileTransferManager {
  static const int chunkSize = 64 * 1024; // 64 KB chunks
  static const int filePort = 3001;

  SecureServerSocket? _fileServer;
  final List<Socket> _fileConnections = [];
  bool _isHost = false;
  final SocketManager _socketManager;

  // Track progress
  // Key: fileId (or messageId), Value: Progress (0.0 to 1.0)
  final StreamController<Map<String, double>> _progressController = StreamController<Map<String, double>>.broadcast();
  Stream<Map<String, double>> get progressStream => _progressController.stream;
  
  final Map<String, double> _progressMap = {};

  // For receiving state
  IOSink? _currentFileSink;
  int _bytesReceived = 0;
  int _expectedFileSize = 0;
  String? _currentFileId;

  // Callbacks
  Function(String messageId, String filePath)? onFileReceived;
  Function(String messageId, String error)? onTransferError;

  FileTransferManager(this._socketManager) {
    _socketManager.eventsStream.listen(_handleSignaling);
  }

  void updateProgress(String id, double progress) {
    _progressMap[id] = progress;
    _progressController.add(Map.from(_progressMap));
  }

  Future<void> startServer() async {
    final localIp = await _socketManager.getLocalIP();
    final context = await _socketManager.getSecurityContext();
    _fileServer = await SecureServerSocket.bind(localIp ?? InternetAddress.anyIPv4, filePort, context);
    _isHost = true;
    _fileServer!.listen((client) {
      _fileConnections.add(client);
      client.listen(
        (data) => _handleIncomingBytes(data, client),
        onError: (e) {
          if (_currentFileId != null) onTransferError?.call(_currentFileId!, e.toString());
          _handleDisconnect(client);
        },
        onDone: () => _handleDisconnect(client),
        cancelOnError: true,
      );
    });
  }

  Future<void> connectToPeer(String ip) async {
    final context = await _socketManager.getSecurityContext();
    final socket = await SecureSocket.connect(
      ip, filePort, context: context, timeout: const Duration(seconds: 10),
      onBadCertificate: (cert) => true,
    );
    _fileConnections.add(socket);
    _isHost = false;
    socket.listen(
      (data) => _handleIncomingBytes(data, socket),
      onError: (e) {
        if (_currentFileId != null) onTransferError?.call(_currentFileId!, e.toString());
        _handleDisconnect(socket);
      },
      onDone: () => _handleDisconnect(socket),
      cancelOnError: true,
    );
  }

  void _handleDisconnect(Socket client) {
    client.destroy();
    _fileConnections.remove(client);
    if (_fileConnections.isEmpty) {
      _resetReceiveState();
    }
  }

  void disconnect() {
    for (var client in _fileConnections) {
      client.destroy();
    }
    _fileConnections.clear();
    _fileServer?.close();
    _fileServer = null;
    _resetReceiveState();
    _progressMap.clear();
  }

  void _handleSignaling(SocketEvent event) async {
    if (event.type != SocketEventType.fileSignal) return;
    
    final payload = event.fileSignalPayload;
    if (payload == null) return;

    final action = payload['action'];
    final messageId = payload['messageId'];

    if (action == 'offer') {
      // Incoming file
      _currentFileId = messageId;
      _expectedFileSize = payload['fileSize'] as int;
      final fileName = payload['fileName'] as String;
      final type = payload['messageType'] as String;

      final filePath = await FileStorageService.getFilePathForIncomingFile(fileName, type);
      final file = File(filePath);
      _currentFileSink = file.openWrite();
      _bytesReceived = 0;
      _currentFilePath = filePath; // Store the destination path for completion event

      // Send accept signal
      _socketManager.sendFileSignal('accept', messageId, {});
    } else if (action == 'accept') {
      // Peer accepted, start sending
      final filePath = _pendingSends[messageId];
      if (filePath != null) {
        _sendFileChunks(messageId, filePath);
      }
    } else if (action == 'cancel') {
      _resetReceiveState();
      onTransferError?.call(messageId, 'Transfer cancelled by peer');
    }
  }

  void _handleIncomingBytes(List<int> data, Socket sourceClient) {
    if (_isHost) {
      for (var client in _fileConnections) {
        if (client != sourceClient) {
          client.add(data);
        }
      }
    }

    if (_currentFileSink != null) {
      _currentFileSink!.add(data);
      _bytesReceived += data.length;
      
      if (_expectedFileSize > 0) {
        updateProgress(_currentFileId!, _bytesReceived / _expectedFileSize);
      }

      if (_bytesReceived >= _expectedFileSize) {
        _currentFileSink!.close();
        if (onFileReceived != null && _currentFileId != null && _currentFilePath != null) {
          onFileReceived!(_currentFileId!, _currentFilePath!);
        }
        _resetReceiveState();
      }
    }
  }

  // Refactored State Variables
  String? _currentFilePath;

  Future<void> sendFileRequest(String messageId, String filePath, String fileName, int fileSize, String messageType) async {
    _pendingSends[messageId] = filePath;
    _socketManager.sendFileSignal('offer', messageId, {
      'fileName': fileName,
      'fileSize': fileSize,
      'messageType': messageType,
    });
  }

  final Map<String, String> _pendingSends = {};
  final Map<String, bool> _cancelledTransfers = {};

  Future<void> _sendFileChunks(String messageId, String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return;

    final length = await file.length();
    int bytesSent = 0;

    // We must send data directly into _fileConnections.
    if (_fileConnections.isEmpty) {
      onTransferError?.call(messageId, 'Socket not connected');
      return;
    }

    try {
      final fileOpen = file.openSync(mode: FileMode.read);
      while (bytesSent < length) {
        if (_cancelledTransfers[messageId] == true) {
          _cancelledTransfers.remove(messageId);
          fileOpen.closeSync();
          return;
        }

        final int remaining = length - bytesSent;
        final int currentChunkSize = remaining < chunkSize ? remaining : chunkSize;
        
        final chunk = fileOpen.readSync(currentChunkSize);
        for (var client in _fileConnections) {
          client.add(chunk);
        }
        for (var client in _fileConnections) {
          await client.flush();
        }
        
        bytesSent += chunk.length;
        updateProgress(messageId, bytesSent / length);
      }
      fileOpen.closeSync();
      // Completed! 
    } catch (e) {
      onTransferError?.call(messageId, e.toString());
    }
  }

  void _resetReceiveState() {
    _currentFileSink?.close();
    _currentFileSink = null;
    _currentFileId = null;
    _currentFilePath = null;
    _bytesReceived = 0;
    _expectedFileSize = 0;
  }

  void cancelTransfer(String messageId) {
    _cancelledTransfers[messageId] = true;
    _socketManager.sendFileSignal('cancel', messageId, {});
    _resetReceiveState();
  }
}
