import 'package:cloud_firestore/cloud_firestore.dart';

class Gym {
  final String id;
  final String ownerId;
  final String name;
  final GeoPoint? location;
  final Map<String, double> membershipPlans;
  final List<String>? trainers;
  final List<String>? members;
  final Timestamp createdAt;
  final String? locationString;
  List<Map<String, dynamic>>? notifications; // Made non-final
  List<Map<String, dynamic>>? classes; // Made non-final
  final Map<String, double>? financials;

  Gym({
    required this.id,
    required this.ownerId,
    required this.name,
    this.location,
    required this.membershipPlans,
    this.trainers,
    this.members,
    required this.createdAt,
    this.locationString,
    this.notifications,
    this.classes,
    this.financials,
  });

  Map<String, dynamic> toMap() {
    return {
      'owner_id': ownerId,
      'name': name,
      'location': location,
      'membership_plans': membershipPlans,
      'trainers': trainers ?? [],
      'members': members ?? [],
      'created_at': createdAt,
      'location_string': locationString,
      'notifications': notifications ?? [],
      'classes': classes ?? [],
      'financials':
          financials ?? {'total_revenue': 0.0, 'pending_payments': 0.0},
    };
  }

  factory Gym.fromMap(Map<String, dynamic> map, String id) {
    return Gym(
      id: id,
      ownerId: map['owner_id'] ?? '',
      name: map['name'] ?? '',
      location: map['location'],
      membershipPlans: Map<String, double>.from(map['membership_plans'] ?? {}),
      trainers: List<String>.from(map['trainers'] ?? []),
      members: List<String>.from(map['members'] ?? []),
      createdAt: map['created_at'] ?? Timestamp.now(),
      locationString: map['location_string'],
      notifications: List<Map<String, dynamic>>.from(
        map['notifications'] ?? [],
      ),
      classes: List<Map<String, dynamic>>.from(map['classes'] ?? []),
      financials: Map<String, double>.from(
        map['financials'] ?? {'total_revenue': 0.0, 'pending_payments': 0.0},
      ),
    );
  }
}
