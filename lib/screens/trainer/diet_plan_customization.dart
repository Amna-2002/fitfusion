import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/diet_plan_model.dart';
import 'package:fitfusion/models/gemini_meal_model.dart';
import 'package:fitfusion/screens/trainer/trainer_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DietPlanCustomizationScreen extends StatefulWidget {
  final String? memberId;
  final String? planId;

  const DietPlanCustomizationScreen({super.key, this.memberId, this.planId});

  @override
  State<DietPlanCustomizationScreen> createState() =>
      _DietPlanCustomizationScreenState();
}

class _DietPlanCustomizationScreenState
    extends State<DietPlanCustomizationScreen> {
  final TrainerService _trainerService = TrainerService();
  final UserService _userService = UserService();

  bool _isLoading = true;
  String? _errorMessage;
  List<DietPlan> _dietPlans = [];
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
      // Always load assigned members first - using the same approach as in trainer_home_screen.dart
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
        final plans = await _trainerService.getMemberDietPlans(
          widget.memberId!,
        );
        setState(() {
          _dietPlans = plans;
          _isLoading = false;
          _showMemberSelection = false;
        });
      } else if (widget.planId != null) {
        // Load specific plan
        final planDoc =
            await FirebaseFirestore.instance
                .collection('diet_plans')
                .doc(widget.planId)
                .get();
        if (planDoc.exists) {
          final plan = DietPlan.fromMap(planDoc.data()!, planDoc.id);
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
            _dietPlans = [plan];
            _isLoading = false;
            _showMemberSelection = false;
          });
        } else {
          setState(() {
            _errorMessage = 'Diet plan not found';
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

  // Status update method
  Future<void> _updatePlanStatus(String planId, String status) async {
    try {
      await _trainerService.updateDietPlan(planId, {
        'status': status,
        'trainerFeedback': _feedbackController.text.trim(),
        'reviewedAt': DateTime.now().toIso8601String(),
        'reviewedBy': FirebaseAuth.instance.currentUser!.uid,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Plan $status successfully')),
        );
      }

      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating plan: $e')),
        );
      }
    }
  }

  // Feedback dialog
  void _showFeedbackDialog(String planId, String currentStatus) {
    _feedbackController.text = 
        _dietPlans.firstWhere((plan) => plan.id == planId).trainerFeedback ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Provide Feedback'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _feedbackController,
              decoration: const InputDecoration(
                labelText: 'Feedback',
                hintText: 'Enter your feedback for this diet plan',
              ),
              maxLines: 5,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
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
              child: const Text('Reject'),
            ),
        ],
      ),
    );
  }

  // Edit plan dialog
  void _showEditPlanDialog(DietPlan plan) {
    // Create a copy of the plan for editing
    final editedDailyMeals = List<DailyMeal>.from(plan.meals);
  
    // Store scaffold messenger to avoid context issues after async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Edit Diet Plan'),
            backgroundColor: AppTheme.primaryColor,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  // Close dialog first
                  Navigator.pop(dialogContext);
                
                  try {
                    await _trainerService.updateDietPlan(plan.id!, {
                      'meals': editedDailyMeals.map((m) => m.toMap()).toList(),
                      'updatedAt': DateTime.now().toIso8601String(),
                      'updatedBy': FirebaseAuth.instance.currentUser!.uid,
                    });
                  
                    // Use stored scaffoldMessenger to avoid context issues
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(content: Text('Plan updated successfully')),
                      );
                      // Refresh data
                      await _loadData();
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Error updating plan: $e')),
                      );
                    }
                  }
                },
                child: const Text(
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
                itemCount: editedDailyMeals.length,
                itemBuilder: (context, i) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16.0),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: _buildDailyMealEditor(
                        editedDailyMeals[i],
                        i,
                        (index, updatedMeal) {
                          editedDailyMeals[index] = updatedMeal;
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

  // UI for the main screen
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_showMemberSelection 
            ? 'Select Member' 
            : 'Diet Plan Customization'),
        actions: [
          if (!_showMemberSelection && _assignedMembers.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.people),
              tooltip: 'View All Members',
              onPressed: () {
                setState(() {
                  _showMemberSelection = true;
                });
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _showMemberSelection
                  ? _buildMemberSelectionScreen()
                  : _dietPlans.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'No diet plans found for this member.',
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
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_memberDetails != null) _buildMemberHeader(),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _dietPlans.length,
                                itemBuilder: (context, index) {
                                  return _buildDietPlanCard(_dietPlans[index]);
                                },
                              ),
                            ],
                          ),
                        ),
    );
  }

  // Member header widget
  Widget _buildMemberHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage: _memberDetails!['profileImage'] != null
                ? NetworkImage(_memberDetails!['profileImage']) as ImageProvider
                : const AssetImage('assets/images/default_avatar.png') as ImageProvider,
            child: _memberDetails!['profileImage'] == null
                ? const Icon(Icons.person, size: 30)
                : null,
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
                if (_memberDetails!['email'] != null)
                  Text(_memberDetails!['email']),
              ],
            ),
          ),
        ],
      ),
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

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Assigned Members',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Select a member to view and edit their diet plans:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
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
          ),
        ],
      ),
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
      final plans = await _trainerService.getMemberDietPlans(memberId);
      
      setState(() {
        _memberDetails = {
          'id': userDetails!.id,
          'name': userDetails.name,
          'email': userDetails.email,
          'profileImage': userDetails.photoUrl,
        };
        _dietPlans = plans;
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

  // Diet plan card widget
  Widget _buildDietPlanCard(DietPlan plan) {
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
        statusIcon = Icons.pending_actions;
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Diet Plan',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 16, color: statusColor),
                          const SizedBox(width: 4),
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
                const SizedBox(height: 8),
                Text(
                  'Created: ${DateFormat('MMM d, yyyy').format(DateTime.parse(plan.createdAt.toString()))}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (plan.trainerFeedback != null && plan.trainerFeedback!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Trainer Feedback:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Text(plan.trainerFeedback!),
                  ),
                ],
              ),
            ),
          ExpansionTile(
            title: const Text('Diet Plan Details'),
            children: [
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: plan.meals.length,
                itemBuilder: (context, index) {
                  return _buildDailyMealTile(plan.meals[index]);
                },
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Plan'),
                  onPressed: () => _showEditPlanDialog(plan),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.feedback),
                  label: const Text('Review'),
                  onPressed: () => _showFeedbackDialog(plan.id!, plan.status),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Daily meal tile widget
  Widget _buildDailyMealTile(DailyMeal dailyMeal) {
    return ExpansionTile(
      title: Text(dailyMeal.day),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Meals:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dailyMeal.meals.length,
                itemBuilder: (context, index) {
                  final meal = dailyMeal.meals[index];
                  return ExpansionTile(
                    title: Text('${meal.name} (${meal.time})'),
                    subtitle: Text(
                      'Calories: ${meal.totalCalories} kcal, P: ${meal.totalProtein ?? '0'}g, C: ${meal.totalCarbs ?? '0'}g, F: ${meal.totalFat ?? '0'}g',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Foods:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            ...meal.foods.map((food) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4.0,
                                ),
                                child: Text(
                                  '- ${food.name}: ${food.quantity} (${food.calories} kcal, P: ${food.protein ?? '0'}g, C: ${food.carbs ?? '0'}g, F: ${food.fat ?? '0'}g)',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              );
                            }).toList(),
                            if (meal.notes.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Meal Notes:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(meal.notes),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (dailyMeal.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Day Notes:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(dailyMeal.notes),
              ],
            ],
          ),
        ),
      ],
    );
  }
  
  void _updateFoodItem(
    Meal meal,
    List<Meal> meals,
    int mealIndex,
    int foodIndex,
    int dailyMealIndex,
    Function(int, DailyMeal) onUpdate,
    Map<String, String> foodValues,
    String dailyMealNotes,
    String mealName,
    String mealNotes,
    String dailyMealDay,
  ) {
    // Create a copy of the current foods list
    final updatedFoods = List<Food>.from(meal.foods);
    
    // Update the food at the specified index
    updatedFoods[foodIndex] = Food(
      name: foodValues['name'] ?? '',
      quantity: foodValues['quantity'] ?? '',
      calories: foodValues['calories'] ?? '0',
    );
    
    // Update the meal with the new foods list
    meals[mealIndex] = Meal(
      name: mealName,
      foods: updatedFoods,
      notes: mealNotes,
      time: meal.time,
      totalCalories: meal.totalCalories,
    );
    
    // Update the daily meal
    onUpdate(
      dailyMealIndex,
      DailyMeal(
        day: dailyMealDay,
        meals: meals,
        notes: dailyMealNotes,
      ),
    );
  }
  
  Widget _buildDailyMealEditor(
    DailyMeal dailyMeal,
    int index,
    Function(int, DailyMeal) onUpdate,
  ) {
    final notesController = TextEditingController(text: dailyMeal.notes);
    // Create a copy of meals for editing
    final meals = List<Meal>.from(dailyMeal.meals);

    return ExpansionTile(
      title: Row(
        children: [
          Icon(Icons.calendar_today, color: AppTheme.primaryColor, size: 20),
          SizedBox(width: 12),
          Text(
            dailyMeal.day,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
      initiallyExpanded: true,
      backgroundColor: Colors.white,
      collapsedBackgroundColor: Colors.white,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: TextField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: 'Day Notes',
                    hintText: 'Add instructions for this day',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: 3,
                  onChanged: (value) {
                    final updatedMeal = DailyMeal(
                      day: dailyMeal.day,
                      meals: meals,
                      notes: value,
                    );
                    onUpdate(index, updatedMeal);
                  },
                ),
              ),
              Container(
                margin: EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.restaurant_menu, color: AppTheme.accentColor, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Meals:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: meals.length,
                itemBuilder: (context, mealIndex) {
                  final meal = meals[mealIndex];
                  final mealNameController = TextEditingController(text: meal.name);
                  final mealNotesController = TextEditingController(text: meal.notes);
                  
                  return Card(
                    margin: EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: mealNameController,
                            decoration: InputDecoration(
                              labelText: 'Meal Name',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onChanged: (value) {
                              meals[mealIndex] = Meal(
                                name: value,
                                foods: meal.foods,
                                notes: mealNotesController.text,
                                time: meal.time,
                                totalCalories: meal.totalCalories,
                              );
                              onUpdate(
                                index,
                                DailyMeal(
                                  day: dailyMeal.day,
                                  meals: meals,
                                  notes: notesController.text,
                                ),
                              );
                            },
                          ),
                          SizedBox(height: 12),
                          TextField(
                            controller: mealNotesController,
                            decoration: InputDecoration(
                              labelText: 'Meal Notes',
                              hintText: 'Additional information about this meal',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            maxLines: 2,
                            onChanged: (value) {
                              meals[mealIndex] = Meal(
                                name: mealNameController.text,
                                foods: meal.foods,
                                notes: value,
                                time: meal.time,
                                totalCalories: meal.totalCalories,
                              );
                              onUpdate(
                                index,
                                DailyMeal(
                                  day: dailyMeal.day,
                                  meals: meals,
                                  notes: notesController.text,
                                ),
                              );
                            },
                          ),
                          SizedBox(height: 12),
                          
                          // Time and calories row
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: TextEditingController(text: meal.time),
                                  decoration: InputDecoration(
                                    labelText: 'Time',
                                    hintText: 'e.g. 8:00 AM',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    prefixIcon: Icon(Icons.access_time, size: 20),
                                  ),
                                  onChanged: (value) {
                                    meals[mealIndex] = Meal(
                                      name: mealNameController.text,
                                      foods: meal.foods,
                                      notes: mealNotesController.text,
                                      time: value,
                                      totalCalories: meal.totalCalories,
                                    );
                                    onUpdate(
                                      index,
                                      DailyMeal(
                                        day: dailyMeal.day,
                                        meals: meals,
                                        notes: notesController.text,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: TextEditingController(text: meal.totalCalories),
                                  decoration: InputDecoration(
                                    labelText: 'Total Calories',
                                    hintText: 'e.g. 500',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    prefixIcon: Icon(Icons.local_fire_department, size: 20),
                                  ),
                                  keyboardType: TextInputType.number,
                                  onChanged: (value) {
                                    meals[mealIndex] = Meal(
                                      name: mealNameController.text,
                                      foods: meal.foods,
                                      notes: mealNotesController.text,
                                      time: meal.time,
                                      totalCalories: value,
                                    );
                                    onUpdate(
                                      index,
                                      DailyMeal(
                                        day: dailyMeal.day,
                                        meals: meals,
                                        notes: notesController.text,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          
                          // Foods section
                          Container(
                            margin: EdgeInsets.only(top: 16, bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.restaurant, color: AppTheme.accentColor, size: 18),
                                    SizedBox(width: 8),
                                    Text(
                                      'Foods',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: Icon(Icons.add_circle, color: AppTheme.primaryColor),
                                  tooltip: 'Add Food Item',
                                  onPressed: () {
                                    // Create a copy of the current foods list
                                    final updatedFoods = List<Food>.from(meal.foods);
                                    
                                    // Add a new food item
                                    updatedFoods.add(Food(
                                      name: 'New Food',
                                      quantity: '1 serving',
                                      calories: '0',
                                    ));
                                    
                                    // Update the meal with the new foods list
                                    meals[mealIndex] = Meal(
                                      name: mealNameController.text,
                                      foods: updatedFoods,
                                      notes: mealNotesController.text,
                                      time: meal.time,
                                      totalCalories: meal.totalCalories,
                                    );
                                    
                                    // Update the daily meal
                                    onUpdate(
                                      index,
                                      DailyMeal(
                                        day: dailyMeal.day,
                                        meals: meals,
                                        notes: notesController.text,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          
                          // Foods list
                          ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: meal.foods.length,
                            itemBuilder: (context, foodIndex) {
                              final food = meal.foods[foodIndex];
                              final foodNameController = TextEditingController(text: food.name);
                              final foodQuantityController = TextEditingController(text: food.quantity);
                              final foodCaloriesController = TextEditingController(text: food.calories);
                              
                              return Card(
                                margin: EdgeInsets.only(bottom: 8),
                                elevation: 1,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(color: Colors.grey.shade200),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: foodNameController,
                                              decoration: InputDecoration(
                                                labelText: 'Food Name',
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                filled: true,
                                                fillColor: Colors.white,
                                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              ),
                                              onChanged: (value) {
                                                _updateFoodItem(meal, meals, mealIndex, foodIndex, index, onUpdate, {
                                                  'name': value,
                                                  'quantity': foodQuantityController.text,
                                                  'calories': foodCaloriesController.text,
                                                }, notesController.text, mealNameController.text, mealNotesController.text, dailyMeal.day);
                                              },
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          IconButton(
                                            icon: Icon(Icons.delete_outline, color: AppTheme.errorColor, size: 20),
                                            padding: EdgeInsets.zero,
                                            constraints: BoxConstraints(),
                                            onPressed: () {
                                              // Create a copy of foods list without this item
                                              final updatedFoods = List<Food>.from(meal.foods);
                                              updatedFoods.removeAt(foodIndex);
                                              
                                              // Update the meal with the new foods list
                                              meals[mealIndex] = Meal(
                                                name: mealNameController.text,
                                                foods: updatedFoods,
                                                notes: mealNotesController.text,
                                                time: meal.time,
                                                totalCalories: meal.totalCalories,
                                              );
                                              
                                              // Update the daily meal
                                              onUpdate(
                                                index,
                                                DailyMeal(
                                                  day: dailyMeal.day,
                                                  meals: meals,
                                                  notes: notesController.text,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: foodQuantityController,
                                              decoration: InputDecoration(
                                                labelText: 'Quantity',
                                                hintText: 'e.g. 1 cup',
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                filled: true,
                                                fillColor: Colors.white,
                                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              ),
                                              onChanged: (value) {
                                                _updateFoodItem(meal, meals, mealIndex, foodIndex, index, onUpdate, {
                                                  'name': foodNameController.text,
                                                  'quantity': value,
                                                  'calories': foodCaloriesController.text,
                                                }, notesController.text, mealNameController.text, mealNotesController.text, dailyMeal.day);
                                              },
                                            ),
                                          ),
                                          SizedBox(width: 12),
                                          Expanded(
                                            child: TextField(
                                              controller: foodCaloriesController,
                                              decoration: InputDecoration(
                                                labelText: 'Calories',
                                                hintText: 'e.g. 150',
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                filled: true,
                                                fillColor: Colors.white,
                                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              ),
                                              keyboardType: TextInputType.number,
                                              onChanged: (value) {
                                                _updateFoodItem(meal, meals, mealIndex, foodIndex, index, onUpdate, {
                                                  'name': foodNameController.text,
                                                  'quantity': foodQuantityController.text,
                                                  'calories': value,
                                                }, notesController.text, mealNameController.text, mealNotesController.text, dailyMeal.day);
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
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
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: ElevatedButton.icon(
                  icon: Icon(Icons.add, size: 16),
                  label: Text('Add Meal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  onPressed: () {
                    meals.add(Meal(
                      name: 'New Meal', 
                      foods: [], 
                      notes: '',
                      time: '12:00 PM',
                      totalCalories: '0',
                    ));
                    onUpdate(
                      index,
                      DailyMeal(
                        day: dailyMeal.day,
                        meals: meals,
                        notes: notesController.text,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

    // Fetch assigned members using the same logic as trainer_home_screen.dart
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