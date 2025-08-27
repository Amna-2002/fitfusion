import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/goal_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// Implements UC-17: Goal Setting
// Allows members to set fitness goals
class GoalSettingScreen extends StatefulWidget {
  const GoalSettingScreen({super.key});

  @override
  _GoalSettingScreenState createState() => _GoalSettingScreenState();
}

class _GoalSettingScreenState extends State<GoalSettingScreen> {
  final _goalController = TextEditingController();
  final _targetDateController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  List<Map<String, dynamic>> _goals = [];
  String _selectedCategory = 'weight_loss';
  
  final List<Map<String, String>> _categories = [
    {'id': 'weight_loss', 'name': 'Weight Loss'},
    {'id': 'muscle_gain', 'name': 'Muscle Gain'},
    {'id': 'endurance', 'name': 'Endurance'},
    {'id': 'flexibility', 'name': 'Flexibility'},
    {'id': 'general', 'name': 'General Fitness'},
  ];
  
  @override
  void initState() {
    super.initState();
    _fetchGoals();
  }
  
  @override
  void dispose() {
    _goalController.dispose();
    _targetDateController.dispose();
    super.dispose();
  }
  
  Future<void> _fetchGoals() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final goalService = Provider.of<GoalService>(context, listen: false);
      final goals = await goalService.getUserGoals();
      
      setState(() {
        _goals = goals;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching goals: $e')),
      );
    }
  }
  
  Future<void> _saveGoal() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    try {
      final goalService = Provider.of<GoalService>(context, listen: false);
      
      // Parse target date
      final targetDate = DateFormat('yyyy-MM-dd').parse(_targetDateController.text);
      
      // Ensure target date is in the future
      if (targetDate.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Target date must be in the future')),
        );
        return;
      }
      
      await goalService.addGoal(
        _goalController.text,
        targetDate,
        _selectedCategory,
      );
      
      // Clear form
      _goalController.clear();
      _targetDateController.clear();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal saved successfully')),
      );
      
      // Refresh goals
      _fetchGoals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving goal: $e')),
      );
    }
  }
  
  Future<void> _updateGoalProgress(String goalId, int progress) async {
    try {
      final goalService = Provider.of<GoalService>(context, listen: false);
      await goalService.updateGoalProgress(goalId, progress);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal progress updated')),
      );
      
      // Refresh goals
      _fetchGoals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating goal progress: $e')),
      );
    }
  }
  
  Future<void> _deleteGoal(String goalId) async {
    try {
      final goalService = Provider.of<GoalService>(context, listen: false);
      await goalService.deleteGoal(goalId);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal deleted')),
      );
      
      // Refresh goals
      _fetchGoals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting goal: $e')),
      );
    }
  }
  
  void _showUpdateProgressDialog(String goalId, int currentProgress) {
    int progress = currentProgress;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Update Progress'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Progress: $progress%'),
                  Slider(
                    value: progress.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    label: '$progress%',
                    onChanged: (double value) {
                      setState(() {
                        progress = value.round();
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _updateGoalProgress(goalId, progress);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set Fitness Goals')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Goal form
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Add New Goal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        
                        // Goal description
                        CustomTextField(
                          label: 'Goal Description (e.g., Lose 5kg)',
                          controller: _goalController,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a goal description';
                            }
                            return null;
                          },
                        ),
                        
                        // Target date
                        CustomTextField(
                          label: 'Target Date (YYYY-MM-DD)',
                          controller: _targetDateController,
                          keyboardType: TextInputType.datetime,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a target date';
                            }
                            try {
                              DateFormat('yyyy-MM-dd').parse(value);
                            } catch (e) {
                              return 'Please enter a valid date in YYYY-MM-DD format';
                            }
                            return null;
                          },
                        ),
                        
                        // Category dropdown
                        DropdownButtonFormField<String>(
                          value: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Goal Category',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: _categories.map((category) {
                            return DropdownMenuItem<String>(
                              value: category['id'],
                              child: Text(category['name']!),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              setState(() {
                                _selectedCategory = newValue;
                              });
                            }
                          },
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Save button
                        CustomButton(
                          text: 'Save Goal',
                          onPressed: _saveGoal,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Goals list
                  const Text('Your Goals', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Expanded(
                    child: _goals.isEmpty
                        ? const Center(child: Text('No goals set yet'))
                        : ListView.builder(
                            itemCount: _goals.length,
                            itemBuilder: (context, index) {
                              final goal = _goals[index];
                              final targetDate = DateFormat('yyyy-MM-dd').format(
                                DateTime.parse(goal['target_date']),
                              );
                              final progress = goal['progress'] as int;
                              final category = _categories.firstWhere(
                                (cat) => cat['id'] == goal['category'],
                                orElse: () => {'id': 'unknown', 'name': 'Unknown'},
                              )['name'];
                              
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              goal['description'],
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () => _deleteGoal(goal['id']),
                                            tooltip: 'Delete Goal',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text('Category: $category'),
                                      Text('Target Date: $targetDate'),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: LinearProgressIndicator(
                                              value: progress / 100,
                                              backgroundColor: Colors.grey[300],
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                progress == 100 ? Colors.green : Theme.of(context).primaryColor,
                                              ),
                                              minHeight: 10,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text('$progress%'),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Center(
                                        child: TextButton.icon(
                                          onPressed: () => _showUpdateProgressDialog(goal['id'], progress),
                                          icon: const Icon(Icons.update),
                                          label: const Text('Update Progress'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
