import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GymEditScreen extends StatefulWidget {
  final Gym gym;

  const GymEditScreen({Key? key, required this.gym}) : super(key: key);

  @override
  _GymEditScreenState createState() => _GymEditScreenState();
}

class _GymEditScreenState extends State<GymEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _gymNameController = TextEditingController();
  final TextEditingController _basicPlanController = TextEditingController();
  final TextEditingController _premiumPlanController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  List<Map<String, dynamic>> _availableTrainers = [];
  List<String> _selectedTrainers = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeFields();
    _fetchAvailableTrainers();
  }

  void _initializeFields() {
    _gymNameController.text = widget.gym.name;
    _basicPlanController.text =
        widget.gym.membershipPlans['basic']?.toString() ?? '';
    _premiumPlanController.text =
        widget.gym.membershipPlans['premium']?.toString() ?? '';
    _locationController.text = widget.gym.locationString ?? '';
    _selectedTrainers = List<String>.from(widget.gym.trainers ?? []);
  }

  // Removed _parseGoogleMapsLink method as we now use a simple location string

  Future<void> _fetchAvailableTrainers() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'trainer')
              .where('gym_id', whereIn: [null, widget.gym.id])
              .get();
      setState(() {
        _availableTrainers =
            snapshot.docs.map((doc) {
              return {
                'id': doc.id,
                'name': doc.data()['name'] ?? 'Unknown Trainer',
                'specialty': doc.data()['specialty'] ?? 'No Specialty',
              };
            }).toList();
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load trainers: $e';
      });
    }
  }

  Future<void> _submitGymUpdate() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null || widget.gym.ownerId != user.uid) {
          throw Exception('Unauthorized to edit this gym');
        }

        // Use the gym's existing location as we're only changing the location string
        GeoPoint? geoPoint = widget.gym.location;
        String locationString = _locationController.text;

        final updatedGym = Gym(
          id: widget.gym.id,
          ownerId: widget.gym.ownerId,
          name: _gymNameController.text,
          location: geoPoint,
          membershipPlans: {
            'basic': double.parse(_basicPlanController.text),
            'premium': double.parse(_premiumPlanController.text),
          },
          trainers: _selectedTrainers.isNotEmpty ? _selectedTrainers : null,
          members: widget.gym.members,
          createdAt: widget.gym.createdAt,
          locationString: locationString,
          notifications: widget.gym.notifications,
          classes: widget.gym.classes,
          financials: widget.gym.financials,
        );

        await FirebaseFirestore.instance
            .collection('gyms')
            .doc(widget.gym.id)
            .set(updatedGym.toMap());

        final oldTrainers = Set<String>.from(widget.gym.trainers ?? []);
        final newTrainers = Set<String>.from(_selectedTrainers);
        final trainersToRemove = oldTrainers.difference(newTrainers);
        final trainersToAdd = newTrainers.difference(oldTrainers);

        for (String trainerId in trainersToRemove) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(trainerId)
              .update({'gym_id': null, 'updated_at': Timestamp.now()});
        }

        for (String trainerId in trainersToAdd) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(trainerId)
              .update({'gym_id': widget.gym.id, 'updated_at': Timestamp.now()});
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gym "${_gymNameController.text}" updated successfully!',
              ),
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Failed to update gym: $e';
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
      appBar: AppBar(title: const Text('Edit Gym')),
      body: Stack(
        children: [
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter gym name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gym Location (Optional)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      labelText: 'Location (Optional)',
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
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter basic plan price';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter premium plan price';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Select Trainers (Optional)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _availableTrainers.isEmpty
                      ? const Text('No trainers available')
                      : Column(
                        children:
                            _availableTrainers.map((trainer) {
                              return CheckboxListTile(
                                title: Text(trainer['name']),
                                subtitle: Text(trainer['specialty']),
                                value: _selectedTrainers.contains(
                                  trainer['id'],
                                ),
                                onChanged: (bool? value) {
                                  setState(() {
                                    if (value == true) {
                                      _selectedTrainers.add(trainer['id']);
                                    } else {
                                      _selectedTrainers.remove(trainer['id']);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                      ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitGymUpdate,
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
                              : const Text('Update Gym'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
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

class LatLng {
  final double latitude;
  final double longitude;

  const LatLng(this.latitude, this.longitude);
}


