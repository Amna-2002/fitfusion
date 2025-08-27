import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_list_screen.dart';
import 'package:fitfusion/features/community_chat/screens/community_list_screen.dart';
import 'package:fitfusion/providers/notification_provider.dart';
import 'package:fitfusion/screens/general/profile_management_screen.dart';
import 'package:fitfusion/screens/notifications/notification_screen.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:fitfusion/widgets/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/screens/trainer/trainer_home_screen.dart';
import 'package:provider/provider.dart';

class TrainerNavigationScreen extends StatefulWidget {
  const TrainerNavigationScreen({super.key});

  @override
  _TrainerNavigationScreenState createState() =>
      _TrainerNavigationScreenState();
}

class _TrainerNavigationScreenState extends State<TrainerNavigationScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  final List<Widget> _screens = [
    const TrainerHomeScreen(),
    const ChatListScreen(),
    const CommunityListScreen(),
    const NotificationScreen(),
    const ProfileManagementScreen(),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'Dashboard';
      case 2:
        return 'Messages';
      case 3:
        return 'Community';
      case 4:
        return 'Notifications';
      case 5:
        return 'Profile';
      default:
        return 'FitFusion';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: _screens,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          _pageController.jumpToPage(index);
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppTheme.black,
        selectedItemColor: AppTheme.lightSurfaceColor,
        unselectedItemColor: Colors.white70,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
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