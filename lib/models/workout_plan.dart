class WorkoutPlan {
  final String userId;
  final List<DailyPlan> dailyPlans;
  final DateTime createdAt;
  final String status;
  final String? trainerFeedback;
  final String? id;

  WorkoutPlan({
    required this.userId,
    required this.dailyPlans,
    required this.createdAt,
    this.status = 'pending',
    this.trainerFeedback,
    this.id,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'dailyPlans': dailyPlans.map((plan) => plan.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'trainerFeedback': trainerFeedback,
    };
  }

  factory WorkoutPlan.fromMap(Map<String, dynamic> map, String id) {
    return WorkoutPlan(
      id: id,
      userId: map['userId'] ?? '',
      dailyPlans:
          (map['dailyPlans'] as List<dynamic>?)
              ?.map((plan) => DailyPlan.fromMap(plan as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      status: map['status'] ?? 'pending',
      trainerFeedback: map['trainerFeedback'] as String?,
    );
  }
}

class DailyPlan {
  final String day;
  final String focus;
  final List<Exercise> exercises;
  final String warmUp;
  final String coolDown;
  final String notes;

  DailyPlan({
    required this.day,
    required this.focus,
    required this.exercises,
    required this.warmUp,
    required this.coolDown,
    required this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'focus': focus,
      'exercises': exercises.map((e) => e.toMap()).toList(),
      'warmUp': warmUp,
      'coolDown': coolDown,
      'notes': notes,
    };
  }

  factory DailyPlan.fromMap(Map<String, dynamic> map) {
    return DailyPlan(
      day: map['day'] ?? '',
      focus: map['focus'] ?? '',
      exercises:
          (map['exercises'] as List<dynamic>?)
              ?.map((e) => Exercise.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      warmUp: map['warmUp'] ?? '',
      coolDown: map['coolDown'] ?? '',
      notes: map['notes'] ?? '',
    );
  }
}

class Exercise {
  final String name;
  final int? sets;
  final String? reps;
  final String? duration;

  Exercise({required this.name, this.sets, this.reps, this.duration});

  Map<String, dynamic> toMap() {
    return {'name': name, 'sets': sets, 'reps': reps, 'duration': duration};
  }

  factory Exercise.fromMap(Map<String, dynamic> map) {
    return Exercise(
      name: map['name'] ?? '',
      sets: map['sets'] as int?,
      reps: map['reps'] as String?,
      duration: map['duration'] as String?,
    );
  }
}
