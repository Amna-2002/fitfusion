import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/screens/trainer/trainer_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class GymApplicationScreen extends StatefulWidget {
  const GymApplicationScreen({super.key});

  @override
  _GymApplicationScreenState createState() => _GymApplicationScreenState();
}

class _GymApplicationScreenState extends State<GymApplicationScreen> {
  List<Map<String, dynamic>> _gyms = [];
  List<Map<String, dynamic>> _applications = [];
  String? _currentGymId;
  String? _currentGymName;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchTrainerData();
  }

  Future<void> _fetchTrainerData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final trainerService = Provider.of<TrainerService>(
        context,
        listen: false,
      );
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      // Fetch trainer's current gym
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(trainerId)
          .get();
      if (!userDoc.exists) throw Exception('User not found');
      final currentGymId = userDoc.data()!['gym_id'] as String?;

      String? currentGymName;
      if (currentGymId != null) {
        final gymDoc = await FirebaseFirestore.instance
            .collection('gyms')
            .doc(currentGymId)
            .get();
        currentGymName = gymDoc.data()?['name'] as String? ?? 'Unknown Gym';
      }

      // Fetch all gyms with detailed information
      final gymsSnapshot = await FirebaseFirestore.instance.collection('gyms').get();
      List<Map<String, dynamic>> processedGyms = [];
      
      for (var doc in gymsSnapshot.docs) {
        if (doc.id == currentGymId) continue; // Skip current gym
        
        final data = doc.data();
        final membershipPlans = data['membership_plans'] as Map<String, dynamic>? ?? {};
        
        // Get members and trainers as properly typed lists
        final List<dynamic> membersRaw = data['members'] ?? [];
        final List<dynamic> trainersRaw = data['trainers'] ?? [];
        
        // Count active members from memberships collection
        final membershipsSnapshot = await FirebaseFirestore.instance
            .collection('memberships')
            .where('gym_id', isEqualTo: doc.id)
            .where('status', isEqualTo: 'active')
            .get();
        
        final activeMembersIds = membershipsSnapshot.docs
            .map((doc) => doc.data()['user_id'] as String?)
            .where((id) => id != null)
            .toSet();
        
        // Combine with members list from gym document
        final totalMemberCount = {...activeMembersIds, ...membersRaw.cast<String>()}.length;
        
        processedGyms.add({
          'id': doc.id,
          'name': data['name'] ?? 'Unnamed Gym',
          'location_string': data['location_string'] ?? 'Location not specified',
          'member_count': totalMemberCount,
          'trainer_count': trainersRaw.length,
          'members': membersRaw,
          'trainers': trainersRaw,
          'membership_plans': membershipPlans,
          'created_at': data['created_at'],
        });
      }
      
      // Fetch applications
      final applications = await trainerService.getTrainerApplications(trainerId);

      setState(() {
        _currentGymId = currentGymId;
        _currentGymName = currentGymName;
        _gyms = processedGyms;
        _applications = applications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _applyToGym(String gymId) async {
    try {
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      final trainerService = Provider.of<TrainerService>(
        context,
        listen: false,
      );
      await trainerService.applyToGym(trainerId, gymId);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Application submitted!')));
      _fetchTrainerData();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to apply: $e')));
    }
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply to Gyms')),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: AppTheme.errorColor),
                ),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Display current gym (if assigned)
                    if (_currentGymId != null) ...[
                      Text(
                        'Your Current Gym',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.lightCardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.fitness_center,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _currentGymName ?? 'Unknown Gym',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    Text(
                      _currentGymId != null
                          ? 'Apply to Other Gyms'
                          : 'Available Gyms',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    _gyms.isEmpty
                        ? const Center(child: Text('No other gyms available'))
                        : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _gyms.length,
                          itemBuilder: (context, index) {
                            final gym = _gyms[index];
                            final application = _applications.firstWhere(
                              (app) => app['gym_id'] == gym['id'],
                              orElse: () => {'status': null},
                            );
                            final status = application['status'] as String?;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            gym['name'],
                                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        status == null
                                          ? ElevatedButton(
                                              onPressed: () => _applyToGym(gym['id']),
                                              child: const Text('Apply'),
                                            )
                                          : Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: status == 'pending' ? Colors.amber[100] : 
                                                       status == 'approved' ? Colors.green[100] : Colors.red[100],
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                'Status: $status',
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                  color: status == 'pending' ? Colors.amber[800] : 
                                                         status == 'approved' ? Colors.green[800] : Colors.red[800],
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoRow(context, Icons.location_on, gym['location_string'] ?? 'Location not specified'),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildInfoRow(context, Icons.person, '${gym['member_count']} Members'),
                                        ),
                                        Expanded(
                                          child: _buildInfoRow(context, Icons.fitness_center, '${gym['trainer_count']} Trainers'),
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
  }
}
