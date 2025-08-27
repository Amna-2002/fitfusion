import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/screens/trainer/trainer_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class WorkoutPlanCustomizationScreen extends StatefulWidget {
  final String? memberId;
  final String? planId;

  const WorkoutPlanCustomizationScreen({super.key, this.memberId, this.planId});

  @override
  State<WorkoutPlanCustomizationScreen> createState() =>
      _WorkoutPlanCustomizationScreenState();
}

class _WorkoutPlanCustomizationScreenState
    extends State<WorkoutPlanCustomizationScreen> {
  final TrainerService _trainerService = TrainerService();
  final UserService _userService = UserService();

  bool _isLoading = true;
  String? _errorMessage;
  List<WorkoutPlan> _workoutPlans = [];
  Map<String, dynamic>? _memberDetails;
  List<Map<String, dynamic>> _assignedMembers = [];
  bool _showMemberSelection = false;

  // Controllers for editing
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Always load assigned members first - using the same approach as in diet_plan_customization.dart
      await _fetchAssignedMembers();

      if (widget.memberId != null) {
        // Load specific member details and plans
        final userDetails = await _userService.getUserDetails(widget.memberId!);
        if (userDetails != null) {
          setState(() {
            _memberDetails = {
              'id': userDetails.id,
              'name': userDetails.name,
              'email': userDetails.email,
              'profileImage': userDetails.photoUrl,
            };
          });
        }
        final plans = await _trainerService.getMemberWorkoutPlans(
          widget.memberId!,
        );
        setState(() {
          _workoutPlans = plans;
          _isLoading = false;
          _showMemberSelection = false;
        });
      } else if (widget.planId != null) {
        // Load specific plan
        final planDoc =
            await FirebaseFirestore.instance
                .collection('workout_plans')
                .doc(widget.planId)
                .get();
        if (planDoc.exists) {
          final plan = WorkoutPlan.fromMap(planDoc.data()!, planDoc.id);
          final userDetails = await _userService.getUserDetails(plan.userId);
          if (userDetails != null) {
            setState(() {
              _memberDetails = {
                'id': userDetails.id,
                'name': userDetails.name,
                'email': userDetails.email,
                'profileImage': userDetails.photoUrl,
              };
            });
          }
          setState(() {
            _workoutPlans = [plan];
            _isLoading = false;
            _showMemberSelection = false;
          });
        } else {
          setState(() {
            _errorMessage = 'Workout plan not found';
            _isLoading = false;
          });
        }
      } else {
        // Show member selection screen by default
        setState(() {
          _showMemberSelection = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _updatePlanStatus(String planId, String status) async {
    try {
      await _trainerService.updateWorkoutPlan(planId, {
        'status': status,
        'trainerFeedback': _feedbackController.text.trim(),
        'reviewedAt': DateTime.now().toIso8601String(),
        'reviewedBy': FirebaseAuth.instance.currentUser!.uid,
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Plan $status successfully')));

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error updating plan: $e')));
    }
  }

  void _showFeedbackDialog(String planId, String currentStatus) {
    _feedbackController.text =
        _workoutPlans.firstWhere((plan) => plan.id == planId).trainerFeedback ??
        '';

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Provide Feedback'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _feedbackController,
                  decoration: InputDecoration(
                    labelText: 'Feedback',
                    hintText: 'Enter your feedback for this plan',
                  ),
                  maxLines: 5,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _updatePlanStatus(
                    planId,
                    currentStatus == 'approved' ? 'pending' : 'approved',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                ),
                child: Text(
                  currentStatus == 'approved' ? 'Unapprove' : 'Approve',
                ),
              ),
              if (currentStatus != 'rejected')
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _updatePlanStatus(planId, 'rejected');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorColor,
                  ),
                  child: Text('Reject'),
                ),
            ],
          ),
    );
  }

  void _showEditPlanDialog(WorkoutPlan plan) {
    // Create a copy of the plan for editing
    final editedDailyPlans = List<DailyPlan>.from(plan.dailyPlans);
    
    // Store scaffold messenger to avoid context issues after async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text('Edit Workout Plan'),
            backgroundColor: AppTheme.primaryColor,
            leading: IconButton(
              icon: Icon(Icons.close),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    await _trainerService.updateWorkoutPlan(plan.id!, {
                      'dailyPlans': editedDailyPlans.map((p) => p.toMap()).toList(),
                      'updatedAt': DateTime.now().toIso8601String(),
                      'updatedBy': FirebaseAuth.instance.currentUser!.uid,
                    });
                    
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Plan updated successfully')),
                      );
                      _loadData();
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Error updating plan: $e')),
                      );
                    }
                  }
                },
                child: Text(
                  'SAVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: Container(
            color: Colors.grey[100],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView.builder(
                itemCount: editedDailyPlans.length,
                itemBuilder: (context, i) {
                  return Card(
                    margin: EdgeInsets.only(bottom: 16.0),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _buildDailyPlanEditor(
                        editedDailyPlans[i],
                        i,
                        (index, updatedPlan) {
                          editedDailyPlans[index] = updatedPlan;
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyPlanEditor(
    DailyPlan dailyPlan,
    int index,
    Function(int, DailyPlan) onUpdate,
  ) {
    final focusController = TextEditingController(text: dailyPlan.focus);
    final warmUpController = TextEditingController(text: dailyPlan.warmUp);
    final coolDownController = TextEditingController(text: dailyPlan.coolDown);
    final notesController = TextEditingController(text: dailyPlan.notes);

    // Create a copy of exercises for editing
    final exercises = List<Exercise>.from(dailyPlan.exercises);

    return ExpansionTile(
      title: Text('Day ${dailyPlan.day}'),
      initiallyExpanded: true,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: focusController,
                  decoration: InputDecoration(
                    labelText: 'Focus Area',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    final updatedPlan = DailyPlan(
                      day: dailyPlan.day,
                      focus: value,
                      exercises: exercises,
                      warmUp: warmUpController.text,
                      coolDown: coolDownController.text,
                      notes: notesController.text,
                    );
                    onUpdate(index, updatedPlan);
                  },
                ),
              ),
              Container(
                margin: EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: warmUpController,
                  decoration: InputDecoration(
                    labelText: 'Warm Up',
                    hintText: 'Describe warm-up activities',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    final updatedPlan = DailyPlan(
                      day: dailyPlan.day,
                      focus: focusController.text,
                      exercises: exercises,
                      warmUp: value,
                      coolDown: coolDownController.text,
                      notes: notesController.text,
                    );
                    onUpdate(index, updatedPlan);
                  },
                ),
              ),
              Container(
                margin: EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: coolDownController,
                  decoration: InputDecoration(
                    labelText: 'Cool Down',
                    hintText: 'Describe cool-down activities',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    final updatedPlan = DailyPlan(
                      day: dailyPlan.day,
                      focus: focusController.text,
                      exercises: exercises,
                      warmUp: warmUpController.text,
                      coolDown: value,
                      notes: notesController.text,
                    );
                    onUpdate(index, updatedPlan);
                  },
                ),
              ),
              Container(
                margin: EdgeInsets.only(bottom: 16),
                child: TextField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Additional instructions for this day',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: 3,
                  onChanged: (value) {
                    final updatedPlan = DailyPlan(
                      day: dailyPlan.day,
                      focus: focusController.text,
                      exercises: exercises,
                      warmUp: warmUpController.text,
                      coolDown: coolDownController.text,
                      notes: value,
                    );
                    onUpdate(index, updatedPlan);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text('Exercises:', style: TextStyle(fontWeight: FontWeight.bold)),
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: exercises.length,
                itemBuilder: (context, exIndex) {
                  final exercise = exercises[exIndex];
                  final nameController = TextEditingController(
                    text: exercise.name,
                  );
                  final setsController = TextEditingController(
                    text: exercise.sets?.toString() ?? '',
                  );
                  final repsController = TextEditingController(
                    text: exercise.reps ?? '',
                  );
                  final durationController = TextEditingController(
                    text: exercise.duration ?? '',
                  );

                  return Card(
                    margin: EdgeInsets.symmetric(vertical: 4),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: nameController,
                            decoration: InputDecoration(
                              labelText: 'Exercise Name',
                            ),
                            onChanged: (value) {
                              exercises[exIndex] = Exercise(
                                name: value,
                                sets: int.tryParse(setsController.text),
                                reps: repsController.text,
                                duration: durationController.text,
                              );
                              onUpdate(
                                index,
                                DailyPlan(
                                  day: dailyPlan.day,
                                  focus: focusController.text,
                                  exercises: exercises,
                                  warmUp: warmUpController.text,
                                  coolDown: coolDownController.text,
                                  notes: notesController.text,
                                ),
                              );
                            },
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: setsController,
                                  decoration: InputDecoration(
                                    labelText: 'Sets',
                                  ),
                                  keyboardType: TextInputType.number,
                                  onChanged: (value) {
                                    exercises[exIndex] = Exercise(
                                      name: nameController.text,
                                      sets: int.tryParse(value),
                                      reps: repsController.text,
                                      duration: durationController.text,
                                    );
                                    onUpdate(
                                      index,
                                      DailyPlan(
                                        day: dailyPlan.day,
                                        focus: focusController.text,
                                        exercises: exercises,
                                        warmUp: warmUpController.text,
                                        coolDown: coolDownController.text,
                                        notes: notesController.text,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: repsController,
                                  decoration: InputDecoration(
                                    labelText: 'Reps',
                                  ),
                                  onChanged: (value) {
                                    exercises[exIndex] = Exercise(
                                      name: nameController.text,
                                      sets: int.tryParse(setsController.text),
                                      reps: value,
                                      duration: durationController.text,
                                    );
                                    onUpdate(
                                      index,
                                      DailyPlan(
                                        day: dailyPlan.day,
                                        focus: focusController.text,
                                        exercises: exercises,
                                        warmUp: warmUpController.text,
                                        coolDown: coolDownController.text,
                                        notes: notesController.text,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          TextField(
                            controller: durationController,
                            decoration: InputDecoration(labelText: 'Duration'),
                            onChanged: (value) {
                              exercises[exIndex] = Exercise(
                                name: nameController.text,
                                sets: int.tryParse(setsController.text),
                                reps: repsController.text,
                                duration: value,
                              );
                              onUpdate(
                                index,
                                DailyPlan(
                                  day: dailyPlan.day,
                                  focus: focusController.text,
                                  exercises: exercises,
                                  warmUp: warmUpController.text,
                                  coolDown: coolDownController.text,
                                  notes: notesController.text,
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete,
                              color: AppTheme.errorColor,
                            ),
                            onPressed: () {
                              exercises.removeAt(exIndex);
                              onUpdate(
                                index,
                                DailyPlan(
                                  day: dailyPlan.day,
                                  focus: focusController.text,
                                  exercises: exercises,
                                  warmUp: warmUpController.text,
                                  coolDown: coolDownController.text,
                                  notes: notesController.text,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              ElevatedButton.icon(
                icon: Icon(Icons.add),
                label: Text('Add Exercise'),
                onPressed: () {
                  exercises.add(Exercise(name: 'New Exercise'));
                  onUpdate(
                    index,
                    DailyPlan(
                      day: dailyPlan.day,
                      focus: focusController.text,
                      exercises: exercises,
                      warmUp: warmUpController.text,
                      coolDown: coolDownController.text,
                      notes: notesController.text,
                    ),
                  );
                },
              ),
              Divider(),
            ],
          ),
        ),
      ],
    );
  }

  // Helper method to build the member header section
  Widget _buildMemberHeader() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.grey[200],
              child: const Icon(Icons.person, size: 30, color: Colors.grey),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _memberDetails!['name'] ?? 'Unknown Member',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _memberDetails!['email'] ?? '',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _memberDetails = null;
                  _workoutPlans = [];
                  _showMemberSelection = true;
                });
              },
              tooltip: 'Back to Members',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workout Plan Management'), elevation: 0),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: AppTheme.errorColor),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _showMemberSelection
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _buildMemberSelectionScreen(),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_memberDetails != null) ...[
                            _buildMemberHeader(),
                            const SizedBox(height: 16),
                          ],
                          if (_workoutPlans.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'No workout plans found for this member.',
                                      style: TextStyle(fontSize: 18),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: _loadData,
                                      child: const Text('Refresh'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _workoutPlans.length,
                              itemBuilder: (context, index) {
                                return _buildWorkoutPlanCard(_workoutPlans[index]);
                              },
                            ),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildWorkoutPlanCard(WorkoutPlan plan) {
    Color statusColor;
    IconData statusIcon;

    switch (plan.status) {
      case 'approved':
        statusColor = AppTheme.successColor;
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = AppTheme.errorColor;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = AppTheme.warningColor;
        statusIcon = Icons.pending;
    }

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(Icons.fitness_center, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Workout Plan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      SizedBox(width: 4),
                      Text(
                        plan.status.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Created: ${DateFormat('MMM dd, yyyy').format(plan.createdAt)}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                SizedBox(height: 8),
                if (plan.trainerFeedback != null &&
                    plan.trainerFeedback!.isNotEmpty) ...[
                  Text(
                    'Feedback:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Container(
                    margin: EdgeInsets.only(top: 8),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Text(plan.trainerFeedback!),
                  ),
                ],
                SizedBox(height: 16),
                ExpansionTile(
                  title: Text('View Plan Details'),
                  children: [
                    ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: plan.dailyPlans.length,
                      itemBuilder: (context, index) {
                        final dailyPlan = plan.dailyPlans[index];
                        return _buildDailyPlanTile(dailyPlan);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  icon: Icon(Icons.edit),
                  label: Text('Edit Plan'),
                  onPressed: () => _showEditPlanDialog(plan),
                ),
                SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: Icon(Icons.feedback),
                  label: Text('Review'),
                  onPressed: () => _showFeedbackDialog(plan.id!, plan.status),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyPlanTile(DailyPlan dailyPlan) {
    return ExpansionTile(
      title: Text('Day ${dailyPlan.day}: ${dailyPlan.focus}'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (dailyPlan.warmUp.isNotEmpty) ...[
                Text('Warm Up:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(dailyPlan.warmUp),
                SizedBox(height: 8),
              ],
              Text('Exercises:', style: TextStyle(fontWeight: FontWeight.bold)),
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: dailyPlan.exercises.length,
                itemBuilder: (context, index) {
                  final exercise = dailyPlan.exercises[index];
                  return ListTile(
                    dense: true,
                    title: Text(exercise.name),
                    subtitle: Text(
                      [
                        if (exercise.sets != null) '${exercise.sets} sets',
                        if (exercise.reps != null && exercise.reps!.isNotEmpty)
                          '${exercise.reps} reps',
                        if (exercise.duration != null &&
                            exercise.duration!.isNotEmpty)
                          'Duration: ${exercise.duration}',
                      ].join(' • '),
                    ),
                  );
                },
              ),
              if (dailyPlan.coolDown.isNotEmpty) ...[
                SizedBox(height: 8),
                Text(
                  'Cool Down:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(dailyPlan.coolDown),
              ],
              if (dailyPlan.notes.isNotEmpty) ...[
                SizedBox(height: 8),
                Text('Notes:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(dailyPlan.notes),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Member selection screen
  Widget _buildMemberSelectionScreen() {
    if (_assignedMembers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'No members are assigned to you yet.',
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Assigned Members',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        const Text(
          'Select a member to view and edit their workout plans:',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.7,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: _assignedMembers.length,
          itemBuilder: (context, index) {
            final member = _assignedMembers[index];
            return _buildMemberCard(member);
          },
        ),
      ],
    );
  }

  // Member card widget
  Widget _buildMemberCard(Map<String, dynamic> member) {
    return GestureDetector(
      onTap: () => _loadMemberPlans(member['id']),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.grey[200],
                child: const Icon(Icons.person, size: 40, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Text(
                member['name'] ?? 'Unknown Member',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _loadMemberPlans(member['id']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lightCardColor,
                  foregroundColor: Colors.black,
                ),
                child: const Text('View Plans'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to load member plans
  Future<void> _loadMemberPlans(String memberId) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final userDetails = await _userService.getUserById(memberId);
      final plans = await _trainerService.getMemberWorkoutPlans(memberId);
      
      setState(() {
        _memberDetails = {
          'id': userDetails!.id,
          'name': userDetails.name,
          'email': userDetails.email,
          'profileImage': userDetails.photoUrl,
        };
        _workoutPlans = plans;
        _showMemberSelection = false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading member data: $e';
        _isLoading = false;
      });
    }
  }

  // Fetch assigned members using the same logic as diet_plan_customization.dart
  Future<void> _fetchAssignedMembers() async {
    try {
      final userService = Provider.of<UserService>(context, listen: false);
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'User not logged in';
        });
        return;
      }

      // Fetch assigned members from gym_subscriptions using user_id
      final subscriptionsQuery =
          await FirebaseFirestore.instance
              .collection('gym_subscriptions')
              .where('trainer_id', isEqualTo: currentUserId)
              .where('status', isEqualTo: 'active')
              .get();

      final members = <Map<String, dynamic>>[];
      for (var doc in subscriptionsQuery.docs) {
        final userId = doc.data()['user_id'] as String?;
        if (userId != null) {
          final member = await userService.getUserDetails(userId);
          if (member != null) {
            members.add({
              'id': member.id,
              'name': member.name.isNotEmpty ? member.name : member.email,
              'email': member.email,
              'profileImage': member.photoUrl,
            });
          }
        }
      }

      setState(() {
        _assignedMembers = members;
      });
    } catch (e) {
      // Don't set error message here, as we might be loading the plan
    }
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }
}
