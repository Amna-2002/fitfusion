import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-26: Social Media Sharing
// Allows members to share fitness achievements on social media
class SocialSharingScreen extends StatelessWidget {
  const SocialSharingScreen({super.key});

  // Mock achievements
  static const List<Map<String, dynamic>> achievements = [
    {'id': 1, 'title': 'Completed 5K Run', 'date': '2025-05-01'},
    {'id': 2, 'title': 'Lost 2kg', 'date': '2025-05-03'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Social Sharing')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: achievements.length,
                itemBuilder: (context, index) {
                  final achievement = achievements[index];
                  return Card(
                    child: ListTile(
                      title: Text(achievement['title']),
                      subtitle: Text('Achieved on: ${achievement['date']}'),
                      trailing: CustomButton(
                        text: 'Share',
                        onPressed: () {
                          // Simulate sharing to social media
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Shared ${achievement['title']}'),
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
