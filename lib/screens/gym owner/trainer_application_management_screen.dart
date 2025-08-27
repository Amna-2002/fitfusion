import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';

class TrainerApplicationManagementScreen extends StatefulWidget {
  const TrainerApplicationManagementScreen({super.key});

  @override
  State<TrainerApplicationManagementScreen> createState() =>
      _TrainerApplicationManagementScreenState();
}

class _TrainerApplicationManagementScreenState
    extends State<TrainerApplicationManagementScreen> {
  List<Map<String, dynamic>> _applications = [];
  String? _gymId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchGymAndApplications();
  }

  Future<void> _fetchGymAndApplications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final ownerId = FirebaseAuth.instance.currentUser?.uid;
      if (ownerId == null) {
        throw Exception('User not logged in');
      }

      // Fetch the gym owned by the current user
      final gymQuery =
          await FirebaseFirestore.instance
              .collection('gyms')
              .where('owner_id', isEqualTo: ownerId)
              .limit(1)
              .get();

      if (gymQuery.docs.isEmpty) {
        throw Exception('No gym found for this owner');
      }

      final gymId = gymQuery.docs.first.id;

      // Fetch all pending trainer applications for this gym
      final applicationsQuery =
          await FirebaseFirestore.instance
              .collection('trainer_applications')
              .where('gym_id', isEqualTo: gymId)
              .where('status', isEqualTo: 'pending')
              .get();

      final applications = await Future.wait(
        applicationsQuery.docs.map((doc) async {
          final data = doc.data();
          final trainerId = data['trainer_id'] as String;

          final trainerDoc =
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(trainerId)
                  .get();

          final trainerName =
              trainerDoc.exists
                  ? (trainerDoc.data()?['name'] as String? ?? 'Unknown Trainer')
                  : 'Unknown Trainer';

          return {
            'id': doc.id,
            'trainerId': trainerId,
            'trainerName': trainerName,
            'appliedAt':
                (data['applied_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
          };
        }),
      );

      setState(() {
        _gymId = gymId;
        _applications = applications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load applications: ${e.toString()}';
      });
    }
  }

  Future<void> _updateApplicationStatus(
    String applicationId,
    String status,
  ) async {
    if (_gymId == null) return;

    try {
      final applicationRef = FirebaseFirestore.instance
          .collection('trainer_applications')
          .doc(applicationId);

      final applicationDoc = await applicationRef.get();
      if (!applicationDoc.exists) {
        throw Exception('Application not found');
      }

      final applicationData = applicationDoc.data()!;
      final trainerId = applicationData['trainer_id'] as String;

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // Update application status
        transaction.update(applicationRef, {
          'status': status,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // If approved, update trainer and gym records
        if (status == 'approved') {
          transaction.update(
            FirebaseFirestore.instance.collection('users').doc(trainerId),
            {'gym_id': _gymId},
          );

          transaction.update(
            FirebaseFirestore.instance.collection('gyms').doc(_gymId),
            {
              'trainers': FieldValue.arrayUnion([trainerId]),
            },
          );
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Application $status successfully')),
        );
        _fetchGymAndApplications(); // Refresh the list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update application: ${e.toString()}'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trainer Applications'),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: TextStyle(color: AppTheme.errorColor),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_applications.isEmpty) {
      return const Center(
        child: Text('No pending applications', style: TextStyle(fontSize: 16)),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.separated(
        itemCount: _applications.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final application = _applications[index];
          return Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    application['trainerName'],
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Applied: ${_formatDate(application['appliedAt'])}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed:
                            () => _updateApplicationStatus(
                              application['id'],
                              'rejected',
                            ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorColor,
                          side: BorderSide(color: AppTheme.errorColor),
                        ),
                        child: const Text('Reject'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed:
                            () => _updateApplicationStatus(
                              application['id'],
                              'approved',
                            ),
                        child: const Text('Approve'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
