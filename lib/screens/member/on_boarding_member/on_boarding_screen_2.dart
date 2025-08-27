import 'package:fitfusion/screens/member/on_boarding_member/on_boarding_screen_3.dart';
import 'package:fitfusion/screens/member/on_boarding_member/widgets/custom_header.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'widgets/bottom_buttons_in_onBoard.dart';

class OnBoardingScreen2 extends StatefulWidget {
  const OnBoardingScreen2({super.key});

  @override
  State<OnBoardingScreen2> createState() => _OnBoardingScreen2State();
}

class _OnBoardingScreen2State extends State<OnBoardingScreen2> {
  int selectedAge = 1;
  final FixedExtentScrollController _scrollController =
      FixedExtentScrollController(initialItem: 0); // Start at age 1
  final UserService _userService = UserService();
  bool _isLoading = true;

  // Using the OnBoardUserData model instead of Map
  final OnBoardUserData userData = OnBoardUserData(
    age: 1,
    weight: 0,
    height: 0,
    goal: 'loss weight',
    experienceLevel: 'beginner',
  );

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  // Check if the user has already completed onboarding
  Future<void> _checkOnboardingStatus() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get current user ID
      String? userId = FirebaseAuth.instance.currentUser?.uid;

      if (userId != null) {
        // Check if user has completed onboarding
        bool hasCompletedOnboarding = await _userService.hasCompletedOnboarding(
          userId,
        );

        // If user has completed onboarding, navigate to main app
        if (hasCompletedOnboarding) {
          debugPrint(
            'User has already completed onboarding, skipping to main app',
          );
          if (mounted) {
            Navigator.pushReplacementNamed(context, "/member_main_app");
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Error checking onboarding status: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Main content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const CustomHeader(pageIndex: 1),
                    SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                    const Text(
                      "What's your Age?",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 30,
                      ),
                    ),
                    SizedBox(height: MediaQuery.sizeOf(context).height * 0.1),
                    SizedBox(
                      height: 250,
                      child: ListWheelScrollView.useDelegate(
                        controller: _scrollController,
                        itemExtent: 60,
                        diameterRatio: 1.5,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (index) {
                          setState(() {
                            selectedAge = index + 1;
                            userData.age = selectedAge;
                          });
                        },
                        childDelegate: ListWheelChildBuilderDelegate(
                          builder: (context, index) {
                            final age = index + 1;
                            final isSelected = age == selectedAge;

                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: isSelected ? 100 : 80,
                              height: isSelected ? 70 : 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color:
                                    isSelected
                                        ? AppTheme.primaryColor
                                        : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$age',
                                style: TextStyle(
                                  fontSize: isSelected ? 50 : 40,
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : Colors.black54,
                                  fontWeight:
                                      isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                ),
                              ),
                            );
                          },
                          childCount: 150, // From 1 to 150
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Bottom fixed buttons
            BottomButtonsInOnboard(
              onPressed: () {
                // Update the age before navigating
                userData.age = selectedAge;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OnBoardingScreen3(userData: userData),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
