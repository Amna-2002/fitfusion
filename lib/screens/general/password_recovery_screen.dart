import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// Implements UC-3: Password Recovery
// Allows users to recover their password via email OTP
class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  _PasswordRecoveryScreenState createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  bool _isOtpSent = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Password Recovery')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            CustomTextField(
              label: 'Email',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            if (_isOtpSent) ...[
              const SizedBox(height: 16),
              CustomTextField(
                label: 'OTP',
                controller: _otpController,
                keyboardType: TextInputType.number,
              ),
              CustomTextField(label: 'New Password', obscureText: true),
            ],
            const SizedBox(height: 16),
            CustomButton(
              text: _isOtpSent ? 'Reset Password' : 'Send OTP',
              onPressed: () {
                if (!_isOtpSent) {
                  // Simulate sending OTP
                  setState(() => _isOtpSent = true);
                } else {
                  // Simulate password reset
                  Navigator.pushNamed(context, '/user_login');
                }
              },
            ),
            CustomButton(
              text: 'Back',
              onPressed: () => Navigator.pushNamed(context, '/user_login'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    super.dispose();
  }
}
