import 'package:hive_flutter/hive_flutter.dart';
import '../models/message_model.dart';

class HiveService {
  static const String _messagesBoxName = 'messages_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(MessageAdapter());
    await Hive.openBox<Message>(_messagesBoxName);
  }

  static Box<Message> get _messagesBox => Hive.box<Message>(_messagesBoxName);

  static Future<void> saveMessage(Message message) async {
    await _messagesBox.put(message.id, message);
  }

  static Future<void> updateMessageStatus(String id, String status) async {
    final msg = _messagesBox.get(id);
    if (msg != null) {
      final updatedMsg = msg.copyWith(status: status);
      if (status == 'delivered') {
        // also set isDelivered to true
        await _messagesBox.put(id, msg.copyWith(status: status, isDelivered: true));
      } else {
        await _messagesBox.put(id, updatedMsg);
      }
    }
  }

  static List<Message> getAllMessages() {
    return _messagesBox.values.toList()..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  static Future<void> clearAllMessages() async {
    await _messagesBox.clear();
  }
}
