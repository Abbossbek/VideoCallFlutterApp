/// Represents the user's position in a call room
enum UserPosition {
  none,      // Not in a room
  caller,    // First to join (initiates call)
  callee,    // Second to join (receives call)
}

/// Represents the connection status
enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  inCall,
}

/// Represents the call status
enum CallStatus {
  idle,              // No call activity
  waitingForPeer,    // Waiting for another user to join
  calling,           // Initiating a call
  ringing,           // Waiting for answer
  connected,         // Call is active
  ended,             // Call has ended
}

/// Immutable state model for the call
class CallState {
  final ConnectionStatus connectionStatus;
  final CallStatus callStatus;
  final UserPosition userPosition;
  final String? roomId;
  final String? statusMessage;
  final bool isVideoEnabled;
  final bool isAudioEnabled;
  final bool isIncomingCall;
  final String? incomingCallFrom;
  final bool hasLocalVideo;
  final bool hasRemoteVideo;
  final String? errorMessage;
  final Map<String, dynamic>? pendingOffer;

  const CallState({
    this.connectionStatus = ConnectionStatus.disconnected,
    this.callStatus = CallStatus.idle,
    this.userPosition = UserPosition.none,
    this.roomId,
    this.statusMessage,
    this.isVideoEnabled = true,
    this.isAudioEnabled = true,
    this.isIncomingCall = false,
    this.incomingCallFrom,
    this.hasLocalVideo = false,
    this.hasRemoteVideo = false,
    this.errorMessage,
    this.pendingOffer,
  });

  /// Check if user is in a room
  bool get isInRoom => roomId != null && userPosition != UserPosition.none;

  /// Check if call is active
  bool get isCallActive => callStatus == CallStatus.connected;

  /// Check if can start a call
  bool get canStartCall => 
      isInRoom && 
      callStatus != CallStatus.calling && 
      callStatus != CallStatus.connected;

  /// Check if can answer a call
  bool get canAnswerCall => isIncomingCall;

  /// Create a copy with updated fields
  CallState copyWith({
    ConnectionStatus? connectionStatus,
    CallStatus? callStatus,
    UserPosition? userPosition,
    String? roomId,
    String? statusMessage,
    bool? isVideoEnabled,
    bool? isAudioEnabled,
    bool? isIncomingCall,
    String? incomingCallFrom,
    bool? hasLocalVideo,
    bool? hasRemoteVideo,
    String? errorMessage,
    Map<String, dynamic>? pendingOffer,
  }) {
    return CallState(
      connectionStatus: connectionStatus ?? this.connectionStatus,
      callStatus: callStatus ?? this.callStatus,
      userPosition: userPosition ?? this.userPosition,
      roomId: roomId ?? this.roomId,
      statusMessage: statusMessage ?? this.statusMessage,
      isVideoEnabled: isVideoEnabled ?? this.isVideoEnabled,
      isAudioEnabled: isAudioEnabled ?? this.isAudioEnabled,
      isIncomingCall: isIncomingCall ?? this.isIncomingCall,
      incomingCallFrom: incomingCallFrom ?? this.incomingCallFrom,
      hasLocalVideo: hasLocalVideo ?? this.hasLocalVideo,
      hasRemoteVideo: hasRemoteVideo ?? this.hasRemoteVideo,
      errorMessage: errorMessage != null ? errorMessage : this.errorMessage,
      pendingOffer: pendingOffer ?? this.pendingOffer,
    );
  }

  @override
  String toString() {
    return 'CallState(connection: $connectionStatus, call: $callStatus, '
           'position: $userPosition, room: $roomId, inCall: $isCallActive)';
  }
}
