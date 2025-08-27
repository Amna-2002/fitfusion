import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// Implements UC-16: Feedback Submission
// Allows members to submit feedback about the gym or services
class FeedbackSubmissionScreen extends StatefulWidget {
  const FeedbackSubmissionScreen({super.key});

  @override
  _FeedbackSubmissionScreenState createState() =>
      _FeedbackSubmissionScreenState();
}

class _FeedbackSubmissionScreenState extends State<FeedbackSubmissionScreen> {
  final _feedbackController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit Feedback')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            CustomTextField(
              label: 'Your Feedback',
              controller: _feedbackController,
              keyboardType: TextInputType.multiline,
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Submit',
              onPressed: () {
                // Simulate submitting feedback
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Feedback Submitted')),
                );
                Navigator.pushNamed(context, '/member_home');
              },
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

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }
}
