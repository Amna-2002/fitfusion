import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-13: Community Engagement
// Allows members to participate in community challenges and events
class CommunityEngagementScreen extends StatelessWidget {
  const CommunityEngagementScreen({super.key});

  // Mock community challenges
  static const List<Map<String, dynamic>> challenges = [
    {'id': 1, 'name': '30-Day Fitness Challenge', 'participants': 150},
    {'id': 2, 'name': 'Yoga Retreat', 'participants': 80},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Community Engagement')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Join Community Challenges',
              style: TextStyle(fontSize: 20),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: challenges.length,
                itemBuilder: (context, index) {
                  final challenge = challenges[index];
                  return Card(
                    child: ListTile(
                      title: Text(challenge['name']),
                      subtitle: Text(
                        'Participants: ${challenge['participants']}',
                      ),
                      trailing: CustomButton(
                        text: 'Join',
                        onPressed: () {
                          // Simulate joining challenge
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Joined ${challenge['name']}'),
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
