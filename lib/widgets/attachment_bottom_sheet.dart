import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class AttachmentBottomSheet extends StatelessWidget {
  final Function(String filePath, String type) onFileSelected;

  const AttachmentBottomSheet({super.key, required this.onFileSelected});

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked != null) {
      onFileSelected(picked.path, 'image');
    }
  }

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      onFileSelected(picked.path, 'video');
    }
  }

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null && result.files.single.path != null) {
      onFileSelected(result.files.single.path!, 'audio');
    }
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.single.path != null) {
      onFileSelected(result.files.single.path!, 'document');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 280,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text("Attach File", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AttachmentIcon(icon: Icons.image, color: Colors.purple, label: "Image", onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              }),
              _AttachmentIcon(icon: Icons.camera_alt, color: Colors.pink, label: "Camera", onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              }),
              _AttachmentIcon(icon: Icons.video_library, color: Colors.orange, label: "Video", onTap: () {
                Navigator.pop(context);
                _pickVideo();
              }),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AttachmentIcon(icon: Icons.audiotrack, color: Colors.orangeAccent, label: "Audio", onTap: () {
                Navigator.pop(context);
                _pickAudio();
              }),
              _AttachmentIcon(icon: Icons.insert_drive_file, color: Colors.blue, label: "Document", onTap: () {
                Navigator.pop(context);
                _pickDocument();
              }),
              const SizedBox(width: 60), // Spacer
            ],
          ),
        ],
      ),
    );
  }
}

class _AttachmentIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _AttachmentIcon({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
