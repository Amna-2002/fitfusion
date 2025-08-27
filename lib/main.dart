import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/call_screen.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_list_screen.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_screen.dart';
import 'package:fitfusion/providers/notification_provider.dart';
import 'package:fitfusion/services/local_notification_service.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/group_call_screen.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/chat_service.dart';
import 'package:fitfusion/features/community_chat/screens/community_list_screen.dart';
import 'package:fitfusion/features/community_chat/screens/community_chat_screen.dart';
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/screens/general/on_bording/started_veiw.dart';
import 'package:fitfusion/screens/gym%20owner/GymFinancesScreen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_classes_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_create_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_equipment_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_members_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_owner_reports_screen.dart';
import 'package:fitfusion/screens/gym%20owner/gym_trainers_screen.dart';
import 'package:fitfusion/screens/gym%20owner/trainer_application_management_screen.dart';
import 'package:fitfusion/screens/member/Diet%20Plan%20Feature/diet_plan_home_screen.dart';
import 'package:fitfusion/screens/member/Diet%20Plan%20Feature/diet_plan_screen.dart';
import 'package:fitfusion/screens/member/Diet%20Plan%20Feature/diet_preferences_screen.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/preferences_screen.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/weekly_workout_plan_viewer.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/workout_plan_home_screen.dart';
import 'package:fitfusion/screens/member/gym_membership_purchase_screen.dart';
import 'package:fitfusion/screens/member/member_bottom_navigation.dart';
import 'package:fitfusion/screens/member/subscription_management_screen.dart';
import 'package:fitfusion/screens/member/subscription_purchase_screen.dart';
import 'package:fitfusion/screens/member/trainer_booking_screen.dart';
import 'package:fitfusion/screens/member/feedback_submission_screen.dart';
import 'package:fitfusion/screens/member/goal_setting_screen.dart';
import 'package:fitfusion/screens/member/health_metrics_screen.dart';
import 'package:fitfusion/screens/member/social_sharing_screen.dart';
import 'package:fitfusion/screens/trainer/diet_plan_customization.dart';
import 'package:fitfusion/screens/trainer/gym_application_screen.dart';
import 'package:fitfusion/screens/trainer/member_plan_supervision_screen.dart';
import 'package:fitfusion/screens/trainer/task_management_screen.dart';
import 'package:fitfusion/screens/trainer/trainer_bottom_navigation.dart';
import 'package:fitfusion/screens/trainer/workout_plan_customization.dart';
import 'package:fitfusion/services/progress_service.dart';
import 'package:fitfusion/services/goal_service.dart';
import 'package:fitfusion/screens/trainer/trainer_onboard_screen.dart';
import 'package:fitfusion/screens/trainer/trainer_service.dart';
import 'package:fitfusion/services/subscription_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:fitfusion/utils/themes/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/general/user_registration_screen.dart';
import 'screens/general/user_login_screen.dart';
import 'screens/general/profile_management_screen.dart';
import 'screens/general/logout_screen.dart';
import 'screens/general/password_recovery_screen.dart';
import 'screens/general/data_privacy_screen.dart';
import 'screens/general/notifications_screen.dart';
import 'screens/member/community_engagement_screen.dart';
import 'screens/member/on_boarding_member/on_boarding_screen_2.dart'
    show OnBoardingScreen2;
import 'screens/member/on_boarding_member/on_boarding_screen_3.dart'
    show OnBoardingScreen3;
import 'screens/member/on_boarding_member/on_boarding_screen_4.dart'
    show OnBoardingScreen4;
import 'screens/member/on_boarding_member/on_boarding_screen_5.dart'
    show OnBoardingScreen5;
import 'screens/member/on_boarding_member/on_boarding_screen_6.dart'
    show OnBoardingScreen6;
import 'screens/member/progress_tracking_screen.dart';
import 'screens/member/virtual_training_screen.dart';
import 'screens/member/equipment_reservation_screen.dart';
import 'screens/trainer/schedule_management_screen.dart';
import 'screens/trainer/client_progress_screen.dart';
import 'models/user.dart';

// User role provider for simulating role-based access
class UserRoleProvider with ChangeNotifier {
  String _userRole = 'member'; // Default role

  String get userRole => _userRole;

