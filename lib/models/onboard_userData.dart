class OnBoardUserData {
  double? weight;
  String weightUnit;
  String? goal;
  String? gender;
  int? age;
  double? height;
  String? experienceLevel;
  String? specialty; // Added specialty field

  OnBoardUserData({
    this.weight = 0.0,
    this.weightUnit = 'Kg',
    this.goal = '',
    this.gender = '',
    this.age = 0,
    this.height = 0.0,
    this.experienceLevel = '',
    this.specialty = '', // Default to empty string
  });

  Map<String, dynamic> toMap() {
    return {
      'weight': weight,
      'weightUnit': weightUnit,
      'goal': goal,
      'gender': gender,
      'age': age,
      'height': height,
      'experienceLevel': experienceLevel,
      'specialty': specialty, // Include in map
    };
  }

  factory OnBoardUserData.fromMap(Map<String, dynamic> json) {
    return OnBoardUserData(
      weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
      weightUnit: json['weightUnit'] as String? ?? 'Kg',
      goal: json['goal'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      height: (json['height'] as num?)?.toDouble() ?? 0.0,
      experienceLevel: json['experienceLevel'] as String? ?? '',
      specialty: json['specialty'] as String? ?? '', // Parse specialty
    );
  }
}
