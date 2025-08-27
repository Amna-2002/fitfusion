import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TrainerOnboardingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> updateTrainerOnboardingData({
    required String specialty,
    required String experienceLevel,
    String? userId,
  }) async {
    try {
      userId ??= _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('No authenticated user found');
      }

      // Fetch existing user data
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found');
      }

      // Create or update OnBoardUserData
      OnBoardUserData updatedOnBoardData = OnBoardUserData(
        specialty: specialty,
        experienceLevel: experienceLevel,
      );

      // Update Firestore with new onboarding data and set hasSeenOnboarding
      await _firestore.collection('users').doc(userId).update({
        'onBoardData': updatedOnBoardData.toMap(),
        'hasSeenOnboarding': true,
      });
    } catch (e) {
      throw Exception('Failed to update trainer onboarding data: $e');
    }
  }

  Future<bool> hasCompletedOnboarding(String? userId) async {
    try {
      userId ??= _auth.currentUser?.uid;
      if (userId == null) {
        return false;
      }

      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return false;
      }

      final data = userDoc.data() as Map<String, dynamic>?;
      if (data == null) return false;

      final onBoardData = data['onBoardData'] as Map<String, dynamic>?;
      final hasSeenOnboarding = data['hasSeenOnboarding'] as bool? ?? false;

      // Check if onBoardData is incomplete (e.g., specialty is missing or empty)
      return hasSeenOnboarding &&
          onBoardData != null &&
          (onBoardData['specialty'] as String?)?.isNotEmpty == true;
    } catch (e) {
      return false;
    }
  }
}
