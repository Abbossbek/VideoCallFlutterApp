import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import '../models/call_state.dart';
import '../services/signalr_service.dart';
import '../services/webrtc_service.dart';

/// Provider for managing call state and coordinating services
class CallProvider extends ChangeNotifier {
  final SignalRService _signalRService = SignalRService();
  final WebRTCService _webRTCService = WebRTCService();
  
  CallState _state = const CallState();
  
  CallState get state => _state;
  
  /// Initialize and set up event listeners
  CallProvider() {
    _setupEventListeners();
  }
  
  /// Set up event listeners for SignalR and WebRTC
  void _setupEventListeners() {
    // SignalR connection state
    _signalRService.connectionStateStream.listen((status) {
      _state = _state.copyWith(connectionStatus: status);
      notifyListeners();
    });
    
    // Joined room
    _signalRService.joinedRoomStream.listen((data) {
      final roomId = data['roomId'] as String;
      final position = data['position'] as int;
      
      _state = _state.copyWith(
        roomId: roomId,
        userPosition: position == 1 ? UserPosition.caller : UserPosition.callee,
        callStatus: CallStatus.waitingForPeer,
        statusMessage: position == 1
            ? 'You are the caller. Waiting for another user to join...'
            : 'You are the callee. Waiting for incoming call...',
      );
      notifyListeners();
    });
    
    // User joined
    _signalRService.userJoinedStream.listen((userId) {
      if (_state.userPosition == UserPosition.caller) {
        _state = _state.copyWith(
          callStatus: CallStatus.waitingForPeer,
          statusMessage: 'Another user has joined. You can start the call.',
        );
        notifyListeners();
      }
    });
    
    // Receive call
    _signalRService.receiveCallStream.listen((data) async {
      final callerId = data['callerId'] as String;
      final offer = data['offer'] as Map<String, dynamic>;
      
      _state = _state.copyWith(
        isIncomingCall: true,
        incomingCallFrom: callerId,
        callStatus: CallStatus.ringing,
        statusMessage: 'Incoming call...',
        pendingOffer: offer,
      );
      notifyListeners();
    });
    
    // Call answered
    _signalRService.callAnsweredStream.listen((data) async {
      final answer = data['answer'] as Map<String, dynamic>;
      await _handleRemoteAnswer(answer);
    });
    
    // ICE candidate received
    _signalRService.iceCandidateStream.listen((data) async {
      final candidate = data['candidate'] as Map<String, dynamic>;
      await _webRTCService.handleIceCandidate(candidate);
    });
    
    // Call ended
    _signalRService.callEndedStream.listen((userId) {
      _handleCallEnded('Call ended by the other party');
    });
    
    // User left
    _signalRService.userLeftStream.listen((userId) {
      _handleCallEnded('The other user has left');
    });
    
    // Errors
    _signalRService.errorStream.listen((error) {
      _state = _state.copyWith(errorMessage: error);
      notifyListeners();
    });
    
    // WebRTC ICE candidates
    _webRTCService.iceCandidateStream.listen((candidate) async {
      if (_state.roomId != null) {
        await _signalRService.sendIceCandidate(_state.roomId!, candidate);
      }
    });
    
    // WebRTC connection state
    _webRTCService.connectionStateStream.listen((iceState) {
      if (iceState.toString().contains('connected')) {
        _state = _state.copyWith(
          callStatus: CallStatus.connected,
          connectionStatus: ConnectionStatus.inCall,
          statusMessage: 'Call connected! 🎉',
          hasLocalVideo: _webRTCService.hasLocalVideo,
          hasRemoteVideo: _webRTCService.hasRemoteVideo,
        );
        notifyListeners();
      } else if (iceState.toString().contains('failed') ||
                 iceState.toString().contains('disconnected')) {
        _handleCallEnded('Connection lost');
      }
    });
  }
  
  /// Connect to SignalR
  Future<bool> connect() async {
    _state = _state.copyWith(connectionStatus: ConnectionStatus.connecting);
    notifyListeners();
    
    return await _signalRService.connect();
  }
  
  /// Join a room
  Future<void> joinRoom(String roomId) async {
    try {
      _state = _state.copyWith(
        statusMessage: 'Joining room...',
        errorMessage: null,
      );
      notifyListeners();
      
      // Connect to SignalR if not connected
      if (!_signalRService.isConnected) {
        await connect();
      }
      
      // Try to get media permissions
      await _requestMediaPermissions();
      
      // Get local stream (optional - continue even if failed)
      try {
        await _webRTCService.getLocalStream();
      } catch (e) {
        debugPrint('Media access failed, continuing without camera/mic: $e');
      }
      
      // Join the room
      await _signalRService.joinRoom(roomId);
    } catch (e) {
      _state = _state.copyWith(errorMessage: 'Failed to join room: $e');
      notifyListeners();
    }
  }
  
