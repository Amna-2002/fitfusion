import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../models/user.dart';
import '../../utils/responsive_utils.dart';
import '../../common_widget/responsive_wrapper.dart';

class UserRegistrationScreen extends StatefulWidget {
  const UserRegistrationScreen({super.key});

  @override
  _UserRegistrationScreenState createState() => _UserRegistrationScreenState();
}

class _UserRegistrationScreenState extends State<UserRegistrationScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  File? _image;
  bool _isLoading = false;
  String? _errorMessage;
  UserRole _selectedRole = UserRole.member;

  final _formKey = GlobalKey<FormState>();

  String? _validateUsername(String? value) {
    if (value == null || value.isEmpty) {
      return 'Username is required';
    }
    if (value.length < 3) {
      return 'Username must be at least 3 characters';
    }
    return null;
  }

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
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }
    return null;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  void _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      try {
        // TODO: Upload image to Firebase Storage and get URL
        String? photoUrl =
            _image != null ? 'https://via.placeholder.com/150' : null;

        await Provider.of<UserService>(context, listen: false).registerUser(
          username: _usernameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          photoUrl: photoUrl,
          role: _selectedRole, // Pass the selected role
          context: context,
          sendEmailVerification: true, // Enable email verification
        );

        if (mounted) {
          // Show verification dialog
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Verify Your Email'),
                content: const Text(
                  'A verification link has been sent to your email address. Please verify your email before logging in.',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/user_login',
                        (route) => false,
                      );
                    },
                    child: const Text('OK'),
                  ),
                ],
              );
            },
          );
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

  Future<void> _handleGoogleSignIn() async {
  // Safe context capture for async operations
  final scaffoldMessenger = ScaffoldMessenger.of(context);
  final theme = Theme.of(context);
  final navigator = Navigator.of(context);
  
  // Safely get UserService before any async operations
  final userService = Provider.of<UserService>(context, listen: false);
  
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });
  
  try {
    // Begin Google Sign In process
    final GoogleSignIn googleSignIn = GoogleSignIn(scopes: [
      'email',
      'profile',
    ]);
    
    // Clear any previous sign-in state
    try {
      await googleSignIn.signOut();
    } catch (e) {
      // Ignore errors during sign out
    }
    
    // Attempt to sign in with Google
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    
    if (googleUser == null) {
      // User canceled the sign-in flow
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }
    
    // Obtain auth details from Google Sign In
    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    
    if (googleAuth.idToken == null && googleAuth.accessToken == null) {
      throw Exception('Failed to obtain Google authentication tokens');
    }
    
    // Create credential for Firebase
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    
    // Sign in with Firebase using Google credential
    final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
    final firebaseUser = userCredential.user;
    
    if (firebaseUser == null) {
      throw Exception('Firebase user is null after Google sign in');
    }
    
    // Check if this is a new user (first time sign in)
    final isNewUser = userCredential.additionalUserInfo?.isNewUser ?? false;
    
    if (isNewUser) {
      // Pre-fill form fields with Google account info
      if (mounted) {
        _emailController.text = firebaseUser.email ?? '';
        _nameController.text = firebaseUser.displayName ?? '';
        _usernameController.text = firebaseUser.displayName?.replaceAll(' ', '').toLowerCase() ?? '';
        
        setState(() {
          _isLoading = false;
        });
        
        // Use a delayed future to ensure widget state is stable before showing dialog
        Future.microtask(() {
          if (mounted) {
            _showRoleSelectionDialog();
          }
        });
      }
    } else {
      // Existing user, proceed to home based on role
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // Use Future.microtask to safely handle navigation
        Future.microtask(() async {
          if (mounted) {
            await userService.handleGoogleSignIn(firebaseUser, context);
          }
        });
      }
    }
  } catch (e) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Google sign in failed: ${e.toString()}';
      });
      
      // Show a more user-friendly error message using captured scaffoldMessenger
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Sign in failed. Please try again or use email/password.'),
          backgroundColor: theme.colorScheme.error,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }
}

  void _showRoleSelectionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Your Role'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Please select your role to complete registration:'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDialogRoleButton(context, 'Member', Icons.person, UserRole.member),
                  _buildDialogRoleButton(context, 'Trainer', Icons.fitness_center, UserRole.trainer),
                  _buildDialogRoleButton(context, 'Gym Owner', Icons.business, UserRole.admin),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDialogRoleButton(BuildContext dialogContext, String title, IconData icon, UserRole role) {
  // Capture the stable parent context outside the dialog
  final BuildContext stableContext = context;
  
  return InkWell(
    onTap: () async {
      // First close the dialog
      Navigator.of(dialogContext).pop();
      
      // Then update state using the stable parent context
      setState(() {
        _isLoading = true;
        _selectedRole = role;
      });
      
      try {
        final firebaseUser = FirebaseAuth.instance.currentUser;
        if (firebaseUser != null) {
          // Use the stable parent context instead of the dialog context
          await Provider.of<UserService>(stableContext, listen: false).completeGoogleSignUp(
            firebaseUser: firebaseUser,
            username: _usernameController.text.trim(),
            role: role,
            context: stableContext, // Use stable context here as well
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = e.toString().replaceFirst('Exception: ', '');
          });
        }
      }
    },
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 30),
        const SizedBox(height: 8),
        Text(title),
      ],
    ),
  );
}



  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primary,
                  isDarkMode
                      ? theme.colorScheme.background
                      : theme.colorScheme.background,
                ],
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: context.rPadding(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      context.vSpace(30),

                      // App Logo or Title
                      Center(
                        child: ResponsiveText(
                          'Fit Fusion',
                          style: theme.textTheme.displayMedium?.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      context.vSpace(10),

                      Center(
                        child: ResponsiveText(
                          'Create your account',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.onPrimary.withOpacity(0.9),
                          ),
                        ),
                      ),

                      context.vSpace(30),

                      // Profile Picture
                      Center(
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.shadowColor.withOpacity(0.2),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: context.rWidth(60),
                                backgroundColor: theme.colorScheme.surface,
                                backgroundImage:
                                    _image != null ? FileImage(_image!) : null,
                                child:
                                    _image == null
                                        ? Icon(
                                          Icons.person,
                                          size: context.rIconSize(60),
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.6),
                                        )
                                        : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.colorScheme.surface,
                                    width: 2,
                                  ),
                                ),
                                child: IconButton(
                                  onPressed: _isLoading ? null : _pickImage,
                                  icon: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  constraints: BoxConstraints(
                                    minWidth: context.rWidth(40),
                                    minHeight: context.rWidth(40),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      context.vSpace(30),

                      // Role Selection
                      ResponsiveText(
                        'Select Your Role',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      context.vSpace(16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildRoleCard(
                            context,
                            title: 'Member',
                            icon: Icons.person,
                            role: UserRole.member,
                          ),
                          _buildRoleCard(
                            context,
                            title: 'Trainer',
                            icon: Icons.fitness_center,
                            role: UserRole.trainer,
                          ),
                          _buildRoleCard(
                            context,
                            title: 'Gym Owner',
                            icon: Icons.business,
                            role: UserRole.admin,
                          ),
                        ],
                      ),

                      context.vSpace(24),

                      // Registration Form
                      Card(
                        elevation: 5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(context.rRadius(20)),
                        ),
                        child: Padding(
                          padding: context.rPadding(horizontal: 20, vertical: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CustomTextField(
                                label: 'Username',
                                controller: _usernameController,
                                validator: _validateUsername,
                                prefixIcon: Icon(Icons.account_circle),
                              ),
                              context.vSpace(16),
                              CustomTextField(
                                label: 'Full Name',
                                controller: _nameController,
                                validator: _validateName,
                                prefixIcon: Icon(Icons.badge),
                              ),
                              context.vSpace(16),
                              CustomTextField(
                                label: 'Email',
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                validator: _validateEmail,
                                prefixIcon: Icon(Icons.email),
                              ),
                              context.vSpace(16),
                              CustomTextField(
                                label: 'Password',
                                controller: _passwordController,
                                obscureText: true,
                                validator: _validatePassword,
                                prefixIcon: Icon(Icons.lock),
                              ),
                              if (_errorMessage != null) ...[
                                context.vSpace(16),
                                Container(
                                  padding: context.rPadding(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error.withOpacity(
                                      0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(context.rRadius(10)),
                                  ),
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Register Button
                      CustomButton(
                        text: 'REGISTER',
                        onPressed: _isLoading ? null : _register,
                        isLoading: _isLoading,
                      ),

                      const SizedBox(height: 16),
                      
                      // Google Sign In Button
                      Container(
                        margin: context.rPadding(vertical: 10),
                        child: OutlinedButton.icon(
                          icon: Image.asset(
                            'lib/assets/icons/google_icon.png',
                            height: context.rHeight(24),
                            errorBuilder: (context, error, stackTrace) {
                              // Fallback if image can't be loaded
                              return Icon(Icons.g_mobiledata, size: context.rIconSize(24));
                            },
                          ),
                          label: const Text('Sign in with Google'),
                          onPressed: _isLoading ? null : () {
                            // Wrap in a post-frame callback to ensure the widget is properly built
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _handleGoogleSignIn();
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            padding: context.rPadding(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(context.rRadius(8)),
                            ),
                          ),
                        ),
                      ),
                      
                      context.vSpace(16),

                      // Login Link
                      TextButton(
                        onPressed:
                            _isLoading
                                ? null
                                : () =>
                                    Navigator.pushNamed(context, '/user_login'),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: theme.textTheme.bodyLarge,
                            children: [
                              TextSpan(
                                text: 'Already have an account? ',
                                style: TextStyle(
                                  color: theme.colorScheme.onBackground,
                                ),
                              ),
                              TextSpan(
                                text: 'Login',
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required UserRole role,
  }) {
    final theme = Theme.of(context);
    final isSelected = _selectedRole == role;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 90,
        height: 140,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.primary.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                  : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? theme.colorScheme.onPrimary.withOpacity(0.2)
                        : theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color:
                    isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color:
                    isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }
}
