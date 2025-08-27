import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// Implements UC-6: Payment Processing
// Allows members to securely process payments for subscriptions
class PaymentProcessingScreen extends StatelessWidget {
  const PaymentProcessingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Retrieve selected plan from arguments
    final plan =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Processing')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Text(
              'Pay for ${plan?['name'] ?? 'Selected Plan'}',
              style: const TextStyle(fontSize: 20),
            ),
            Text('Amount: \$${plan?['price']?.toStringAsFixed(2) ?? '0.00'}'),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Card Number',
              keyboardType: TextInputType.number,
            ),
            CustomTextField(
              label: 'Expiry Date (MM/YY)',
              keyboardType: TextInputType.datetime,
            ),
            CustomTextField(
              label: 'CVV',
              keyboardType: TextInputType.number,
              obscureText: true,
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Confirm Payment',
              onPressed: () {
                // Simulate payment processing
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment Successful')),
                );
                Navigator.pushNamed(context, '/member_home');
              },
            ),
            CustomButton(
              text: 'Back',
              onPressed:
                  () => Navigator.pushNamed(context, '/subscription_purchase'),
            ),
          ],
        ),
      ),
    );
  }
}
