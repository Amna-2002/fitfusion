import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_list_screen.dart';
import 'package:fitfusion/features/community_chat/screens/community_list_screen.dart';
import 'package:fitfusion/providers/notification_provider.dart';
import 'package:fitfusion/screens/general/profile_management_screen.dart';
import 'package:fitfusion/screens/member/member_home_screen.dart';
import 'package:fitfusion/screens/notifications/notification_screen.dart';
import 'package:fitfusion/widgets/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MemberMainApp extends StatefulWidget {
  const MemberMainApp({Key? key}) : super(key: key);

  @override
  State<MemberMainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MemberMainApp> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const MemberHomeScreen(),
    ChatListScreen(),
    const CommunityListScreen(),
    const NotificationScreen(),
    ProfileManagementScreen(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.chat_outlined),
            activeIcon: Icon(Icons.chat),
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
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
