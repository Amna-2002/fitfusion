import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/user.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:fitfusion/main.dart';
import 'package:fitfusion/services/local_notification_service.dart';
import 'package:fitfusion/services/user_service.dart';

class Notification {
  final String id;
  final String userId; // Recipient of the notification
  final String? senderId; // User who triggered the notification (optional)
  final String title;
  final String message;
  final DateTime date;
  final NotificationType type;
  final bool isRead;
  final Map<String, dynamic>? additionalData;

  Notification({
    required this.id,
    required this.userId,
    this.senderId,
    required this.title,
    required this.message,
    required this.date,
    required this.type,
    this.isRead = false,
    this.additionalData,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'senderId': senderId,
        'title': title,
        'message': message,
        'date': date.toIso8601String(),
        'type': type.toString().split('.').last,
        'isRead': isRead,
        'additionalData': additionalData,
      };

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      senderId: json['senderId'] as String?,
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      type: _stringToNotificationType(json['type'] as String? ?? 'general'),
      isRead: json['isRead'] as bool? ?? false,
      additionalData: json['additionalData'] as Map<String, dynamic>?,
    );
  }

  // Validate notification fields
  void validate() {
    if (id.isEmpty) throw Exception('Notification ID cannot be empty');
    if (userId.isEmpty) throw Exception('User ID cannot be empty');
    if (title.isEmpty) throw Exception('Title cannot be empty');
    if (message.isEmpty) throw Exception('Message cannot be empty');
    if (date.isAfter(DateTime.now().add(const Duration(seconds: 1)))) {
      throw Exception('Date cannot be in the future');
    }
  }

  // Helper for converting string to NotificationType enum
  static NotificationType _stringToNotificationType(String typeStr) {
    try {
      return NotificationType.values.firstWhere(
        (e) => e.toString().split('.').last == typeStr,
        orElse: () => NotificationType.general,
      );
    } catch (_) {
      return NotificationType.general;
    }
  }

  // Create a copy with some fields changed
  Notification copyWith({
    String? id,
    String? userId,
    String? senderId,
    String? title,
    String? message,
    DateTime? date,
    NotificationType? type,
    bool? isRead,
    Map<String, dynamic>? additionalData,
  }) {
    return Notification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      senderId: senderId ?? this.senderId,
      title: title ?? this.title,
      message: message ?? this.message,
      date: date ?? this.date,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      additionalData: additionalData ?? this.additionalData,
    );
  }
}

