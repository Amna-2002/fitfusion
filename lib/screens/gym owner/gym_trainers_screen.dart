import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/models/user.dart';
import 'package:flutter/material.dart';

class GymTrainersScreen extends StatefulWidget {
  const GymTrainersScreen({super.key});

  @override
  _GymTrainersScreenState createState() => _GymTrainersScreenState();
}

class _GymTrainersScreenState extends State<GymTrainersScreen> {
  String? gymId;
  bool _isLoading = true;
  String? _errorMessage;
  String _gymName = 'Your Gym';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    gymId = args?['gymId'];
    
    if (gymId == null || gymId!.isEmpty) {
      setState(() {
        _errorMessage = 'Invalid gym ID. Please try again.';
        _isLoading = false;
      });
    } else {
      _fetchGymDetails();
    }
  }
  
  Future<void> _fetchGymDetails() async {
    try {
      final gymDoc = await FirebaseFirestore.instance
          .collection('gyms')
          .doc(gymId)
          .get();
          
      if (gymDoc.exists) {
        setState(() {
          _gymName = gymDoc.data()?['name'] ?? 'Your Gym';
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Gym not found';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading gym details: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Trainers - $_gymName'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
              });
              _fetchGymDetails();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.red[400],
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gym Trainers',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'View and manage trainers at $_gymName',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .where('role', isEqualTo: 'trainer')
                            .where('gym_id', isEqualTo: gymId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                            
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                'Error loading trainers: ${snapshot.error}',
                                style: const TextStyle(color: Colors.red),
                              ),
                            );
                          }
                            
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_search,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'No trainers found for this gym',
                                    style: TextStyle(fontSize: 16),
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Trainers who apply to your gym will appear here',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            );
                          }
                            
                          final trainers = snapshot.data!.docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            return UserModel.fromMap(data, doc.id);
                          }).toList();

                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                            itemCount: trainers.length,
                            itemBuilder: (context, index) {
                              final trainer = trainers[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundImage: NetworkImage(
                                              trainer.photoUrl.isNotEmpty
                                                  ? trainer.photoUrl
                                                  : 'https://via.placeholder.com/150',
                                            ),
                                            radius: 24,
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  trainer.name.isNotEmpty
                                                      ? trainer.name
                                                      : 'Unnamed Trainer',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  trainer.email,
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () => _removeTrainer(trainer.id),
                                            tooltip: 'Remove trainer',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: FutureBuilder<int>(
                                              future: _getMemberCount(trainer.id),
                                              builder: (context, snap) {
                                                return _buildInfoChip(
                                                  context,
                                                  Icons.group,
                                                  'Members: ${snap.data ?? 0}',
                                                  Colors.blue[100]!,
                                                  Colors.blue[800]!,
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildInfoChip(
                                            context,
                                            Icons.verified_user,
                                            'Status: Active',
                                            Colors.green[100]!,
                                            Colors.green[800]!,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  // Build an info chip with icon and text
  Widget _buildInfoChip(BuildContext context, IconData icon, String text, Color backgroundColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Future<int> _getMemberCount(String trainerId) async {
    final snapshot =
        await FirebaseFirestore.instance
            .collection('subscriptions')
            .where('trainer_id', isEqualTo: trainerId)
            .where('status', isEqualTo: 'active')
            .get();
    return snapshot.docs.length;
  }

  Future<void> _removeTrainer(String trainerId) async {
    await FirebaseFirestore.instance.collection('users').doc(trainerId).update({
      'gym_id': null,
    });
  }
}
