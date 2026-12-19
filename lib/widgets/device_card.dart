import 'package:flutter/material.dart';
import '../models/device_model.dart';

class DeviceCard extends StatefulWidget {
  final DeviceModel device;
  final VoidCallback onTap;
  final bool isConnecting;

  const DeviceCard({
    super.key,
    required this.device,
    required this.onTap,
    this.isConnecting = false,
  });

  @override
  State<DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends State<DeviceCard> with SingleTickerProviderStateMixin {
  bool _isHovered = false;

  IconData _getPlatformIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'windows':
        return Icons.laptop_windows_rounded;
      case 'android':
        return Icons.phone_android_rounded;
      case 'ios':
        return Icons.phone_iphone_rounded;
      case 'macos':
        return Icons.laptop_mac_rounded;
      case 'linux':
        return Icons.computer_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  Color _getPlatformColor(String platform) {
    switch (platform.toLowerCase()) {
      case 'windows':
        return const Color(0xFF0078D4); // Windows blue
      case 'android':
        return const Color(0xFF3DDC84); // Android green
      case 'ios':
        return const Color(0xFF007AFF); // iOS indigo
      case 'macos':
        return const Color(0xFF555555); // Apple dark grey
      case 'linux':
        return const Color(0xFFFCC624); // Linux yellow
      default:
        return const Color(0xFF673AB7); // Default purple
    }
  }

  @override
  Widget build(BuildContext context) {
    final platformColor = _getPlatformColor(widget.device.platform);
    
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isConnecting
                  ? platformColor
                  : Colors.grey.withAlpha(25),
              width: widget.isConnecting ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _isHovered 
                    ? platformColor.withAlpha(25) 
                    : Colors.black.withAlpha(10),
                blurRadius: _isHovered ? 12 : 6,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: InkWell(
            onTap: widget.isConnecting ? null : widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Platform Icon container
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: platformColor.withAlpha(25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getPlatformIcon(widget.device.platform),
                      color: platformColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Device details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.device.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1E24),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              widget.device.ipAddress,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.grey[400],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.device.platform.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: platformColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Connection status
                  if (widget.isConnecting)
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(platformColor),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF25D366), // Glowing green online
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFF25D366),
                                blurRadius: 4,
                                spreadRadius: 1,
                              )
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Available",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
