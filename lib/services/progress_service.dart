import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class ProgressService {
  final CollectionReference _progressCollection = 
      FirebaseFirestore.instance.collection('progress_records');
  
  // Add a new progress record
  Future<String> addProgressRecord(Map<String, dynamic> progressData) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }
      
      final recordId = const Uuid().v4();
      final timestamp = DateTime.now();
      
      final data = {
        'id': recordId,
        'user_id': userId,
        'timestamp': timestamp.toIso8601String(),
        ...progressData,
      };
      
      await _progressCollection.doc(recordId).set(data);
      return recordId;
    } catch (e) {
      throw Exception('Failed to add progress record: $e');
    }
  }
  
  // Get all progress records for the current user
  Future<List<Map<String, dynamic>>> getUserProgressRecords() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }
      
      final snapshot = await _progressCollection
          .where('user_id', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to get progress records: $e');
    }
  }
  
  // Get progress records for a specific metric (e.g., weight, body fat, etc.)
  Future<List<Map<String, dynamic>>> getProgressByMetric(String metricName) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }
      
      final snapshot = await _progressCollection
          .where('user_id', isEqualTo: userId)
          .where('metric_name', isEqualTo: metricName)
          .orderBy('timestamp')
          .get();
      
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to get progress records by metric: $e');
    }
  }
  
  // Delete a progress record
  Future<void> deleteProgressRecord(String recordId) async {
    try {
      await _progressCollection.doc(recordId).delete();
    } catch (e) {
      throw Exception('Failed to delete progress record: $e');
    }
  }
}
