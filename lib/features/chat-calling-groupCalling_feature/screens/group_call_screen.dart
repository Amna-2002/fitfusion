import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Group Call Screen
class GroupCallScreen extends StatefulWidget {
  final String callId;
  final bool isVideo;

  const GroupCallScreen({
    super.key,
    required this.callId,
    required this.isVideo,
  });

  @override
  _GroupCallScreenState createState() => _GroupCallScreenState();
}

class _GroupCallScreenState extends State<GroupCallScreen> {
  late RtcEngine _engine;
  bool _isJoined = false;
  bool _isMuted = false;
  bool _isCameraOn = true;
  bool _isSpeakerOn = true;
  String? _channelId;
  final List<int> _remoteUids = [];
  bool _isLoading = true;
  String _errorMessage = '';
  bool _isEnding = false; // Flag to prevent multiple call end attempts

  @override
  void initState() {
    super.initState();
    _initializeCall();
  }

  Future<void> _initializeCall() async {
    try {
      // First get call details to ensure we have the channel ID
      final callDoc = await FirebaseFirestore.instance
          .collection('calls')
          .doc(widget.callId)
          .get();
      
      if (!callDoc.exists) {
        setState(() {
          _errorMessage = 'Call not found';
          _isLoading = false;
        });
        return;
      }

      final callData = callDoc.data();
      _channelId = callData?['channelId'];
      
      if (_channelId == null || _channelId!.isEmpty) {
        setState(() {
          _errorMessage = 'Invalid channel ID';
          _isLoading = false;
        });
        return;
      }

      await _initializeAgora();
      _listenCallStatus();
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to initialize call: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeAgora() async {
    // Request permissions
    final status = await [Permission.microphone, Permission.camera].request();
    if (status[Permission.microphone]!.isDenied || 
        (widget.isVideo && status[Permission.camera]!.isDenied)) {
      setState(() {
        _errorMessage = 'Microphone or camera permission denied';
      });
      return;
    }

    // Initialize Agora Engine
    _engine = createAgoraRtcEngine();
    await _engine.initialize(
      RtcEngineContext(
        appId: dotenv.env['AGORA_APP_ID'] ?? '',
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          setState(() {
            _isJoined = true;
          });
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          setState(() {
            _remoteUids.add(remoteUid);
          });
        },
        onUserOffline: (
          RtcConnection connection,
          int remoteUid,
          UserOfflineReasonType reason,
        ) {
          setState(() {
            _remoteUids.remove(remoteUid);
          });
        },
        onError: (errorCode, errorMessage) {
          if (mounted) {
            setState(() {
              _errorMessage = 'Agora error: $errorMessage';
            });
          }
        },
      ),
    );

    // Configure video if needed
    if (widget.isVideo) {
      await _engine.enableVideo();
      await _engine.startPreview();
    }

    // Join the channel
    try {
      await _engine.joinChannel(
        token: '', // Use Agora token server for production
        channelId: _channelId!,
        uid: int.parse(
          FirebaseAuth.instance.currentUser!.uid.hashCode.toString().substring(0, 9),
        ),
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to join channel: $e';
      });
    }
  }

  void _listenCallStatus() {
    Provider.of<CallService>(
      context,
      listen: false,
    ).getCallStatus(widget.callId).listen((call) {
      if (!mounted) return;
      
      if (call == null ||
          call.status == CallStatus.ended ||
          call.status == CallStatus.declined) {
        _endCall();
      }
    });
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    _engine.muteLocalAudioStream(_isMuted);
  }

  void _toggleCamera() {
    setState(() {
      _isCameraOn = !_isCameraOn;
    });
    _engine.muteLocalVideoStream(!_isCameraOn);
  }

  void _toggleSpeaker() {
    setState(() {
      _isSpeakerOn = !_isSpeakerOn;
    });
    _engine.setEnableSpeakerphone(_isSpeakerOn);
  }

