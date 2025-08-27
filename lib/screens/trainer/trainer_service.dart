import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/diet_plan_model.dart';
import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/services/notification_service.dart';
import 'package:fitfusion/services/user_service.dart';

class TrainerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();
  final UserService _userService = UserService();

  // Get all gyms for trainers to apply to
  Future<List<Map<String, dynamic>>> getAllGyms() async {
    try {
      final snapshot = await _firestore.collection('gyms').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? 'Unknown Gym',
          'ownerId': data['ownerId'] ?? '',
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch gyms: $e');
    }
  }

  // Apply to a gym
  Future<void> applyToGym(String trainerId, String gymId) async {
    try {
      final applicationId = DateTime.now().millisecondsSinceEpoch.toString();
      await _firestore
          .collection('trainer_applications')
          .doc(applicationId)
          .set({
            'trainer_id': trainerId,
            'gym_id': gymId,
            'status': 'pending',
            'applied_at': Timestamp.now(),
          });
      
      // Get trainer details for the notification
      final trainer = await _userService.getUserById(trainerId);
      if (trainer == null) return;
      
      // Get gym details
      final gymDoc = await _firestore.collection('gyms').doc(gymId).get();
      if (!gymDoc.exists) return;
      
      final gymData = gymDoc.data();
      if (gymData == null) return;
      
      final gymName = gymData['name'] ?? 'Unknown Gym';
      final ownerId = gymData['owner_id'];
      
      if (ownerId != null) {
        // Send notification to gym owner
        await _notificationService.createNotification(
          userId: ownerId,
          senderId: trainerId,
          title: 'New Trainer Application',
          message: '${trainer.name} has applied to join ${gymName} as a trainer.',
          type: NotificationType.general,
          additionalData: {
            'applicationId': applicationId,
            'trainerId': trainerId,
            'trainerName': trainer.name,
            'gymId': gymId,
            'gymName': gymName,
          },
        );
      }
    } catch (e) {
      throw Exception('Failed to apply to gym: $e');
    }
  }

  // Get trainer's application status
  Future<List<Map<String, dynamic>>> getTrainerApplications(
    String trainerId,
  ) async {
    try {
      final snapshot =
          await _firestore
              .collection('trainer_applications')
              .where('trainer_id', isEqualTo: trainerId)
              .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'gym_id': data['gym_id'],
          'status': data['status'],
          'appliedAt': (data['applied_at'] as Timestamp).toDate(),
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch applications: $e');
    }
  }

  // Get members assigned to a trainer
  Future<List<Map<String, dynamic>>> getAssignedMembers(
    String trainerId,
  ) async {
    try {
      final snapshot =
          await _firestore
              .collection('assignments')
              .where('trainer_id', isEqualTo: trainerId)
              .get();
      final members = <Map<String, dynamic>>[];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final memberDoc =
            await _firestore.collection('users').doc(data['member_id']).get();
        if (memberDoc.exists) {
          members.add({
            'id': memberDoc.id,
            'name': memberDoc.data()!['name'] ?? 'Unknown Member',
            'gym_id': data['gym_id'],
          });
        }
      }
      return members;
    } catch (e) {
      throw Exception('Failed to fetch assigned members: $e');
    }
  }

  // Get workout plans for a member
  Future<List<WorkoutPlan>> getMemberWorkoutPlans(String memberId) async {
    try {
      final snapshot =
          await _firestore
              .collection('workout_plans')
              .where('userId', isEqualTo: memberId)
              .get();
      return snapshot.docs
          .map((doc) => WorkoutPlan.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch workout plans: $e');
    }
  }

  // Get diet plans for a member
  Future<List<DietPlan>> getMemberDietPlans(String memberId) async {
    try {
      final snapshot =
          await _firestore
              .collection('diet_plans')
              .where('userId', isEqualTo: memberId)
              .get();
      return snapshot.docs
          .map((doc) => DietPlan.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch diet plans: $e');
    }
  }

  // Update workout plan (approve, reject, edit)
  Future<void> updateWorkoutPlan(
    String planId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore.collection('workout_plans').doc(planId).update(updates);
    } catch (e) {
      throw Exception('Failed to update workout plan: $e');
    }
  }

  // Update diet plan (approve, reject, edit)
  Future<void> updateDietPlan(
    String planId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore.collection('diet_plans').doc(planId).update(updates);
    } catch (e) {
      throw Exception('Failed to update diet plan: $e');
    }
  }

  Future<List<WorkoutPlan>> getAssignedMemberWorkoutPlans(
    String trainerId,
  ) async {
    try {
      // Get all assigned member IDs
      final assignmentSnapshot =
          await _firestore
              .collection('assignments')
              .where('trainer_id', isEqualTo: trainerId)
              .get();
      final memberIds =
          assignmentSnapshot.docs
              .map((doc) => doc['member_id'] as String)
              .toList();

      if (memberIds.isEmpty) return [];

      // Fetch workout plans for assigned members
      final planSnapshot =
          await _firestore
              .collection('workout_plans')
              .where('userId', whereIn: memberIds)
              .get();
      return planSnapshot.docs
          .map((doc) => WorkoutPlan.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch workout plans: $e');
    }
  }

  // Get diet plans for assigned members
  Future<List<DietPlan>> getAssignedMemberDietPlans(String trainerId) async {
    try {
      // Get all assigned member IDs
      final assignmentSnapshot =
          await _firestore
              .collection('assignments')
              .where('trainer_id', isEqualTo: trainerId)
              .get();
      final memberIds =
          assignmentSnapshot.docs
              .map((doc) => doc['member_id'] as String)
              .toList();

      if (memberIds.isEmpty) return [];

      // Fetch diet plans for assigned members
      final planSnapshot =
          await _firestore
              .collection('diet_plans')
              .where('userId', whereIn: memberIds)
              .get();
      return planSnapshot.docs
          .map((doc) => DietPlan.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch diet plans: $e');
    }
  }
}
