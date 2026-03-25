import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import '../providers/call_provider.dart';
import '../models/call_state.dart';

/// Phone-call style screen for video calls
class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  webrtc.RTCVideoRenderer? _localRenderer;
  webrtc.RTCVideoRenderer? _remoteRenderer;

  @override
  void initState() {
    super.initState();
    _initializeRenderers();
  }

  Future<void> _initializeRenderers() async {
    _localRenderer = webrtc.RTCVideoRenderer();
    await _localRenderer!.initialize();
    
    _remoteRenderer = webrtc.RTCVideoRenderer();
    await _remoteRenderer!.initialize();
    
    // Listen for stream updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<CallProvider>();
      _updateLocalStream(provider);
      _updateRemoteStream(provider);
    });
  }

  void _updateLocalStream(CallProvider provider) {
    final localStream = provider.getLocalStream();
    if (localStream != null && _localRenderer != null) {
      _localRenderer!.srcObject = localStream;
    }
  }

  void _updateRemoteStream(CallProvider provider) {
    final remoteStream = provider.getRemoteStream();
    if (remoteStream != null && _remoteRenderer != null) {
      _remoteRenderer!.srcObject = remoteStream;
    }
  }

  @override
  void dispose() {
    _localRenderer?.dispose();
    _remoteRenderer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CallProvider>(
      builder: (context, provider, child) {
        // Update renderers when streams change
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateLocalStream(provider);
          _updateRemoteStream(provider);
        });
        
        final state = provider.state;
        
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.grey.shade900,
                  Colors.grey.shade800,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top bar with room info and back button
                  _buildTopBar(context, state),
                  
                  // Main content area
                  Expanded(
                    child: _buildMainContent(context, provider, state),
                  ),
                  
                  // Call controls at the bottom
                  _buildCallControls(context, provider, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, CallState state) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Back button
          IconButton(
            onPressed: () => _confirmLeave(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            padding: const EdgeInsets.all(8),
          ),
          const SizedBox(width: 8),
          
          // Room info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Room: ${state.roomId ?? "Unknown"}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _getStatusText(state),
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          
          // Connection indicator
          _buildConnectionIndicator(state),
        ],
      ),
    );
  }

  Widget _buildConnectionIndicator(CallState state) {
    IconData icon;
    Color color;
    
    switch (state.connectionStatus) {
      case ConnectionStatus.connected:
      case ConnectionStatus.inCall:
        icon = Icons.wifi;
        color = Colors.green;
        break;
      case ConnectionStatus.connecting:
        icon = Icons.wifi_find;
        color = Colors.orange;
        break;
      case ConnectionStatus.disconnected:
        icon = Icons.wifi_off;
        color = Colors.red;
    }
    
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildMainContent(BuildContext context, CallProvider provider, CallState state) {
    // Show different layouts based on call state
    if (state.isCallActive || state.hasRemoteVideo) {
      return _buildVideoCallLayout(context, provider, state);
    } else if (state.isIncomingCall) {
      return _buildIncomingCallLayout(context, provider, state);
    } else {
      return _buildWaitingLayout(context, state);
    }
  }

  Widget _buildVideoCallLayout(BuildContext context, CallProvider provider, CallState state) {
    return Stack(
      children: [
        // Remote video (full screen)
        Center(
          child: _buildRemoteVideo(provider),
        ),
        
        // Local video (picture-in-picture)
        Positioned(
          top: 80,
          right: 16,
          child: _buildLocalVideoThumbnail(provider),
        ),
        
        // Caller/Callee label
        Positioned(
          bottom: 140,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                state.userPosition == UserPosition.caller ? 'Callee' : 'Caller',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingCallLayout(BuildContext context, CallProvider provider, CallState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated calling icon
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.phone_in_talk_rounded,
              size: 100,
              color: Colors.green.shade400,
            ),
          ),
          const SizedBox(height: 32),
          
          // Incoming call text
          const Text(
            'Incoming Call',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Text(
            'Room: ${state.roomId}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 48),
          
          // Answer button
          ElevatedButton(
            onPressed: () => provider.answerCall(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              elevation: 4,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.call, size: 28),
                SizedBox(width: 12),
                Text(
                  'Answer',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingLayout(BuildContext context, CallState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Waiting icon
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              state.userPosition == UserPosition.caller
                  ? Icons.hourglass_empty_rounded
                  : Icons.people_outline_rounded,
              size: 80,
              color: Colors.blue.shade400,
            ),
          ),
          const SizedBox(height: 32),
          
          // Status text
          Text(
            state.statusMessage ?? 'Waiting...',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
            ),
            textAlign: TextAlign.center,
          ),
          
          if (state.userPosition == UserPosition.caller) ...[
            const SizedBox(height: 16),
            Text(
              'Waiting for someone to join...',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteVideo(CallProvider provider) {
    final remoteStream = provider.getRemoteStream();
    
    if (remoteStream == null || _remoteRenderer == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person_outline,
                size: 100,
                color: Colors.white54,
              ),
              const SizedBox(height: 16),
              Text(
                'Waiting for remote video...',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return webrtc.RTCVideoView(
      _remoteRenderer!,
      objectFit: webrtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  Widget _buildLocalVideoThumbnail(CallProvider provider) {
    final localStream = provider.getLocalStream();
    
    return Container(
      width: 120,
      height: 160,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white70, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: localStream != null && _localRenderer != null
            ? webrtc.RTCVideoView(
                _localRenderer!,
                objectFit: webrtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                mirror: true,
              )
            : Center(
                child: Icon(
                  Icons.videocam_off,
                  color: Colors.white54,
                ),
              ),
      ),
    );
  }

  Widget _buildCallControls(BuildContext context, CallProvider provider, CallState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status message
          if (state.statusMessage != null && state.statusMessage!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                state.statusMessage!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          
          // Control buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Video toggle
              _buildControlButton(
                icon: state.isVideoEnabled ? Icons.videocam : Icons.videocam_off,
                label: state.isVideoEnabled ? 'Camera' : 'Off',
                color: state.isVideoEnabled ? Colors.blue : Colors.red,
                onPressed: state.isCallActive ? () => provider.toggleVideo() : null,
                isLarge: false,
              ),
              
              // Audio toggle
              _buildControlButton(
                icon: state.isAudioEnabled ? Icons.mic : Icons.mic_off,
                label: state.isAudioEnabled ? 'Mic' : 'Mute',
                color: state.isAudioEnabled ? Colors.blue : Colors.red,
                onPressed: state.isCallActive ? () => provider.toggleAudio() : null,
                isLarge: false,
              ),
              
              // Start/End call button
              if (state.canStartCall && state.userPosition == UserPosition.caller)
                _buildControlButton(
                  icon: Icons.call,
                  label: 'Start',
                  color: Colors.green,
                  onPressed: () => provider.startCall(),
                  isLarge: true,
                )
              else if (state.canAnswerCall)
                _buildControlButton(
                  icon: Icons.call,
                  label: 'Answer',
                  color: Colors.green,
                  onPressed: () => provider.answerCall(),
                  isLarge: true,
                )
              else if (state.isCallActive || state.isIncomingCall)
                _buildControlButton(
                  icon: Icons.call_end,
                  label: 'End',
                  color: Colors.red,
                  onPressed: () => provider.endCall(),
                  isLarge: true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onPressed,
    required bool isLarge,
  }) {
    final size = isLarge ? 72.0 : 56.0;
    final iconSize = isLarge ? 32.0 : 24.0;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon, size: iconSize, color: Colors.white),
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: isLarge ? 14 : 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _confirmLeave(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Call'),
        content: const Text('Are you sure you want to leave this call?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<CallProvider>().leaveRoom();
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to home
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  String _getStatusText(CallState state) {
    switch (state.connectionStatus) {
      case ConnectionStatus.inCall:
        return 'In Call';
      case ConnectionStatus.connected:
        return 'Connected';
      case ConnectionStatus.connecting:
        return 'Connecting...';
      case ConnectionStatus.disconnected:
        return 'Disconnected';
    }
  }
}
