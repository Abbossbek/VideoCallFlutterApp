# WebRTC Video Call Flutter Client

A cross-platform (Android, iOS, Web) Flutter client for the ASP.NET Core WebRTC video call application with a phone-call style UI.

## Features

- ✅ **Cross-platform**: Works on Android, iOS, and Web
- ✅ **Phone-call UI**: Native mobile call interface design
- ✅ **Responsive**: Adapts to different screen sizes
- ✅ **Real-time video**: Peer-to-peer WebRTC streaming
- ✅ **SignalR signaling**: Real-time connection management
- ✅ **Camera/Mic controls**: Toggle during calls
- ✅ **Auto-reconnection**: Automatic SignalR reconnection

## Screenshots

### Mobile UI
- Home screen with room input
- Phone-call style interface
- Video view with PiP (Picture-in-Picture)
- Call controls (camera, mic, end call)

### Web UI
- Responsive layout
- Same functionality as mobile
- Optimized for larger screens

## Prerequisites

1. **Flutter SDK** (3.0.0 or higher)
   - Install from: https://docs.flutter.dev/get-started/install
   
2. **Backend Server** (VideoCallApp)
   - See the parent directory's VideoCallApp
   - Must be running before using this client

3. **Development Environment**
   - Android Studio (for Android)
   - Xcode (for iOS - macOS only)
   - Modern browser (for Web - Chrome recommended)

## Setup Instructions

### 1. Install Dependencies

```bash
cd VideoCallFlutterApp
flutter pub get
```

### 2. Configure Backend URL

Open `lib/config/app_config.dart` and update the `baseUrl`:

```dart
// For Android Emulator (connects to your computer's localhost)
static const String baseUrl = 'http://10.0.2.2:5000';

// For iOS Simulator
static const String baseUrl = 'http://localhost:5000';

// For Web
static const String baseUrl = 'http://localhost:5000';

// For physical devices on same network
static const String baseUrl = 'http://YOUR_LOCAL_IP:5000';
```

**Important**: Use `http://` for local development, not `https://`.

### 3. Run the Backend

In a separate terminal, run the ASP.NET Core backend:

```bash
cd ../VideoCallApp
dotnet run --urls="http://localhost:5000"
```

### 4. Run the Flutter App

#### Web (Recommended for testing)
```bash
flutter run -d chrome
# or
flutter build web --release
# Then serve the build/web folder with any web server
```

#### Android
```bash
flutter run -d <device-id>
```

#### iOS (macOS only)
```bash
flutter run -d ios
```

## Platform-Specific Setup

### Android

No additional setup required. The app requests permissions at runtime.

**For Android Emulator**: Use `http://10.0.2.2:5000` to connect to localhost on your computer.

### iOS

Camera and microphone permissions are already configured in `ios/Runner/Info.plist`.

**For iOS Simulator**: Use `http://localhost:5000`.

### Web

The app works in modern browsers (Chrome, Firefox, Edge). WebRTC requires HTTPS in production, but HTTP works for localhost.

**Note**: Safari has limited WebRTC support in some versions.

## Usage

### Making a Call

1. **Start the backend** server first
2. **Run the Flutter app** on two devices/browsers
3. **Enter the same Room ID** on both devices (e.g., "room123")
4. **Tap "Join Room"** on both devices
5. **First device (Caller)**: Tap "Start" button
6. **Second device (Callee)**: Tap "Answer" button
7. **Video call connected!** 🎉

### During the Call

- **Camera**: Toggle video on/off
- **Mic**: Toggle audio on/off
- **End**: End the current call
- **Back button**: Leave the room

## Project Structure

