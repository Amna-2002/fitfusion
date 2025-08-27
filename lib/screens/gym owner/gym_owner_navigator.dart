import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_list_screen.dart';
import 'package:fitfusion/features/community_chat/screens/community_list_screen.dart';
import 'package:fitfusion/providers/notification_provider.dart';
import 'package:fitfusion/screens/gym%20owner/gym_create_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_details_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_owner_home.dart';
import 'package:fitfusion/screens/notifications/notification_screen.dart';
import 'package:fitfusion/widgets/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

class GymOwnerNavigator extends StatefulWidget {
  final String? gymId;

  const GymOwnerNavigator({Key? key, this.gymId}) : super(key: key);

  @override
  _GymOwnerNavigatorState createState() => _GymOwnerNavigatorState();
}

class _GymOwnerNavigatorState extends State<GymOwnerNavigator> {
  int _selectedIndex = 0;
  String? _gymId;

  @override
  void initState() {
    super.initState();
    _gymId = widget.gymId;
    if (_gymId == null) {
      _fetchGymId();
    }
  }

  Future<void> _fetchGymId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      if (userDoc.exists &&
          userDoc.data()?['role'] == 'admin' &&
          userDoc.data()?['gym_id'] != null) {
        setState(() {
          _gymId = userDoc.data()!['gym_id'];
        });
      } else if (userDoc.exists &&
          userDoc.data()?['role'] == 'admin' &&
          userDoc.data()?['hasSeenOnboarding'] == false) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => GymCreateScreen()),
          );
        }
      }
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      GymOwnerHomeScreen(gymId: _gymId),
      const ChatListScreen(),
      const CommunityListScreen(),
      const NotificationScreen(),
      _gymId == null
          ? const GymCreateScreen()
          : GymDetailScreen(gymId: _gymId!),
    ];

    return Scaffold(
      body:
          _gymId == null && _selectedIndex == 0
              ? const Center(
                child: CircularProgressIndicator(),
              ) // Show loading if gymId is null and on home screen
              : pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.message_outlined),
            label: 'Messages',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Community',
          ),
          // Notification icon with badge
          BottomNavigationBarItem(
            icon: Consumer<NotificationProvider>(
              builder: (context, notificationProvider, child) {
                return NotificationBadge(
                  child: const Icon(Icons.notifications_outlined),
                  badgeSize: 14,
                );
              },
            ),
            activeIcon: const Icon(Icons.notifications),
            label: 'Notifications',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.business_rounded),
            label: 'Gym',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
