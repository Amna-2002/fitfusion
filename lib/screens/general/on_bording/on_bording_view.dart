import 'package:fitfusion/common_widget/on_borading_page.dart';
import 'package:fitfusion/screens/general/on_bording/welcome_view.dart';
import 'package:flutter/material.dart';

import '../../../common/color_extension.dart' show TColor;

class OnBordingView extends StatefulWidget {
  const OnBordingView({super.key});

  @override
  State<OnBordingView> createState() => OnBordingViewState();
}

class OnBordingViewState extends State<OnBordingView> {
  int selectPage = 0;
  late PageController controller;

  @override
  void initState() {
    super.initState();
    controller = PageController();
    controller.addListener(() {
      if (controller.page != null) {
        selectPage = controller.page!.round();
        // Update progress based on current page

        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  final List<Map<String, String>> pageArr = [
    {
      "title": "Path to the Goal",
      "subtitle":
          "If you're having trouble setting your goals, don't worry, we can help you define and track your goals.",
      "image": "lib/assets/img/path_goal.jpg",
    },
    {
      "title": "Take Action",
      "subtitle":
          "Let's start burning to reach your goals. It's only temporary pain, if you give up now, you'll be in pain forever.",
      "image": "lib/assets/img/take_action.jpg",
    },
    {
      "title": "Eat Healthy",
      "subtitle":
          "Start a healthy lifestyle with us, we can determine your nutrition level every day. Healthy eating is fun.",
      "image": "lib/assets/img/eat_healthy.jpg",
    },
    {
      "title": "Improve Your Sleep Quality",
      "subtitle":
          "Improve your sleep quality with us, good quality sleep means good mood and healthy body in the mornings",
      "image": "lib/assets/img/sleep.jpg",
    },
  ];

  void _goToNextPage() {
    if (selectPage < pageArr.length - 1) {
      // Go to next page if not on the last page
      controller.animateToPage(
        selectPage + 1,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    } else {
      // Navigate to next screen if on the last page
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WelcomView()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TColor.white,
      body: Stack(
        children: [
          // Page content
          PageView.builder(
            controller: controller,
            itemCount: pageArr.length,
            onPageChanged: (index) {
              setState(() {
                selectPage = index;
              });
            },
            itemBuilder: (context, index) {
              return OnBoardingPage(p0bj: pageArr[index]);
            },
          ),

          // Page indicator dots
          Positioned(
            bottom: 180,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pageArr.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: selectPage == index ? 24 : 8,
                  decoration: BoxDecoration(
                    color:
                        selectPage == index
                            ? TColor.primryColor1
                            : TColor.primryColor1.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),

          // Skip button (for all pages except the last one)
          if (selectPage < pageArr.length - 1)
            Positioned(
              top: 60,
              right: 20,
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const WelcomView()),
                  );
                },
                child: Text(
                  "Skip",
                  style: TextStyle(
                    color: TColor.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          // Floating action button with progress indicator (fixed styling)
          Positioned(
            bottom: 50,
            right: 30,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Progress indicator circle without default track

                // Percentage text

                // Next button - keeping similar to original
                Container(
                  margin: const EdgeInsets.only(top: 20),
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: TColor.primryColor1,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: IconButton(
                    icon: Icon(
                      selectPage < pageArr.length - 1
                          ? Icons.navigate_next
                          : Icons.check,
                      color: TColor.white,
                      size: 28,
                    ),
                    onPressed: _goToNextPage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
