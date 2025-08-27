import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityModel {
  final String id;
  final String name;
  final String description;
  final String creatorId;
  final DateTime createdAt;
  final String photoUrl;
  final List<String> members;
  final List<String> moderators;
  final String category; // e.g., "Fitness", "Nutrition", "Weight Loss"
  final bool isPublic;
  final int memberCount;
  final String lastMessageContent;
  final DateTime lastMessageTime;
  final String lastMessageSenderId;

  CommunityModel({
    required this.id,
    required this.name,
    required this.description,
    required this.creatorId,
    required this.createdAt,
    required this.photoUrl,
    required this.members,
    required this.moderators,
    required this.category,
    required this.isPublic,
    required this.memberCount,
    required this.lastMessageContent,
    required this.lastMessageTime,
    required this.lastMessageSenderId,
  });

  factory CommunityModel.fromMap(Map<String, dynamic> map) {
    return CommunityModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      creatorId: map['creatorId'] ?? '',
      createdAt: _parseDateTime(map['createdAt']),
      photoUrl: map['photoUrl'] ?? 'https://via.placeholder.com/150',
      members: List<String>.from(map['members'] ?? []),
      moderators: List<String>.from(map['moderators'] ?? []),
      category: map['category'] ?? 'General',
      isPublic: map['isPublic'] ?? true,
      memberCount: map['memberCount'] ?? 0,
      lastMessageContent: map['lastMessageContent'] ?? '',
      lastMessageTime: _parseDateTime(map['lastMessageTime']),
      lastMessageSenderId: map['lastMessageSenderId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'creatorId': creatorId,
      'createdAt': createdAt.toIso8601String(),
      'photoUrl': photoUrl,
      'members': members,
      'moderators': moderators,
      'category': category,
      'isPublic': isPublic,
      'memberCount': memberCount,
      'lastMessageContent': lastMessageContent,
      'lastMessageTime': lastMessageTime.toIso8601String(),
      'lastMessageSenderId': lastMessageSenderId,
    };
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }
}
