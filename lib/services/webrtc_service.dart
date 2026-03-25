import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import '../config/app_config.dart';

/// WebRTC service for peer-to-peer media streaming
class WebRTCService {
  webrtc.RTCPeerConnection? _peerConnection;
  webrtc.MediaStream? _localStream;
  webrtc.MediaStream? _remoteStream;
  
  final _iceCandidateController = StreamController<Map<String, dynamic>>.broadcast();
  final _trackController = StreamController<webrtc.MediaStream>.broadcast();
  final _connectionStateController = StreamController<String>.broadcast();
  
  /// Streams for WebRTC events
  Stream<Map<String, dynamic>> get iceCandidateStream => _iceCandidateController.stream;
  Stream<webrtc.MediaStream> get trackStream => _trackController.stream;
  Stream<String> get connectionStateStream => _connectionStateController.stream;
  
  /// Get local video stream
  webrtc.MediaStream? get localStream => _localStream;
  
  /// Get remote video stream
  webrtc.MediaStream? get remoteStream => _remoteStream;
  
  /// Check if has local video
  bool get hasLocalVideo => _localStream?.getVideoTracks().isNotEmpty ?? false;
  
  /// Check if has remote video
  bool get hasRemoteVideo => _remoteStream?.getVideoTracks().isNotEmpty ?? false;
  
  /// Initialize peer connection
  Future<webrtc.RTCPeerConnection> createPeerConnection() async {
    debugPrint('Creating peer connection');
    
    final Map<String, dynamic> configuration = {
      'iceServers': AppConfig.iceServers,
    };
    
    _peerConnection = await webrtc.createPeerConnection(configuration);
    if (_peerConnection == null) {
      throw Exception('Failed to create peer connection');
    }
    
    // Set up event handlers
    _setupPeerConnectionHandlers();
    
    debugPrint('Peer connection created');
    return _peerConnection!;
  }
  
  /// Set up peer connection event handlers
  void _setupPeerConnectionHandlers() {
    if (_peerConnection == null) return;
    
    // Handle ICE candidates
    _peerConnection!.onIceCandidate = (webrtc.RTCIceCandidate candidate) {
      debugPrint('Generated ICE candidate');
      if (candidate.candidate != null && candidate.candidate!.isNotEmpty) {
        _iceCandidateController.add({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      }
    };
    
    // Handle ICE connection state changes
    _peerConnection!.onIceConnectionState = (webrtc.RTCIceConnectionState state) {
      debugPrint('ICE connection state: $state');
      _connectionStateController.add(state.toString());
    };
    
    // Handle incoming tracks (remote video/audio)
    _peerConnection!.onTrack = (webrtc.RTCTrackEvent event) {
      debugPrint('Received remote track: ${event.track.kind}');
      
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        _trackController.add(_remoteStream!);
        debugPrint('Remote stream attached');
      }
    };
    
    // Handle connection state changes
    _peerConnection!.onConnectionState = (webrtc.RTCPeerConnectionState state) {
      debugPrint('Peer connection state: $state');
      
      if (state.toString().contains('connected')) {
        debugPrint('Call connected successfully!');
      } else if (state.toString().contains('failed')) {
        debugPrint('Connection failed');
      }
    };
  }
  
  /// Get local media stream (camera and microphone)
  Future<webrtc.MediaStream> getLocalStream({bool enableVideo = true, bool enableAudio = true}) async {
    debugPrint('Requesting local media stream (video: $enableVideo, audio: $enableAudio)');
    
    try {
      final Map<String, dynamic> mediaConstraints = {
        'audio': enableAudio ? AppConfig.audioConstraints : false,
        'video': enableVideo ? AppConfig.videoConstraints : false,
      };
      
      _localStream = await webrtc.navigator.mediaDevices.getUserMedia(mediaConstraints);
      
      debugPrint('Local stream acquired successfully');
      return _localStream!;
    } catch (e) {
      debugPrint('Error getting local stream: $e');
      rethrow;
    }
  }
  
  /// Add local stream tracks to peer connection
  Future<void> addLocalStream() async {
    if (_peerConnection == null || _localStream == null) {
      throw Exception('Peer connection or local stream not initialized');
    }
    
    debugPrint('Adding local stream tracks to peer connection');
    
    _localStream!.getTracks().forEach((track) {
      _peerConnection!.addTrack(track, _localStream!);
      debugPrint('Added track: ${track.kind}');
    });
  }
  
  /// Create offer (caller side)
  Future<Map<String, dynamic>> createOffer() async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    debugPrint('Creating offer');
    
    final webrtc.RTCSessionDescription offer = await _peerConnection!.createOffer();
    await _peerConnection!.setLocalDescription(offer);
    
    debugPrint('Offer created and set as local description');
    
    // Wait for ICE gathering
    await _waitForIceGathering();
    
    final localDesc = await _peerConnection!.getLocalDescription();
    if (localDesc != null) {
      return _sessionDescriptionToMap(localDesc);
    }
    
    throw Exception('Failed to get local description');
  }
  
