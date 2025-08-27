import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:fitfusion/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fitfusion/main.dart';

// Implements UC-4: Profile Management
// Allows users to view and edit their profile information
class ProfileManagementScreen extends StatefulWidget {
  const ProfileManagementScreen({super.key});

  @override
  _ProfileManagementScreenState createState() =>
      _ProfileManagementScreenState();
}

class _ProfileManagementScreenState extends State<ProfileManagementScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      UserModel? user =
          await Provider.of<UserService>(
            context,
            listen: false,
          ).getCurrentUser();
      
      // Check if widget is still mounted before calling setState
      if (!mounted) return;
      
      if (user != null) {
        setState(() {
          _nameController.text = user.name;
          _emailController.text = user.email;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load user data';
        });
      }
    } catch (e) {
      // Check if widget is still mounted before calling setState
      if (!mounted) return;
      
      setState(() {
        _errorMessage = 'Error loading user data: $e';
      });
      debugPrint('ERROR [load_user_data]: $e');
    }
  }

  void _saveProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      UserModel? user =
          await Provider.of<UserService>(
            context,
            listen: false,
          ).getCurrentUser();
      if (user == null) {
        throw Exception('User not found');
      }
      UserModel updatedUser = UserModel(
        id: user.id,
        username: user.username,
        email: _emailController.text.trim(),
        role: user.role,
        name: _nameController.text.trim(),
        registrationDate: user.registrationDate,
        status: user.status,
        photoUrl: user.photoUrl,
        fcmToken: user.fcmToken,
        isOnline: user.isOnline,
        lastSeen: user.lastSeen,
      );
      await Provider.of<UserService>(
        context,
        listen: false,
      ).updateUser(updatedUser);
      
      // Check if widget is still mounted before calling setState
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile Updated')));
    } catch (e) {
      // Check if widget is still mounted before calling setState
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to update profile: $e';
      });
      debugPrint('ERROR [save_profile]: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userRole = context.watch<UserRoleProvider>().userRole;
    final homeRoute =
        userRole == 'admin'
            ? '/admin_home'
            : userRole == 'trainer'
            ? '/trainer_home'
            : '/member_home';

    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Return to Home',
            onPressed:
                _isLoading
                    ? null
                    : () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        homeRoute,
                        (route) => false,
                      );
                    },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background gradient for the top section
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    // Profile avatar
                    CircleAvatar(
                      radius: 60,
                      backgroundColor:
                          isDarkMode
                              ? AppTheme.darkSurfaceColor
                              : AppTheme.lightSurfaceColor,
                      child: Icon(
                        Icons.person,
                        size: 80,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Profile information card
                    Card(
                      elevation: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Information',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Name field
                            CustomTextField(
                              label: 'Name',
                              controller: _nameController,
                              enabled: !_isLoading,
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            const SizedBox(height: 16),
                            // Email field
                            CustomTextField(
                              label: 'Email',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              enabled: !_isLoading,
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: AppTheme.errorColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: TextStyle(
                                          color: AppTheme.errorColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            // Save button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.save),
                                label: const Text('Save Changes'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: _isLoading ? null : _saveProfile,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Additional actions card
                    Card(
                      elevation: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Account Settings',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Settings options
                            _buildSettingItem(
                              context,
                              icon: Icons.security,
                              title: 'Data Privacy',
                              subtitle: 'Manage your data and privacy settings',
                              onTap:
                                  _isLoading
                                      ? null
                                      : () => Navigator.pushNamed(
                                        context,
                                        '/data_privacy',
                                      ),
                            ),
                            const Divider(),
                            _buildSettingItem(
                              context,
                              icon: Icons.logout,
                              title: 'Logout',
                              subtitle: 'Sign out from your account',
                              onTap:
                                  _isLoading
                                      ? null
                                      : () async {
                                        try {
                                          await Provider.of<UserService>(
                                            context,
                                            listen: false,
                                          ).logout();
                                          
                                          // Check if widget is still mounted before navigation
                                          if (!mounted) return;
                                          
                                          Navigator.pushNamedAndRemoveUntil(
                                            context,
                                            '/user_login',
                                            (route) => false,
                                          );
                                        } catch (e) {
                                          // Check if widget is still mounted before showing snackbar
                                          if (!mounted) return;
                                          
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Logout failed: $e',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                              isDestructive: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.accentColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSettingItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color:
              isDestructive
                  ? AppTheme.errorColor.withOpacity(0.1)
                  : AppTheme.primaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isDestructive ? AppTheme.errorColor : AppTheme.primaryColor,
        ),
      ),
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: isDestructive ? AppTheme.errorColor : null,
        ),
      ),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color:
            theme.brightness == Brightness.dark
                ? AppTheme.darkIconColor
                : AppTheme.lightIconColor,
      ),
      onTap: onTap,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}