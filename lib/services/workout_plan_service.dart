// import 'package:cloud_firestore/cloud_firestore.dart';
// import '../models/workout_plan.dart';

// class WorkoutPlanService {
//   final CollectionReference _plans = FirebaseFirestore.instance.collection(
//     'workout_plans',
//   );

//   Future<void> addWorkoutPlan(WorkoutPlan plan) async {
//     try {
//       await _plans.doc(plan.id).set(plan.toJson());
//     } catch (e) {
//       throw Exception('Failed to add workout plan: $e');
//     }
//   }

//   Future<List<WorkoutPlan>> getUserWorkoutPlans(String userId) async {
//     try {
//       QuerySnapshot query =
//           await _plans.where('clientId', isEqualTo: userId).get();
//       return query.docs
//           .map(
//             (doc) => WorkoutPlan.fromJson(doc.data() as Map<String, dynamic>),
//           )
//           .toList();
//     } catch (e) {
//       throw Exception('Failed to fetch workout plans: $e');
//     }
//   }
// }