```
VideoCallFlutterApp/
├── lib/
│   ├── config/
│   │   └── app_config.dart       # Configuration (backend URL, ICE servers)
│   ├── models/
│   │   └── call_state.dart       # State management models
│   ├── providers/
│   │   └── call_provider.dart    # State management with Provider
│   ├── services/
│   │   ├── signalr_service.dart  # SignalR client for signaling
│   │   └── webrtc_service.dart   # WebRTC peer connection
│   ├── screens/
│   │   ├── home_screen.dart      # Room entry screen
│   │   └── call_screen.dart      # Phone-call style UI
│   └── main.dart                 # App entry point
├── android/                       # Android-specific files
├── ios/                           # iOS-specific files
├── web/                           # Web-specific files
└── pubspec.yaml                   # Dependencies
```

## Architecture

### Services

1. **SignalRService**: Handles real-time signaling
   - Connects to SignalR hub
   - Sends/receives call events
   - Manages room connections

2. **WebRTCService**: Manages peer-to-peer media
   - Creates peer connections
   - Handles local/remote streams
   - Manages ICE candidates

### State Management

Uses **Provider** pattern for state management:
- `CallProvider` coordinates services
- `CallState` holds immutable state
- UI rebuilds on state changes

### Call Flow

```
┌─────────────┐                    ┌─────────────┐
│   Caller    │                    │   Callee    │
└──────┬──────┘                    └──────┬──────┘
       │                                  │
       │ 1. Join Room                     │
       │──────────────────────────────>  │
       │                                  │
       │ 2. Create Offer                  │
       │ 3. Send Offer (via SignalR)     │
       │──────────────────────────────>  │
       │                                  │
       │                        4. Create Answer
       │                        5. Send Answer
       │<──────────────────────────────  │
       │                                  │
       │ 6. Set Remote Answer             │
       │                                  │
       │ 7. Exchange ICE Candidates ────> │
       │                                  │
       │      8. P2P Video Stream         │
       │<═══════════════════════════════> │
```

## Troubleshooting

### "Failed to connect to server"
- Ensure backend is running
- Check the `baseUrl` in `app_config.dart`
- For Android emulator, use `10.0.2.2` instead of `localhost`
- Check firewall settings

### "Camera/Microphone access denied"
- Grant permissions when prompted
- Check browser/app permissions
- Ensure no other app is using camera

### "No remote video"
- Both users must join the same room
- Caller must start the call
- Callee must answer the call
- Check browser WebRTC support

### "Call quality issues"
- Check network connection
- Try on same local network
- Reduce video quality in constraints

## Configuration Options

### ICE Servers

Edit `lib/config/app_config.dart` to add TURN servers for production:

```dart
static const List<Map<String, dynamic>> iceServers = [
  {'urls': 'stun:stun.l.google.com:19302'},
  // Add TURN servers for better connectivity
  // {'urls': 'turn:your-turn-server.com', 'username': 'user', 'credential': 'pass'},
];
```

### Video Quality

Adjust video constraints in `app_config.dart`:

```dart
static const Map<String, dynamic> videoConstraints = {
  'width': {'ideal': 1280},  // Change to 640 for lower bandwidth
  'height': {'ideal': 720},
  'facingMode': 'user',       // 'user' for front, 'environment' for back
};
```

## Building for Production

### Android APK
```bash
flutter build apk --release
```

### iOS App
```bash
flutter build ios --release
```

### Web
```bash
flutter build web --release
```

**Important for Production**:
- Use HTTPS for the backend
- Add proper TURN servers
- Implement authentication
- Use secure room IDs (UUIDs)

## Testing

### Manual Testing

1. Open app in two browser tabs
2. Join same room from both
3. Test call functionality
4. Test camera/mic toggles
5. Test disconnect/reconnect

### Automated Testing

```bash
# Run unit tests
flutter test

# Run with coverage
flutter test --coverage
```

## Dependencies

- **provider**: State management
- **flutter_webrtc**: WebRTC implementation
- **aspnetcore_signalr**: SignalR client
- **permission_handler**: Runtime permissions

## License

This project is for educational purposes. Use responsibly.

## Contributing

Feel free to submit issues and enhancement requests!

## Author

Created as a Flutter client for the ASP.NET Core WebRTC Video Call application.
