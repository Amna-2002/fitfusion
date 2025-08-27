class UserPreferences {
  final String userId;
  final String fitnessGoal;
  final String fitnessLevel;
  final String workoutType;

  UserPreferences({
    required this.userId,
    required this.fitnessGoal,
    required this.fitnessLevel,
    required this.workoutType,
  });

  // Convert object to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fitnessGoal': fitnessGoal,
      'fitnessLevel': fitnessLevel,
      'workoutType': workoutType,
    };
  }

  // Create object from Firestore map
  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    return UserPreferences(
      userId: map['userId'] ?? '',
      fitnessGoal: map['fitnessGoal'] ?? '',
      fitnessLevel: map['fitnessLevel'] ?? '',
      workoutType: map['workoutType'] ?? '',
    );
  }
}
