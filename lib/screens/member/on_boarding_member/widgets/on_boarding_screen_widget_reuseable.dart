import 'package:fitfusion/screens/member/on_boarding_member/widgets/weiight_goal_selector.dart';
import 'package:flutter/material.dart';

import 'bottom_buttons_in_onBoard.dart';
import 'custom_header.dart';

class OnBoardingScreenWidgetReuseable extends StatelessWidget {
  final String topText;
  final String nextPageRoute;
  final int pageIndex;
  final List<Map<String, String>> goals;
  final Function?
  onComplete; // Added callback function for onboarding completion
  final String? initialSelectedGoal; // Initial selected goal
  final Function(String)? onGoalSelection; // Callback for goal selection
  final Function? onNextPressed; // Callback for next button press

  const OnBoardingScreenWidgetReuseable({
    super.key,
    required this.topText,
    required this.nextPageRoute,
    required this.goals,
    required this.pageIndex,
    this.onComplete,
    this.initialSelectedGoal,
    this.onGoalSelection,
    this.onNextPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 1,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    CustomHeader(pageIndex: pageIndex),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Flexible(
                          child: Text(
                            topText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    WeightGoalSelector(
                      goals: goals,
                      initialSelectedGoal: initialSelectedGoal,
                      onGoalSelected: onGoalSelection,
                    ),
                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: BottomButtonsInOnboard(
                onPressed: () {
                  if (onNextPressed != null) {
                    // Use the custom navigation if provided
                    onNextPressed!();
                  } else if (onComplete != null && pageIndex == 5) {
                    // If this is the last onboarding screen and we have an onComplete callback
                    onComplete!();
                  } else {
                    // Otherwise just navigate to the next screen
                    Navigator.pushNamed(context, nextPageRoute);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