  void setUserRole(String role) {
    _userRole = role;
    notifyListeners();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await dotenv.load(fileName: ".env");
  await [Permission.microphone, Permission.camera].request();
  
  // Initialize local notification service
  await LocalNotificationService().init();
  
  runApp(const FitFusionApp());
}

class FitFusionApp extends StatelessWidget {
  const FitFusionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserRoleProvider()),
        Provider<UserService>(create: (_) => UserService()),
        Provider<ChatService>(create: (_) => ChatService()),
        Provider<CallService>(create: (_) => CallService()),
        Provider<TrainerService>(create: (_) => TrainerService()),
        Provider<SubscriptionService>(create: (_) => SubscriptionService()),
        Provider<ProgressService>(create: (_) => ProgressService()),
        Provider<GoalService>(create: (_) => GoalService()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Fit Fusion',
            theme: AppTheme.getResponsiveLightTheme(context),
            darkTheme: AppTheme.getResponsiveDarkTheme(context),
            themeMode: ThemeMode.light,
            builder: (context, child) {
              // Apply a global font scale factor to ensure text is readable on all devices
              return MediaQuery(                
                // Prevent text scaling issues by limiting the text scale factor
                data: MediaQuery.of(context).copyWith(
                  textScaleFactor: MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
                ),
                child: child!,
              );
            },
            home: const AuthWrapper(),
            debugShowCheckedModeBanner: false,
            routes: {
              '/user_registration': (context) => const UserRegistrationScreen(),
              '/user_login': (context) => const UserLoginScreen(),
              '/profile_management':
                  (context) => const ProfileManagementScreen(),
              '/logout': (context) => const LogoutScreen(),
              '/password_recovery': (context) => const PasswordRecoveryScreen(),
              '/data_privacy': (context) => const DataPrivacyScreen(),
              '/notifications': (context) => const NotificationsScreen(),
              '/member_home': (context) => OnBoardingScreen2(),
              '/member_main_app': (context) => MemberMainApp(),
              '/subscription_purchase':
                  (context) => const TempSubscriptionPurchaseScreen(),
              '/temp_payment_done': (context) => const TempPaymentDoneScreen(),
              '/subscription_management':
                  (context) => const SubscriptionManagementScreen(),
              '/workout_plan': (context) => const WorkoutPlanScreen(),
              '/workout_plan_home_screen': (context) => WorkoutPlanHomeScreen(),
              '/diet_plan': (context) => const DietPlanHomeScreen(),
              '/diet_plan_view_screen': (context) => const DietPlanScreen(),
              '/diet_preferences': (context) => const DietPreferencesScreen(),
              '/progress_tracking': (context) => const ProgressTrackingScreen(),
              '/virtual_training': (context) => const VirtualTrainingScreen(),
              '/community_engagement':
                  (context) => const CommunityEngagementScreen(),
              '/equipment_reservation':
                  (context) => const EquipmentReservationScreen(),
              '/trainer_booking': (context) => const TrainerBookingScreen(),
              '/feedback_submission':
                  (context) => const FeedbackSubmissionScreen(),
              '/goal_setting': (context) => const GoalSettingScreen(),
              '/health_metrics': (context) => const HealthMetricsScreen(),
              '/social_sharing': (context) => const SocialSharingScreen(),
              '/trainer_home': (context) => const TrainerNavigationScreen(),
              '/task_management': (context) => const TaskManagementScreen(),
              '/schedule_management':
                  (context) => const ScheduleManagementScreen(),
              '/gym_membership_purchase':
                  (context) => const GymMembershipPurchaseScreen(),
              '/client_progress': (context) => const ClientProgressScreen(),

              '/workout_plan_customization':
                  (context) => const WorkoutPlanCustomizationScreen(),
              '/diet_plan_customization':
                  (context) => const DietPlanCustomizationScreen(),
              '/admin_home': (context) => const GymCreateScreen(),
              '/preferences': (context) => const PreferencesScreen(),
              '/chat_list': (context) => const ChatListScreen(),
              '/onboarding_member': (context) => const OnBoardingScreen2(),
              "/onboard3":
                  (context) => OnBoardingScreen3(userData: OnBoardUserData()),
              "/onboard4":
                  (context) => OnBoardingScreen4(userData: OnBoardUserData()),
              "/onboard5":
                  (context) => OnBoardingScreen5(userData: OnBoardUserData()),
              "/onboard6":
                  (context) => OnBoardingScreen6(userData: OnBoardUserData()),
              '/members': (context) => const GymMembersScreen(),
              '/trainers': (context) => const GymTrainersScreen(),
              '/classes': (context) => const GymClassesScreen(),
              '/equipment': (context) => const GymEquipmentScreen(),
              '/finances': (context) => const GymFinancesScreen(),
              '/profile': (context) => const ProfileManagementScreen(),
              '/notifications': (context) => const NotificationsScreen(),
              '/started_view': (context) => StartedView(),
              '/trainer_onBoard': (context) => TrainerSpecialtyScreen(),
              '/gym_detail': (context) => GymFinancesScreen(),
              '/gym_application': (context) => const GymApplicationScreen(),
              '/gym_owner_reports': (context) => const GymOwnerReportsScreen(),
              '/trainer_application_management':
                  (context) => const TrainerApplicationManagementScreen(),
              '/member_plan_supervision': (context) {
                final args =
                    ModalRoute.of(context)!.settings.arguments
                        as Map<String, dynamic>;
                return MemberPlanSupervisionScreen(
                  memberId: args['memberId'],
                  memberName: args['memberName'],
                );
              },
              '/chat': (context) {
                final args =
                    ModalRoute.of(context)!.settings.arguments
                        as Map<String, dynamic>;
                return ChatScreen(
                  chatId: args['chatId'],
                  isGroup: args['isGroup'],
                );
              },
              '/call': (context) {
                final args =
                    ModalRoute.of(context)!.settings.arguments
                        as Map<String, dynamic>;

                // Handle the case where otherUser might be a String (user ID) instead of UserModel
                final otherUser = args['otherUser'];
                if (otherUser is String) {
                  // If otherUser is a String (userId), fetch the UserModel first
                  final userService = Provider.of<UserService>(
                    context,
                    listen: false,
                  );
                  return FutureBuilder<UserModel?>(
                    future: userService.getUserById(otherUser),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        );
                      } else if (snapshot.hasData && snapshot.data != null) {
                        return CallScreen(
                          callId: args['callId'],
                          otherUser: snapshot.data,
                          isVideo: args['isVideo'],
                        );
                      } else {
                        // Handle error or user not found
                        return Scaffold(
                          body: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error,
                                  color: Colors.red,
                                  size: 48,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Failed to load user data',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Go Back'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                    },
                  );
                } else {
                  // If otherUser is already a UserModel, use it directly
                  return CallScreen(
                    callId: args['callId'],
                    otherUser: otherUser,
                    isVideo: args['isVideo'],
                  );
                }
              },
              '/group_call': (context) {
                final args =
                    ModalRoute.of(context)!.settings.arguments
                        as Map<String, dynamic>;
                return GroupCallScreen(
                  callId: args['callId'],
                  isVideo: args['isVideo'],
                );
              },
              '/communities': (context) {
                return const CommunityListScreen();
              },
              '/community_chat': (context) {
                final args =
                    ModalRoute.of(context)!.settings.arguments
                        as Map<String, dynamic>;
                return CommunityChatScreen(communityId: args['communityId']);
              },
            },
          );
        },
      ),
    );
  }
}

