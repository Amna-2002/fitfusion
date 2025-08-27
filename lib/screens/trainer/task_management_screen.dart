import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:intl/intl.dart';

class TaskManagementScreen extends StatefulWidget {
  const TaskManagementScreen({super.key});

  @override
  _TaskManagementScreenState createState() => _TaskManagementScreenState();
}

class _TaskManagementScreenState extends State<TaskManagementScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final UserService _userService = UserService();
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _plans = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) {
        throw Exception('User not logged in');
      }

      // Get all assigned members
      final subscriptions = await FirebaseFirestore.instance
          .collection('gym_subscriptions')
          .where('trainer_id', isEqualTo: currentUserId)
          .where('status', isEqualTo: 'active')
          .get();

      final memberIds = subscriptions.docs
          .map((doc) => doc.data()['user_id'] as String?)
          .where((id) => id != null)
          .toList();

      if (memberIds.isEmpty) {
        setState(() {
          _plans = [];
          _isLoading = false;
        });
        return;
      }

      // Get all workout and diet plans for these members
      final workoutPlans = await FirebaseFirestore.instance
          .collection('workout_plans')
          .where('userId', whereIn: memberIds)
          .get();

      final dietPlans = await FirebaseFirestore.instance
          .collection('diet_plans')
          .where('userId', whereIn: memberIds)
          .get();

      // Combine and format the plans
      final List<Map<String, dynamic>> allPlans = [];

      for (var doc in workoutPlans.docs) {
        final data = doc.data();
        final user = await _userService.getUserDetails(data['userId']);
        
        // Safely handle timestamp fields
        DateTime? createdAt;
        if (data['createdAt'] is Timestamp) {
          createdAt = (data['createdAt'] as Timestamp).toDate();
        } else if (data['createdAt'] != null) {
          // Handle if it's stored as a different format
          try {
            createdAt = DateTime.parse(data['createdAt'].toString());
          } catch (e) {
            createdAt = DateTime.now();
          }
        } else {
          createdAt = DateTime.now();
        }
        
        DateTime? reviewedAt;
        if (data['reviewedAt'] is Timestamp) {
          reviewedAt = (data['reviewedAt'] as Timestamp).toDate();
        } else if (data['reviewedAt'] != null) {
          try {
            reviewedAt = DateTime.parse(data['reviewedAt'].toString());
          } catch (e) {
            reviewedAt = null;
          }
        }
        
        allPlans.add({
          'id': doc.id,
          'type': 'workout',
          'title': data['title'] ?? 'Workout Plan',
          'status': data['status'] ?? 'pending',
          'userId': data['userId'],
          'userName': user?.name ?? 'Unknown Member',
          'createdAt': createdAt,
          'reviewedAt': reviewedAt,
          'feedback': data['trainerFeedback'] ?? '',
        });
      }

      for (var doc in dietPlans.docs) {
        final data = doc.data();
        final user = await _userService.getUserDetails(data['userId']);
        
        // Safely handle timestamp fields
        DateTime? createdAt;
        if (data['createdAt'] is Timestamp) {
          createdAt = (data['createdAt'] as Timestamp).toDate();
        } else if (data['createdAt'] != null) {
          try {
            createdAt = DateTime.parse(data['createdAt'].toString());
          } catch (e) {
            createdAt = DateTime.now();
          }
        } else {
          createdAt = DateTime.now();
        }
        
        DateTime? reviewedAt;
        if (data['reviewedAt'] is Timestamp) {
          reviewedAt = (data['reviewedAt'] as Timestamp).toDate();
        } else if (data['reviewedAt'] != null) {
          try {
            reviewedAt = DateTime.parse(data['reviewedAt'].toString());
          } catch (e) {
            reviewedAt = null;
          }
        }
        
        allPlans.add({
          'id': doc.id,
          'type': 'diet',
          'title': data['title'] ?? 'Diet Plan',
          'status': data['status'] ?? 'pending',
          'userId': data['userId'],
          'userName': user?.name ?? 'Unknown Member',
          'createdAt': createdAt,
          'reviewedAt': reviewedAt,
          'feedback': data['trainerFeedback'] ?? '',
        });
      }

      setState(() {
        _plans = allPlans;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error fetching plans: $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _getFilteredPlans(String status) {
    return _plans.where((plan) => plan['status'] == status).toList();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return AppTheme.successColor;
      case 'rejected':
        return AppTheme.errorColor;
      default:
        return AppTheme.warningColor;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'approved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.pending;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Client Plans Status'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white, // Setting text color to white
          unselectedLabelColor: Colors.white.withOpacity(0.7), // Slightly transparent white for unselected tabs
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPlanList('pending'),
                    _buildPlanList('approved'),
                    _buildPlanList('rejected'),
                  ],
                ),
    );
  }

  Widget _buildPlanList(String status) {
    final filteredPlans = _getFilteredPlans(status);
    
    if (filteredPlans.isEmpty) {
      return const Center(
        child: Text('No plans found with this status'),
      );
    }

    return ListView.builder(
      itemCount: filteredPlans.length,
      itemBuilder: (context, index) {
        final plan = filteredPlans[index];
        return Card(
          margin: const EdgeInsets.all(8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getStatusColor(plan['status']).withOpacity(0.2),
              child: Icon(
                _getStatusIcon(plan['status']),
                color: _getStatusColor(plan['status']),
              ),
            ),
            title: Text(plan['title']),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Client: ${plan['userName']}'),
                Text('Type: ${plan['type']}'),
                if (plan['feedback'] != null && plan['feedback'].isNotEmpty)
                  Text(
                    'Feedback: ${plan['feedback']}',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            trailing: Text(
              'Created: ${DateFormat('MMM d').format(plan['createdAt'])}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}