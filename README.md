# SignalR WebRTC Video Call Application

A Flutter client for the ASP.NET Core WebRTC video call application.

## Features

- ✅ Cross-platform (Android, iOS, Web)
- ✅ Phone-call style UI on mobile
- ✅ Responsive design for web
- ✅ Real-time video calling
- ✅ Camera/microphone toggle during calls
- ✅ Room-based connection

## Setup

### 1. Install dependencies
```bash
flutter pub get
```

### 2. Configure backend URL

Update the `baseUrl` in `lib/config/app_config.dart` to point to your backend:

```dart
static const String baseUrl = 'https://localhost:7000'; // Change to your backend URL
```

### 3. Run the app

```bash
flutter run
```

## Platform-Specific Setup

### Android

No additional setup required. The app will request camera and microphone permissions at runtime.

### iOS

Add the following to your `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>This app needs camera access for video calls</string>
<key>NSMicrophoneUsageDescription</key>
<string>This app needs microphone access for audio calls</string>
```

### Web

No additional setup required. The app will request camera and microphone permissions when joining a call.

## Testing

1. Run the backend server (VideoCallApp)
2. Run the Flutter app on two devices/emulators
3. Enter the same room ID on both devices
4. Start a call from one device
5. Answer from the other device

## Project Structure

```
lib/
├── config/
│   └── app_config.dart       # App configuration
├── models/
│   └── call_state.dart       # Call state models
├── services/
│   ├── signalr_service.dart  # SignalR connection
│   └── webrtc_service.dart   # WebRTC peer connection
├── providers/
│   └── call_provider.dart    # State management
├── screens/
│   ├── home_screen.dart      # Room entry screen
│   └── call_screen.dart      # Phone-call style UI
├── widgets/
│   ├── call_controls.dart    # Call control buttons
│   ├── video_view.dart       # Video rendering
│   └── room_input.dart       # Room ID input
└── main.dart                 # App entry point
```