  void _endCall() async {
    // Prevent multiple call end attempts
    if (_isEnding) return;
    
    setState(() {
      _isEnding = true;
    });
    
    try {
      // First try to update the call status in Firebase
      if (mounted) {
        await Provider.of<CallService>(context, listen: false).updateCallStatus(
          widget.callId,
          CallStatus.ended,
          endTime: DateTime.now(),
        );
      }
      
      // Then leave the Agora channel
      await _engine.leaveChannel();
    } catch (e) {
      debugPrint('Error ending call: $e');
    } finally {
      // Always navigate back, even if there was an error
      if (mounted) {
        // Use a slight delay to ensure resources are released
        Future.delayed(const Duration(milliseconds: 300), () {
          Navigator.of(context).pop();
        });
      }
    }
  }

  @override
  void dispose() {
    try {
      // Only attempt to leave channel and release engine if not already ending
      if (!_isEnding) {
        _engine.leaveChannel();
      }
      _engine.release();
    } catch (e) {
      // Handle silently
      debugPrint('Error in dispose: $e');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text(
                'Connecting to call...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 60),
                const SizedBox(height: 16),
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text('Return to chat'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Call status bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                color: Colors.black.withOpacity(0.6),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _isJoined ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isJoined ? 'Connected' : 'Connecting...',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const Spacer(),
                    Text(
                      'Participants: ${_remoteUids.length + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            
            // Video grid
            if (widget.isVideo)
              _buildVideoGrid()
            else
              _buildAudioCallView(),

            // Call controls
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      onPressed: _toggleMute,
                      icon: _isMuted ? Icons.mic_off : Icons.mic,
                      label: _isMuted ? 'Unmute' : 'Mute',
                      color: _isMuted ? Colors.red : Colors.white,
                    ),
                    if (widget.isVideo)
                      _buildControlButton(
                        onPressed: _toggleCamera,
                        icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
                        label: _isCameraOn ? 'Camera Off' : 'Camera On',
                        color: _isCameraOn ? Colors.white : Colors.red,
                      ),
                    _buildControlButton(
                      onPressed: _toggleSpeaker,
                      icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                      label: _isSpeakerOn ? 'Speaker' : 'Earpiece',
                      color: _isSpeakerOn ? Colors.white : Colors.white54,
                    ),
                    _buildControlButton(
                      onPressed: _isEnding ? null : _endCall,
                      icon: Icons.call_end,
                      label: _isEnding ? 'Ending...' : 'End',
                      color: Colors.red,
                      backgroundColor: Colors.red.withOpacity(0.2),
                    ),
                  ],
                ),
              ),
            ),
            
            // Show loading overlay when ending call
            if (_isEnding)
              Container(
                color: Colors.black.withOpacity(0.7),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Ending call...',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoGrid() {
    if (_remoteUids.isEmpty) {
      // Only local video
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.6,
            child: _isCameraOn
                ? AgoraVideoView(
                    controller: VideoViewController(
                      rtcEngine: _engine,
                      canvas: const VideoCanvas(uid: 0),
                    ),
                  )
                : Container(
                    color: Colors.grey[800],
                    child: const Center(
                      child: Icon(Icons.videocam_off, size: 40, color: Colors.white),
                    ),
                  ),
          ),
        ),
      );
    }

    return Column(
      children: [
        // Remote videos grid
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 60, bottom: 80),
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _remoteUids.length > 3 ? 2 : 1,
                childAspectRatio: 0.75,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _remoteUids.length,
              itemBuilder: (context, index) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: _engine,
                      canvas: VideoCanvas(uid: _remoteUids[index]),
                      connection: RtcConnection(channelId: _channelId!),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Local view - small overlay
        if (_isCameraOn)
          Positioned(
            right: 16,
            bottom: 100,
            child: Container(
              width: 120,
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: _engine,
                    canvas: const VideoCanvas(uid: 0),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAudioCallView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.phone_in_talk,
            size: 80,
            color: Colors.green,
          ),
          const SizedBox(height: 24),
          const Text(
            'Group Audio Call',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${_remoteUids.length + 1} participants',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 48),
          if (_remoteUids.isNotEmpty)
            Column(
              children: [
                Text(
                  'Connected Users',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: List.generate(
                    _remoteUids.length,
                    (index) => CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.blue,
                      child: Text(
                        'U${index + 1}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color color,
    Color? backgroundColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: backgroundColor ?? Colors.black45,
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: color),
            iconSize: 28,
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }
}