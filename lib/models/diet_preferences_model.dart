// Diet Preferences Model

class DietPreferences {
  String? dietType; // Vegetarian, Vegan, Keto, Paleo, Mediterranean, etc.
  List<String> allergies; // Nuts, Dairy, Gluten, Shellfish, etc.
  List<String> dislikedFoods; // Foods to avoid
  List<String> preferredFoods; // Foods to include
  int mealsPerDay; // Number of meals per day
  bool includeMealPrep; // Whether to include meal prep instructions
  bool includeSnacks; // Whether to include snacks
  int calorieTarget; // Daily calorie target
  String? goal; // Weight loss, muscle gain, maintenance
  Map<String, bool> macroFocus; // Protein, Carbs, Fats
  bool lowSodium; // Low sodium diet
  bool lowSugar; // Low sugar diet
  String? cuisinePreference; // Italian, Mexican, Asian, etc.
  String? budgetLevel; // Low, Medium, High
  String? timeConstraint; // Quick meals, Elaborate meals

  DietPreferences({
    this.dietType,
    this.allergies = const [],
    this.dislikedFoods = const [],
    this.preferredFoods = const [],
    this.mealsPerDay = 3,
    this.includeMealPrep = false,
    this.includeSnacks = true,
    this.calorieTarget = 2000,
    this.goal,
    this.macroFocus = const {'protein': false, 'carbs': false, 'fats': false},
    this.lowSodium = false,
    this.lowSugar = false,
    this.cuisinePreference,
    this.budgetLevel,
    this.timeConstraint,
  });

  factory DietPreferences.fromMap(Map<String, dynamic> map) {
    return DietPreferences(
      dietType: map['dietType'] as String?,
      allergies: List<String>.from(map['allergies'] ?? []),
      dislikedFoods: List<String>.from(map['dislikedFoods'] ?? []),
      preferredFoods: List<String>.from(map['preferredFoods'] ?? []),
      mealsPerDay: map['mealsPerDay'] as int? ?? 3,
      includeMealPrep: map['includeMealPrep'] as bool? ?? false,
      includeSnacks: map['includeSnacks'] as bool? ?? true,
      calorieTarget: map['calorieTarget'] as int? ?? 2000,
      goal: map['goal'] as String?,
      macroFocus: Map<String, bool>.from(
        map['macroFocus'] ?? {'protein': false, 'carbs': false, 'fats': false},
      ),
      lowSodium: map['lowSodium'] as bool? ?? false,
      lowSugar: map['lowSugar'] as bool? ?? false,
      cuisinePreference: map['cuisinePreference'] as String?,
      budgetLevel: map['budgetLevel'] as String?,
      timeConstraint: map['timeConstraint'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dietType': dietType,
      'allergies': allergies,
      'dislikedFoods': dislikedFoods,
      'preferredFoods': preferredFoods,
      'mealsPerDay': mealsPerDay,
      'includeMealPrep': includeMealPrep,
      'includeSnacks': includeSnacks,
      'calorieTarget': calorieTarget,
      'goal': goal,
      'macroFocus': macroFocus,
      'lowSodium': lowSodium,
      'lowSugar': lowSugar,
      'cuisinePreference': cuisinePreference,
      'budgetLevel': budgetLevel,
      'timeConstraint': timeConstraint,
    };
  }

  DietPreferences copyWith({
    String? dietType,
    List<String>? allergies,
    List<String>? dislikedFoods,
    List<String>? preferredFoods,
    int? mealsPerDay,
    bool? includeMealPrep,
    bool? includeSnacks,
    int? calorieTarget,
    String? goal,
    Map<String, bool>? macroFocus,
    bool? lowSodium,
    bool? lowSugar,
    String? cuisinePreference,
    String? budgetLevel,
    String? timeConstraint,
  }) {
    return DietPreferences(
      dietType: dietType ?? this.dietType,
      allergies: allergies ?? this.allergies,
      dislikedFoods: dislikedFoods ?? this.dislikedFoods,
      preferredFoods: preferredFoods ?? this.preferredFoods,
      mealsPerDay: mealsPerDay ?? this.mealsPerDay,
      includeMealPrep: includeMealPrep ?? this.includeMealPrep,
      includeSnacks: includeSnacks ?? this.includeSnacks,
      calorieTarget: calorieTarget ?? this.calorieTarget,
      goal: goal ?? this.goal,
      macroFocus: macroFocus ?? this.macroFocus,
      lowSodium: lowSodium ?? this.lowSodium,
      lowSugar: lowSugar ?? this.lowSugar,
      cuisinePreference: cuisinePreference ?? this.cuisinePreference,
      budgetLevel: budgetLevel ?? this.budgetLevel,
      timeConstraint: timeConstraint ?? this.timeConstraint,
    );
  }
}
