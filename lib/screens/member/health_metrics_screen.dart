import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// Implements UC-18: Health Metrics Input
// Allows members to input health metrics like weight and heart rate
class HealthMetricsScreen extends StatefulWidget {
  const HealthMetricsScreen({super.key});

  @override
  _HealthMetricsScreenState createState() => _HealthMetricsScreenState();
}

class _HealthMetricsScreenState extends State<HealthMetricsScreen> {
  final _weightController = TextEditingController();
  final _heartRateController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Health Metrics')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            CustomTextField(
              label: 'Weight (kg)',
              controller: _weightController,
              keyboardType: TextInputType.number,
            ),
            CustomTextField(
              label: 'Heart Rate (bpm)',
              controller: _heartRateController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Save Metrics',
              onPressed: () {
                // Simulate saving metrics
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Metrics Saved')));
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
    _weightController.dispose();
    _heartRateController.dispose();
    super.dispose();
  }
}
