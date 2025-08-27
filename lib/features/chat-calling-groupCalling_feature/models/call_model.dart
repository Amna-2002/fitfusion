import 'package:cloud_firestore/cloud_firestore.dart';

enum CallType { audio, video }

enum CallStatus { pending, ongoing, declined, missed, ended }

class CallModel {
  final String id;
  final String callerId;
  final List<String> participants;
  final CallType type;
  final CallStatus status;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isGroup;
  final String? channelId; // For Agora RTM/RTC

  CallModel({
    required this.id,
    required this.callerId,
    required this.participants,
    required this.type,
    required this.status,
    required this.startTime,
    this.endTime,
    required this.isGroup,
    this.channelId,
  });

  factory CallModel.fromMap(Map<String, dynamic> map) {
    return CallModel(
      id: map['id'] ?? '',
      callerId: map['callerId'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      type: CallType.values[map['type'] ?? 0],
      status: CallStatus.values[map['status'] ?? 0],
      startTime:
          (map['startTime'] != null)
              ? (map['startTime'] as Timestamp).toDate()
              : DateTime.now(),
      endTime:
          (map['endTime'] != null)
              ? (map['endTime'] as Timestamp).toDate()
              : null,
      isGroup: map['isGroup'] ?? false,
      channelId: map['channelId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'callerId': callerId,
      'participants': participants,
      'type': type.index,
      'status': status.index,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isGroup': isGroup,
      'channelId': channelId,
    };
  }
}
