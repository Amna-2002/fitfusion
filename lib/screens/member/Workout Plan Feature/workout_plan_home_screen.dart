import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/firebase_service.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/gemini_service.dart';
import 'package:flutter/material.dart';

class WorkoutPlanHomeScreen extends StatefulWidget {
  const WorkoutPlanHomeScreen({super.key});

  @override
  State<WorkoutPlanHomeScreen> createState() => _WorkoutPlanHomeScreenState();
}

class _WorkoutPlanHomeScreenState extends State<WorkoutPlanHomeScreen> {
  bool _isLoading = false;
  bool _hasPlans = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkExistingPlans();
  }

  Future<void> _checkExistingPlans() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final firebaseService = FirebaseService();
      final userId = firebaseService.getCurrentUserId();
      if (userId == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please log in to access plans';
        });
        return;
      }
      final plans = await firebaseService.getAllWorkoutPlans(userId);
      setState(() {
        _hasPlans = plans.isNotEmpty;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error checking plans: $e';
      });
    }
  }

  Future<void> _generateAndSaveWorkoutPlan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final firebaseService = FirebaseService();
      final geminiService = GeminiService();
      final userId = firebaseService.getCurrentUserId();
      if (userId == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please log in to generate a plan';
        });
        return;
      }

      final prefs = await firebaseService.getOnBoardUserData(userId);
      if (prefs == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please set your fitness preferences first'),
          ),
        );
        Navigator.pushNamed(context, '/preferences');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final dailyPlans = await geminiService.generateWorkoutPlan(prefs);
      final newPlan = WorkoutPlan(
        userId: userId,
        dailyPlans: dailyPlans,
        createdAt: DateTime.now(),
      );
      await firebaseService.saveWorkoutPlan(newPlan);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout plan generated and saved!')),
      );
      setState(() {
        _hasPlans = true;
        _isLoading = false;
      });
      Navigator.pushNamed(context, '/workout_plan');
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error generating plan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final buttonHeight = screenSize.height * 0.35;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Fit Fusion',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.black87,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
      body: Container(
        color: Colors.grey[100],
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _checkExistingPlans,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
                : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildImageButton(
                      context: context,
                      title: 'ENTER FITNESS PREFERENCES',
                      imagePath: 'lib/assets/img/preferences.jpg',
                      onTap: () => Navigator.pushNamed(context, '/preferences'),
                      height: buttonHeight,
                    ),
                    const SizedBox(height: 24),
                    _buildImageButton(
                      context: context,
                      title:
                          _hasPlans
                              ? 'VIEW WORKOUT PLAN'
                              : 'GENERATE WORKOUT PLAN',
                      imagePath: 'lib/assets/img/workout_plan.jpg',
                      onTap:
                          _hasPlans
                              ? () =>
                                  Navigator.pushNamed(context, '/workout_plan')
                              : _generateAndSaveWorkoutPlan,
                      height: buttonHeight,
                    ),
                  ],
                ),
      ),
    );
  }

  Widget _buildImageButton({
    required BuildContext context,
    required String title,
    required String imagePath,
    required VoidCallback onTap,
    required double height,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          image: DecorationImage(
            image: AssetImage(imagePath),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.4),
              BlendMode.darken,
            ),
          ),
        ),
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              shadows: [
                Shadow(
                  blurRadius: 3.0,
                  color: Colors.black,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