  /// Create answer (callee side)
  Future<Map<String, dynamic>> createAnswer(Map<String, dynamic> offer) async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    debugPrint('Creating answer');
    
    // Set remote description (offer)
    final remoteDescription = _mapToSessionDescription(offer);
    await _peerConnection!.setRemoteDescription(remoteDescription);
    
    // Create answer
    final webrtc.RTCSessionDescription answer = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(answer);
    
    debugPrint('Answer created and set as local description');
    
    // Wait for ICE gathering
    await _waitForIceGathering();
    
    final localDesc = await _peerConnection!.getLocalDescription();
    if (localDesc != null) {
      return _sessionDescriptionToMap(localDesc);
    }
    
    throw Exception('Failed to get local description');
  }
  
  /// Handle remote answer (caller side)
  Future<void> handleAnswer(Map<String, dynamic> answer) async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    debugPrint('Handling remote answer');
    
    final remoteDescription = _mapToSessionDescription(answer);
    await _peerConnection!.setRemoteDescription(remoteDescription);
    
    debugPrint('Remote answer set successfully');
  }
  
  /// Handle received ICE candidate
  Future<void> handleIceCandidate(Map<String, dynamic> candidateData) async {
    if (_peerConnection == null) return;
    
    try {
      final candidate = webrtc.RTCIceCandidate(
        candidateData['candidate'] as String?,
        candidateData['sdpMid'] as String?,
        candidateData['sdpMLineIndex'] as int?,
      );
      await _peerConnection!.addCandidate(candidate);
      debugPrint('Added remote ICE candidate');
    } catch (e) {
      debugPrint('Error adding ICE candidate: $e');
    }
  }
  
  /// Toggle video track
  bool toggleVideo() {
    if (_localStream == null) return false;
    
    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isEmpty) return false;
    
    final videoTrack = videoTracks.first;
    final isEnabled = videoTrack.enabled;
    videoTrack.enabled = !isEnabled;
    
    debugPrint('Video toggled: ${!isEnabled}');
    return !isEnabled;
  }
  
  /// Toggle audio track
  bool toggleAudio() {
    if (_localStream == null) return false;
    
    final audioTracks = _localStream!.getAudioTracks();
    if (audioTracks.isEmpty) return false;
    
    final audioTrack = audioTracks.first;
    final isEnabled = audioTrack.enabled;
    audioTrack.enabled = !isEnabled;
    
    debugPrint('Audio toggled: ${!isEnabled}');
    return !isEnabled;
  }
  
  /// Check if video is enabled
  bool isVideoEnabled() {
    if (_localStream == null) return false;
    final videoTracks = _localStream!.getVideoTracks();
    return videoTracks.isNotEmpty && videoTracks.first.enabled;
  }
  
  /// Check if audio is enabled
  bool isAudioEnabled() {
    if (_localStream == null) return false;
    final audioTracks = _localStream!.getAudioTracks();
    return audioTracks.isNotEmpty && audioTracks.first.enabled;
  }
  
  /// Wait for ICE gathering to complete
  Future<void> _waitForIceGathering() async {
    if (_peerConnection == null) return;
    
    final initialState = await _peerConnection!.getIceGatheringState();
    if (initialState.toString().contains('complete')) {
      debugPrint('ICE gathering already complete');
      return;
    }
    
    debugPrint('Waiting for ICE gathering...');
    
    final completer = Completer<void>();
    final timer = Timer(const Duration(seconds: 3), () {
      debugPrint('ICE gathering timeout');
      if (!completer.isCompleted) completer.complete();
    });
    
    _peerConnection!.onIceGatheringState = (webrtc.RTCIceGatheringState state) {
      debugPrint('ICE gathering state: $state');
      if (state.toString().contains('complete') && !completer.isCompleted) {
        timer.cancel();
        completer.complete();
      }
    };
    
    return completer.future;
  }
  
  /// Convert SessionDescription to Map
  Map<String, dynamic> _sessionDescriptionToMap(webrtc.RTCSessionDescription description) {
    return {
      'type': description.type,
      'sdp': description.sdp,
    };
  }
  
  /// Convert Map to SessionDescription
  webrtc.RTCSessionDescription _mapToSessionDescription(Map<String, dynamic> map) {
    return webrtc.RTCSessionDescription(
      map['sdp'] as String,
      map['type'] as String,
    );
  }
  
  /// End call and clean up
  Future<void> endCall() async {
    debugPrint('Ending call and cleaning up');
    
    // Close local stream
    if (_localStream != null) {
      _localStream!.getTracks().forEach((track) => track.stop());
      await _localStream!.dispose();
      _localStream = null;
    }
    
    // Close remote stream
    if (_remoteStream != null) {
      await _remoteStream!.dispose();
      _remoteStream = null;
    }
    
    // Close peer connection
    if (_peerConnection != null) {
      await _peerConnection!.close();
      _peerConnection = null;
    }
    
    debugPrint('Call cleanup completed');
  }
  
  /// Dispose resources
  void dispose() {
    _iceCandidateController.close();
    _trackController.close();
    _connectionStateController.close();
    endCall();
  }
}