// Widget to handle authentication state and redirect based on role
// Widget to handle authentication state and redirect based on role
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _checking = true;
  bool _isFirstTimeUser = false;

  @override
  void initState() {
    super.initState();
    _checkFirstTimeUser();
  }

  Future<void> _checkFirstTimeUser() async {
    // Initialize SharedPreferences
    final prefs = await SharedPreferences.getInstance();

    // Check if the user has installed the app for the first time
    // If the value doesn't exist, it's the first time (returns true)
    final isFirstTime = prefs.getBool('userFirstTimeAppInstall') ?? true;

    setState(() {
      _isFirstTimeUser = isFirstTime;
      _checking = false;
    });

    // // If it's the first time, set the flag to false for next time
    if (isFirstTime) {
      await prefs.setBool('userFirstTimeAppInstall', false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking shared preferences
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // If it's the first time, show the StartedView
    if (_isFirstTimeUser) {
      return StartedView();
    }

    // Otherwise, continue with normal authentication flow
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return FutureBuilder<UserModel?>(
            future:
                Provider.of<UserService>(
                  context,
                  listen: false,
                ).getCurrentUser(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (userSnapshot.hasData && userSnapshot.data != null) {
                final user = userSnapshot.data!;
                final role = user.role.toString().split('.').last;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  Provider.of<UserRoleProvider>(
                    context,
                    listen: false,
                  ).setUserRole(role);
                });

                switch (role) {
                  case 'member':
                    return const MemberMainApp();
                  case 'trainer':
                    return TrainerSpecialtyScreen();
                  case 'admin':
                    return const GymCreateScreen();
                  default:
                    return const UserLoginScreen();
                }
              } else {
                return const UserLoginScreen();
              }
            },
          );
        } else {
          return const UserLoginScreen();
        }
      },
    );
  }
}
