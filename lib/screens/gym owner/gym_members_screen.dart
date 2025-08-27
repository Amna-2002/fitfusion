import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/screens/gym owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GymMembersScreen extends StatefulWidget {
  final String? gymId;

  const GymMembersScreen({Key? key, this.gymId}) : super(key: key);

  @override
  _GymMembersScreenState createState() => _GymMembersScreenState();
}

class _GymMembersScreenState extends State<GymMembersScreen> {
  Gym? _gym;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.gymId != null) _fetchGymDetails();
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
      setState(() {
        _gym = Gym.fromMap(gymDoc.data()!, gymDoc.id);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load members: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gym Members')),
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
                      'Total Members: ${_gym?.members?.length ?? 0}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _gym?.members?.length ?? 0,
                        itemBuilder: (context, index) {
                          return FutureBuilder<DocumentSnapshot>(
                            future:
                                FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(_gym!.members![index])
                                    .get(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData)
                                return const ListTile(
                                  title: Text('Loading...'),
                                );
                              final user = UserModel.fromMap(
                                snapshot.data!.data() as Map<String, dynamic>,
                                snapshot.data!.id,
                              ); // Fixed: Pass 'id' as positional argument
                              return ListTile(
                                title: Text(user.name),
                                subtitle: Text(user.email),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
