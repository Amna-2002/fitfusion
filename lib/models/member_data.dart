class UserData {
  final String userId;
  String fitnessGoal;
  String fitnessLevel;
  String workoutType;
  double? weight;
  String weightUnit;
  String? goal;
  String? gender;
  int? age;
  double? height;
  String? experienceLevel;

  UserData({
    required this.userId,
    required this.fitnessGoal,
    required this.fitnessLevel,
    required this.workoutType,
    this.weight,
    this.weightUnit = 'kg',
    this.goal,
    this.gender,
    this.age,
    this.height,
    this.experienceLevel,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fitnessGoal': fitnessGoal,
      'fitnessLevel': fitnessLevel,
      'workoutType': workoutType,
      'weight': weight,
      'weightUnit': weightUnit,
      'goal': goal,
      'gender': gender,
      'age': age,
      'height': height,
      'experienceLevel': experienceLevel,
    };
  }

  factory UserData.fromMap(Map<String, dynamic> map) {
    return UserData(
      userId: map['userId'] ?? '',
      fitnessGoal: map['fitnessGoal'] ?? 'Weight Loss',
      fitnessLevel: map['fitnessLevel'] ?? 'Beginner',
      workoutType: map['workoutType'] ?? 'Home',
      weight: (map['weight'] as num?)?.toDouble(),
      weightUnit: map['weightUnit'] ?? 'kg',
      goal: map['goal'] as String?,
      gender: map['gender'] as String?,
      age: (map['age'] as num?)?.toInt(),
      height: (map['height'] as num?)?.toDouble(),
      experienceLevel: map['experienceLevel'] as String?,
    );
  }
}
