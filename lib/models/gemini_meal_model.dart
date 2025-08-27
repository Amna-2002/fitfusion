class Meal {
  final String name;
  final String time;
  final List<Food> foods;
  final String totalCalories;
  final String notes;
  final String? totalProtein;
  final String? totalCarbs;
  final String? totalFat;

  Meal({
    required this.name,
    required this.time,
    required this.foods,
    required this.totalCalories,
    required this.notes,
    this.totalProtein,
    this.totalCarbs,
    this.totalFat,
  });

  factory Meal.fromMap(Map<String, dynamic> map) {
    return Meal(
      name: map['name']?.toString() ?? '',
      time: map['time']?.toString() ?? '',
      foods:
          (map['foods'] as List<dynamic>?)
              ?.map((food) => Food.fromMap(food as Map<String, dynamic>))
              .toList() ??
          [],
      totalCalories: map['totalCalories']?.toString() ?? '0',
      notes: map['notes']?.toString() ?? '',
      totalProtein: map['totalProtein']?.toString(),
      totalCarbs: map['totalCarbs']?.toString(),
      totalFat: map['totalFat']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'time': time,
      'foods': foods.map((food) => food.toMap()).toList(),
      'totalCalories': totalCalories,
      'notes': notes,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
    };
  }
}

class Food {
  final String name;
  final String quantity;
  final String calories;
  final String? protein;
  final String? carbs;
  final String? fat;

  Food({
    required this.name,
    required this.quantity,
    required this.calories,
    this.protein,
    this.carbs,
    this.fat,
  });

  factory Food.fromMap(Map<String, dynamic> map) {
    return Food(
      name: map['name']?.toString() ?? '',
      quantity: map['quantity']?.toString() ?? '',
      calories: map['calories']?.toString() ?? '0',
      protein: map['protein']?.toString(),
      carbs: map['carbs']?.toString(),
      fat: map['fat']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }
}
