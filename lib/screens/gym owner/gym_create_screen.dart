import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/screens/gym%20owner/gym_owner_navigator.dart';
import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/models/onboard_userData.dart';

class GymCreateScreen extends StatefulWidget {
  const GymCreateScreen({Key? key}) : super(key: key);

  @override
  _GymCreateScreenState createState() => _GymCreateScreenState();
}

class _GymCreateScreenState extends State<GymCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _gymNameController = TextEditingController();
  final TextEditingController _basicPlanController = TextEditingController();
  final TextEditingController _premiumPlanController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  List<Map<String, dynamic>> _availableTrainers = [];
  List<String> _selectedTrainers = [];
  bool _isLoading = true; // Start with loading to prevent UI flash
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkGymOwnership();
      _fetchAvailableTrainers();
    });
  }

  /// Checks if the current user already owns a gym and their onboarding status
  Future<void> _checkGymOwnership() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'Please sign in to create a gym';
        _isLoading = false;
      });
      return;
    }

    try {
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      if (!userDoc.exists) {
        setState(() {
          _errorMessage = 'User not found';
          _isLoading = false;
        });
        return;
      }

      final userData = userDoc.data()!;
      final hasSeenOnboarding = userData['hasSeenOnboarding'] as bool? ?? false;
      final gymId = userData['gym_id'] as String?;

      if (hasSeenOnboarding && gymId != null) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => GymOwnerNavigator(gymId: gymId),
            ),
          );
        }
        return;
      }

      if (gymId != null) {
        setState(() {
          _errorMessage = 'You already own a gym';
          _isLoading = false;
        });
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => GymOwnerNavigator(gymId: gymId),
            ),
          );
        }
      } else {
        setState(() {
          _isLoading = false; // Only stop loading if no navigation occurs
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error checking gym ownership: $e';
        _isLoading = false;
      });
    }
  }

  // Removed Google Maps link parsing as we now use a simple location string

  /// Fetches trainers (role: trainer, not assigned to a gym) with onboarding data
  Future<void> _fetchAvailableTrainers() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'trainer')
              .get();
      setState(() {
        _availableTrainers =
            snapshot.docs.map((doc) {
              final data = doc.data();
              final onboardData =
                  data['onBoardData'] != null
                      ? OnBoardUserData.fromMap(
                        data['onBoardData'] as Map<String, dynamic>,
                      )
                      : OnBoardUserData();
              return {
                'id': doc.id,
                'name': data['name'] ?? 'Unknown Trainer',
                'specialty': onboardData.specialty ?? 'No Specialty',
                'experienceLevel':
                    onboardData.experienceLevel ?? 'No Experience',
              };
            }).toList();
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load trainers: $e';
      });
    }
  }

  /// Submits the gym creation form
  Future<void> _submitGymCreation() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          throw Exception('User not authenticated');
        }

        // Verify user role
        final userDoc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();
        if (userDoc.data()?['role'] != 'admin') {
          throw Exception('Only admins can create gyms');
        }

        // We'll just use a simple location string now
        final String? locationStr = _locationController.text.isNotEmpty 
            ? _locationController.text.trim() 
            : null;
            
        // We're not parsing Google Maps links anymore, so no GeoPoint is needed
        GeoPoint? geoPoint = null;

        final gymData = Gym(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          ownerId: user.uid,
          name: _gymNameController.text,
          location: geoPoint,
          membershipPlans: {
            'basic': double.parse(_basicPlanController.text),
            'premium': double.parse(_premiumPlanController.text),
          },
          trainers: _selectedTrainers.isNotEmpty ? _selectedTrainers : null,
          members: [],
          createdAt: Timestamp.now(),
          locationString: locationStr,
        );

        // Save gym to Firestore
        await FirebaseFirestore.instance
            .collection('gyms')
            .doc(gymData.id)
            .set(gymData.toMap());

        // Update gym owner's gym_id and hasSeenOnboarding
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'gym_id': gymData.id,
              'hasSeenOnboarding': true,
              'updated_at': Timestamp.now(),
            });

        // Update selected trainers' gym_id
        if (_selectedTrainers.isNotEmpty) {
          for (String trainerId in _selectedTrainers) {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(trainerId)
                .update({'gym_id': gymData.id, 'updated_at': Timestamp.now()});
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gym "${_gymNameController.text}" created successfully!',
              ),
            ),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => GymOwnerNavigator(gymId: gymData.id),
            ),
          );
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Failed to create gym: $e';
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Gym')),
      body: Stack(
        children: [
          if (_isLoading) const Center(child: CircularProgressIndicator()),
          if (!_isLoading)
            Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    TextFormField(
                      controller: _gymNameController,
                      decoration: InputDecoration(
                        labelText: 'Gym Name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator:
                          (value) =>
                              value == null || value.isEmpty
                                  ? 'Please enter gym name'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Gym Location (Optional)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _locationController,
                      decoration: InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        hintText: 'e.g., 123 Main Street, City, Country',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Membership Plans',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _basicPlanController,
                      decoration: InputDecoration(
                        labelText: 'Basic Plan Price (USD)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      validator:
                          (value) =>
                              value == null || value.isEmpty
                                  ? 'Please enter basic plan price'
                                  : double.tryParse(value) == null
                                  ? 'Please enter a valid number'
                                  : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _premiumPlanController,
                      decoration: InputDecoration(
                        labelText: 'Premium Plan Price (USD)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      validator:
                          (value) =>
                              value == null || value.isEmpty
                                  ? 'Please enter premium plan price'
                                  : double.tryParse(value) == null
                                  ? 'Please enter a valid number'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Select Trainers (Optional)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _availableTrainers.isEmpty
                        ? const Text('No trainers available')
                        : Column(
                          children:
                              _availableTrainers.map((trainer) {
                                return CheckboxListTile(
                                  title: Text(trainer['name']),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Specialty: ${trainer['specialty']}',
                                      ),
                                      Text(
                                        'Experience: ${trainer['experienceLevel']}',
                                      ),
                                    ],
                                  ),
                                  value: _selectedTrainers.contains(
                                    trainer['id'],
                                  ),
                                  onChanged: (bool? value) {
                                    setState(() {
                                      if (value == true)
                                        _selectedTrainers.add(trainer['id']);
                                      else
                                        _selectedTrainers.remove(trainer['id']);
                                    });
                                  },
                                );
                              }).toList(),
                        ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitGymCreation,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child:
                            _isLoading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text('Create Gym'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_isLoading && _errorMessage == null)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _gymNameController.dispose();
    _basicPlanController.dispose();
    _premiumPlanController.dispose();
    _locationController.dispose();
    super.dispose();
  }
}

// Temporary LatLng class until google_maps_flutter is reintroduced
class LatLng {
  final double latitude;
  final double longitude;

  const LatLng(this.latitude, this.longitude);
}
