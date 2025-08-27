import 'package:fitfusion/screens/gym%20owner/gym_create_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_members_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_trainers_screen.dart';
import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:fitfusion/screens/gym%20owner/token_generator_screen.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class GymOwnerHomeScreen extends StatefulWidget {
  final String? gymId;

  const GymOwnerHomeScreen({Key? key, this.gymId}) : super(key: key);

  @override
  _GymOwnerHomeScreenState createState() => _GymOwnerHomeScreenState();
}

class _GymOwnerHomeScreenState extends State<GymOwnerHomeScreen> {
  Gym? _gym;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchGymDetails();
    _fetchGymSubscriptions();
  }

  List<Map<String, dynamic>> _gymSubscriptions = [];
  int _basicCount = 0;
  int _premiumCount = 0;
  double _totalRevenue = 0.0;
  double _basicPlanPrice = 0.0;
  double _premiumPlanPrice = 0.0;

  Future<void> _fetchGymSubscriptions() async {
    if (widget.gymId == null) return;

    try {
      // First, get the gym document to get the membership plans and prices
      final gymDoc =
          await FirebaseFirestore.instance
              .collection('gyms')
              .doc(widget.gymId)
              .get();
      if (!gymDoc.exists) return;

      final gymData = gymDoc.data()!;
      // Get membership plan prices
      double basicPrice = 0.0;
      double premiumPrice = 0.0;

      if (gymData.containsKey('membership_plans')) {
        final membershipPlans =
            gymData['membership_plans'] as Map<String, dynamic>;
        basicPrice =
            membershipPlans['basic'] != null
                ? (membershipPlans['basic'] as num).toDouble()
                : 0.0;
        premiumPrice =
            membershipPlans['premium'] != null
                ? (membershipPlans['premium'] as num).toDouble()
                : 0.0;
      }

      // Fetch gym subscriptions
      final subscriptionsSnapshot =
          await FirebaseFirestore.instance
              .collection('gym_subscriptions')
              .where('gym_id', isEqualTo: widget.gymId)
              .get();

      // Also fetch from memberships collection (newer approach)
      final membershipsSnapshot =
          await FirebaseFirestore.instance
              .collection('memberships')
              .where('gym_id', isEqualTo: widget.gymId)
              .get();

      int basicCount = 0;
      int premiumCount = 0;
      double calculatedRevenue = 0.0;
      List<Map<String, dynamic>> allSubscriptions = [];
      List<String> trackedUserIds = [];

      // Process gym_subscriptions collection
      for (var doc in subscriptionsSnapshot.docs) {
        final data = doc.data();
        final userId = data['user_id']?.toString() ?? '';
        final status = data['status']?.toString() ?? 'active';

        // Skip inactive subscriptions
        if (status != 'active') continue;
        // Skip if we've already counted this user
        if (userId.isNotEmpty && trackedUserIds.contains(userId)) continue;

        if (userId.isNotEmpty) {
          trackedUserIds.add(userId);
        }

        allSubscriptions.add({'id': doc.id, ...data});

        // Count by plan type and calculate revenue
        final planString = data['plan'].toString().toUpperCase();

        // Categorize plans based on their names
        if (planString.contains('BASIC') ||
            planString.contains('GYM_MONTHLY') ||
            (planString.contains('YEARLY') && planString.contains('BASIC'))) {
          basicCount++;
          calculatedRevenue += basicPrice;
        } else if (planString.contains('PREMIUM') ||
            (planString.contains('YEARLY') && !planString.contains('BASIC'))) {
          premiumCount++;
          calculatedRevenue += premiumPrice;
        }
      }

      // Process memberships collection
      for (var doc in membershipsSnapshot.docs) {
        final data = doc.data();
        final userId = data['user_id']?.toString() ?? '';
        final status = data['status']?.toString() ?? 'active';

        // Skip inactive subscriptions
        if (status != 'active') continue;
        // Skip if we've already counted this user
        if (userId.isNotEmpty && trackedUserIds.contains(userId)) continue;

        if (userId.isNotEmpty) {
          trackedUserIds.add(userId);
        }

        allSubscriptions.add({'id': doc.id, ...data});

        // Count by plan type and calculate revenue
        if (data.containsKey('amount')) {
          calculatedRevenue += (data['amount'] as num).toDouble();
        }

        if (data['plan'] == 'Basic') {
          basicCount++;
          if (!data.containsKey('amount')) {
            calculatedRevenue += basicPrice;
          }
        } else if (data['plan'] == 'Premium') {
          premiumCount++;
          if (!data.containsKey('amount')) {
            calculatedRevenue += premiumPrice;
          }
        }
      }

      // Update the gym's financials with calculated revenue
      try {
        await FirebaseFirestore.instance
            .collection('gyms')
            .doc(widget.gymId)
            .update({'financials.total_revenue': calculatedRevenue});
      } catch (e) {
      }

      setState(() {
        _gymSubscriptions = allSubscriptions;
        _basicCount = basicCount;
        _premiumCount = premiumCount;
        _totalRevenue = calculatedRevenue; // Use calculated revenue for display
        _basicPlanPrice = basicPrice;
        _premiumPlanPrice = premiumPrice;
      });
    } catch (e) {
    }
  }

  Future<void> _fetchGymDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
      });
      return;
    }

    if (widget.gymId == null) {
      // Check if user is an admin and hasn't created a gym
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      if (userDoc.exists && (userDoc.data()?['role'] == 'admin')) {
        final hasSeenOnboarding =
            userDoc.data()?['hasSeenOnboarding'] as bool? ?? false;
        final gymId = userDoc.data()?['gym_id'] as String?;
        if (!hasSeenOnboarding || gymId == null) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => GymCreateScreen()),
            );
          }
          return;
        }
      }
      setState(() {
        _errorMessage = 'Invalid gym ID';
        _isLoading = false;
      });
      return;
    }

    try {
      final gymDoc = await FirebaseFirestore.instance
          .collection('gyms')
          .doc(widget.gymId)
          .get()
          .timeout(
            Duration(seconds: 10),
            onTimeout: () {
              throw Exception('Request timed out while fetching gym details');
            },
          );

      if (!gymDoc.exists) {
        setState(() {
          _errorMessage = 'Gym not found';
          _isLoading = false;
        });
        return;
      }

      final gym = Gym.fromMap(gymDoc.data()!, gymDoc.id);

      if (gym.ownerId != user.uid) {
        setState(() {
          _errorMessage = 'You do not have permission to view this gym';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _gym = gym;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      setState(() {
        _errorMessage = 'Failed to load gym details: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _addNotification(String message) async {
    if (_gym == null) return;
    final newNotification = {
      'message': message,
      'timestamp': Timestamp.now(),
      'read': false,
    };
    final updatedNotifications = List<Map<String, dynamic>>.from(
      _gym!.notifications ?? [],
    );
    updatedNotifications.add(newNotification);
    await FirebaseFirestore.instance.collection('gyms').doc(_gym!.id).update({
      'notifications': updatedNotifications,
    });
    setState(() {
      _gym!.notifications = updatedNotifications;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.fitness_center, color: theme.colorScheme.onPrimary),
            const SizedBox(width: 10),
            Text(_gym?.name ?? 'FitFusion Owner'),
          ],
        ),
        actions: [
          
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              )
              : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeHeader(context),
                    _buildQuickStats(context),
                    _buildManagementGrid(context),
                    _buildRecentActivity(context),
                  ],
                ),
              ),
    );
  }

  Widget _buildWelcomeHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${_gym?.name ?? 'Owner'}',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _gym?.name ?? 'FitFusion Gym',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildHeaderStat(
                context,
                (_basicCount + _premiumCount).toString(),
                'Total Members',
              ),
              _buildHeaderStat(
                context,
                '\$${_totalRevenue.toStringAsFixed(2)}',
                'Revenue',
              ),
              _buildHeaderStat(
                context,
                (_gymSubscriptions.length).toString(),
                'Active Subscriptions',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8)),
        ),
      ],
    );
  }

  Widget _buildQuickStats(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Today\'s Overview',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  Icons.people_alt_rounded,
                  '$_basicCount (\$${_basicPlanPrice.toStringAsFixed(2)})',
                  'Basic Memberships',
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  Icons.people_outlined,
                  '$_premiumCount (\$${_premiumPlanPrice.toStringAsFixed(2)})',
                  'Premium Memberships',
                  Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  Icons.attach_money_rounded,
                  '\$${_totalRevenue.toStringAsFixed(2)}',
                  'Total Revenue',
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  Icons.calculate,
                  '\$${(_basicCount * _basicPlanPrice + _premiumCount * _premiumPlanPrice).toStringAsFixed(2)}',
                  'Calculated Revenue',
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildManagementGrid(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Quick Access',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: 3,
            childAspectRatio: 1,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildManagementTile(
                context,
                'Trainers',
                Icons.sports,
                AppTheme.primaryColor,
                () => _navigateToDetail('trainers'),
              ),
              _buildManagementTile(
                context,
                'Members',
                Icons.people_alt_rounded,
                AppTheme.accentColor,
                () => _navigateToDetail('members'),
              ),
              _buildManagementTile(
                context,
                'Memberships & Reports',
                Icons.card_membership,
                Colors.green,
                () => _navigateToDetail('memberships'),
              ),

              _buildManagementTile(
                context,
                'Manage Trainer Applications',
                Icons.person_add,
                AppTheme.infoColor,
                () => Navigator.pushNamed(
                  context,
                  '/trainer_application_management',
                ),
              ),
              _buildManagementTile(
                context,
                'Generate Subscription Tokens',
                Icons.card_giftcard,
                Colors.deepPurple,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TokenGeneratorScreen(gymId: _gym!.id),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManagementTile(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity(BuildContext context) {
    final sortedSubscriptions = _getSortedSubscriptions();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Memberships',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () => _navigateToDetail('memberships'),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (sortedSubscriptions.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'No recent memberships found',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            )
          else
            ...(sortedSubscriptions
                .take(5)
                .map(
                  (subscription) => _buildActivityItem(
                    context,
                    _getPlanDisplayName(subscription['plan']?.toString() ?? ''),
                    'Member: ${subscription['user_id']?.toString().substring(0, 8) ?? 'Unknown'}...',
                    _getFormattedDate(subscription),
                    Icons.fitness_center,
                    _isPremiumPlan(subscription['plan']?.toString() ?? '')
                        ? Colors.purple
                        : Colors.blue,
                  ),
                )
                .toList()),
        ],
      ),
    );
  }

  Widget _buildActivityItem(
    BuildContext context,
    String title,
    String subtitle,
    String time,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(subtitle),
            const SizedBox(height: 4),
            Text(
              time,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
            ),
          ],
        ),
        onTap: () {},
      ),
    );
  }

  void _showNotifications() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Notifications'),
            content:
                _gym == null
                    ? const Text('No notifications')
                    : Column(
                      mainAxisSize: MainAxisSize.min,
                      children:
                          _gym!.notifications!
                              .map(
                                (notif) => ListTile(
                                  title: Text(notif['message']),
                                  subtitle: Text(
                                    (notif['timestamp'] as Timestamp)
                                        .toDate()
                                        .toString(),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              TextButton(
                onPressed:
                    () => _addNotification(
                      'New notification added at ${DateTime.now()}',
                    ),
                child: const Text('Add Notification'),
              ),
            ],
          ),
    );
  }

  // Helper method to determine if a plan is premium based on the plan string
  bool _isPremiumPlan(String planString) {
    final upperPlan = planString.toUpperCase();
    return upperPlan.contains('PREMIUM') ||
        (upperPlan.contains('YEARLY') && !upperPlan.contains('BASIC'));
  }

  // Helper method to get a formatted display name for the plan
  String _getPlanDisplayName(String planString) {
    if (planString.isEmpty) return 'Membership';

    final upperPlan = planString.toUpperCase();
    if (upperPlan.contains('BASIC') ||
        upperPlan.contains('GYM_MONTHLY') ||
        (upperPlan.contains('YEARLY') && upperPlan.contains('BASIC'))) {
      return 'Basic Plan';
    } else if (upperPlan.contains('PREMIUM') ||
        (upperPlan.contains('YEARLY') && !upperPlan.contains('BASIC'))) {
      return 'Premium Plan';
    } else {
      return planString;
    }
  }

  // Helper method to get a formatted date from a subscription
  String _getFormattedDate(Map<String, dynamic> subscription) {
    DateTime? date;

    if (subscription.containsKey('purchase_date')) {
      final purchaseDateValue = subscription['purchase_date'];
      if (purchaseDateValue is Timestamp) {
        date = purchaseDateValue.toDate();
      } else if (purchaseDateValue is String) {
        try {
          date = DateTime.parse(purchaseDateValue);
        } catch (e) {
        }
      }
    } else if (subscription.containsKey('start_date')) {
      final startDateValue = subscription['start_date'];
      if (startDateValue is Timestamp) {
        date = startDateValue.toDate();
      } else if (startDateValue is String) {
        try {
          date = DateTime.parse(startDateValue);
        } catch (e) {
        }
      }
    }

    if (date != null) {
      return DateFormat('MMM dd, yyyy - hh:mm a').format(date);
    }
    return 'Recent';
  }

  List<Map<String, dynamic>> _getSortedSubscriptions() {
    return _gymSubscriptions..sort((a, b) {
      DateTime? dateA = _getDateTimeFromSubscription(a);
      DateTime? dateB = _getDateTimeFromSubscription(b);

      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA); // Newest first
    });
  }

  DateTime? _getDateTimeFromSubscription(Map<String, dynamic> subscription) {
    if (subscription.containsKey('purchase_date')) {
      final purchaseDateValue = subscription['purchase_date'];
      if (purchaseDateValue is Timestamp) {
        return purchaseDateValue.toDate();
      } else if (purchaseDateValue is String) {
        try {
          return DateTime.parse(purchaseDateValue);
        } catch (e) {
          return null;
        }
      }
    } else if (subscription.containsKey('start_date')) {
      final startDateValue = subscription['start_date'];
      if (startDateValue is Timestamp) {
        return startDateValue.toDate();
      } else if (startDateValue is String) {
        try {
          return DateTime.parse(startDateValue);
        } catch (e) {
          return null;
        }
      }
    }
    return null;
  }

  void _navigateToDetail(String section) {
    if (_gym == null) return;
    switch (section) {
      case 'trainers':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GymTrainersScreen(),
            settings: RouteSettings(
              arguments: {'gymId': _gym!.id},
            ),
          ),
        );
        break;
      case 'reports':
        Navigator.pushNamed(
          context,
          '/gym_owner_reports',
          arguments: {'gymId': _gym!.id, 'section': 'revenue'},
        );
        break;

      case 'members':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GymMembersScreen(gymId: _gym!.id),
          ),
        );
        break;
      case 'memberships':
        Navigator.pushNamed(
          context,
          '/gym_owner_reports',
          arguments: {'gymId': _gym!.id, 'section': 'memberships'},
        );
        break;
      case 'classes':
        Navigator.pushNamed(
          context,
          '/gym_detail',
          arguments: {'gymId': _gym!.id, 'section': 'classes'},
        );
        break;
      case 'finances':
        Navigator.pushNamed(
          context,
          '/gym_detail',
          arguments: {'gymId': _gym!.id, 'section': 'finances'},
        );
        break;
    }
  }
}
