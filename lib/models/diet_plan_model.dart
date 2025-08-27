// File: diet_plan_model.dart
import 'package:fitfusion/models/gemini_meal_model.dart'; // Import the consolidated Meal class

class DietPlan {
  final String userId;
  final List<DailyMeal> meals;
  final DateTime createdAt;
  final String status;
  final String? trainerFeedback;
  final String? id;

  DietPlan({
    required this.userId,
    required this.meals,
    required this.createdAt,
    this.status = 'pending',
    this.trainerFeedback,
    this.id,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'meals': meals.map((meal) => meal.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'trainerFeedback': trainerFeedback,
    };
  }

  factory DietPlan.fromMap(Map<String, dynamic> map, String id) {
    return DietPlan(
      id: id,
      userId: map['userId']?.toString() ?? '',
      meals:
          (map['meals'] as List<dynamic>?)
              ?.map((meal) => DailyMeal.fromMap(meal as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      status: map['status']?.toString() ?? 'pending',
      trainerFeedback: map['trainerFeedback']?.toString(),
    );
  }
}

class DailyMeal {
  final String day;
  final List<Meal> meals; // Use Meal from gemini_meal_model.dart
  final String notes;

  DailyMeal({required this.day, required this.meals, required this.notes});

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'meals': meals.map((m) => m.toMap()).toList(),
      'notes': notes,
    };
  }

  factory DailyMeal.fromMap(Map<String, dynamic> map) {
    return DailyMeal(
      day: map['day']?.toString() ?? '',
      meals:
          (map['meals'] as List<dynamic>?)
              ?.map((m) => Meal.fromMap(m as Map<String, dynamic>))
              .toList() ??
          [],
      notes: map['notes']?.toString() ?? '',
    );
  }
}
