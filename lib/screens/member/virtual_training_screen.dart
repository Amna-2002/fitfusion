import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-12: Virtual Training Session
// Allows members to join live or recorded virtual training sessions
class VirtualTrainingScreen extends StatelessWidget {
  const VirtualTrainingScreen({super.key});

  // Mock sessions
  static const List<Map<String, dynamic>> sessions = [
    {'id': 1, 'title': 'Live Yoga Session', 'time': '2025-05-07 10:00 AM'},
    {'id': 2, 'title': 'Recorded HIIT Workout', 'time': 'Available Now'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Virtual Training')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: sessions.length,
                itemBuilder: (context, index) {
                  final session = sessions[index];
                  return Card(
                    child: ListTile(
                      title: Text(session['title']),
                      subtitle: Text('Time: ${session['time']}'),
                      trailing: CustomButton(
                        text: 'Join',
                        onPressed: () {
                          // Simulate joining session
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Joined ${session['title']}'),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            CustomButton(
              text: 'Back',
              onPressed: () => Navigator.pushNamed(context, '/member_home'),
            ),
          ],
        ),
      ),
    );
  }
}
