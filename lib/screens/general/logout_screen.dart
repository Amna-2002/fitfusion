import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fitfusion/main.dart';

// Implements UC-23: Logout
// Allows users to confirm logout and return to login screen
class LogoutScreen extends StatelessWidget {
  const LogoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Sign out the user and navigate to login screen
    Future<void> _signOut(BuildContext context) async {
      try {
        // Sign out from Firebase
        await FirebaseAuth.instance.signOut();
        // Reset UserRoleProvider
        Provider.of<UserRoleProvider>(context, listen: false).setUserRole('');
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully signed out')),
        );
        // Navigate to login screen and clear route stack
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/user_login',
          (route) => false,
        );
        debugPrint('INFO [sign_out]: User signed out successfully');
      } catch (e) {
        // Log error to terminal
        debugPrint('ERROR [sign_out]: Failed to sign out: $e');
        // Show error message
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to sign out: $e')));
      }
    }

    return ElevatedButton(
      onPressed: () => _signOut(context),
      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
      child: const Text('Log Out', style: TextStyle(color: Colors.white)),
    );
  }
}
