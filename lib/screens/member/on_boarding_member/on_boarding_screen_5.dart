import 'package:fitfusion/models/onboard_userData.dart';
import 'package:flutter/material.dart';
import 'on_boarding_screen_6.dart';
import 'widgets/on_boarding_screen_widget_reuseable.dart';

class OnBoardingScreen5 extends StatefulWidget {
  final OnBoardUserData userData;

  const OnBoardingScreen5({super.key, required this.userData});

  @override
  State<OnBoardingScreen5> createState() => _OnBoardingScreen5State();
}

class _OnBoardingScreen5State extends State<OnBoardingScreen5> {
  String? selectedGender;

  @override
  void initState() {
    super.initState();
    // Set initial gender if it exists in userData
    if (widget.userData.gender != null && widget.userData.gender!.isNotEmpty) {
      selectedGender = widget.userData.gender;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> genders = [
      {'title': 'Male', 'image': 'lib/assets/onboardimgs/male.png'},
      {'title': 'Female', 'image': 'lib/assets/onboardimgs/female.png'},
      {'title': 'Other', 'image': 'lib/assets/onboardimgs/other.png'},
    ];

    return OnBoardingScreenWidgetReuseable(
      topText: 'What\'s your gender?',
      goals: genders,
      nextPageRoute: "/onboard6",
      pageIndex: 4,
      initialSelectedGoal: selectedGender,
      onGoalSelection: (gender) {
        // Update the userData when a gender is selected
        setState(() {
          selectedGender = gender;
        });
        widget.userData.gender = gender;
      },
      onNextPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OnBoardingScreen6(userData: widget.userData),
          ),
        );
      },
    );
  }
}
