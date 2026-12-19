import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class FileStorageService {
  static Future<Directory> getBaseDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final baseDir = Directory(p.join(dir.path, 'P2P_Chat'));
    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }
    return baseDir;
  }

  static Future<Directory> getFolderForType(String messageType) async {
    final baseDir = await getBaseDirectory();
    String folderName = 'Documents';
    switch (messageType) {
      case 'image':
        folderName = 'Images';
        break;
      case 'video':
        folderName = 'Videos';
        break;
      case 'audio':
        folderName = 'Audio';
        break;
      default:
        folderName = 'Documents';
    }
    final folderDir = Directory(p.join(baseDir.path, folderName));
    if (!await folderDir.exists()) {
      await folderDir.create(recursive: true);
    }
    return folderDir;
  }

  static Future<String> getFilePathForIncomingFile(String fileName, String messageType) async {
    final folder = await getFolderForType(messageType);
    return p.join(folder.path, fileName);
  }

  static Future<String> copyFileToStorage(String sourcePath, String messageType) async {
    final file = File(sourcePath);
    final fileName = p.basename(sourcePath);
    final destination = await getFilePathForIncomingFile(fileName, messageType);
    await file.copy(destination);
    return destination;
  }
}
