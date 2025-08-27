import 'package:fitfusion/models/diet_plan_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/models/diet_preferences_model.dart';
import 'package:fitfusion/models/gemini_meal_model.dart' as gemini;
import 'package:fitfusion/screens/member/Workout Plan Feature/services/firebase_service.dart';
import 'package:fitfusion/screens/member/Workout Plan Feature/services/gemini_service.dart';

class DietPreferencesScreen extends StatefulWidget {
  const DietPreferencesScreen({super.key});

  @override
  State<DietPreferencesScreen> createState() => _DietPreferencesScreenState();
}

class _DietPreferencesScreenState extends State<DietPreferencesScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseService _firebaseService = FirebaseService();
  final GeminiService _geminiService = GeminiService();
  bool _isSaving = false;

  final DietPreferences _preferences = DietPreferences();
  final TextEditingController _dislikedFoodsController = TextEditingController();
  final TextEditingController _preferredFoodsController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();

  @override
  void dispose() {
    _dislikedFoodsController.dispose();
    _preferredFoodsController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  Future<void> _generateAndSaveDietPlan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      // Update preferences from form fields
      _preferences.dislikedFoods = _dislikedFoodsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      _preferences.preferredFoods = _preferredFoodsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      _preferences.allergies = _allergiesController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      debugPrint('Generating diet plan with preferences: ${_preferences.toMap()}');

      // Generate diet plan from preferences
      final meals = await _geminiService.generateDietPlanFromPreferences(_preferences);
      debugPrint('Successfully generated ${meals.length} meals');

      // Save to Firestore
      final userId = _firebaseService.getCurrentUserId();
      if (userId != null) {
        debugPrint('Saving preferences for user: $userId');
        await FirebaseFirestore.instance
            .collection('diet_preferences')
            .doc(userId)
            .set(_preferences.toMap());

        debugPrint('Saving diet plan for user: $userId');
        await _firebaseService.saveDietPlan(
          DietPlan(
            userId: userId,
            meals: [
              DailyMeal(
                day: 'Day 1',
                meals: meals,
                notes: 'Generated based on your preferences',
              )
            ],
            createdAt: DateTime.now(),
          ),
        );
      }

      if (mounted) {
        Navigator.pushNamed(context, '/diet_plan');
      }
    } catch (e, stackTrace) {
      debugPrint('Error generating diet plan: $e');
      debugPrint('Stack trace: $stackTrace');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating diet plan: ${e.toString()}'),
            duration: const Duration(seconds: 10),
          ),
        );
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error Details'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Error: ${e.toString()}'),
                  const SizedBox(height: 16),
                  const Text('Stack trace:'),
                  Text(stackTrace.toString()),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diet Preferences')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customize Your Diet Plan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tell us about your dietary preferences to generate a personalized meal plan.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // Diet Type
              const Text(
                'Diet Type',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _preferences.dietType,
                decoration: const InputDecoration(
                  labelText: 'Select Diet Type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  'Standard',
                  'Vegetarian',
                  'Vegan',
                  'Keto',
                  'Paleo',
                  'Mediterranean',
                  'Low Carb',
                  'Gluten Free',
                  'Dairy Free',
                ].map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(type),
                )).toList(),
                onChanged: (value) => setState(() => _preferences.dietType = value),
              ),
              const SizedBox(height: 24),

              // Calorie & Meal Count
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _preferences.calorieTarget.toString(),
                      decoration: const InputDecoration(
                        labelText: 'Daily Calories',
                        border: OutlineInputBorder(),
                        suffixText: 'kcal',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onChanged: (value) => _preferences.calorieTarget = int.tryParse(value) ?? 2000,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _preferences.mealsPerDay.toString(),
                      decoration: const InputDecoration(
                        labelText: 'Meals Per Day',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onChanged: (value) => _preferences.mealsPerDay = int.tryParse(value) ?? 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Goal
              const Text(
                'Goal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _preferences.goal,
                decoration: const InputDecoration(
                  labelText: 'Select Goal',
                  border: OutlineInputBorder(),
                ),
                items: [
                  'Weight Loss',
                  'Muscle Gain',
                  'Maintenance',
                  'Improved Health',
                  'Athletic Performance',
                ].map((goal) => DropdownMenuItem(
                  value: goal,
                  child: Text(goal),
                )).toList(),
                onChanged: (value) => setState(() => _preferences.goal = value),
              ),
              const SizedBox(height: 24),

              // Food Preferences
              const Text(
                'Food Preferences',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _preferredFoodsController,
                decoration: const InputDecoration(
                  labelText: 'Preferred Foods (comma separated)',
                  hintText: 'e.g., chicken, rice, broccoli',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dislikedFoodsController,
                decoration: const InputDecoration(
                  labelText: 'Disliked Foods (comma separated)',
                  hintText: 'e.g., mushrooms, olives, seafood',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _allergiesController,
                decoration: const InputDecoration(
                  labelText: 'Allergies (comma separated)',
                  hintText: 'e.g., nuts, dairy, shellfish',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // Macro Focus
              const Text(
                'Macro Focus',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('High Protein'),
                      value: _preferences.macroFocus['protein'] ?? false,
                      onChanged: (value) => setState(() {
                        _preferences.macroFocus = {
                          ..._preferences.macroFocus,
                          'protein': value ?? false,
                        };
                      }),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Low Carb'),
                      value: _preferences.macroFocus['carbs'] ?? false,
                      onChanged: (value) => setState(() {
                        _preferences.macroFocus = {
                          ..._preferences.macroFocus,
                          'carbs': value ?? false,
                        };
                      }),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Low Fat'),
                      value: _preferences.macroFocus['fats'] ?? false,
                      onChanged: (value) => setState(() {
                        _preferences.macroFocus = {
                          ..._preferences.macroFocus,
                          'fats': value ?? false,
                        };
                      }),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Balanced'),
                      value: _preferences.macroFocus['balanced'] ?? false,
                      onChanged: (value) => setState(() {
                        _preferences.macroFocus = {
                          ..._preferences.macroFocus,
                          'balanced': value ?? false,
                        };
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Additional Options
              const Text(
                'Additional Options',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Include Snacks'),
                      value: _preferences.includeSnacks,
                      onChanged: (value) => setState(
                        () => _preferences.includeSnacks = value ?? true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Low Sodium'),
                      value: _preferences.lowSodium,
                      onChanged: (value) => setState(
                        () => _preferences.lowSodium = value ?? false,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Low Sugar'),
                      value: _preferences.lowSugar,
                      onChanged: (value) => setState(
                        () => _preferences.lowSugar = value ?? false,
                      ),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Meal Prep'),
                      value: _preferences.includeMealPrep,
                      onChanged: (value) => setState(
                        () => _preferences.includeMealPrep = value ?? false,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Cuisine Preference
              const Text(
                'Cuisine Preference',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _preferences.cuisinePreference,
                decoration: const InputDecoration(
                  labelText: 'Select Cuisine',
                  border: OutlineInputBorder(),
                ),
                items: [
                  null,
                  'Italian',
                  'Mexican',
                  'Asian',
                  'Mediterranean',
                  'American',
                  'Indian',
                  'Middle Eastern',
                  'Mixed',
                ].map((cuisine) => DropdownMenuItem(
                  value: cuisine,
                  child: Text(cuisine ?? 'No Preference'),
                )).toList(),
                onChanged: (value) => setState(
                  () => _preferences.cuisinePreference = value,
                ),
              ),
              const SizedBox(height: 32),

              // Generate Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _generateAndSaveDietPlan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : const Text(
                          'GENERATE DIET PLAN',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}