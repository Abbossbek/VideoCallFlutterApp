import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../config/app_config.dart';
import '../models/call_state.dart';

/// SignalR service for real-time communication with the backend
class SignalRService {
  HubConnection? _connection;
  final _connectionStateController = StreamController<ConnectionStatus>.broadcast();
  
  /// Stream of connection status changes
  Stream<ConnectionStatus> get connectionStateStream => _connectionStateController.stream;
  
  /// Event controllers for call events
  final _joinedRoomController = StreamController<Map<String, dynamic>>.broadcast();
  final _userJoinedController = StreamController<String>.broadcast();
  final _receiveCallController = StreamController<Map<String, dynamic>>.broadcast();
  final _callAnsweredController = StreamController<Map<String, dynamic>>.broadcast();
  final _iceCandidateController = StreamController<Map<String, dynamic>>.broadcast();
  final _callEndedController = StreamController<String>.broadcast();
  final _userLeftController = StreamController<String>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  
  /// Streams for call events
  Stream<Map<String, dynamic>> get joinedRoomStream => _joinedRoomController.stream;
  Stream<String> get userJoinedStream => _userJoinedController.stream;
  Stream<Map<String, dynamic>> get receiveCallStream => _receiveCallController.stream;
  Stream<Map<String, dynamic>> get callAnsweredStream => _callAnsweredController.stream;
  Stream<Map<String, dynamic>> get iceCandidateStream => _iceCandidateController.stream;
  Stream<String> get callEndedStream => _callEndedController.stream;
  Stream<String> get userLeftStream => _userLeftController.stream;
  Stream<String> get errorStream => _errorController.stream;
  
  /// Check if connected
  bool get isConnected => _connection != null;
  
  /// Connect to SignalR hub
  Future<bool> connect() async {
    try {
      debugPrint('Connecting to SignalR at ${AppConfig.signalRUrl}');
      
      _connection = HubConnectionBuilder()
          .withUrl(AppConfig.signalRUrl)
          .build();
      
      // Set up event handlers
      _setupEventHandlers();
      
      // Start connection
      await _connection!.start();
      debugPrint('SignalR connected successfully');
      
      _connectionStateController.add(ConnectionStatus.connected);
      return true;
    } catch (e) {
      debugPrint('SignalR connection failed: $e');
      _connectionStateController.add(ConnectionStatus.disconnected);
      _errorController.add('Failed to connect to server: $e');
      return false;
    }
  }
  
  /// Set up SignalR event handlers
  void _setupEventHandlers() {
    if (_connection == null) return;
    
    // Joined room successfully
    _connection!.on('JoinedRoom', (args) {
      debugPrint('JoinedRoom event: $args');
      if (args != null && args.length >= 2) {
        _joinedRoomController.add({
          'roomId': args[0],
          'position': args[1],
        });
      }
    });
    
    // Another user joined the room
    _connection!.on('UserJoined', (args) {
      debugPrint('UserJoined event: $args');
      if (args != null && args.isNotEmpty) {
        _userJoinedController.add(args[0].toString());
      }
    });
    
    // Room is full
    _connection!.on('RoomFull', (args) {
      debugPrint('RoomFull event');
      _errorController.add('This room is already full. Please try a different room.');
    });
    
    // Failed to join room
    _connection!.on('JoinFailed', (args) {
      debugPrint('JoinFailed event: $args');
      if (args != null && args.isNotEmpty) {
        _errorController.add(args[0].toString());
      }
    });
    
    // Received incoming call
    _connection!.on('ReceiveCall', (args) {
      debugPrint('ReceiveCall event: $args');
      if (args != null && args.length >= 2) {
        _receiveCallController.add({
          'callerId': args[0],
          'offer': args[1],
        });
      }
    });
    
    // Call was answered
    _connection!.on('CallAnswered', (args) {
      debugPrint('CallAnswered event: $args');
      if (args != null && args.length >= 2) {
        _callAnsweredController.add({
          'calleeId': args[0],
          'answer': args[1],
        });
      }
    });
    
    // Received ICE candidate
    _connection!.on('ReceiveIceCandidate', (args) {
      debugPrint('ReceiveIceCandidate event');
      if (args != null && args.length >= 2) {
        _iceCandidateController.add({
          'senderId': args[0],
          'candidate': args[1],
        });
      }
    });
    
    // Call ended by other party
    _connection!.on('CallEnded', (args) {
      debugPrint('CallEnded event: $args');
      if (args != null && args.isNotEmpty) {
        _callEndedController.add(args[0].toString());
      }
    });
    
    // User left the room
    _connection!.on('UserLeft', (args) {
      debugPrint('UserLeft event: $args');
      if (args != null && args.isNotEmpty) {
        _userLeftController.add(args[0].toString());
      }
    });
    
    // Connection closed - handled by reconnection logic
  }
  
