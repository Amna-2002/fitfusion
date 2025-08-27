import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/common/color_extension.dart';
import 'package:fitfusion/services/notification_service.dart' as notif_service;
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Use aliases to avoid name conflicts
typedef NotificationModel = notif_service.Notification;
typedef NotificationTypeEnum = notif_service.NotificationType;

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final notif_service.NotificationService _notificationService = notif_service.NotificationService();
  final String _userId = FirebaseAuth.instance.currentUser?.uid ?? '';
  bool _isLoading = true;
  List<NotificationModel> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final notifications = await _notificationService.getUserNotifications(
        _userId,
        context,
        sortByNewest: true,
      );
      
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
      
      // Mark all as read
      if (_notifications.isNotEmpty) {
        await _notificationService.markAllNotificationsAsRead(_userId);
      }
    } catch (e) {
      if(!mounted) return ;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading notifications: $e')),
      );
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(_userId, notificationId);
      setState(() {
        _notifications.removeWhere((notification) => notification.id == notificationId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification deleted')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting notification: $e')),
      );
    }
  }

  Future<void> _clearAllNotifications() async {
    try {
      await _notificationService.deleteAllNotifications(_userId);
      setState(() {
        _notifications = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications cleared')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error clearing notifications: $e')),
      );
    }
  }

  // This was added accidentally and is now removed

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: TColor.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
            tooltip: 'Refresh notifications',
          ),
          if (_notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear all',
              onPressed: () => _clearAllNotifications(),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off,
                          size: 70,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No notifications yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      return NotificationItem(
                        notification: notification,
                        onDelete: () => _deleteNotification(notification.id),
                      );
                    },
                  ),
      ),
    );
  }
}

class NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onDelete;

  const NotificationItem({
    Key? key,
    required this.notification,
    required this.onDelete,
  }) : super(key: key);

  Color _getIconBackgroundColor() {
    switch (notification.type) {
      case NotificationTypeEnum.membershipPurchase:
        return Colors.green.shade100;
      case NotificationTypeEnum.workoutCompleted:
        return Colors.orange.shade100;
      case NotificationTypeEnum.appointmentBooked:
        return Colors.blue.shade100;
      case NotificationTypeEnum.equipmentReserved:
        return Colors.purple.shade100;
      case NotificationTypeEnum.newMessage:
        return Colors.indigo.shade100;
      case NotificationTypeEnum.systemAlert:
        return Colors.red.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  IconData _getIconData() {
    switch (notification.type) {
      case NotificationTypeEnum.membershipPurchase:
        return Icons.card_membership;
      case NotificationTypeEnum.workoutCompleted:
        return Icons.fitness_center;
      case NotificationTypeEnum.appointmentBooked:
        return Icons.calendar_today;
      case NotificationTypeEnum.equipmentReserved:
        return Icons.sports_gymnastics;
      case NotificationTypeEnum.newMessage:
        return Icons.message;
      case NotificationTypeEnum.systemAlert:
        return Icons.warning;
      case NotificationTypeEnum.mealPlanGenerated:
        return Icons.restaurant;
      case NotificationTypeEnum.goalAchieved:
        return Icons.emoji_events;
      case NotificationTypeEnum.communityJoined:
        return Icons.group;
      case NotificationTypeEnum.newTrainerJoined:
        return Icons.person_add;
      case NotificationTypeEnum.paymentReceived:
        return Icons.payments;
      case NotificationTypeEnum.appointmentCancelled:
        return Icons.event_busy;
      default:
        return Icons.notifications;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, y').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),
      onDismissed: (direction) => onDelete(),
      child: Card(
        elevation: 1,
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          leading: CircleAvatar(
            backgroundColor: _getIconBackgroundColor(),
            child: Icon(
              _getIconData(),
              color: AppTheme.primaryColor,
            ),
          ),
          title: Text(
            notification.title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                notification.message,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                _formatDate(notification.date),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}
