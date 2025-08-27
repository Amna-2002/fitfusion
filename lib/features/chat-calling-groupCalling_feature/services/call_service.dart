import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/services/notification_service.dart' as notif_service;
import 'package:fitfusion/services/user_service.dart';
import 'package:uuid/uuid.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();
  final notif_service.NotificationService _notificationService = notif_service.NotificationService();

  // Start a new call
  Future<String> startCall(List<String> participantIds, CallType type) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      
      // Make sure the caller is in the participant list
      if (!participantIds.contains(currentUserId)) {
        participantIds.add(currentUserId);
      }
      
      final callId = const Uuid().v4();
      final channelId = const Uuid().v4();
      final call = CallModel(
        id: callId,
        callerId: currentUserId,
        participants: participantIds,
        type: type,
        status: CallStatus.pending,
        startTime: DateTime.now(),
        isGroup: participantIds.length > 2,
        channelId: channelId,
      );

      await _firestore.collection('calls').doc(callId).set(call.toMap());
      
      // Get caller details for notification
      final caller = await _userService.getUserById(currentUserId);
      if (caller != null) {
        // Send notifications to all participants except the caller
        for (String participantId in participantIds) {
          if (participantId != currentUserId) {
            // Create notification for incoming call
            final callTypeStr = type == CallType.audio ? 'audio' : 'video';
            final isGroup = participantIds.length > 2;
            final callTitle = isGroup ? 'Incoming group ${callTypeStr} call' : 'Incoming ${callTypeStr} call';
            
            await _notificationService.createNotification(
              userId: participantId,
              senderId: currentUserId,
              title: callTitle,
              message: isGroup ? '${caller.name} is calling the group' : '${caller.name} is calling you',
              type: notif_service.NotificationType.general,
              additionalData: {
                'callId': callId,
                'channelId': channelId,
                'callerId': currentUserId,
                'callerName': caller.name,
                'isGroup': isGroup,
                'callType': type.index,
              },
              // Set high priority for call notifications
              triggerLocalNotification: true,
            );
          }
        }
      }
      
      return callId;
    } catch (e) {
      throw Exception('Failed to start call: $e');
    }
  }

  // Update call status
  Future<void> updateCallStatus(
    String callId,
    CallStatus status, {
    DateTime? endTime,
  }) async {
    try {
      final updateData = {
        'status': status.index,
        if (endTime != null) 'endTime': Timestamp.fromDate(endTime),
      };
      await _firestore.collection('calls').doc(callId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update call status: $e');
    }
  }

  // Stream for call status
  Stream<CallModel?> getCallStatus(String callId) {
    return _firestore
        .collection('calls')
        .doc(callId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.exists ? CallModel.fromMap(snapshot.data()!) : null,
        );
  }

  
}