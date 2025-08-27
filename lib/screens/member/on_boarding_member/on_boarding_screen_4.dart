import 'package:fitfusion/models/onboard_userData.dart';
import 'package:flutter/material.dart';
import 'on_boarding_screen_5.dart';
import 'widgets/on_boarding_screen_widget_reuseable.dart';

class OnBoardingScreen4 extends StatefulWidget {
  final OnBoardUserData userData;

  const OnBoardingScreen4({super.key, required this.userData});

  @override
  State<OnBoardingScreen4> createState() => _OnBoardingScreen4State();
}

class _OnBoardingScreen4State extends State<OnBoardingScreen4> {
  String? selectedGoal;

  @override
  void initState() {
    super.initState();
    if (widget.userData.goal != null && widget.userData.goal!.isNotEmpty) {
      // Added null check
      selectedGoal = widget.userData.goal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> goals = [
      {
        'title': 'Lose weight',
        'image': 'lib/assets/onboardimgs/lose_weight.png',
      },
      {
        'title': 'Maintain weight',
        'image': 'lib/assets/onboardimgs/maintain_weight.png',
      },
      {
        'title': 'Gain weight',
        'image': 'lib/assets/onboardimgs/gain_weight.png',
      },
    ];

    return OnBoardingScreenWidgetReuseable(
      topText: 'What goal do you\n have in mind?',
      goals: goals,
      nextPageRoute: "/onboard5",
      pageIndex: 3,
      initialSelectedGoal: selectedGoal,
      onGoalSelection: (goal) {
        setState(() {
          selectedGoal = goal;
        });
        widget.userData.goal = goal;
      },
      onNextPressed: () {
        widget.userData.goal = selectedGoal ?? widget.userData.goal;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OnBoardingScreen5(userData: widget.userData),
          ),
        );
      },
    );
  }
}
