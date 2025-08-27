import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class GoalService {
  final CollectionReference _goalsCollection = 
      FirebaseFirestore.instance.collection('fitness_goals');
  
  // Add a new fitness goal
  Future<String> addGoal(String goalDescription, DateTime targetDate, String category) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }
      
      final goalId = const Uuid().v4();
      final createdAt = DateTime.now();
      
      final data = {
        'id': goalId,
        'user_id': userId,
        'description': goalDescription,
        'target_date': targetDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'category': category,
        'status': 'active', // active, completed, or abandoned
        'progress': 0, // percentage of completion (0-100)
      };
      
      await _goalsCollection.doc(goalId).set(data);
      return goalId;
    } catch (e) {
      throw Exception('Failed to add goal: $e');
    }
  }
  
  // Get all goals for the current user
  Future<List<Map<String, dynamic>>> getUserGoals({String? status}) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }
      
      Query query = _goalsCollection.where('user_id', isEqualTo: userId);
      
      if (status != null) {
        query = query.where('status', isEqualTo: status);
      }
      
      final snapshot = await query.orderBy('target_date').get();
      
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to get goals: $e');
    }
  }
  
  // Update goal status (active, completed, abandoned)
  Future<void> updateGoalStatus(String goalId, String status) async {
    try {
      await _goalsCollection.doc(goalId).update({'status': status});
    } catch (e) {
      throw Exception('Failed to update goal status: $e');
    }
  }
  
  // Update goal progress (0-100%)
  Future<void> updateGoalProgress(String goalId, int progress) async {
    try {
      if (progress < 0 || progress > 100) {
        throw Exception('Progress must be between 0 and 100');
      }
      
      await _goalsCollection.doc(goalId).update({'progress': progress});
      
      // If progress is 100%, mark the goal as completed
      if (progress == 100) {
        await updateGoalStatus(goalId, 'completed');
      }
    } catch (e) {
      throw Exception('Failed to update goal progress: $e');
    }
  }
  
  // Delete a goal
  Future<void> deleteGoal(String goalId) async {
    try {
      await _goalsCollection.doc(goalId).delete();
    } catch (e) {
      throw Exception('Failed to delete goal: $e');
    }
  }
}
