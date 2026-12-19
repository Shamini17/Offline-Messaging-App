import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/message_model.dart';
import '../viewmodels/chat_viewmodel.dart';
import 'package:audioplayers/audioplayers.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final double progress; // 0.0 to 1.0

  const MessageBubble({
    super.key,
    required this.message,
    this.progress = 0.0,
  });

  String _formatTime(DateTime time) {
    final istTime = time.toUtc().add(const Duration(hours: 5, minutes: 30));
    final nowIst = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    
    if (istTime.year == nowIst.year && istTime.month == nowIst.month && istTime.day == nowIst.day) {
      return DateFormat('hh:mm a').format(istTime);
    } else {
      return DateFormat('dd MMM, hh:mm a').format(istTime);
    }
  }

  void _openFile(BuildContext context) {
    if (message.filePath != null && File(message.filePath!).existsSync()) {
      OpenFilex.open(message.filePath!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("File not found or still downloading")),
      );
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }

  @override
  Widget build(BuildContext context) {
    final isMe = message.isSent;
    final isDownloading = message.status == 'receiving';
    final isSending = message.status == 'sending';
    final isFailed = message.status == 'failed';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(4),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFDCF8C6) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isMe ? 12 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 12),
          ),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 4, bottom: 2),
                child: Text(
                  message.sender,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey[700]),
                ),
              ),

            // Content
            _buildContent(context),

            // Progress Bar
            if (isSending || isDownloading)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 8, right: 8, bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(isMe ? Colors.green : Colors.blue),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${(progress * 100).toStringAsFixed(0)}%",
                      style: const TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () {
                        Provider.of<ChatViewModel>(context, listen: false).cancelTransfer(message.id);
                      },
                      child: const Icon(Icons.cancel, size: 16, color: Colors.red),
                    ),
                  ],
                ),
              ),
              
            if (isFailed)
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 8),
                child: Text("Transfer Failed", style: TextStyle(color: Colors.red, fontSize: 10)),
              ),

            // Metadata Row (Time + Status)
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 2, top: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    if (isSending)
                      const Text("Sending...", style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey))
                    else if (isFailed)
                      const Text("Failed ❌", style: TextStyle(fontSize: 10, color: Colors.red))
                    else
                      Icon(
                        message.isDelivered ? Icons.done_all : Icons.check,
                        size: 14,
                        color: message.isDelivered ? Colors.blue : Colors.grey[600],
                      ),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (message.messageType == 'text') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(message.text, style: const TextStyle(fontSize: 15)),
      );
    }

    // Media Types
    return GestureDetector(
      onTap: () => _openFile(context),
      child: Container(
        padding: const EdgeInsets.all(4),
        child: _buildMediaWidget(context),
      ),
    );
  }

  Widget _buildMediaWidget(BuildContext context) {
    switch (message.messageType) {
      case 'image':
        if (message.filePath != null && File(message.filePath!).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(message.filePath!),
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          );
        }
        return _buildPlaceholder(Icons.image, "Image");

      case 'video':
        return _buildPlaceholder(Icons.videocam, message.fileName ?? "Video");

      case 'audio':
        return _AudioPlayerWidget(filePath: message.filePath, isMe: message.isSent);

      case 'document':
      default:
        return _buildFileWidget();
    }
  }

  Widget _buildPlaceholder(IconData icon, String label) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: Colors.grey[600]),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: Colors.grey[700]), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildFileWidget() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.black.withAlpha(13), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(color: Colors.orangeAccent, shape: BoxShape.circle),
            child: const Icon(Icons.insert_drive_file, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message.fileName ?? "Document", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (message.fileSize != null)
                  Text(_formatSize(message.fileSize!), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioPlayerWidget extends StatefulWidget {
  final String? filePath;
  final bool isMe;

  const _AudioPlayerWidget({required this.filePath, required this.isMe});

  @override
  State<_AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<_AudioPlayerWidget> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _togglePlay() async {
    if (widget.filePath == null || !File(widget.filePath!).existsSync()) return;

    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play(DeviceFileSource(widget.filePath!));
    }
    setState(() {
      _isPlaying = !_isPlaying;
    });

    _audioPlayer.onPlayerComplete.listen((event) {
      setState(() {
        _isPlaying = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: widget.isMe ? Colors.green[300] : Colors.grey[200], borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 36, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 2, color: Colors.white)), // fake waveform
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}
