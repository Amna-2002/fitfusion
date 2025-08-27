import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GymClassesScreen extends StatefulWidget {
  final String? gymId;

  const GymClassesScreen({Key? key, this.gymId}) : super(key: key);

  @override
  _GymClassesScreenState createState() => _GymClassesScreenState();
}

class _GymClassesScreenState extends State<GymClassesScreen> {
  Gym? _gym;
  List<UserModel> _trainers = [];
  bool _isLoading = true;
  String? _errorMessage;
  final TextEditingController _classNameController = TextEditingController();
  final TextEditingController _classTimeController = TextEditingController();
  String? _selectedTrainerId;

  @override
  void initState() {
    super.initState();
    if (widget.gymId != null) _fetchGymAndTrainers();
  }

  Future<void> _fetchGymAndTrainers() async {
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
      final trainerDocs =
          await FirebaseFirestore.instance
              .collection('users')
              .where('gym_id', isEqualTo: widget.gymId)
              .where('role', isEqualTo: 'trainer')
              .get();
      final trainers =
          trainerDocs.docs
              .map((doc) => UserModel.fromMap(doc.data(), doc.id))
              .toList(); // Fixed: Pass 'id' as positional argument
      setState(() {
        _gym = gym;
        _trainers = trainers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load classes: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _scheduleClass() async {
    if (_classNameController.text.isEmpty ||
        _classTimeController.text.isEmpty ||
        _selectedTrainerId == null) {
      setState(() {
        _errorMessage = 'Please fill all fields';
      });
      return;
    }
    final newClass = {
      'name': _classNameController.text,
      'time': _classTimeController.text,
      'trainerId': _selectedTrainerId,
      'members': [],
      'timestamp': Timestamp.now(),
    };
    final updatedClasses = List<Map<String, dynamic>>.from(_gym!.classes ?? []);
    updatedClasses.add(newClass);
    await FirebaseFirestore.instance.collection('gyms').doc(_gym!.id).update({
      'classes': updatedClasses,
    });
    setState(() {
      _gym!.classes = updatedClasses;
      _classNameController.clear();
      _classTimeController.clear();
      _selectedTrainerId = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classes & Programs')),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red),
                ),
              )
              : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Schedule a New Class',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    TextFormField(
                      controller: _classNameController,
                      decoration: const InputDecoration(
                        labelText: 'Class Name',
                      ),
                    ),
                    TextFormField(
                      controller: _classTimeController,
                      decoration: const InputDecoration(
                        labelText: 'Time (e.g., 10:00 AM)',
                      ),
                    ),
                    DropdownButton<String>(
                      value: _selectedTrainerId,
                      hint: const Text('Select Trainer'),
                      items:
                          _trainers
                              .map(
                                (trainer) => DropdownMenuItem(
                                  value: trainer.id,
                                  child: Text(trainer.name),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) => setState(() => _selectedTrainerId = value),
                    ),
                    ElevatedButton(
                      onPressed: _scheduleClass,
                      child: const Text('Schedule Class'),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Scheduled Classes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _gym?.classes?.length ?? 0,
                        itemBuilder: (context, index) {
                          final classData = _gym!.classes![index];
                          return ListTile(
                            title: Text(classData['name']),
                            subtitle: Text(
                              '${classData['time']} - Trainer: ${_trainers.firstWhere((t) => t.id == classData['trainerId']).name}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () {},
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

  @override
  void dispose() {
    _classNameController.dispose();
    _classTimeController.dispose();
    super.dispose();
  }
}
