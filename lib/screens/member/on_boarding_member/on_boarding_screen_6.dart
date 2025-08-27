import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'widgets/on_boarding_screen_widget_reuseable.dart';

class OnBoardingScreen6 extends StatefulWidget {
  final OnBoardUserData userData;

  const OnBoardingScreen6({super.key, required this.userData});

  @override
  State<OnBoardingScreen6> createState() => _OnBoardingScreen6State();
}

class _OnBoardingScreen6State extends State<OnBoardingScreen6> {
  String? selectedExperience;
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    if (widget.userData.experienceLevel != null &&
        widget.userData.experienceLevel!.isNotEmpty) {
      selectedExperience = widget.userData.experienceLevel;
    }
  }

  Future<void> _completeOnboarding(BuildContext context) async {
    debugPrint("_completeOnboarding clicked");
    debugPrint('=== USER DATA VALUES ===');
    debugPrint('Age: ${widget.userData.age}');
    debugPrint('Weight: ${widget.userData.weight}');
    debugPrint('Height: ${widget.userData.height}');
    debugPrint('Gender: ${widget.userData.gender}');
    debugPrint('Goal: ${widget.userData.goal}');
    debugPrint('Experience Level: ${widget.userData.experienceLevel}');
    debugPrint('Weight Unit: ${widget.userData.weightUnit}');
    debugPrint('=======================');

    try {
      String? userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        await _userService.updateOnboardingData(userId, widget.userData);
        debugPrint('Onboarding data saved to Firestore successfully');
      } else {
        debugPrint('Error: User not logged in');
        return;
      }
    } catch (e) {
      debugPrint('Error saving onboarding data: $e');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);

    if (mounted) {
      Navigator.pushReplacementNamed(context, "/member_main_app");
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> experienceLevels = [
      {'title': 'Beginner', 'image': 'lib/assets/onboardimgs/beginner.png'},
      {
        'title': 'Intermediate',
        'image': 'lib/assets/onboardimgs/intermediate.png',
      },
      {'title': 'Expert', 'image': 'lib/assets/onboardimgs/expert.png'},
    ];

    return OnBoardingScreenWidgetReuseable(
      topText: 'What\'s your experience\n level?',
      goals: experienceLevels,
      nextPageRoute: "/member_main_app",
      pageIndex: 5,
      initialSelectedGoal: selectedExperience,
      onGoalSelection: (experience) {
        setState(() {
          selectedExperience = experience;
        });
        widget.userData.experienceLevel = experience;
      },
      onComplete: () => _completeOnboarding(context),
    );
  }
}
