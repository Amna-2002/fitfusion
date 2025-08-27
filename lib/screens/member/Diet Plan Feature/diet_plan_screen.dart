import 'package:fitfusion/models/diet_plan_model.dart';
import 'package:fitfusion/models/gemini_meal_model.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Extension method to capitalize first letter of a string
extension StringExtension on String {
  String capitalize() {
    return isNotEmpty ? '${this[0].toUpperCase()}${substring(1)}' : this;
  }
}

class DietPlanScreen extends StatefulWidget {
  const DietPlanScreen({super.key});

  @override
  _DietPlanScreenState createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<DietPlan> _dietPlans = [];
  DietPlan? _selectedPlan;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDietPlans();
  }

  Future<void> _loadDietPlans() async {
    final userId = _firebaseService.getCurrentUserId();
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to view your plans')),
        );
      }
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final plans = await _firebaseService.getAllDietPlans(userId);
      setState(() {
        _dietPlans = plans;
        _selectedPlan = plans.isNotEmpty ? plans.first : null;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading diet plans: $e')));
      }
      setState(() {
        _isLoading = false;
      });
    }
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
        title: const Text('Your Diet Plans'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDietPlans,
            tooltip: 'Refresh Plans',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _dietPlans.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.no_food, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'No diet plans found',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Generate a new plan in Diet Preferences',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : _buildDietPlanContent(),
    );
  }

  Widget _buildDietPlanContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPlanList(),
          if (_selectedPlan != null) _buildSelectedPlanDetails(),
        ],
      ),
    );
  }

  Widget _buildPlanList() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Diet Plans',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _dietPlans.length,
            itemBuilder: (context, index) {
              final plan = _dietPlans[index];
              final isSelected = _selectedPlan == plan;
              final status = plan.status.toLowerCase();

              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: isSelected
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: Theme.of(context).primaryColor,
                          width: 2,
                        ),
                      )
                    : null,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Radio<DietPlan>(
                    value: plan,
                    groupValue: _selectedPlan,
                    onChanged: (DietPlan? value) {
                      setState(() {
                        _selectedPlan = value;
                      });
                    },
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Diet Plan (${DateFormat('MMM d, yyyy').format(plan.createdAt)})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status.capitalize(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    'Created: ${DateFormat('MM/dd/yyyy').format(plan.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    setState(() {
                      _selectedPlan = plan;
                    });
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPlanDetails() {
    final status = _selectedPlan!.status.toLowerCase();
    final hasFeedback = _selectedPlan!.trainerFeedback != null &&
        _selectedPlan!.trainerFeedback!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status and feedback section
          if (status != 'pending' || hasFeedback) ...[
            Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: _getStatusColor(status),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          status == 'approved'
                              ? Icons.check_circle
                              : status == 'rejected'
                                  ? Icons.cancel
                                  : Icons.pending,
                          color: _getStatusColor(status),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Status: ${status.capitalize()}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(status),
                          ),
                        ),
                      ],
                    ),
                    if (hasFeedback) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Trainer Feedback:',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Text(
                          _selectedPlan!.trainerFeedback!,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // Diet plan details section
          Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Diet Plan Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildPlanInfoRow('Created on', DateFormat('MMMM d, yyyy')
                      .format(_selectedPlan!.createdAt)),
                  _buildPlanInfoRow('Status', _selectedPlan!.status.capitalize()),
                  const SizedBox(height: 16),
                  const Text(
                    'Daily Meal Plans',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._selectedPlan!.meals.map(_buildDailyMealCard).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyMealCard(DailyMeal dailyMeal) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        title: Text(
          dailyMeal.day,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...dailyMeal.meals.map(_buildMealSection).toList(),
                if (dailyMeal.notes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Day Notes: ${dailyMeal.notes}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealSection(Meal meal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          meal.name,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        ...meal.foods.map((food) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Text(
              '- ${food.name}: ${food.quantity} (${food.calories} kcal, P ${food.protein ?? '0'}g, C ${food.carbs ?? '0'}g, F ${food.fat ?? '0'}g)',
              style: const TextStyle(fontSize: 14),
            ),
          );
        }).toList(),
        if (meal.notes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Notes: ${meal.notes}',
            style: const TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
