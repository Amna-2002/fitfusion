import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/firebase_service.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/gemini_service.dart';
import 'package:flutter/material.dart';
import 'weekly_workout_plan_viewer.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  _PreferencesScreenState createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseService _firebaseService = FirebaseService();
  final GeminiService _geminiService = GeminiService();
  bool _isSaving = false;
  late Future<OnBoardUserData> _preferencesFuture;

  @override
  void initState() {
    super.initState();
    _preferencesFuture = _loadPreferences();
  }

  Future<OnBoardUserData> _loadPreferences() async {
    final userId = _firebaseService.getCurrentUserId();
    if (userId == null) {
      return OnBoardUserData(
        weight: 0.0,
        weightUnit: 'Kg',
        height: 0.0,
        age: 0,
        gender: null,
        goal: null,
        experienceLevel: null,
        specialty: '',
      );
    }

    final prefs = await _firebaseService.getOnBoardUserData(userId);
    if (prefs == null) {
      return OnBoardUserData(
        weight: 0.0,
        weightUnit: 'Kg',
        height: 0.0,
        age: 0,
        gender: null,
        goal: null,
        experienceLevel: null,
        specialty: '',
      );
    }

    // Normalize values to ensure they match the dropdown options
    if (prefs.weightUnit != 'Kg' && prefs.weightUnit != 'Lbs') {
      prefs.weightUnit = 'Kg';
    }
    if (prefs.gender != null &&
        !['Male', 'Female', 'Other'].contains(prefs.gender)) {
      prefs.gender = null;
    }
    if (prefs.goal != null &&
        ![
          'Lose weight',
          'Maintain weight',
          'Gain weight',
        ].contains(prefs.goal)) {
      prefs.goal = null;
    }
    if (prefs.experienceLevel != null &&
        ![
          'Beginner',
          'Intermediate',
          'Advanced',
        ].contains(prefs.experienceLevel)) {
      prefs.experienceLevel = null;
    }

    return prefs;
  }

  Future<void> _savePreferences(OnBoardUserData preferences) async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSaving = true;
      });

      final userId = _firebaseService.getCurrentUserId();
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to continue')),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }

      try {
        await _firebaseService.saveOnBoardUserData(userId, preferences);
        final dailyPlans = await _geminiService.generateWorkoutPlan(
          preferences,
        );
        final workoutPlan = WorkoutPlan(
          userId: userId,
          dailyPlans: dailyPlans,
          createdAt: DateTime.now(),
        );
        await _firebaseService.saveWorkoutPlan(workoutPlan);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const WorkoutPlanScreen()),
        );
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      } finally {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Fitness Preferences')),
      body: FutureBuilder<OnBoardUserData>(
        future: _preferencesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error loading preferences: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _preferencesFuture = _loadPreferences();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final preferences = snapshot.data!;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: preferences.weight?.toString() ?? '',
                      decoration: const InputDecoration(labelText: 'Weight'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onChanged:
                          (value) =>
                              preferences.weight = double.tryParse(value),
                    ),
                    DropdownButtonFormField<String>(
                      value: preferences.weightUnit,
                      decoration: const InputDecoration(
                        labelText: 'Weight Unit',
                      ),
                      items:
                          ['Kg', 'Lbs']
                              .map(
                                (unit) => DropdownMenuItem(
                                  value: unit,
                                  child: Text(unit),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) =>
                              setState(() => preferences.weightUnit = value!),
                      validator: (value) => value == null ? 'Required' : null,
                    ),
                    TextFormField(
                      initialValue: preferences.height?.toString() ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Height (cm)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onChanged:
                          (value) =>
                              preferences.height = double.tryParse(value),
                    ),
                    TextFormField(
                      initialValue: preferences.age?.toString() ?? '',
                      decoration: const InputDecoration(labelText: 'Age'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onChanged:
                          (value) => preferences.age = int.tryParse(value),
                    ),
                    DropdownButtonFormField<String?>(
                      value: preferences.gender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items:
                          [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Select Gender'),
                            ),
                            ...['Male', 'Female', 'Other'].map(
                              (gender) => DropdownMenuItem(
                                value: gender,
                                child: Text(gender),
                              ),
                            ),
                          ].toList(),
                      onChanged:
                          (value) => setState(() => preferences.gender = value),
                      validator: (value) => value == null ? 'Required' : null,
                    ),
                    DropdownButtonFormField<String?>(
                      value: preferences.goal,
                      decoration: const InputDecoration(labelText: 'Goal'),
                      items:
                          [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Select Goal'),
                            ),
                            ...[
                              'Lose weight',
                              'Maintain weight',
                              'Gain weight',
                            ].map(
                              (goal) => DropdownMenuItem(
                                value: goal,
                                child: Text(goal),
                              ),
                            ),
                          ].toList(),
                      onChanged:
                          (value) => setState(() => preferences.goal = value),
                      validator: (value) => value == null ? 'Required' : null,
                    ),
                    DropdownButtonFormField<String?>(
                      value: preferences.experienceLevel,
                      decoration: const InputDecoration(
                        labelText: 'Experience Level',
                      ),
                      items:
                          [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Select Experience Level'),
                            ),
                            ...['Beginner', 'Intermediate', 'Advanced'].map(
                              (level) => DropdownMenuItem(
                                value: level,
                                child: Text(level),
                              ),
                            ),
                          ].toList(),
                      onChanged:
                          (value) => setState(
                            () => preferences.experienceLevel = value,
                          ),
                      validator: (value) => value == null ? 'Required' : null,
                    ),
                    TextFormField(
                      initialValue: preferences.specialty ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Specialty (optional)',
                      ),
                      onChanged: (value) => preferences.specialty = value,
                    ),
                    const SizedBox(height: 20),
                    _isSaving
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                          onPressed: () => _savePreferences(preferences),
                          child: const Text(
                            'Save Preferences & Generate Workout',
                          ),
                        ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
