class DeviceModel {
  final String id;
  final String name;
  final String platform; // 'windows', 'android', 'ios', 'macos', 'linux', 'unknown'
  final String ipAddress;
  final int tcpPort;
  final int timestamp; // Milliseconds since epoch of last broadcast

  DeviceModel({
    required this.id,
    required this.name,
    required this.platform,
    required this.ipAddress,
    required this.tcpPort,
    required this.timestamp,
  });

  bool get isOnline {
    final elapsed = DateTime.now().millisecondsSinceEpoch - timestamp;
    return elapsed < 15000; // Online if broadcast received in last 15s
  }

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['deviceId'] as String? ?? '',
      name: json['deviceName'] as String? ?? 'Unknown Peer',
      platform: json['deviceType'] as String? ?? 'unknown',
      ipAddress: json['ipAddress'] as String? ?? '',
      tcpPort: json['tcpPort'] as int? ?? 3000,
      timestamp: json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': id,
      'deviceName': name,
      'deviceType': platform,
      'ipAddress': ipAddress,
      'tcpPort': tcpPort,
      'timestamp': timestamp,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
