import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/chat_service.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/screens/member/Chat%20with%20your%20AI%20fitness%20Trainer/ai_trainer_chat_screen.dart';
import 'package:fitfusion/screens/member/Chat%20with%20your%20AI%20fitness%20Trainer/services/fitness_trainer_chat_service.dart';
import 'package:fitfusion/services/subscription_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MemberHomeScreen extends StatefulWidget {
  const MemberHomeScreen({super.key});

  @override
  _MemberHomeScreenState createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends State<MemberHomeScreen>
    with SingleTickerProviderStateMixin {
  UserModel? _assignedTrainer;
  Map<String, dynamic>? _fitnessSubscription;
  Map<String, dynamic>? _gymSubscription;
  bool _isLoading = true;
  String? _errorMessage;
  late TabController _tabController;
  int _currentIndex = 0;

  static const String _workoutImage = 'lib/assets/img/workout.jpg';
  static const String _nutritionImage = 'assets/images/nutrition.jpg';
  static const String _communityImage = 'assets/images/community.jpg';
  static const String _progressImage = 'assets/images/progress.jpg';
  static const String _trainerImage = 'assets/images/trainer.jpg';
  static const String _equipmentImage = 'assets/images/equipment.jpg';

  static const String _workoutImageIcon = 'lib/assets/icons/workout_plans.png';
  static const String _dietPlanIcon = 'lib/assets/icons/diet_plans.png';
  static const String _communityImageIcon =
      'lib/assets/icons/community_icon.png';
  static const String _progressImageIcon =
      'lib/assets/icons/track_progress.png';
  static const String _setGoalsIcon = 'lib/assets/icons/set_goals.png';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listenForGroupCalls();
    });
  }

  void _listenForGroupCalls() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    FirebaseFirestore.instance
        .collection('calls')
        .where('participants', arrayContains: currentUserId)
        .where('isGroup', isEqualTo: true)
        .where('status', isEqualTo: CallStatus.pending.index)
        .snapshots()
        .listen((snapshot) {
          final now = DateTime.now();

          snapshot.docChanges.forEach((change) {
            if (change.type == DocumentChangeType.added) {
              final callData = change.doc.data()!;
              final callerId = callData['callerId'] as String?;
              final startTime = (callData['startTime'] as Timestamp?)?.toDate();

              if (startTime == null ||
                  now.difference(startTime).inMinutes > 1 ||
                  callerId == currentUserId) {
                return;
              }

              _showGroupCallNotification(change.doc.id, callerId);
            }
          });
        });
  }

  void _showGroupCallNotification(String callId, String? callerId) async {
    String callerName = 'Your trainer';
    if (callerId != null) {
      final userService = Provider.of<UserService>(context, listen: false);
      final caller = await userService.getUserDetails(callerId);
      if (caller != null) {
        callerName = caller.name.isNotEmpty ? caller.name : caller.email;
      }
    }

    final snackBar = SnackBar(
      content: Row(
        children: [
          const Icon(Icons.video_call, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Incoming Group Call'),
                Text(
                  '$callerName started a group call',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: Colors.green.shade800,
      duration: const Duration(seconds: 20),
      action: SnackBarAction(
        label: 'JOIN',
        textColor: Colors.white,
        onPressed: () {
          Navigator.pushNamed(
            context,
            '/group_call',
            arguments: {
              'callId': callId,
              'isVideo': true,
            },
          );
        },
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  Future<void> _joinGroupCall(String callId) async {
    try {
      Navigator.pushNamed(
        context,
        '/group_call',
        arguments: {
          'callId': callId,
          'isVideo': true,
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join call: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final subscriptionService = Provider.of<SubscriptionService>(
        context,
        listen: false,
      );
      final userService = Provider.of<UserService>(context, listen: false);
      final currentUser = await userService.getCurrentUser();
      if (currentUser == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'User not logged in';
          });
        }
        return;
      }

      // Fetch both fitness and gym subscriptions
      final fitnessSubscription = await subscriptionService
          .getActiveFitnessSubscription(currentUser.id);
      final gymSubscription = await subscriptionService
          .getActiveGymSubscription(currentUser.id);

      if (gymSubscription != null &&
          gymSubscription['plan'].toString().toUpperCase().contains('YEARLY') &&
          gymSubscription['gym_id'] != null) {
        final trainerId = await subscriptionService.assignTrainerToMember(
          currentUser.id,
          gymSubscription['gym_id'],
        );
        if (trainerId != null) {
          _assignedTrainer = await userService.getUserDetails(trainerId);
        }
      }

      if (mounted) {
        setState(() {
          _fitnessSubscription = fitnessSubscription;
          _gymSubscription = gymSubscription;
          _isLoading = false;
          if (fitnessSubscription == null && gymSubscription == null) {
            _errorMessage = 'No active subscription';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error fetching data: $e';
        });
      }
    }
  }

  Future<void> _startCall(BuildContext context, bool isVideo) async {
    if (_assignedTrainer == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No trainer assigned')));
      return;
    }
    final callService = Provider.of<CallService>(context, listen: false);
    try {
      final callId = await callService.startCall([
        _assignedTrainer!.id,
      ], isVideo ? CallType.video : CallType.audio);
      Navigator.pushNamed(
        context,
        '/call',
        arguments: {
          'callId': callId,
          'otherUser': _assignedTrainer,
          'isVideo': isVideo,
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to start call: $e')));
    }
  }

  Future<void> _messageTrainer(BuildContext context) async {
    if (_assignedTrainer == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No trainer assigned')));
      return;
    }
    final chatService = Provider.of<ChatService>(context, listen: false);
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    try {
      final chatsSnapshot =
          await FirebaseFirestore.instance
              .collection('chats')
              .where('participants', arrayContains: currentUserId)
              .get();
      String? chatId;
      for (var doc in chatsSnapshot.docs) {
        final chatData = doc.data();
        final participants = List<String>.from(chatData['participants']);
        if (!chatData['isGroup'] &&
            participants.contains(_assignedTrainer!.id)) {
          chatId = doc.id;
          break;
        }
      }

      if (chatId == null) {
        chatId = await chatService.startChat([_assignedTrainer!.id], false);
      }

      Navigator.pushNamed(
        context,
        '/chat',
        arguments: {'chatId': chatId, 'isGroup': false},
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to start chat: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildAppBar(),
                  SliverToBoxAdapter(child: _buildContent()),
                ],
              ),
    );
  }

  Widget _buildAppBar() {
  return SliverAppBar(
    expandedHeight: 240.0,
    floating: false,
    pinned: true,
    stretch: true,
    backgroundColor: Theme.of(context).colorScheme.primary,
    flexibleSpace: FlexibleSpaceBar(
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'lib/assets/logos/logo_white.png',
            height: 50,
            width: 50,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          const Text(
            'Fit Fusion',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
              shadows: [
                Shadow(
                  blurRadius: 10.0,
                  color: Colors.black54,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ],
      ),
      titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
      background: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            _workoutImage,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: Theme.of(context).primaryColor),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.1),
                  Colors.black.withOpacity(0.5),
                ],
              ),
            ),
          ),
        ],
      ),
      collapseMode: CollapseMode.parallax,
      stretchModes: const [
        StretchMode.zoomBackground,
        StretchMode.blurBackground,
      ],
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.notifications_outlined, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, '/notifications'),
      ),
    ],
  );
}


  Widget _buildContent() {
    final isFitnessPlan = _fitnessSubscription != null;
    final isGymPlan = _gymSubscription != null;
    final isYearlyGymPlan =
        isGymPlan &&
        _gymSubscription!['plan'].toString().toUpperCase().contains('YEARLY');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSubscriptionCard(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: SizedBox(
            width: double.infinity,
            height: 90,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => Provider(
                          create: (_) => FitnessTrainerChatService(),
                          child: const FitnessTrainerChatScreen(),
                        ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 2,
                ),
                elevation: 6,
                shadowColor: Colors.black.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'lib/assets/logos/logo_white.png',
                    width: 70,
                    height: 70,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Chat with AI Trainer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Text(
            'Fitness Journey',
            style: Theme.of(
              context,
            ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        _buildFeatureGrid(),
        if (isYearlyGymPlan && _assignedTrainer != null) _buildTrainerSection(),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildSubscriptionCard() {
    final isFitnessPlan = _fitnessSubscription != null;
    final isGymPlan = _gymSubscription != null;
    final isYearlyGymPlan =
        isGymPlan &&
        _gymSubscription!['plan'].toString().toUpperCase().contains('YEARLY');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Card(
        elevation: 8,
        shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Subscriptions',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              if (isFitnessPlan || isGymPlan) ...[
                if (isFitnessPlan)
                  _buildSubscriptionTile(
                    'Fitness Plan',
                    _fitnessSubscription!['plan'].toString().toUpperCase(),
                    [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                    Icons.workspace_premium,
                  ),
                if (isGymPlan)
                  _buildSubscriptionTile(
                    'Gym Membership',
                    _gymSubscription!['plan'].toString().toUpperCase(),
                    isYearlyGymPlan
                        ? [Color(0xFF845EC2), Color(0xFF5F4BB6)]
                        : [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.7),
                        ],
                    Icons.fitness_center,
                    isYearlyGymPlan
                        ? const Icon(Icons.star, color: Colors.amber, size: 22)
                        : null,
                  ),
              ] else
                _buildSubscriptionTile('No Active Subscription', '', [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withOpacity(0.7),
                ], Icons.card_membership_outlined),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed:
                    () => Navigator.pushNamed(
                      context,
                      '/subscription_management',
                    ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Theme.of(context).colorScheme.primary,
                  minimumSize: const Size(double.infinity, 45),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Manage Subscription',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed:
                    () =>
                        Navigator.pushNamed(context, '/subscription_purchase'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 45),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Subscriptions',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubscriptionTile(
    String title,
    String plan,
    List<Color> gradientColors,
    IconData icon, [
    Widget? extraIcon,
  ]) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    plan,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (extraIcon != null) ...[
                    const SizedBox(width: 6),
                    extraIcon,
                  ],
                ],
              ),
            ],
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: [
        _buildFeatureCard(
          'Workout Plans',
          _workoutImageIcon,
          Icons.fitness_center,
          _fitnessSubscription != null
              ? () => Navigator.pushNamed(context, '/workout_plan_home_screen')
              : null,
          disabledMessage: 'Requires Fitness Plan',
        ),
        _buildFeatureCard(
          'Diet Plans',
          _dietPlanIcon,
          Icons.restaurant_menu,
          _fitnessSubscription != null
              ? () => Navigator.pushNamed(context, '/diet_plan')
              : null,
          disabledMessage: 'Requires Fitness Plan',
        ),
        _buildFeatureCard(
          'Track Progress',
          _progressImageIcon,
          Icons.show_chart,
          () => Navigator.pushNamed(context, '/progress_tracking'),
        ),
        _buildFeatureCard(
          'Community',
          _communityImageIcon,
          Icons.people,
          () => Navigator.pushNamed(context, '/communities'),
        ),
        _buildFeatureCard(
          'Set Goals',
          _setGoalsIcon,
          Icons.flag,
          () => Navigator.pushNamed(context, '/goal_setting'),
        ),
      ],
    );
  }

  Widget _buildFeatureCard(
    String title,
    String imagePath,
    IconData fallbackIcon,
    VoidCallback? onTap, {
    String? disabledMessage,
  }) {
    final bool isDisabled = onTap == null;
    final cardColor =
        Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceVariant
            : Theme.of(context).colorScheme.surface;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).shadowColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer
                        .withOpacity(isDisabled ? 0.1 : 0.3),
                    shape: BoxShape.circle,
                  ),
                  child:
                      imagePath.isNotEmpty
                          ? Center(
                            child: Image.asset(
                              imagePath,
                              height: 60,
                              width: 60,
                              color: isDisabled ? Colors.grey : null,
                            ),
                          )
                          : Icon(
                            fallbackIcon,
                            size: 34,
                            color:
                                isDisabled
                                    ? Colors.grey
                                    : Theme.of(context).colorScheme.primary,
                          ),
                ),
                if (isDisabled)
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color:
                          isDisabled
                              ? Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.5)
                              : Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isDisabled && disabledMessage != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      disabledMessage,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrainerSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withOpacity(0.7),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.fitness_center, color: Colors.white, size: 24),
                const SizedBox(width: 10),
                Text(
                  'Your Personal Trainer',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).colorScheme.primaryContainer,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).shadowColor.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _assignedTrainer?.email ?? 'Your Trainer',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Available for consultation',
                                style: TextStyle(
                                  fontSize: 14,
                                  color:
                                      Theme.of(context).colorScheme.secondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _messageTrainer(context),
                        icon: const Icon(Icons.message_outlined, color: Colors.white,),
                        label: const Text('Message',style: TextStyle(color: Colors.white),),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor:
                              Theme.of(context).colorScheme.secondaryContainer,
                          foregroundColor:
                              Theme.of(
                                context,
                              ).colorScheme.onSecondaryContainer,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startCall(context, true),
                        icon: const Icon(Icons.videocam),
                        label: const Text('Video Call'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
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
  }
}