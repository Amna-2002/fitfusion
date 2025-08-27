import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/notification_model.dart';
import 'package:fitfusion/services/notification_service.dart';
import 'package:fitfusion/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:fitfusion/main.dart';

// Implements UC-25: Notifications Viewing
// Allows users to view and delete system notifications
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();
  List<NotificationModel>? _notifications;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      final notifications = await _notificationService.getUserNotifications(
        user.uid,
        context,
      );
      setState(() {
        _notifications = notifications.cast<NotificationModel>();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load notifications: $e';
        _isLoading = false;
      });
      debugPrint('ERROR [load_notifications]: $e');
    }
  }

  Future<void> _deleteNotification(String userId, String notificationId) async {
    try {
      await _notificationService.deleteNotification(userId, notificationId);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Notification deleted')));
      await _loadNotifications(); // Refresh list
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      debugPrint('ERROR [delete_notification]: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userRole = context.watch<UserRoleProvider>().userRole;
    final homeRoute =
        userRole == 'admin'
            ? '/admin_home'
            : userRole == 'trainer'
            ? '/trainer_home'
            : '/member_home';

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Expanded(
                child:
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _errorMessage != null
                        ? Center(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                        : _notifications == null || _notifications!.isEmpty
                        ? const Center(child: Text('No notifications'))
                        : ListView.builder(
                          itemCount: _notifications!.length,
                          itemBuilder: (context, index) {
                            final notification = _notifications![index];
                            return Card(
                              child: ListTile(
                                title: Text(notification.title),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(notification.message),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat(
                                        'MMM d, yyyy – HH:mm',
                                      ).format(notification.date),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed:
                                      () => _deleteNotification(
                                        notification.userId,
                                        notification.id,
                                      ),
                                ),
                              ),
                            );
                          },
                        ),
              ),
              CustomButton(
                text: 'Back',
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    homeRoute,
                    (route) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
