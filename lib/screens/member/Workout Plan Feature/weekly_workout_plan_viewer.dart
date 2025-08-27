import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WorkoutPlanScreen extends StatefulWidget {
  const WorkoutPlanScreen({super.key});

  @override
  _WorkoutPlanScreenState createState() => _WorkoutPlanScreenState();
}

class _WorkoutPlanScreenState extends State<WorkoutPlanScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<WorkoutPlan> _workoutPlans = [];
  WorkoutPlan? _selectedPlan;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkoutPlans();
  }

  Future<void> _loadWorkoutPlans() async {
    final userId = _firebaseService.getCurrentUserId();
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to view your plans')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    final plans = await _firebaseService.getAllWorkoutPlans(userId);
    setState(() {
      _workoutPlans = plans;
      _selectedPlan = plans.isNotEmpty ? plans.first : null;
      _isLoading = false;
    });
  }

  // Helper method to get color based on status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Workout Plans'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadWorkoutPlans,
            tooltip: 'Refresh Plans',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _workoutPlans.isEmpty
              ? const Center(
                  child: Text(
                    'No workout plans found. Create a workout plan first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : _buildWorkoutPlanContent(),
    );
  }

  Widget _buildWorkoutPlanContent() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Workout Plans',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildPlanList(),
            const SizedBox(height: 24),
            if (_selectedPlan != null) _buildSelectedPlanDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _workoutPlans.length,
      itemBuilder: (context, index) {
        final plan = _workoutPlans[index];
        final isSelected = _selectedPlan == plan;
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: Checkbox(
              value: isSelected,
              onChanged: (value) {
                setState(() {
                  _selectedPlan = value! ? plan : null;
                });
              },
            ),
            title: Text('Plan ${index + 1}'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('MMMM d, yyyy').format(plan.createdAt),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text(
                      'Status: ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(plan.status).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        plan.status.toUpperCase(),
                        style: TextStyle(
                          color: _getStatusColor(plan.status),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            onTap: () {
              setState(() {
                _selectedPlan = plan;
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildSelectedPlanDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Selected Plan Details',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        // Status and Trainer Feedback section
        if (_selectedPlan!.status != 'pending' || 
            (_selectedPlan!.trainerFeedback != null && 
             _selectedPlan!.trainerFeedback!.isNotEmpty))
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getStatusColor(_selectedPlan!.status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _getStatusColor(_selectedPlan!.status).withOpacity(0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _selectedPlan!.status == 'approved'
                          ? Icons.check_circle
                          : _selectedPlan!.status == 'rejected'
                              ? Icons.cancel
                              : Icons.pending,
                      color: _getStatusColor(_selectedPlan!.status),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Status: ${_selectedPlan!.status.toUpperCase()}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(_selectedPlan!.status),
                      ),
                    ),
                  ],
                ),
                if (_selectedPlan!.trainerFeedback != null &&
                    _selectedPlan!.trainerFeedback!.isNotEmpty) ...[  
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.feedback, color: Colors.blue),
                      const SizedBox(width: 8),
                      const Text(
                        'Trainer Feedback:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_selectedPlan!.trainerFeedback!),
                ],
              ],
            ),
          ),
        const SizedBox(height: 24),
        // Daily Plan List
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _selectedPlan!.dailyPlans.length,
          itemBuilder: (context, index) {
            final dailyPlan = _selectedPlan!.dailyPlans[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 2,
              child: ExpansionTile(
                title: Text(
                  dailyPlan.day,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('Focus: ${dailyPlan.focus}'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Exercises:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: const [
                              DataColumn(
                                label: Text('Exercise'),
                              ),
                              DataColumn(
                                label: Text('Sets'),
                              ),
                              DataColumn(
                                label: Text('Reps'),
                              ),
                              DataColumn(
                                label: Text('Duration'),
                              ),
                            ],
                            rows: dailyPlan.exercises.map((exercise) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(exercise.name),
                                  ),
                                  DataCell(
                                    Text(
                                      exercise.sets?.toString() ?? '-',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      exercise.reps ?? '-',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      exercise.duration ?? '-',
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (dailyPlan.warmUp.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              'Warm-up: ${dailyPlan.warmUp}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        if (dailyPlan.coolDown.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              'Cool-down: ${dailyPlan.coolDown}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        if (dailyPlan.notes.isNotEmpty)
                          Text(
                            'Notes: ${dailyPlan.notes}',
                            style: const TextStyle(fontSize: 14),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
