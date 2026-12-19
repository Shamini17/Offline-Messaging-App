import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../widgets/device_card.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  late AnimationController _radarController;
  bool _showManualPanel = false;
  ChatViewModel? _chatViewModel;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatViewModel = Provider.of<ChatViewModel>(context, listen: false);
      _chatViewModel!.addListener(_onConnectionStatusChanged);
      
      // Load name if already set
      if (_chatViewModel!.myName.isNotEmpty) {
        _nameController.text = _chatViewModel!.myName;
      }

      _chatViewModel!.onError = (errorMessage) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMessage, style: const TextStyle(fontWeight: FontWeight.w500))),
              ],
            ),
            backgroundColor: Colors.redAccent[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 4),
          ),
        );
      };
    });
  }

  @override
  void dispose() {
    _radarController.dispose();
    _chatViewModel?.removeListener(_onConnectionStatusChanged);
    _nameController.dispose();
    _ipController.dispose();
    super.dispose();
  }

  bool _isNavigating = false;

  void _onConnectionStatusChanged() {
    if (!mounted || _chatViewModel == null) return;
    if (_chatViewModel!.connectionStatus == ConnectionStatus.connected && !_isNavigating) {
      setState(() {
        _isNavigating = true;
      });
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatScreen()),
      ).then((_) {
        setState(() {
          _isNavigating = false;
        });
      });
    }
  }

  bool _isValidIP(String ip) {
    final RegExp ipRegex = RegExp(
      r'^(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$'
    );
    return ipRegex.hasMatch(ip.trim());
  }

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<ChatViewModel>(context);

    // If nickname is not set, show the welcome profile screen
    if (vm.myName.isEmpty) {
      return _buildWelcomeScreen(vm);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        title: const Text(
          "P2P Link",
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F4C81),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Colors.white),
            tooltip: "Change Nickname",
            onPressed: () => _showChangeNameDialog(vm),
          )
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Local Device Info Panel
              _buildLocalDeviceCard(vm),
              
              // Discovered peers section
              Expanded(
                child: _buildPeersSection(vm),
              ),
            ],
          ),
          
          // Manual Connection Sliding Drawer Panel
          if (_showManualPanel)
            GestureDetector(
              onTap: () => setState(() => _showManualPanel = false),
              child: Container(
                color: Colors.black45,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            bottom: _showManualPanel ? 0 : -340,
            left: 0,
            right: 0,
            child: _buildManualConnectionPanel(vm),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          setState(() {
            _showManualPanel = !_showManualPanel;
          });
        },
        backgroundColor: const Color(0xFF0F4C81),
        label: Text(
          _showManualPanel ? "Show Radar" : "Manual IP",
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        icon: Icon(
          _showManualPanel ? Icons.radar_rounded : Icons.keyboard_rounded,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildWelcomeScreen(ChatViewModel vm) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F4C81), Color(0xFF1B2E3C)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App logo visual
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withAlpha(60), width: 2),
                    ),
                    child: const Icon(
                      Icons.spatial_audio_off_rounded,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "P2P Link",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Secure, localized, zero-server chat & sharing",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withAlpha(180),
                      fontWeight: FontWeight.w400,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  
                  // Nickname Card with Glassmorphism
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(20),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withAlpha(30)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Choose a Nickname",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: "Enter nickname...",
                            hintStyle: TextStyle(color: Colors.white.withAlpha(100)),
                            prefixIcon: const Icon(Icons.person_outline_rounded, color: Colors.white70),
                            filled: true,
                            fillColor: Colors.white.withAlpha(15),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: Colors.white.withAlpha(30)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0F4C81),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () {
                            if (_nameController.text.trim().isNotEmpty) {
                              vm.setName(_nameController.text.trim());
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Please enter a nickname")),
                              );
                            }
                          },
                          child: const Text(
                            "Get Started",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocalDeviceCard(ChatViewModel vm) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F4C81), Color(0xFF1B3D5A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F4C81).withAlpha(60),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            // Radar pulse scanning animation
            Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _radarController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _RadarPainter(_radarController.value),
                      child: const SizedBox(
                        width: 72,
                        height: 72,
                      ),
                    );
                  },
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wifi_tethering_rounded,
                    color: Color(0xFF0F4C81),
                    size: 26,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vm.myName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.wifi_rounded, color: Colors.white.withAlpha(200), size: 14),
                      const SizedBox(width: 6),
                      Text(
                        vm.hostIpAddress ?? "Fetching IP...",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withAlpha(200),
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy_rounded, color: Colors.white),
              tooltip: "Copy IP",
              onPressed: () {
                if (vm.hostIpAddress != null) {
                  Clipboard.setData(ClipboardData(text: vm.hostIpAddress!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Local IP address copied!"),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeersSection(ChatViewModel vm) {
    if (vm.discoveredDevices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Scanning graphic
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.withAlpha(15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF0F4C81).withAlpha(120)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Searching for nearby peers...",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF2C3E50)),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                "Ensure other devices are connected to the same Wi-Fi subnet and have the app open.",
                style: TextStyle(fontSize: 13, color: Colors.grey[600], height: 1.4),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20.0, top: 8.0, bottom: 8.0),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F4C81),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "DISCOVERED DEVICES (${vm.discoveredDevices.length})",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.grey[700],
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: vm.discoveredDevices.length,
            itemBuilder: (context, index) {
              final device = vm.discoveredDevices[index];
              final isConnecting = vm.connectionStatus == ConnectionStatus.connecting;

              return DeviceCard(
                device: device,
                isConnecting: isConnecting && vm.hostIpAddress == null,
                onTap: () {
                  vm.connect(device.ipAddress);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildManualConnectionPanel(ChatViewModel vm) {
    final isConnecting = vm.connectionStatus == ConnectionStatus.connecting;
    
    return Container(
      height: 340,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(40),
            blurRadius: 16,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Manual Connection",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E1E24)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              "Use this if peer discovery is blocked by your network router.",
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            
            // IP Input Box
            TextField(
              controller: _ipController,
              enabled: !isConnecting,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: "Peer IP Address",
                hintText: "e.g. 192.168.1.5",
                prefixIcon: const Icon(Icons.wifi_lock_rounded, color: Color(0xFF0F4C81)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            
            if (vm.recentIps.isNotEmpty && !isConnecting) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: vm.recentIps.map((ip) => ActionChip(
                  label: Text(ip, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: () {
                    _ipController.text = ip;
                  },
                )).toList(),
              ),
            ],
            
            const Spacer(),
            
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F4C81),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: isConnecting
                  ? null
                  : () {
                      final ip = _ipController.text.trim();
                      if (_isValidIP(ip)) {
                        setState(() => _showManualPanel = false);
                        vm.connect(ip);
                      } else {
                        vm.onError?.call("Invalid IP address format!");
                      }
                    },
              child: isConnecting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text("Initiate Chat Session", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeNameDialog(ChatViewModel vm) {
    final controller = TextEditingController(text: vm.myName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Update Nickname", style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: "Nickname",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F4C81),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                vm.setName(controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// Concentric pulsing radar waves
class _RadarPainter extends CustomPainter {
  final double progress;

  _RadarPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final double waveProgress = (progress + i / 3.0) % 1.0;
      final double radius = maxRadius * waveProgress;
      final double opacity = (1.0 - waveProgress) * 0.4;

      final paint = Paint()
        ..color = Colors.white.withAlpha((opacity * 255).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
