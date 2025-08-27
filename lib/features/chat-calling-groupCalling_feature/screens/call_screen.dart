import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:fitfusion/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

class CallScreen extends StatefulWidget {
  final String callId;
  final UserModel? otherUser;
  final bool isVideo;

  const CallScreen({
    super.key,
    required this.callId,
    this.otherUser,
    required this.isVideo,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  RtcEngine? _engine;
  bool _isJoined = false;
  bool _isMuted = false;
  bool _isCameraOn = true;
  String? _channelId;
  bool _isEnding = false;
  int? _remoteUid;

  @override
  void initState() {
    super.initState();
    _initializeAgora();
    _listenCallStatus();
  }

  Future<void> _initializeAgora() async {
    try {
      // Request permissions
      final status = await [Permission.microphone, Permission.camera].request();
      
      if (status[Permission.microphone] != PermissionStatus.granted ||
          (widget.isVideo && status[Permission.camera] != PermissionStatus.granted)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissions are required for this call')),
        );
        _endCall();
        return;
      }
      
      // Initialize Agora engine
      _engine = createAgoraRtcEngine();
      await _engine!.initialize(
        RtcEngineContext(
          appId: dotenv.env['AGORA_APP_ID']!,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      _engine!.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            if (mounted) {
              setState(() {
                _isJoined = true;
              });
            }
          },
          onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
            if (mounted) {
              setState(() {
                _remoteUid = remoteUid;
              });
            }
          },
          onUserOffline: (
            RtcConnection connection,
            int remoteUid,
            UserOfflineReasonType reason,
          ) {
            if (mounted) {
              setState(() {
                _remoteUid = null;
              });
              // Don't automatically end call when user leaves - let the user decide
            }
          },
          onError: (ErrorCodeType err, String msg) {
            debugPrint("Agora error: $err, $msg");
          },
        ),
      );

      // Get channel ID from Firestore
      final callDoc = await FirebaseFirestore.instance
          .collection('calls')
          .doc(widget.callId)
          .get();
          
      if (!callDoc.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Call no longer exists')),
          );
          Navigator.pop(context);
        }
        return;
      }
      
      _channelId = callDoc.data()!['channelId'];
      if (_channelId == null || _channelId!.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid call information')),
          );
          Navigator.pop(context);
        }
        return;
      }

      // Set video configuration if it's a video call
      if (widget.isVideo) {
        await _engine!.enableVideo();
        await _engine!.setVideoEncoderConfiguration(
          const VideoEncoderConfiguration(
            dimensions: VideoDimensions(width: 640, height: 360),
            frameRate: 15,
            bitrate: 800,
          ),
        );
      } else {
        await _engine!.disableVideo();
      }

      // Join the channel
      await _engine!.joinChannel(
        token: '', // Use Agora token server for production
        channelId: _channelId!,
        uid: int.parse(
          FirebaseAuth.instance.currentUser!.uid.hashCode.toString().substring(0, 9),
        ),
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
    } catch (e) {
      debugPrint("Error initializing Agora: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to initialize call: $e')),
        );
        Navigator.pop(context);
      }
    }
  }

  void _listenCallStatus() {
    Provider.of<CallService>(context, listen: false)
        .getCallStatus(widget.callId)
        .listen((call) {
      if (mounted && !_isEnding && 
          (call == null || 
           call.status == CallStatus.ended || 
           call.status == CallStatus.declined)) {
        _handleCallEnded();
      }
    });
  }

  void _handleCallEnded() {
    if (!mounted || _isEnding) return;
    
    setState(() {
      _isEnding = true;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Call ended')),
    );
    
    _cleanupAndNavigateBack();
  }

  Future<void> _endCall() async {
    if (!mounted || _isEnding) return;
    
    setState(() {
      _isEnding = true;
    });
    
    try {
      await Provider.of<CallService>(context, listen: false).updateCallStatus(
        widget.callId,
        CallStatus.ended,
        endTime: DateTime.now(),
      );
      
      _cleanupAndNavigateBack();
    } catch (e) {
      debugPrint("Error ending call: $e");
      if (mounted) {
        setState(() {
          _isEnding = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to end call: $e')),
        );
      }
    }
  }

  Future<void> _cleanupAndNavigateBack() async {
    try {
      if (_engine != null) {
        await _engine!.leaveChannel();
      }
    } catch (e) {
      debugPrint("Error leaving channel: $e");
    } finally {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void dispose() {
    try {
      if (_engine != null) {
        _engine!.leaveChannel();
        _engine!.release();
      }
    } catch (e) {
      debugPrint("Error disposing Agora engine: $e");
    }
    super.dispose();
  }

  Widget _buildCallUI() {
    return Stack(
      children: [
        // Background
        Container(
          color: Colors.black87,
        ),
        
        // Remote video (if available and it's a video call)
        if (widget.isVideo && _isJoined && _remoteUid != null)
          Center(
            child: AgoraVideoView(
              controller: VideoViewController.remote(
                rtcEngine: _engine!,
                canvas: VideoCanvas(uid: _remoteUid),
                connection: RtcConnection(channelId: _channelId!),
              ),
            ),
          )
        else
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.otherUser != null) ...[
                  CircleAvatar(
                    radius: 60,
                    backgroundImage: widget.otherUser!.photoUrl.isNotEmpty
                        ? NetworkImage(widget.otherUser!.photoUrl)
                        : null,
                    backgroundColor: Colors.grey[300],
                    child: widget.otherUser!.photoUrl.isEmpty
                        ? Text(
                            widget.otherUser!.name[0].toUpperCase(),
                            style: const TextStyle(fontSize: 40),
                          )
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.otherUser!.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ] else ...[
                  const CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.person, size: 60, color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Unknown User",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  _remoteUid != null 
                      ? "Connected" 
                      : (_isJoined ? "Waiting for other user..." : "Connecting..."),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),

        // Local video preview (if it's a video call)
        if (widget.isVideo && _isJoined)
          Positioned(
            top: 40,
            right: 20,
            child: Container(
              width: 120,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              clipBehavior: Clip.hardEdge,
              child: _isCameraOn
                  ? AgoraVideoView(
                      controller: VideoViewController(
                        rtcEngine: _engine!,
                        canvas: const VideoCanvas(uid: 0),
                      ),
                    )
                  : Container(
                      color: Colors.grey[800],
                      child: const Center(
                        child: Icon(
                          Icons.videocam_off,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
            ),
          ),

        // Call controls
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildControlButton(
                onPressed: () {
                  setState(() {
                    _isMuted = !_isMuted;
                  });
                  _engine?.muteLocalAudioStream(_isMuted);
                },
                icon: _isMuted ? Icons.mic_off : Icons.mic,
                backgroundColor: _isMuted ? Colors.white30 : Colors.white,
                iconColor: _isMuted ? Colors.white : Colors.black,
                tooltip: _isMuted ? 'Unmute' : 'Mute',
              ),
              const SizedBox(width: 20),
              _buildControlButton(
                onPressed: _endCall,
                icon: Icons.call_end,
                backgroundColor: Colors.red,
                iconColor: Colors.white,
                tooltip: 'End Call',
                size: 70,
              ),
              const SizedBox(width: 20),
              if (widget.isVideo)
                _buildControlButton(
                  onPressed: () {
                    setState(() {
                      _isCameraOn = !_isCameraOn;
                    });
                    _engine?.muteLocalVideoStream(!_isCameraOn);
                  },
                  icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
                  backgroundColor: _isCameraOn ? Colors.white : Colors.white30,
                  iconColor: _isCameraOn ? Colors.black : Colors.white,
                  tooltip: _isCameraOn ? 'Turn Camera Off' : 'Turn Camera On',
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required VoidCallback onPressed,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    String? tooltip,
    double size = 60,
  }) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isEnding ? null : onPressed,
            borderRadius: BorderRadius.circular(size / 2),
            child: Ink(
              decoration: BoxDecoration(
                color: _isEnding ? Colors.grey : backgroundColor,
                shape: BoxShape.circle,
              ),
              width: size,
              height: size,
              child: Icon(
                icon,
                color: iconColor,
                size: size * 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (!_isEnding) {
          _endCall();
        }
        return false; // Prevent back navigation until call is properly ended
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _endCall,
          ),
          title: Text(
            widget.isVideo ? "Video Call" : "Voice Call",
            style: const TextStyle(color: Colors.white),
          ),
        ),
        body: _isEnding
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      "Ending call...",
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              )
            : _buildCallUI(),
      ),
    );
  }
}