import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';

class TrainerHomeScreen extends StatefulWidget {
  const TrainerHomeScreen({super.key});

  @override
  _TrainerHomeScreenState createState() => _TrainerHomeScreenState();
}

class _TrainerHomeScreenState extends State<TrainerHomeScreen> {
  // List of colors for client avatars
  final List<Color> _clientColors = [
    AppTheme.accentColor,
    AppTheme.infoColor,
    AppTheme.successColor,
    AppTheme.warningColor,
    Colors.purple,
    Colors.teal,
    Colors.indigo,
    Colors.amber.shade700,
  ];

  List<Map<String, dynamic>> _assignedMembers = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _gymId;
  String? _trainerName;

  @override
  void initState() {
    super.initState();
    _fetchTrainerData();
  }

  Future<void> _fetchTrainerData() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final userService = Provider.of<UserService>(context, listen: false);
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'User not logged in';
        });
        return;
      }

      // Fetch trainer details
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUserId)
              .get();
      if (!userDoc.exists) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'User not found';
        });
        return;
      }
      final gymId = userDoc.data()!['gym_id'] as String?;
      final trainerName = userDoc.data()!['name'] as String? ?? 'Trainer';

      // Fetch assigned members from gym_subscriptions using user_id
      final subscriptionsQuery =
          await FirebaseFirestore.instance
              .collection('gym_subscriptions')
              .where('trainer_id', isEqualTo: currentUserId)
              .where('status', isEqualTo: 'active')
              .get();

      final members = <Map<String, dynamic>>[];
      for (var doc in subscriptionsQuery.docs) {
        final userId = doc.data()['user_id'] as String?;
        if (userId != null) {
          final member = await userService.getUserDetails(userId);
          if (member != null) {
            members.add({
              'id': member.id,
              'name': member.name.isNotEmpty ? member.name : member.email,
            });
          }
        }
      }

      setState(() {
        _gymId = gymId;
        _trainerName = trainerName;
        _assignedMembers = members;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error fetching data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Create a local dark theme just for this screen
    final darkTheme = ThemeData.dark().copyWith(
      scaffoldBackgroundColor: AppTheme.darkBackgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTheme.darkSurfaceColor,
        elevation: 0,
      ),
      // Use Google Fonts for text theme
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).copyWith(
        titleLarge: GoogleFonts.montserrat(
          color: AppTheme.darkTextColor,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        titleMedium: GoogleFonts.montserrat(
          color: AppTheme.darkTextColor,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        bodyLarge: GoogleFonts.montserrat(color: AppTheme.darkTextColor, fontSize: 16),
        bodyMedium: GoogleFonts.montserrat(color: AppTheme.darkTextColor, fontSize: 14),
        bodySmall: GoogleFonts.montserrat(
          color: AppTheme.darkTextColor.withOpacity(0.7),
          fontSize: 12,
        ),
        headlineMedium: GoogleFonts.oswald(
          color: AppTheme.darkTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        headlineSmall: GoogleFonts.oswald(
          color: AppTheme.darkTextColor,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
      colorScheme: const ColorScheme.dark().copyWith(
        primary: AppTheme.primaryColor,
        secondary: AppTheme.accentColor,
        background: AppTheme.darkBackgroundColor,
        surface: AppTheme.darkSurfaceColor,
        error: AppTheme.errorColor,
      ),
      
      dividerTheme: const DividerThemeData(
        color: Color(0xFF3A3A3A),
        thickness: 1,
      ),
    );
    
    return Theme(
      data: darkTheme,
      child: Scaffold(
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: AppTheme.accentColor))
            : Container(
                // Add background gradient
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.darkBackgroundColor,
                      const Color(0xFF1A1A2E),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _buildHeader(),
                        const SizedBox(height: 24),
                        if (_errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: AppTheme.errorColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.errorColor.withOpacity(0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: AppTheme.errorColor,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: AppTheme.errorColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        _buildGymSection(),
                        const SizedBox(height: 24),
                        _buildClientSection(),
                        const SizedBox(height: 24),
                        _buildActionCards(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor,
            AppTheme.darkPrimaryVariant,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome,',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _trainerName ?? 'Trainer',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, '/profile');
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: AppTheme.accentColor,
                      child: Text(
                        _trainerName?.isNotEmpty == true
                            ? _trainerName![0].toUpperCase()
                            : 'T',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.fitness_center,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Professional Trainer',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGymSection() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.business,
                    color: AppTheme.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Your Gym',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.darkTextColor,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/gym_application'),
                  icon: const Icon(Icons.add_business, size: 18),
                  label: const Text('Apply to Gyms'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.accentColor,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1,color: Colors.white,),
          _gymId == null
              ? Container(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.fitness_center,
                          color: AppTheme.infoColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Not assigned to a gym yet',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppTheme.darkTextColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Apply to gyms to start training clients',
                              style: TextStyle(
                                color: AppTheme.darkTextColor.withOpacity(0.7),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('gyms')
                      .doc(_gymId)
                      .get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final gymData = snapshot.data?.data() as Map<String, dynamic>?;
                    final gymName = gymData?['name'] ?? 'Unknown Gym';
                    final gymLocation = gymData?['location_string'] ?? 'Location not specified';
                    
                    return Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppTheme.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                gymName.isNotEmpty ? gymName[0].toUpperCase() : 'G',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gymName,
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.darkTextColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      size: 14,
                                      color: AppTheme.accentColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      gymLocation,
                                      style: TextStyle(
                                        color: AppTheme.darkTextColor.withOpacity(0.7),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildClientSection() {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.accentColor));
    }

    if (_assignedMembers.isEmpty) {
      return _buildEmptyClientsList();
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.darkCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: AppTheme.accentColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.people,
                    color: AppTheme.accentColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Your Clients',
                  style: GoogleFonts.montserrat(
                    color: AppTheme.darkTextColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: AppTheme.successColor,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_assignedMembers.length} Active',
                        style: GoogleFonts.montserrat(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade800),
          // Client avatar list with shimmer effect
          Container(
            height: 130,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.darkCardColor,
                  Color(0xFF222230),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: _assignedMembers.length,
              itemBuilder: (context, index) {
                final member = _assignedMembers[index];
                return _buildClientAvatar(member);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyClientsList() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: AppTheme.darkCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: AppTheme.accentColor.withOpacity(0.3), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.infoColor.withOpacity(0.2),
                  AppTheme.infoColor.withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline,
              size: 48,
              color: AppTheme.infoColor,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Clients Assigned Yet',
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkTextColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Your assigned clients will appear here',
            style: GoogleFonts.montserrat(
              fontSize: 14,
              color: AppTheme.darkTextColor.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildClientAvatar(Map<String, dynamic> member) {
    final name = member['name'] as String? ?? 'Client';
    final initials = name.trim().isNotEmpty
        ? name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').join('')
        : 'C';

    // Create a consistent but random color based on the client's name
    final nameHash = name.hashCode.abs();
    final colorIndex = nameHash % _clientColors.length;
    final avatarColor = _clientColors[colorIndex];

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          '/member_plan_supervision',
          arguments: {'memberId': member['id'], 'memberName': member['name']},
        );
      },
      child: Container(
        margin: const EdgeInsets.only(right: 20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: avatarColor.withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 32,
                backgroundColor: avatarColor,
                child: Text(
                  initials.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 70,
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCards() {
    final List<Map<String, dynamic>> actions = [
      {
        'title': 'Tasks & Schedules',
        'icon': Icons.task_alt,
        'color': AppTheme.warningColor,
        'items': [
          {
            'label': 'Manage Tasks',
            'route': '/task_management',
            'icon': Icons.task,
          },
          
        ],
      },
      {
        'title': 'Client Plans',
        'icon': Icons.fitness_center,
        'color': AppTheme.accentColor,
        'items': [
          {
            'label': 'Client Workout Programs',
            'route': '/workout_plan_customization',
            'icon': Icons.directions_run,
          },
          {
            'label': 'Client Nutrition Plans',
            'route': '/diet_plan_customization',
            'icon': Icons.restaurant_menu,
          },
        ],
      },
      {
        'title': 'Virtual Sessions',
        'icon': Icons.video_call,
        'color': AppTheme.infoColor,
        'items': [
          
          {
            'label': 'Group Call',
            'route': '/group_call',
            'icon': Icons.groups,
            'isCallAction': true,
          },
        ],
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            'Quick Actions', 
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.warningColor,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...actions.map((category) => _buildActionCategory(category)),
      ],
    );
  }

  Widget _buildActionCategory(Map<String, dynamic> category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppTheme.darkCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: category['color'].withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: category['color'].withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    category['icon'],
                    color: category['color'],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  category['title'],
                  style: GoogleFonts.montserrat(
                    color: AppTheme.darkTextColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade800),
          ...List.generate(
            category['items'].length,
            (index) =>
                _buildActionItem(category['items'][index], category['color']),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(Map<String, dynamic> item, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          if (item['isCallAction'] == true) {
            _startGroupCall();
          } else {
            Navigator.pushNamed(context, item['route']);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(item['icon'], color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  item['label'],
                  style: GoogleFonts.montserrat(
                    color: AppTheme.darkTextColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.chevron_right, color: color, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startGroupCall() async {
    if (_assignedMembers.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No members assigned')));
      return;
    }
    
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.accentColor),
            ),
          );
        },
      );
      
      // Get member IDs for the call
      final List<String> memberIds = _assignedMembers.map((member) => member['id'] as String).toList();
      
      // Create the call using CallService
      final callService = Provider.of<CallService>(context, listen: false);
      final callId = await callService.startCall(memberIds, CallType.video);
      
      // Close loading dialog
      Navigator.pop(context);
      
      // Navigate to group call screen
      Navigator.pushNamed(
        context, 
        '/group_call', 
        arguments: {
          'callId': callId,
          'isVideo': true
        },
      );
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start group call: $e')),
      );
    }
  }
}

