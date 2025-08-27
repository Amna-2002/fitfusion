import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ScheduleManagementScreen extends StatefulWidget {
  const ScheduleManagementScreen({super.key});

  @override
  _ScheduleManagementScreenState createState() =>
      _ScheduleManagementScreenState();
}

class _ScheduleManagementScreenState extends State<ScheduleManagementScreen> {
  List<Map<String, dynamic>> _schedule = [];
  bool _isLoading = true;
  String? _errorMessage;
  final _clientController = TextEditingController();
  final _timeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchSchedule();
  }

  Future<void> _fetchSchedule() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      final scheduleSnapshot =
          await FirebaseFirestore.instance
              .collection('schedules')
              .where('trainer_id', isEqualTo: trainerId)
              .orderBy('time', descending: false)
              .get();

      List<Map<String, dynamic>> schedule = [];
      for (var doc in scheduleSnapshot.docs) {
        final data = doc.data();
        final clientDoc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(data['client_id'])
                .get();
        schedule.add({
          'id': doc.id,
          'client': clientDoc.data()?['name'] ?? 'Unknown',
          'time': (data['time'] as Timestamp).toDate(),
        });
      }

      setState(() {
        _schedule = schedule;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error fetching schedule: $e';
      });
    }
  }

  Future<void> _cancelSession(String sessionId) async {
    try {
      await FirebaseFirestore.instance
          .collection('schedules')
          .doc(sessionId)
          .delete();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Session canceled')));
      _fetchSchedule();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to cancel: $e')));
    }
  }

  Future<void> _scheduleSession() async {
    if (_clientController.text.isEmpty || _timeController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    try {
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      final clientDocs =
          await FirebaseFirestore.instance
              .collection('users')
              .where('name', isEqualTo: _clientController.text)
              .where('trainer_id', isEqualTo: trainerId)
              .get();

      if (clientDocs.docs.isEmpty) throw Exception('Client not found');

      final clientId = clientDocs.docs.first.id;
      final time = DateFormat('yyyy-MM-dd HH:mm').parse(_timeController.text);

      await FirebaseFirestore.instance.collection('schedules').add({
        'trainer_id': trainerId,
        'client_id': clientId,
        'time': Timestamp.fromDate(time),
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Session scheduled')));
      _fetchSchedule();
      _clientController.clear();
      _timeController.clear();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to schedule: $e')));
    }
  }

  void _showScheduleDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Schedule New Session'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _clientController,
                  decoration: const InputDecoration(labelText: 'Client Name'),
                ),
                TextField(
                  controller: _timeController,
                  decoration: const InputDecoration(
                    labelText: 'Time (YYYY-MM-DD HH:MM)',
                  ),
                  keyboardType: TextInputType.datetime,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  _scheduleSession();
                  Navigator.pop(context);
                },
                child: const Text('Schedule'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showScheduleDialog,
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
                  style: TextStyle(color: AppTheme.errorColor),
                ),
              )
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Expanded(
                      child:
                          _schedule.isEmpty
                              ? const Center(
                                child: Text('No sessions scheduled'),
                              )
                              : ListView.builder(
                                itemCount: _schedule.length,
                                itemBuilder: (context, index) {
                                  final slot = _schedule[index];
                                  return Card(
                                    child: ListTile(
                                      title: Text(
                                        'Client: ${slot['client']}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                      ),
                                      subtitle: Text(
                                        'Time: ${DateFormat('yyyy-MM-dd HH:mm').format(slot['time'])}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                      ),
                                      trailing: ElevatedButton(
                                        onPressed:
                                            () => _cancelSession(slot['id']),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppTheme.errorColor,
                                        ),
                                        child: const Text('Cancel'),
                                      ),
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
    _clientController.dispose();
    _timeController.dispose();
    super.dispose();
  }
}
