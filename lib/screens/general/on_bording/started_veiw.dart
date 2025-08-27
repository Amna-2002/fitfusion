import 'package:fitfusion/screens/general/on_bording/on_bording_view.dart';
import 'package:flutter/material.dart';
import '../../../common/color_extension.dart' show TColor;
import '../../../common_widget/round_button.dart'
    show RoundButton, RoundButtonType;

class StartedView extends StatefulWidget {
  const StartedView({super.key});

  @override
  State<StartedView> createState() => _StartedViewState();
}

class _StartedViewState extends State<StartedView>
    with SingleTickerProviderStateMixin {
  bool isChangeColor = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.7, curve: Curves.easeOut),
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var media = MediaQuery.of(context).size;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isChangeColor
              ? Colors.transparent
              : (isDarkMode ? TColor.black : TColor.white),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        width: media.width,
        decoration: BoxDecoration(
          gradient:
              isChangeColor
                  ? LinearGradient(
                    colors: TColor.primryG,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                  : null,
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Logo with animations
              FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Image.asset(
                    isDarkMode
                        ? 'lib/assets/logos/logo_white.png'
                        : 'lib/assets/logos/logo.png',
                    width: 150,
                    height: 150,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Title with animations
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Text(
                    "FitFusion",
                    style: TextStyle(
                      color:
                          isChangeColor
                              ? TColor.white
                              : (isDarkMode ? TColor.white : TColor.black),
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Tagline with animations
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Text(
                    "You'll See the Difference with Us",
                    style: TextStyle(
                      color:
                          isChangeColor
                              ? TColor.white.withOpacity(0.9)
                              : (isDarkMode
                                  ? TColor.white.withOpacity(0.7)
                                  : TColor.gray),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Start button with animations
              FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 30,
                  ),
                  child: RoundButton(
                    title: isChangeColor ? "Get Started" : "Let's Start",
                    type:
                        isChangeColor
                            ? RoundButtonType.textGradient
                            : RoundButtonType.bgGradient,
                    onPressed: () {
                      if (isChangeColor) {
                        // Add a subtle animation before navigation
                        _animationController.reverse().then((_) {
                          Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder:
                                  (context, animation, secondaryAnimation) =>
                                      const OnBordingView(),
                              transitionsBuilder: (
                                context,
                                animation,
                                secondaryAnimation,
                                child,
                              ) {
                                const begin = Offset(1.0, 0.0);
                                const end = Offset.zero;
                                const curve = Curves.easeInOut;

                                var tween = Tween(
                                  begin: begin,
                                  end: end,
                                ).chain(CurveTween(curve: curve));
                                var offsetAnimation = animation.drive(tween);

                                return SlideTransition(
                                  position: offsetAnimation,
                                  child: child,
                                );
                              },
                              transitionDuration: const Duration(
                                milliseconds: 600,
                              ),
                            ),
                          );
                        });
                      } else {
                        setState(() {
                          isChangeColor = true;
                        });
                      }
                    },
                    elevation: isChangeColor ? 8 : 0,
                  ),
                ),
              ),

              // Version text at bottom
            ],
          ),
        ),
      ),
    );
  }
}