  /// Leave the current room
  Future<void> leaveRoom() async {
    if (_state.roomId != null) {
      await _signalRService.leaveRoom(_state.roomId!);
    }
    
    _state = _state.copyWith(
      roomId: null,
      userPosition: UserPosition.none,
      callStatus: CallStatus.idle,
      connectionStatus: ConnectionStatus.connected,
      statusMessage: 'Left the room',
    );
    notifyListeners();
  }
  
  /// Start a call (caller side)
  Future<void> startCall() async {
    try {
      _state = _state.copyWith(
        callStatus: CallStatus.calling,
        statusMessage: 'Starting call...',
      );
      notifyListeners();
      
      // Ensure we have local stream
      if (_webRTCService.localStream == null) {
        try {
          await _webRTCService.getLocalStream();
        } catch (e) {
          debugPrint('Media access failed: $e');
        }
      }
      
      // Create peer connection
      await _webRTCService.createPeerConnection();
      
      // Add local stream
      await _webRTCService.addLocalStream();
      
      // Create offer
      final offer = await _webRTCService.createOffer();
      
      // Send offer
      await _signalRService.initiateCall(_state.roomId!, offer);
      
      _state = _state.copyWith(
        callStatus: CallStatus.ringing,
        statusMessage: 'Calling...',
        isVideoEnabled: _webRTCService.isVideoEnabled(),
        isAudioEnabled: _webRTCService.isAudioEnabled(),
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(errorMessage: 'Failed to start call: $e');
      notifyListeners();
    }
  }
  
  /// Answer a call (callee side)
  Future<void> answerCall() async {
    try {
      _state = _state.copyWith(
        callStatus: CallStatus.calling,
        statusMessage: 'Answering call...',
      );
      notifyListeners();
      
      // Ensure we have local stream
      if (_webRTCService.localStream == null) {
        try {
          await _webRTCService.getLocalStream();
        } catch (e) {
          debugPrint('Media access failed: $e');
        }
      }
      
      // Create peer connection
      await _webRTCService.createPeerConnection();
      
      // Add local stream
      await _webRTCService.addLocalStream();
      
      // Create answer
      final answer = await _webRTCService.createAnswer(_state.pendingOffer!);
      
      // Send answer
      await _signalRService.answerCall(_state.roomId!, answer);
      
      _state = _state.copyWith(
        isIncomingCall: false,
        incomingCallFrom: null,
        pendingOffer: null,
        isVideoEnabled: _webRTCService.isVideoEnabled(),
        isAudioEnabled: _webRTCService.isAudioEnabled(),
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(errorMessage: 'Failed to answer call: $e');
      notifyListeners();
    }
  }
  
  /// Handle remote answer (caller side)
  Future<void> _handleRemoteAnswer(Map<String, dynamic> answer) async {
    try {
      await _webRTCService.handleAnswer(answer);
      
      _state = _state.copyWith(
        callStatus: CallStatus.connected,
        statusMessage: 'Call connected! 🎉',
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error handling remote answer: $e');
    }
  }
  
  /// End the current call
  Future<void> endCall() async {
    if (_state.roomId != null) {
      await _signalRService.endCall(_state.roomId!);
    }
    _handleCallEnded('Call ended');
  }
  
  /// Handle call ended locally
  void _handleCallEnded(String message) {
    _webRTCService.endCall();
    
    _state = _state.copyWith(
      callStatus: CallStatus.ended,
      connectionStatus: ConnectionStatus.connected,
      statusMessage: message,
      isIncomingCall: false,
      incomingCallFrom: null,
      pendingOffer: null,
    );
    notifyListeners();
  }
  
  /// Toggle video
  void toggleVideo() {
    final isEnabled = _webRTCService.toggleVideo();
    _state = _state.copyWith(isVideoEnabled: isEnabled);
    notifyListeners();
  }
  
  /// Toggle audio
  void toggleAudio() {
    final isEnabled = _webRTCService.toggleAudio();
    _state = _state.copyWith(isAudioEnabled: isEnabled);
    notifyListeners();
  }
  
  /// Request camera and microphone permissions
  Future<void> _requestMediaPermissions() async {
    // Web handles permissions differently via browser
    if (!kIsWeb) {
      final cameraStatus = await Permission.camera.request();
      final microphoneStatus = await Permission.microphone.request();
      debugPrint('Camera permission: $cameraStatus');
      debugPrint('Microphone permission: $microphoneStatus');
    }
  }
  
  /// Clear error message
  void clearError() {
    _state = _state.copyWith(errorMessage: null);
    notifyListeners();
  }
  
  /// Get local stream
  webrtc.MediaStream? getLocalStream() => _webRTCService.localStream;

  /// Get remote stream
  webrtc.MediaStream? getRemoteStream() => _webRTCService.remoteStream;
  
  @override
  void dispose() {
    _signalRService.dispose();
    _webRTCService.dispose();
    super.dispose();
  }
}
