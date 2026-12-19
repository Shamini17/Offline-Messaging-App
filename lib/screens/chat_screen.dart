import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../widgets/message_bubble.dart';
import '../widgets/attachment_bottom_sheet.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  ChatViewModel? _chatViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatViewModel = Provider.of<ChatViewModel>(context, listen: false);
      _chatViewModel!.addListener(_onStatusChanged);
      
      _chatViewModel!.onError = (errorMessage) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMessage, style: const TextStyle(color: Colors.white))),
              ],
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      };
    });
  }

  @override
  void dispose() {
    _chatViewModel?.removeListener(_onStatusChanged);
    msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onStatusChanged() {
    if (!mounted || _chatViewModel == null) return;
    if (_chatViewModel!.connectionStatus == ConnectionStatus.disconnected) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.power_settings_new_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text("Session disconnected cleanly.", style: TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _showAttachmentSheet(ChatViewModel vm) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return AttachmentBottomSheet(
          onFileSelected: (filePath, type) {
            vm.sendFile(filePath, type);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<ChatViewModel>(context);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (vm.messages.isNotEmpty) {
        _scrollToBottom();
      }
    });

    final isConnected = vm.connectionStatus == ConnectionStatus.connected;
    final isHosting = vm.connectionStatus == ConnectionStatus.hosting;
    final isDisconnected = vm.connectionStatus == ConnectionStatus.disconnected;

    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("P2P Chat", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            _buildStatusIndicator(vm.connectionStatus),
          ],
        ),
        backgroundColor: const Color(0xFF075E54),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (!isDisconnected)
            IconButton(
              icon: const Icon(Icons.power_settings_new, color: Colors.white),
              tooltip: "Disconnect",
              onPressed: () {
                vm.disconnect();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (!isConnected)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFF075E54).withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF075E54)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      isHosting ? "Waiting for peer to join..." : "Securing TLS handshake...",
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF075E54)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isHosting ? "Your IP: ${vm.hostIpAddress}" : "Establishing encrypted socket tunnel...",
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(10),
              itemCount: vm.messages.length,
              itemBuilder: (context, index) {
                final msg = vm.messages[index];
                final progress = vm.fileProgress[msg.id] ?? 0.0;

                return MessageBubble(
                  message: msg,
                  progress: progress,
                );
              },
            ),
          ),

          if (isConnected && vm.isPeerTyping)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Typing...",
                  style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey[600], fontSize: 13),
                ),
              ),
            ),

          if (isConnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              color: Colors.white,
              child: SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.attach_file, color: Colors.grey),
                      onPressed: () => _showAttachmentSheet(vm),
                    ),
                    Expanded(
                      child: TextField(
                        controller: msgController,
                        onChanged: (text) => vm.onTypingChanged(text),
                        decoration: InputDecoration(
                          hintText: "Type a message",
                          filled: true,
                          fillColor: Colors.grey[100],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: const Color(0xFF075E54),
                      radius: 22,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 20),
                        onPressed: () {
                          if (msgController.text.isNotEmpty) {
                            vm.sendMessage(msgController.text);
                            msgController.clear();
                            vm.onTypingChanged(''); 
                          }
                        },
                      ),
                    )
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(ConnectionStatus status) {
    Color color;
    String text;

    switch (status) {
      case ConnectionStatus.connected:
        color = Colors.greenAccent;
        text = "Connected";
        break;
      case ConnectionStatus.connecting:
        color = Colors.yellowAccent;
        text = "Connecting...";
        break;
      case ConnectionStatus.hosting:
        color = Colors.blueAccent;
        text = "Hosting Server";
        break;
      case ConnectionStatus.disconnected:
        color = Colors.redAccent;
        text = "Disconnected";
        break;
    }

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
        ),
      ],
    );
  }

}