  /// Join a video call room
  Future<void> joinRoom(String roomId) async {
    if (!isConnected) {
      throw Exception('Not connected to server');
    }
    
    try {
      debugPrint('Joining room: $roomId');
      await _connection!.invoke('JoinRoom', args: [roomId]);
    } catch (e) {
      debugPrint('Error joining room: $e');
      rethrow;
    }
  }
  
  /// Leave the current room
  Future<void> leaveRoom(String roomId) async {
    if (!isConnected) return;
    
    try {
      debugPrint('Leaving room: $roomId');
      await _connection!.invoke('LeaveRoom', args: [roomId]);
    } catch (e) {
      debugPrint('Error leaving room: $e');
    }
  }
  
  /// Initiate a call (caller side)
  Future<void> initiateCall(String roomId, Map<String, dynamic> offer) async {
    if (!isConnected) {
      throw Exception('Not connected to server');
    }
    
    try {
      debugPrint('Initiating call in room: $roomId');
      await _connection!.invoke('InitiateCall', args: [roomId, offer]);
    } catch (e) {
      debugPrint('Error initiating call: $e');
      rethrow;
    }
  }
  
  /// Answer a call (callee side)
  Future<void> answerCall(String roomId, Map<String, dynamic> answer) async {
    if (!isConnected) {
      throw Exception('Not connected to server');
    }
    
    try {
      debugPrint('Answering call in room: $roomId');
      await _connection!.invoke('AnswerCall', args: [roomId, answer]);
    } catch (e) {
      debugPrint('Error answering call: $e');
      rethrow;
    }
  }
  
  /// Send ICE candidate
  Future<void> sendIceCandidate(String roomId, Map<String, dynamic> candidate) async {
    if (!isConnected) return;
    
    try {
      await _connection!.invoke('SendIceCandidate', args: [roomId, candidate]);
    } catch (e) {
      debugPrint('Error sending ICE candidate: $e');
    }
  }
  
  /// End the current call
  Future<void> endCall(String roomId) async {
    if (!isConnected) return;
    
    try {
      debugPrint('Ending call in room: $roomId');
      await _connection!.invoke('EndCall', args: [roomId]);
    } catch (e) {
      debugPrint('Error ending call: $e');
    }
  }
  
  /// Disconnect from SignalR
  Future<void> disconnect() async {
    try {
      if (_connection != null) {
        await _connection!.stop();
        _connection = null;
        debugPrint('SignalR disconnected');
      }
      _connectionStateController.add(ConnectionStatus.disconnected);
    } catch (e) {
      debugPrint('Error disconnecting: $e');
    }
  }
  
  /// Dispose resources
  void dispose() {
    _connectionStateController.close();
    _joinedRoomController.close();
    _userJoinedController.close();
    _receiveCallController.close();
    _callAnsweredController.close();
    _iceCandidateController.close();
    _callEndedController.close();
    _userLeftController.close();
    _errorController.close();
    disconnect();
  }
}
