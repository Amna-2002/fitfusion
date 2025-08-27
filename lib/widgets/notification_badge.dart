import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/services/notification_service.dart' as notif_service;
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';

// Use alias to avoid name conflict with Flutter's Notification class
typedef NotificationModel = notif_service.Notification;

class NotificationBadge extends StatefulWidget {
  final Widget child;
  final double top;
  final double right;
  final double badgeSize;
  
  const NotificationBadge({
    Key? key,
    required this.child,
    this.top = -5,
    this.right = -5,
    this.badgeSize = 16,
  }) : super(key: key);

  @override
  State<NotificationBadge> createState() => _NotificationBadgeState();
}

class _NotificationBadgeState extends State<NotificationBadge> {
  final notif_service.NotificationService _notificationService = notif_service.NotificationService();
  final String _userId = FirebaseAuth.instance.currentUser?.uid ?? '';
  int _unreadCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadUnreadCount() async {
    if (_userId.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _unreadCount = 0;
        });
      }
      return;
    }

    try {
      final count = await _notificationService.getUnreadNotificationCount(_userId);
      if (mounted) {
        setState(() {
          _unreadCount = count;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      debugPrint('Error loading unread notifications count: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (!_isLoading && _unreadCount > 0)
          Positioned(
            top: widget.top,
            right: widget.right,
            child: Container(
              padding: EdgeInsets.all(widget.badgeSize / 4),
              constraints: BoxConstraints(
                minWidth: widget.badgeSize,
                minHeight: widget.badgeSize,
              ),
              decoration: BoxDecoration(
                color: AppTheme.darkSecondaryVariant,
                borderRadius: BorderRadius.circular(widget.badgeSize / 2),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Center(
                child: Text(
                  _unreadCount > 99 ? '99+' : _unreadCount.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.badgeSize / 1.8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}