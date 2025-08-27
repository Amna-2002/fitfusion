import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ClientProgressScreen extends StatefulWidget {
  const ClientProgressScreen({super.key});

  @override
  _ClientProgressScreenState createState() => _ClientProgressScreenState();
}

class _ClientProgressScreenState extends State<ClientProgressScreen> {
  List<Map<String, dynamic>> _progressLogs = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProgressLogs();
  }

  Future<void> _fetchProgressLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      final memberDocs =
          await FirebaseFirestore.instance
              .collection('users')
              .where('trainer_id', isEqualTo: trainerId)
              .get();

      List<Map<String, dynamic>> logs = [];
      for (var member in memberDocs.docs) {
        final progressSnapshot =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(member.id)
                .collection('progress_logs')
                .orderBy('date', descending: true)
                .get();

        logs.addAll(
          progressSnapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'client': member.data()['name'] ?? 'Unknown',
              'weight': data['weight']?.toString() ?? 'N/A',
              'date': (data['date'] as Timestamp).toDate(),
            };
          }).toList(),
        );
      }

      setState(() {
        _progressLogs = logs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error fetching progress: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Client Progress')),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Client Progress Logs',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child:
                          _progressLogs.isEmpty
                              ? const Center(
                                child: Text('No progress logs found'),
                              )
                              : ListView.builder(
                                itemCount: _progressLogs.length,
                                itemBuilder: (context, index) {
                                  final log = _progressLogs[index];
                                  return Card(
                                    child: ListTile(
                                      title: Text(
                                        'Client: ${log['client']}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                      ),
                                      subtitle: Text(
                                        'Weight: ${log['weight']} kg | Date: ${DateFormat('yyyy-MM-dd').format(log['date'])}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                      ),
                                    ),
                                  );
                                },
                              ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed:
                          () => Navigator.pushNamed(
                            context,
                            '/client_progress_graph',
                          ),
                      child: const Text('View Progress Graph'),
                    ),
                  ],
                ),
              ),
    );
  }
}
