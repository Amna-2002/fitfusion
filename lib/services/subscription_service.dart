import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:fitfusion/models/subscription.dart';

class SubscriptionService {
  final CollectionReference _subscriptions = FirebaseFirestore.instance
      .collection('subscriptions');
  final CollectionReference _gymSubscriptions = FirebaseFirestore.instance
      .collection('gym_subscriptions');
  final CollectionReference _gyms = FirebaseFirestore.instance.collection(
    'gyms',
  );
  final CollectionReference _users = FirebaseFirestore.instance.collection(
    'users',
  );

  // Create a Fitness Plan subscription (stored in subscriptions collection)
  Future<String> createFitnessSubscription(String userId, String plan) async {
    try {
      final subscriptionId = const Uuid().v4();
      final startDate = DateTime.now();
      final durationDays = plan.toUpperCase().contains('YEARLY') ? 365 : 30;
      final endDate = startDate.add(Duration(days: durationDays));
      final data = {
        'user_id': userId,
        'plan': plan,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'status': 'active',
        'subscription_type': 'fitness',
      };
      await _subscriptions.doc(subscriptionId).set(data);
      return subscriptionId;
    } catch (e) {
      throw Exception('Failed to create fitness subscription: $e');
    }
  }

  // Create a Gym Membership subscription (stored in gym_subscriptions collection)
  Future<String> createGymSubscription(
    String userId,
    String plan,
    String gymId,
  ) async {
    try {
      final subscriptionId = const Uuid().v4();
      final startDate = DateTime.now();
      final durationDays = plan.toUpperCase().contains('YEARLY') ? 365 : 30;
      final endDate = startDate.add(Duration(days: durationDays));
      final data = {
        'user_id': userId,
        'plan': plan,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'status': 'active',
        'gym_id': gymId,
        'subscription_type': 'gym',
      };
      await _gymSubscriptions.doc(subscriptionId).set(data);

      // Add the user to the gym's members list
      await _gyms.doc(gymId).update({
        'members': FieldValue.arrayUnion([userId]),
      });

      return subscriptionId;
    } catch (e) {
      throw Exception('Failed to create gym subscription: $e');
    }
  }

  // Get active Fitness Plan subscription
  Future<Map<String, dynamic>?> getActiveFitnessSubscription(
    String userId,
  ) async {
    try {
      final query =
          await _subscriptions
              .where('user_id', isEqualTo: userId)
              .where('status', isEqualTo: 'active')
              .where('subscription_type', isEqualTo: 'fitness')
              .limit(1)
              .get();
      if (query.docs.isNotEmpty) {
        // Add document ID to the returned data
        final data = query.docs.first.data() as Map<String, dynamic>;
        data['id'] = query.docs.first.id; // Set the document ID explicitly
        return data;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get fitness subscription: $e');
    }
  }

  // Get active Gym Membership subscription
  Future<Map<String, dynamic>?> getActiveGymSubscription(String userId) async {
    try {
      final query =
          await _gymSubscriptions
              .where('user_id', isEqualTo: userId)
              .where('status', isEqualTo: 'active')
              .where('subscription_type', isEqualTo: 'gym')
              .limit(1)
              .get();
      if (query.docs.isNotEmpty) {
        // Add document ID to the returned data
        final data = query.docs.first.data() as Map<String, dynamic>;
        data['id'] = query.docs.first.id; // Set the document ID explicitly
        return data;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get gym subscription: $e');
    }
  }

  // Assign a trainer to a member (fix the document ID issue)
  Future<String?> assignTrainerToMember(String userId, String gymId) async {
    try {
      final trainersSnapshot =
          await _users
              .where('role', isEqualTo: 'trainer')
              .where('gym_id', isEqualTo: gymId)
              .get();
      if (trainersSnapshot.docs.isEmpty) return null;

      String? selectedTrainerId;
      int minMembers = -1;

      for (var doc in trainersSnapshot.docs) {
        final trainerId = doc.id;
        final membersSnapshot =
            await _gymSubscriptions
                .where('trainer_id', isEqualTo: trainerId)
                .where('status', isEqualTo: 'active')
                .get();
        final memberCount = membersSnapshot.docs.length;
        if (minMembers == -1 || memberCount < minMembers) {
          minMembers = memberCount;
          selectedTrainerId = trainerId;
        }
      }

      if (selectedTrainerId != null) {
        // Find the user's active gym subscription
        final subscriptionQuery =
            await _gymSubscriptions
                .where('user_id', isEqualTo: userId)
                .where('status', isEqualTo: 'active')
                .where('gym_id', isEqualTo: gymId)
                .limit(1)
                .get();

        if (subscriptionQuery.docs.isEmpty) {
          throw Exception('No active gym subscription found for user');
        }

        final subscriptionId = subscriptionQuery.docs.first.id;
        await _gymSubscriptions.doc(subscriptionId).update({
          'trainer_id': selectedTrainerId,
        });
        return selectedTrainerId;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to assign trainer: $e');
    }
  }
  
  // Cancel an existing subscription when upgrading plans
  Future<void> cancelSubscription(String subscriptionId) async {
    try {
      if (subscriptionId.isEmpty) {
        throw Exception('Invalid subscription ID: ID cannot be empty');
      }
      
      // First, check if this is a fitness subscription
      var fitnessDoc = await _subscriptions.doc(subscriptionId).get();
      
      if (fitnessDoc.exists) {
        // Update the fitness subscription status to 'cancelled'
        await _subscriptions.doc(subscriptionId).update({
          'status': 'cancelled',
          'cancelled_at': DateTime.now().toIso8601String(),
          'cancellation_reason': 'Upgraded to yearly plan',
        });
        return;
      }
      
      // If not found in fitness subscriptions, check gym subscriptions
      var gymDoc = await _gymSubscriptions.doc(subscriptionId).get();
      
      if (gymDoc.exists) {
        // Update the gym subscription status to 'cancelled'
        await _gymSubscriptions.doc(subscriptionId).update({
          'status': 'cancelled',
          'cancelled_at': DateTime.now().toIso8601String(),
          'cancellation_reason': 'Upgraded to yearly plan',
        });
        return;
      }
      
      throw Exception('Subscription not found: $subscriptionId');
    } catch (e) {
      throw Exception('Failed to cancel subscription: $e');
    }
  }
}
