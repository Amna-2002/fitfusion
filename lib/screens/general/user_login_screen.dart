import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/user_service.dart';
import '../../models/user.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/utils/responsive_utils.dart';
import 'package:fitfusion/common_widget/responsive_wrapper.dart';

class UserLoginScreen extends StatefulWidget {
  const UserLoginScreen({super.key});

  @override
  _UserLoginScreenState createState() => _UserLoginScreenState();
}

class _UserLoginScreenState extends State<UserLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  bool _passwordVisible = false;

  final _formKey = GlobalKey<FormState>();

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  Future<String?> _fetchGymId(String userId) async {
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(userId).get();
    if (userDoc.exists && userDoc.data()?['role'] == 'admin') {
      return userDoc.data()?['gym_id'] as String?;
    }
    return null;
  }

  void _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      try {
        UserModel? user = await Provider.of<UserService>(
          context,
          listen: false,
        ).loginUser(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          context: context,
        );
        if (user != null) {
          final route =
              user.role == UserRole.admin
                  ? '/admin_home'
                  : user.role == UserRole.trainer
                  ? '/trainer_onBoard'
                  : '/member_home';
          if (mounted) {
            if (user.role == UserRole.admin) {
              final gymId = await _fetchGymId(user.id);
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/admin_home',
                (route) => false,
                arguments: {'gymId': gymId},
              );
            } else {
              Navigator.pushNamedAndRemoveUntil(
                context,
                route,
                (route) => false,
              );
            }
          }
        } else {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _errorMessage = 'User not found';
            });
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = e.toString().replaceFirst('Exception: ', '');
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDarkMode = theme.brightness == Brightness.dark;

    // Use responsive extensions from context
    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.8),
                ],
              ),
            ),
          ),
          // Content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Responsive top spacing
                        SizedBox(height: context.rHeight(80)),
                        // Logo with responsive width
                        Image.asset(
                          'lib/assets/logos/logo_white.png',
                          width: context.rWidth(150),
                        ),
                        // Tagline with responsive text
                        ResponsiveText(
                          'Your Fitness Journey Starts Here',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                        // Login form card with responsive padding
                        Padding(
                          padding: context.rPadding(horizontal: 24, vertical: 24),
                          child: Card(
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(context.rRadius(20)),
                            ),
                            child: Padding(
                              padding: context.rPadding(horizontal: 24, vertical: 24),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Welcome text with responsive sizing
                                    ResponsiveText(
                                      'Welcome Back',
                                      style: theme.textTheme.headlineMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    // Responsive spacing
                                    context.vSpace(6),
                                    // Subtitle with responsive text
                                    ResponsiveText(
                                      'Sign in to continue',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: isDarkMode
                                            ? AppTheme.textSecondaryDark
                                            : AppTheme.textSecondaryLight,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    // Responsive spacing
                                    context.vSpace(24),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: _validateEmail,
                                      style: TextStyle(fontSize: context.rFontSize(14)),
                                      decoration: InputDecoration(
                                        labelText: 'Email',
                                        labelStyle: TextStyle(fontSize: context.rFontSize(14)),
                                        prefixIcon: Icon(
                                          Icons.email_outlined,
                                          color: theme.colorScheme.primary,
                                          size: context.rIconSize(20),
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            context.rRadius(12),
                                          ),
                                        ),
                                        contentPadding: context.rPadding(horizontal: 12, vertical: 16),
                                      ),
                                    ),
                                    context.vSpace(16),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: !_passwordVisible,
                                      validator: _validatePassword,
                                      style: TextStyle(fontSize: context.rFontSize(14)),
                                      decoration: InputDecoration(
                                        labelText: 'Password',
                                        labelStyle: TextStyle(fontSize: context.rFontSize(14)),
                                        prefixIcon: Icon(
                                          Icons.lock_outline,
                                          color: theme.colorScheme.primary,
                                          size: context.rIconSize(20),
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _passwordVisible
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: theme.colorScheme.primary,
                                            size: context.rIconSize(18),
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _passwordVisible = !_passwordVisible;
                                            });
                                          },
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(context.rRadius(12)),
                                        ),
                                        contentPadding: context.rPadding(horizontal: 12, vertical: 16),
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed:
                                            _isLoading
                                                ? null
                                                : () => Navigator.pushNamed(
                                                  context,
                                                  '/password_recovery',
                                                ),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text('Forgot Password?'),
                                      ),
                                    ),
                                    if (_errorMessage != null) ...[
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.error
                                              .withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.error_outline,
                                              color: theme.colorScheme.error,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _errorMessage!,
                                                style: TextStyle(
                                                  color:
                                                      theme.colorScheme.error,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    ElevatedButton(
                                      onPressed: _isLoading ? null : _login,
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        backgroundColor:
                                            theme.colorScheme.primary,
                                            foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child:
                                          _isLoading
                                              ? SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                              : Text(
                                                'LOGIN',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                    ),
                                    const SizedBox(height: 24),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          "Don't have an account? ",
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                        GestureDetector(
                                          onTap:
                                              _isLoading
                                                  ? null
                                                  : () => Navigator.pushNamed(
                                                    context,
                                                    '/user_registration',
                                                  ),
                                          child: Text(
                                            'Sign Up',
                                            style: TextStyle(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: Center(
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Logging in...',
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
