import 'package:fitfusion/screens/trainer/trainer_bottom_navigation.dart';
import 'package:fitfusion/screens/trainer/trainer_onboarding_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TrainerSpecialtyScreen extends StatefulWidget {
  const TrainerSpecialtyScreen({Key? key}) : super(key: key);

  @override
  State<TrainerSpecialtyScreen> createState() => _TrainerSpecialtyScreenState();
}

class _TrainerSpecialtyScreenState extends State<TrainerSpecialtyScreen> {
  final _formKey = GlobalKey<FormState>();
  final TrainerOnboardingService _onboardingService =
      TrainerOnboardingService();

  // Form fields
  String? _specialty;
  String? _experienceLevel;

  // Lists for dropdowns
  final List<String> _specialties = [
    'Weight Training',
    'Cardio & HIIT',
    'Yoga & Flexibility',
    'Nutrition',
    'Sports Performance',
    'Rehabilitation',
    'Functional Training',
    'CrossFit',
    'Pilates',
    'Other',
  ];

  final List<String> _experienceLevels = [
    'Beginner (0-1 years)',
    'Intermediate (2-4 years)',
    'Advanced (5-10 years)',
    'Expert (10+ years)',
  ];

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final hasCompleted = await _onboardingService.hasCompletedOnboarding(null);
    if (hasCompleted) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => TrainerNavigationScreen()),
        );
      }
    }
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      _onboardingService
          .updateTrainerOnboardingData(
            specialty: _specialty!,
            experienceLevel: _experienceLevel!,
          )
          .then((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Information saved!'),
                backgroundColor: AppTheme.successColor,
              ),
            );
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => TrainerNavigationScreen(),
              ),
            );
          })
          .catchError((e) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error saving data: $e')));
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Trainer Profile',
          style: AppTheme.lightTheme.appBarTheme.titleTextStyle,
        ),
        backgroundColor: AppTheme.primaryColor,
      ),
      body: FutureBuilder<bool>(
        future: _onboardingService.hasCompletedOnboarding(null),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasData && snapshot.data!) {
            return const SizedBox.shrink(); // Hide screen if already onboarded
          }
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tell us about your expertise',
                    style: GoogleFonts.oswald(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.lightTextColor,
                    ),
                  ),
                  const SizedBox(height: 32),
                  DropdownButtonFormField<String>(
                    value: _specialty, // Added to reflect the selected value
                    decoration: const InputDecoration(
                      labelText: 'Your Specialty',
                      prefixIcon: Icon(
                        Icons.fitness_center,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    items:
                        _specialties.map((String specialty) {
                          return DropdownMenuItem<String>(
                            value: specialty,
                            child: Text(specialty),
                          );
                        }).toList(),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select your specialty';
                      }
                      return null;
                    },
                    onChanged: (String? newValue) {
                      setState(() {
                        _specialty = newValue;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    value:
                        _experienceLevel, // Added to reflect the selected value
                    decoration: const InputDecoration(
                      labelText: 'Experience Level',
                      prefixIcon: Icon(
                        Icons.star,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    items:
                        _experienceLevels.map((String level) {
                          return DropdownMenuItem<String>(
                            value: level,
                            child: Text(level),
                          );
                        }).toList(),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select your experience level';
                      }
                      return null;
                    },
                    onChanged: (String? newValue) {
                      setState(() {
                        _experienceLevel = newValue;
                      });
                    },
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'CONTINUE',
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
