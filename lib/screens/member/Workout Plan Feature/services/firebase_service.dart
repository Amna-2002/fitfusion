import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/diet_plan_model.dart';
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/models/user_preferences.dart';
import 'package:fitfusion/models/workout_plan.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // Save onBoardUserData to Firestore
  Future<void> saveOnBoardUserData(String userId, OnBoardUserData data) async {
    await _firestore.collection('users').doc(userId).update({
      'onBoardData': data.toMap(),
    });
  }

  // Get onBoardUserData from Firestore
  Future<OnBoardUserData?> getOnBoardUserData(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      return OnBoardUserData.fromMap(doc.data()?['onBoardData'] ?? {});
    }
    return null;
  }

  // Save user preferences to Firestore
  Future<void> saveUserPreferences(UserPreferences preferences) async {
    await _firestore
        .collection('users')
        .doc(preferences.userId)
        .collection('preferences')
        .doc('current')
        .set(preferences.toMap());
  }

  // Get user preferences from Firestore
  Future<UserPreferences?> getUserPreferences(String userId) async {
    final doc =
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('preferences')
            .doc('current')
            .get();
    if (doc.exists) {
      return UserPreferences.fromMap(doc.data()!);
    }
    return null;
  }

  // Save workout plan to Firestore with initial status
  Future<String> saveWorkoutPlan(WorkoutPlan plan) async {
    final docRef = await _firestore.collection('workout_plans').add({
      ...plan.toMap(),
      'status': 'pending',
      'trainerFeedback': null,
    });
    return docRef.id;
  }

  // Save diet plan to Firestore with initial status
  Future<String> saveDietPlan(DietPlan plan) async {
    final docRef = await _firestore.collection('diet_plans').add({
      ...plan.toMap(),
      'status': 'pending',
      'trainerFeedback': null,
    });
    return docRef.id;
  }

  // Get latest workout plan from Firestore
  Future<WorkoutPlan?> getLatestWorkoutPlan(String userId) async {
    final query =
        await _firestore
            .collection('workout_plans')
            .where('userId', isEqualTo: userId)
            .orderBy('createdAt', descending: true)
            .limit(1)
            .get();
    if (query.docs.isNotEmpty) {
      return WorkoutPlan.fromMap(query.docs.first.data(), query.docs.first.id);
    }
    return null;
  }

  // Get latest diet plan from Firestore
  Future<DietPlan?> getLatestDietPlan(String userId) async {
    final query =
        await _firestore
            .collection('diet_plans')
            .where('userId', isEqualTo: userId)
            .orderBy('createdAt', descending: true)
            .limit(1)
            .get();
    if (query.docs.isNotEmpty) {
      return DietPlan.fromMap(query.docs.first.data(), query.docs.first.id);
    }
    return null;
  }

  // Get all workout plans from Firestore, sorted from latest to oldest
  Future<List<WorkoutPlan>> getAllWorkoutPlans(String userId) async {
    final query =
        await _firestore
            .collection('workout_plans')
            .where('userId', isEqualTo: userId)
            .orderBy('createdAt', descending: true)
            .get();
    return query.docs
        .map((doc) => WorkoutPlan.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Get all diet plans from Firestore, sorted from latest to oldest
  Future<List<DietPlan>> getAllDietPlans(String userId) async {
    final query =
        await _firestore
            .collection('diet_plans')
            .where('userId', isEqualTo: userId)
            .orderBy('createdAt', descending: true)
            .get();
    return query.docs
        .map((doc) => DietPlan.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Update workout plan status and feedback
  Future<void> updateWorkoutPlan(
    String planId,
    String status,
    String? feedback,
  ) async {
    await _firestore.collection('workout_plans').doc(planId).update({
      'status': status,
      'trainerFeedback': feedback,
    });
  }

  // Update diet plan status and feedback
  Future<void> updateDietPlan(
    String planId,
    String status,
    String? feedback,
  ) async {
    await _firestore.collection('diet_plans').doc(planId).update({
      'status': status,
      'trainerFeedback': feedback,
    });
  }
}
