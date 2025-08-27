import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-24: Data Privacy Request
// Allows users to request data deletion or export per GDPR
class DataPrivacyScreen extends StatelessWidget {
  const DataPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Privacy')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'GDPR Compliance: Manage Your Data',
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 16),
            const Text('Request a copy of your data or delete your account.'),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Export My Data',
              onPressed: () {
                // Simulate data export request
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data export requested')),
                );
              },
            ),
            const SizedBox(height: 8),
            CustomButton(
              text: 'Delete My Account',
              onPressed: () {
                // Simulate data deletion request
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Account deletion requested')),
                );
              },
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Back',
              onPressed:
                  () => Navigator.pushNamed(context, '/profile_management'),
            ),
          ],
        ),
      ),
    );
  }
}
