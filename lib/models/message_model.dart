import 'package:hive/hive.dart';

part 'message_model.g.dart';

@HiveType(typeId: 0)
class Message extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String sender;

  @HiveField(2)
  final String text;

  @HiveField(3)
  final DateTime timestamp;

  @HiveField(4)
  final bool isSent;

  @HiveField(5)
  final bool isDelivered;

  @HiveField(6)
  final String messageType; // text, image, video, audio, document

  @HiveField(7)
  final String? fileName;

  @HiveField(8)
  final String? filePath;

  @HiveField(9)
  final int? fileSize;

  @HiveField(10)
  final String? status; // sending, sent, delivered, failed

  @HiveField(11)
  final bool isDownloaded;

  @HiveField(12)
  final String? sessionId;

  Message({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    required this.isSent,
    required this.isDelivered,
    this.messageType = 'text',
    this.fileName,
    this.filePath,
    this.fileSize,
    this.status,
    this.isDownloaded = false,
    this.sessionId,
  });

  Message copyWith({
    String? id,
    String? sender,
    String? text,
    DateTime? timestamp,
    bool? isSent,
    bool? isDelivered,
    String? messageType,
    String? fileName,
    String? filePath,
    int? fileSize,
    String? status,
    bool? isDownloaded,
    String? sessionId,
  }) {
    return Message(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      isSent: isSent ?? this.isSent,
      isDelivered: isDelivered ?? this.isDelivered,
      messageType: messageType ?? this.messageType,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      status: status ?? this.status,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      sessionId: sessionId ?? this.sessionId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender': sender,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'isSent': isSent,
      'isDelivered': isDelivered,
      'messageType': messageType,
      'fileName': fileName,
      'filePath': filePath,
      'fileSize': fileSize,
      'status': status,
      'isDownloaded': isDownloaded,
      'sessionId': sessionId,
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: (map['id'] as String?) ?? '${map['sender']}_${map['timestamp']}_${map['text'].hashCode}',
      sender: (map['sender'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      timestamp: DateTime.tryParse((map['timestamp'] as String?) ?? '') ?? DateTime.now(),
      isSent: (map['isSent'] as bool?) ?? false,
      isDelivered: (map['isDelivered'] as bool?) ?? false,
      messageType: (map['messageType'] as String?) ?? 'text',
      fileName: map['fileName'] as String?,
      filePath: map['filePath'] as String?,
      fileSize: map['fileSize'] as int?,
      status: map['status'] as String?,
      isDownloaded: (map['isDownloaded'] as bool?) ?? false,
      sessionId: map['sessionId'] as String?,
    );
  }
}