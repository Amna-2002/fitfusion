import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/services/notification_service.dart' as notif_service;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Use alias to avoid name conflict with Flutter's Notification class
typedef NotificationModel = notif_service.Notification;

class NotificationProvider extends ChangeNotifier {
  final notif_service.NotificationService _notificationService = notif_service.NotificationService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  int _unreadCount = 0;
  bool _isLoading = false;
  List<NotificationModel> _notifications = [];
  
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  List<NotificationModel> get notifications => _notifications;
  String? get userId => _auth.currentUser?.uid;
  
  NotificationProvider() {
    _initialize();
    
    // Listen for auth state changes to reload when user logs in/out
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        loadUnreadCount();
      } else {
        _unreadCount = 0;
        _notifications = [];
        notifyListeners();
      }
    });
  }
  
  void _initialize() async {
    if (userId != null) {
      await loadUnreadCount();
    }
  }
  
  Future<void> loadUnreadCount() async {
    if (userId == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      final count = await _notificationService.getUnreadNotificationCount(userId!);
      _unreadCount = count;
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error loading unread count: $e');
    }
  }
  
  Future<void> loadNotifications({BuildContext? context}) async {
    if (userId == null || context == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      _notifications = await _notificationService.getUserNotifications(
        userId!,
        context,
        sortByNewest: true,
      );
      
      _unreadCount = _notifications.where((notification) => !notification.isRead).length;
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error loading notifications: $e');
    }
  }
  
  Future<void> markAllAsRead() async {
    if (userId == null) return;
    
    try {
      await _notificationService.markAllNotificationsAsRead(userId!);
      _unreadCount = 0;
      
      // Update local notifications to reflect read status
      _notifications = _notifications.map((notification) {
        return notification.copyWith(isRead: true);
      }).toList();
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }
  
  Future<void> deleteNotification(String notificationId) async {
    if (userId == null) return;
    
    try {
      await _notificationService.deleteNotification(userId!, notificationId);
      _notifications.removeWhere((notification) => notification.id == notificationId);
      
      // Recalculate unread count
      _unreadCount = _notifications.where((notification) => !notification.isRead).length;
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting notification: $e');
    }
  }
  
  Future<void> deleteAllNotifications() async {
    if (userId == null) return;
    
    try {
      await _notificationService.deleteAllNotifications(userId!);
      _notifications = [];
      _unreadCount = 0;
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting all notifications: $e');
    }
  }
  
  // Listen to real-time notification updates
  Stream<List<NotificationModel>> getNotificationsStream() {
    if (userId == null) {
      return Stream.value([]);
    }
    
    return _notificationService.notificationsStream(userId!);
  }
}