// Types of notifications in the app
enum NotificationType {
  general,
  membershipPurchase,
  newTrainerJoined,
  workoutCompleted,
  mealPlanGenerated,
  goalAchieved,
  appointmentBooked,
  appointmentCancelled,
  equipmentReserved,
  communityJoined,
  newMessage,
  paymentReceived,
  systemAlert
}

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();
  
  // Get currently logged in user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Log errors to terminal
  void _logError(String operation, dynamic error, [StackTrace? stackTrace]) {
    debugPrint('ERROR [$operation]: ${error.toString()}');
    if (stackTrace != null) {
      debugPrint('Stack Trace: $stackTrace');
    }
  }

  // Generate a unique ID for notifications
  String _generateNotificationId() {
    return const Uuid().v4();
  }
  
  // Create and add a notification to a specific user
  Future<void> createNotification({
    required String userId,
    String? senderId,
    required String title,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? additionalData,
    bool triggerLocalNotification = true,
  }) async {
    try {
      final notification = Notification(
        id: _generateNotificationId(),
        userId: userId,
        senderId: senderId ?? currentUserId,
        title: title,
        message: message,
        date: DateTime.now(),
        type: type,
        additionalData: additionalData,
      );
      
      await addNotification(notification);
      
      // Trigger local notification if the user is the current user
      if (triggerLocalNotification && userId == currentUserId) {
        await LocalNotificationService().showNotification(
          title: title,
          body: message,
          payload: notification.id,
        );
      }
    } catch (e, stackTrace) {
      _logError('create_notification', e, stackTrace);
      throw Exception('Failed to create notification: $e');
    }
  }

  // Add a notification to a user's subcollection
  Future<void> addNotification(Notification notification) async {
    try {
      notification.validate();
      final docRef = _firestore
          .collection('users')
          .doc(notification.userId)
          .collection('notifications')
          .doc(notification.id);
      await docRef.set(notification.toJson());
    } catch (e, stackTrace) {
      _logError('add_notification', e, stackTrace);
      if (e is FirebaseException && e.code == 'permission-denied') {
        throw Exception('Permission denied to add notification');
      }
      throw Exception('Failed to add notification: $e');
    }
  }

  // Send notification to a user based on their role
  Future<void> sendNotificationToRole({
    required UserRole targetRole,
    required String title,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Get all users with the specified role
      final querySnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: targetRole.toString().split('.').last)
          .get();
      
      // Create a notification for each user
      for (var doc in querySnapshot.docs) {
        await createNotification(
          userId: doc.id,
          title: title,
          message: message,
          type: type,
          additionalData: additionalData,
        );
      }
    } catch (e, stackTrace) {
      _logError('send_notification_to_role', e, stackTrace);
      throw Exception('Failed to send notifications to role: $e');
    }
  }
  
  // Send notification to a specific user and admin about an action
  Future<void> notifyUserAndAdmin({
    required String userId,
    required String userTitle,
    required String userMessage,
    required String adminTitle,
    required String adminMessage,
    required NotificationType type,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Send to the specific user
      await createNotification(
        userId: userId,
        title: userTitle,
        message: userMessage,
        type: type,
        additionalData: additionalData,
      );
      
      // Send to all admins
      await sendNotificationToRole(
        targetRole: UserRole.admin,
        title: adminTitle,
        message: adminMessage,
        type: type,
        additionalData: additionalData,
      );
    } catch (e, stackTrace) {
      _logError('notify_user_and_admin', e, stackTrace);
      throw Exception('Failed to notify user and admin: $e');
    }
  }

  // Fetch notifications for a user (specific handling for gym owners/admins)
  Future<List<Notification>> getUserNotifications(
    String userId,
    BuildContext context, {
    bool sortByNewest = true,
    int limit = 50,
  }) async {
    try {
      final userRole =
          Provider.of<UserRoleProvider>(context, listen: false).userRole;
      List<Notification> notifications = [];
      
      if (userRole == 'admin') {
        // For gym owners (admin role), only get notifications that are relevant to them
        
        // First, get the gym owner's gym ID
        String? gymId;
        final userDoc = await _firestore.collection('users').doc(userId).get();
        if (userDoc.exists && userDoc.data()!.containsKey('gym_id')) {
          gymId = userDoc.data()!['gym_id'];
        }
        
        // 1. Get notifications directed to this gym owner specifically
        final ownerNotificationsSnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .orderBy('date', descending: sortByNewest)
            .limit(limit)
            .get();
        
        notifications.addAll(
          ownerNotificationsSnapshot.docs.map(
            (doc) => Notification.fromJson(doc.data()),
          ),
        );
        
        // 2. For gym owners with a valid gymId, also get notifications related to their gym
        // (like trainer applications and membership purchases)
        if (gymId != null) {
          // Look for any notifications that have this gymId in additionalData
          final gymNotificationsQuery = await _firestore
              .collection('users')
              .doc(userId) // Still look in the owner's notifications collection
              .collection('notifications')
              .where('additionalData.gymId', isEqualTo: gymId)
              .orderBy('date', descending: sortByNewest)
              .limit(limit)
              .get();
              
          // Add them to the notifications list if not already included
          for (var doc in gymNotificationsQuery.docs) {
            final notification = Notification.fromJson(doc.data());
            if (!notifications.any((n) => n.id == notification.id)) {
              notifications.add(notification);
            }
          }
        }
        
        debugPrint('Found ${notifications.length} notifications for gym owner');
      } else {
        // Non-admins fetch only their own notifications
        final querySnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .orderBy('date', descending: sortByNewest)
            .limit(limit)
            .get();
            
        notifications = querySnapshot.docs
            .map((doc) => Notification.fromJson(doc.data()))
            .toList();
      }
      
      // Sort by date (newest first) if requested
      if (sortByNewest) {
        notifications.sort((a, b) => b.date.compareTo(a.date));
      }
      
      return notifications;
    } catch (e, stackTrace) {
      _logError('get_user_notifications', e, stackTrace);
      if (e is FirebaseException && e.code == 'permission-denied') {
        throw Exception('Permission denied to fetch notifications');
      }
      throw Exception('Failed to fetch notifications: $e');
    }
  }

  // Mark a notification as read
  Future<void> markNotificationAsRead(String userId, String notificationId) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId);
      
      await docRef.update({'isRead': true});
    } catch (e, stackTrace) {
      _logError('mark_notification_as_read', e, stackTrace);
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  // Mark all notifications as read for a user
  Future<void> markAllNotificationsAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final notificationsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();
          
      for (var doc in notificationsSnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      
      await batch.commit();
    } catch (e, stackTrace) {
      _logError('mark_all_notifications_as_read', e, stackTrace);
      throw Exception('Failed to mark all notifications as read: $e');
    }
  }

  // Delete a notification
  Future<void> deleteNotification(String userId, String notificationId) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId);
      await docRef.delete();
    } catch (e, stackTrace) {
      _logError('delete_notification', e, stackTrace);
      if (e is FirebaseException && e.code == 'permission-denied') {
        throw Exception('Permission denied to delete notification');
      }
      throw Exception('Failed to delete notification: $e');
    }
  }
  
  // Delete all notifications for a user
  Future<void> deleteAllNotifications(String userId) async {
    try {
      final batch = _firestore.batch();
      final notificationsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .get();
          
      for (var doc in notificationsSnapshot.docs) {
        batch.delete(doc.reference);
      }
      
      await batch.commit();
    } catch (e, stackTrace) {
      _logError('delete_all_notifications', e, stackTrace);
      throw Exception('Failed to delete all notifications: $e');
    }
  }
  
  // Get unread notification count for a user
  Future<int> getUnreadNotificationCount(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .count()
          .get();
          
      return querySnapshot.count ?? 0; // Ensure non-nullable int is returned
    } catch (e, stackTrace) {
      _logError('get_unread_notification_count', e, stackTrace);
      return 0; // Return 0 on error
    }
  }
  
  // Stream of notifications for real-time updates
  Stream<List<Notification>> notificationsStream(String userId, {int limit = 50}) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Notification.fromJson(doc.data()))
            .toList());
  }
  
  // Helper methods for common notification scenarios
  
  // Helper method to send notification to gym owner based on gym ID
  Future<void> notifyGymOwner({
    required String gymId,
    required String title,
    required String message,
    required NotificationType type,
    String? senderId,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Get gym details
      final gymDoc = await _firestore.collection('gyms').doc(gymId).get();
      if (!gymDoc.exists) return;
      
      final gymData = gymDoc.data();
      if (gymData == null) return;
      
      final ownerId = gymData['owner_id'];
      if (ownerId == null) return;
      
      // Send notification to gym owner
      await createNotification(
        userId: ownerId,
        senderId: senderId ?? currentUserId,
        title: title,
        message: message,
        type: type,
        additionalData: additionalData,
      );
    } catch (e, stackTrace) {
      _logError('notify_gym_owner', e, stackTrace);
    }
  }

  // Notify when membership is purchased
  Future<void> notifyMembershipPurchased({
    required String memberId,
    required String memberName,
    required String planName,
    required double amount,
    required String gymId,
  }) async {
    final memberTitle = 'Membership Purchased';
    final memberMessage = 'You have successfully purchased the $planName plan for \$${amount.toStringAsFixed(2)}.';
    
    final adminTitle = 'New Membership Purchase';
    final adminMessage = '$memberName has purchased the $planName plan for \$${amount.toStringAsFixed(2)}.';
    
    // Additional data for the notification
    final additionalData = {
      'planName': planName,
      'amount': amount,
      'purchaseDate': DateTime.now().toIso8601String(),
      'memberId': memberId,
      'gymId': gymId,
    };
    
    // Send notification to the member
    await createNotification(
      userId: memberId,
      title: memberTitle,
      message: memberMessage,
      type: NotificationType.membershipPurchase,
      additionalData: additionalData,
    );
    
    // Send notification to the gym owner
    await notifyGymOwner(
      gymId: gymId,
      title: adminTitle,
      message: adminMessage,
      type: NotificationType.membershipPurchase,
      senderId: memberId,
      additionalData: additionalData,
    );
  }
  
  // Notify when a workout is completed
  Future<void> notifyWorkoutCompleted({
    required String memberId,
    required String workoutName,
    required int duration,
    required int caloriesBurned,
  }) async {
    // Get user details
    final user = await _userService.getUserById(memberId);
    if (user == null) return;
    
    await createNotification(
      userId: memberId,
      title: 'Workout Completed',
      message: 'Great job! You completed $workoutName and burned approximately $caloriesBurned calories.',
      type: NotificationType.workoutCompleted,
      additionalData: {
        'workoutName': workoutName,
        'duration': duration,
        'caloriesBurned': caloriesBurned,
        'completionDate': DateTime.now().toIso8601String(),
      },
    );
    
    // Also notify trainers if needed
    // Note: You can extend this logic based on your app's relationship between members and trainers
    await sendNotificationToRole(
      targetRole: UserRole.trainer,
      title: 'Client Workout Completed',
      message: '${user.name} completed the $workoutName workout.',
      type: NotificationType.workoutCompleted,
      additionalData: {
        'clientId': memberId,
        'clientName': user.name,
        'workoutName': workoutName,
        'duration': duration,
        'caloriesBurned': caloriesBurned,
      },
    );
  }
  
  // Notify when appointment is booked
  Future<void> notifyAppointmentBooked({
    required String memberId,
    required String memberName,
    required String trainerId,
    required String trainerName,
    required DateTime appointmentTime,
    required String appointmentType,
  }) async {
    // Format date for display
    final formattedDate = '${appointmentTime.day}/${appointmentTime.month}/${appointmentTime.year}';
    final formattedTime = '${appointmentTime.hour}:${appointmentTime.minute.toString().padLeft(2, '0')}';
    
    // Notify member
    await createNotification(
      userId: memberId,
      title: 'Appointment Confirmed',
      message: 'Your $appointmentType appointment with $trainerName on $formattedDate at $formattedTime has been confirmed.',
      type: NotificationType.appointmentBooked,
      additionalData: {
        'trainerId': trainerId,
        'trainerName': trainerName,
        'appointmentTime': appointmentTime.toIso8601String(),
        'appointmentType': appointmentType,
      },
    );
    
    // Notify trainer
    await createNotification(
      userId: trainerId,
      senderId: memberId,
      title: 'New Appointment',
      message: '$memberName has booked a $appointmentType appointment with you on $formattedDate at $formattedTime.',
      type: NotificationType.appointmentBooked,
      additionalData: {
        'memberId': memberId,
        'memberName': memberName,
        'appointmentTime': appointmentTime.toIso8601String(),
        'appointmentType': appointmentType,
      },
    );
  }
  
  // Notify when a new trainer joins
  Future<void> notifyNewTrainerJoined({
    required String trainerId,
    required String trainerName,
    required String specialty,
  }) async {
    // Notify admin
    await sendNotificationToRole(
      targetRole: UserRole.admin,
      title: 'New Trainer Joined',
      message: '$trainerName has joined as a new trainer specializing in $specialty.',
      type: NotificationType.newTrainerJoined,
      additionalData: {
        'trainerId': trainerId,
        'trainerName': trainerName,
        'specialty': specialty,
      },
    );
  }
  
  // Notify when equipment is reserved
  Future<void> notifyEquipmentReserved({
    required String memberId,
    required String memberName,
    required String equipmentName,
    required DateTime reservationTime,
    required int durationMinutes,
  }) async {
    // Format date for display
    final formattedDate = '${reservationTime.day}/${reservationTime.month}/${reservationTime.year}';
    final formattedTime = '${reservationTime.hour}:${reservationTime.minute.toString().padLeft(2, '0')}';
    
    // Notify member
    await createNotification(
      userId: memberId,
      title: 'Equipment Reserved',
      message: 'You have successfully reserved $equipmentName on $formattedDate at $formattedTime for $durationMinutes minutes.',
      type: NotificationType.equipmentReserved,
      additionalData: {
        'equipmentName': equipmentName,
        'reservationTime': reservationTime.toIso8601String(),
        'durationMinutes': durationMinutes,
      },
    );
    
    // Notify admin
    await sendNotificationToRole(
      targetRole: UserRole.admin,
      title: 'Equipment Reservation',
      message: '$memberName has reserved $equipmentName on $formattedDate at $formattedTime for $durationMinutes minutes.',
      type: NotificationType.equipmentReserved,
      additionalData: {
        'memberId': memberId,
        'memberName': memberName,
        'equipmentName': equipmentName,
        'reservationTime': reservationTime.toIso8601String(),
        'durationMinutes': durationMinutes,
      },
    );
  }
}
