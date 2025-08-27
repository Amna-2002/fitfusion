import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GymDetailScreen extends StatefulWidget {
  final String gymId;

  const GymDetailScreen({Key? key, required this.gymId}) : super(key: key);

  @override
  _GymDetailScreenState createState() => _GymDetailScreenState();
}

class _GymDetailScreenState extends State<GymDetailScreen> {
  Gym? _gym;
  List<UserModel> _trainers = [];
  bool _isEditing = false;
  bool _isLoading = true;
  String? _errorMessage;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _gymNameController = TextEditingController();
  final TextEditingController _basicPlanController = TextEditingController();
  final TextEditingController _premiumPlanController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  List<String> _selectedTrainers = [];

  @override
  void initState() {
    super.initState();
    _fetchGymDetails();
  }

  Future<void> _fetchGymDetails() async {
    try {
      final gymDoc =
          await FirebaseFirestore.instance
              .collection('gyms')
              .doc(widget.gymId)
              .get();
      if (!gymDoc.exists) {
        setState(() {
          _errorMessage = 'Gym not found';
          _isLoading = false;
        });
        return;
      }

      final gym = Gym.fromMap(gymDoc.data()!, gymDoc.id);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _errorMessage = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      if (gym.ownerId != user.uid) {
        setState(() {
          _errorMessage = 'You do not have permission to view this gym';
          _isLoading = false;
        });
        return;
      }

      final trainerDocs =
          await FirebaseFirestore.instance
              .collection('users')
              .where('gym_id', isEqualTo: widget.gymId)
              .where('role', isEqualTo: 'trainer')
              .get();

      final trainers =
          trainerDocs.docs.map((doc) {
            return UserModel.fromMap(
              doc.data() as Map<String, dynamic>,
              doc.id,
            );
          }).toList();

      _initializeFields(gym);
      setState(() {
        _gym = gym;
        _trainers = trainers;
        _selectedTrainers = List<String>.from(gym.trainers ?? []);
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      setState(() {
        _errorMessage = 'Failed to load gym details: $e';
        _isLoading = false;
      });
    }
  }

  void _initializeFields(Gym gym) {
    _gymNameController.text = gym.name;
    _basicPlanController.text = gym.membershipPlans['basic']?.toString() ?? '';
    _premiumPlanController.text =
        gym.membershipPlans['premium']?.toString() ?? '';
    _locationController.text = gym.locationString ?? '';
  }

  // Removed the unused _launchMapsLink method as we now use a simple location string

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final updatedGym = Gym(
        id: _gym!.id,
        ownerId: _gym!.ownerId,
        name: _gymNameController.text,
        location: _gym!.location,
        membershipPlans: {
          'basic': double.parse(_basicPlanController.text),
          'premium': double.parse(_premiumPlanController.text),
        },
        trainers: _selectedTrainers.isNotEmpty ? _selectedTrainers : null,
        members: _gym!.members,
        createdAt: _gym!.createdAt,
        locationString:
            _locationController.text.isNotEmpty
                ? _locationController.text
                : null,
        notifications: _gym!.notifications,
        classes: _gym!.classes,
        financials: _gym!.financials,
      );
      await FirebaseFirestore.instance
          .collection('gyms')
          .doc(_gym!.id)
          .set(updatedGym.toMap());
      final oldTrainers = Set<String>.from(_gym!.trainers ?? []);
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
            .update({'gym_id': _gym!.id, 'updated_at': Timestamp.now()});
      }
      setState(() {
        _gym = updatedGym;
        _isEditing = false;
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gym updated successfully!')));
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to update gym: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_gym?.name ?? 'Gym Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed:
                _isEditing || _isLoading
                    ? null
                    : () => setState(() => _isEditing = true),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              )
              : _isEditing
              ? Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _gymNameController,
                        decoration: const InputDecoration(
                          labelText: 'Gym Name',
                        ),
                        validator:
                            (value) =>
                                value?.isEmpty ?? true
                                    ? 'Enter gym name'
                                    : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Location (Optional)',
                          hintText: 'e.g., 123 Main Street, City, Country',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _basicPlanController,
                        decoration: const InputDecoration(
                          labelText: 'Basic Plan Price (USD)',
                        ),
                        keyboardType: TextInputType.number,
                        validator:
                            (value) =>
                                (value?.isEmpty ?? true) ||
                                        double.tryParse(value!) == null
                                    ? 'Enter valid price'
                                    : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _premiumPlanController,
                        decoration: const InputDecoration(
                          labelText: 'Premium Plan Price (USD)',
                        ),
                        keyboardType: TextInputType.number,
                        validator:
                            (value) =>
                                (value?.isEmpty ?? true) ||
                                        double.tryParse(value!) == null
                                    ? 'Enter valid price'
                                    : null,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Select Trainers',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ..._trainers.map(
                        (trainer) => CheckboxListTile(
                          title: Text(trainer.name),
                          value: _selectedTrainers.contains(trainer.id),
                          onChanged:
                              (value) => setState(
                                () =>
                                    value!
                                        ? _selectedTrainers.add(trainer.id)
                                        : _selectedTrainers.remove(trainer.id),
                              ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _saveChanges,
                        child: const Text('Save Changes'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _isEditing = false),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _gym!.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_gym!.locationString != null && _gym!.locationString!.isNotEmpty) ...[
                      const Text(
                        'Location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _gym!.locationString!,
                        style: const TextStyle(
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const Text(
                      'Membership Plans',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Basic: \$${(_gym!.membershipPlans['basic'] ?? 0).toStringAsFixed(2)}',
                    ),
                    Text(
                      'Premium: \$${(_gym!.membershipPlans['premium'] ?? 0).toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Trainers',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ..._trainers.map(
                      (trainer) => ListTile(
                        title: Text(trainer.name),
                        subtitle: Text(
                          trainer.onBoardData?.specialty ?? 'No Specialty',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Members',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ...(_gym!.members ?? []).map(
                      (memberId) => FutureBuilder<DocumentSnapshot>(
                        future:
                            FirebaseFirestore.instance
                                .collection('users')
                                .doc(memberId)
                                .get(),
                        builder:
                            (context, snapshot) =>
                                snapshot.hasData
                                    ? ListTile(
                                      title: Text(
                                        UserModel.fromMap(
                                          snapshot.data!.data()
                                              as Map<String, dynamic>,
                                          snapshot.data!.id,
                                        ).name,
                                      ),
                                    )
                                    : const ListTile(title: Text('Loading...')),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  // Removed the unused _parseGoogleMapsLink method as we now use a simple location string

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
