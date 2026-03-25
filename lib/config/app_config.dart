/// Application configuration
class AppConfig {
  /// Backend server URL
  ///
  /// For local development:
  /// - Android Emulator: Use 'http://10.0.2.2:5000' or 'http://YOUR_LOCAL_IP:5000'
  /// - iOS Simulator: Use 'http://localhost:5000'
  /// - Web: Use 'http://localhost:5000' or your local IP
  /// - Physical devices: Use 'http://YOUR_LOCAL_IP:5000'
  /// 
  /// IMPORTANT: Use http:// for local development, not https://
  static const String baseUrl = 'https://192.168.0.142:5000';

  /// SignalR hub endpoint
  static const String signalREndpoint = '/videocallhub';

  /// Full SignalR URL
  static String get signalRUrl => '$baseUrl$signalREndpoint';

  /// ICE servers for WebRTC
  static const List<Map<String, dynamic>> iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
    {'urls': 'stun:stun2.l.google.com:19302'},
    {'urls': 'stun:stun3.l.google.com:19302'},
    {'urls': 'stun:stun4.l.google.com:19302'},
  ];

  /// Video constraints for web
  static const Map<String, dynamic> videoConstraints = {
    'width': {'ideal': 1280},
    'height': {'ideal': 720},
    'facingMode': 'user',
  };

  /// Audio constraints
  static const Map<String, dynamic> audioConstraints = {
    'echoCancellation': true,
    'noiseSuppression': true,
    'autoGainControl': true,
  };
}
