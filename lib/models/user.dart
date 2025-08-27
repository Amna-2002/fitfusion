import 'package:cloud_firestore/cloud_firestore.dart';
import 'onboard_userData.dart';

enum UserRole { member, trainer, admin }

enum AccountStatus { active, inactive }

class UserModel {
  final String id;
  final String username;
  final String email;
  final UserRole role;
  final String name;
  final DateTime registrationDate;
  final AccountStatus status;
  final String photoUrl;
  final String fcmToken;
  final bool isOnline;
  final DateTime? lastSeen;
  final OnBoardUserData? onBoardData;
  final bool hasSeenOnboarding;
  final String? gymId;
  final bool emailVerified;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    required this.name,
    required this.registrationDate,
    required this.status,
    this.photoUrl = 'https://via.placeholder.com/150',
    this.fcmToken = '',
    this.isOnline = false,
    this.lastSeen,
    this.onBoardData,
    this.hasSeenOnboarding = false,
    this.gymId,
    this.emailVerified = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> json, String id) {
    if (json['username'] == null || json['username'] is! String) {
      throw Exception('Invalid user data: username is missing or not a string');
    }
    if (json['email'] == null || json['email'] is! String) {
      throw Exception('Invalid user data: email is missing or not a string');
    }
    if (json['name'] == null || json['name'] is! String) {
      throw Exception('Invalid user data: name is missing or not a string');
    }

    OnBoardUserData? onBoardData;
    if (json['onBoardData'] != null) {
      onBoardData = OnBoardUserData.fromMap(json['onBoardData']);
    } else {
      onBoardData = OnBoardUserData();
    }

    return UserModel(
      id: id,
      username: json['username'] as String,
      email: json['email'] as String,
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == (json['role'] ?? 'member'),
        orElse: () => UserRole.member,
      ),
      name: json['name'] as String,
      registrationDate:
          json['registrationDate'] != null
              ? DateTime.parse(json['registrationDate'] as String)
              : DateTime.now(),
      status: AccountStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (json['status'] ?? 'active'),
        orElse: () => AccountStatus.active,
      ),
      photoUrl:
          json['photoUrl'] as String? ?? 'https://via.placeholder.com/150',
      fcmToken: json['fcmToken'] as String? ?? '',
      isOnline: json['isOnline'] as bool? ?? false,
      lastSeen:
          json['lastSeen'] != null
              ? (json['lastSeen'] is Timestamp
                  ? (json['lastSeen'] as Timestamp).toDate()
                  : DateTime.parse(json['lastSeen'] as String))
              : null,
      onBoardData: onBoardData,
      hasSeenOnboarding: json['hasSeenOnboarding'] as bool? ?? false,
      gymId: json['gym_id'] as String?,
      emailVerified: json['emailVerified'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'role': role.toString().split('.').last,
      'name': name,
      'registrationDate': registrationDate.toIso8601String(),
      'status': status.toString().split('.').last,
      'photoUrl': photoUrl,
      'fcmToken': fcmToken,
      'isOnline': isOnline,
      'lastSeen': lastSeen?.toIso8601String(),
      'onBoardData': onBoardData?.toMap(),
      'hasSeenOnboarding': hasSeenOnboarding,
      'gym_id': gymId,
      'emailVerified': emailVerified,
    };
  }

  UserModel copyWith({
    String? id,
    String? username,
    String? email,
    UserRole? role,
    String? name,
    DateTime? registrationDate,
    AccountStatus? status,
    String? photoUrl,
    String? fcmToken,
    bool? isOnline,
    DateTime? lastSeen,
    OnBoardUserData? onBoardData,
    bool? hasSeenOnboarding,
    String? gymId,
    bool? emailVerified,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      name: name ?? this.name,
      registrationDate: registrationDate ?? this.registrationDate,
      status: status ?? this.status,
      photoUrl: photoUrl ?? this.photoUrl,
      fcmToken: fcmToken ?? this.fcmToken,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      onBoardData: onBoardData ?? this.onBoardData,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      gymId: gymId ?? this.gymId,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }
}
