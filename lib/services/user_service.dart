import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/screens/trainer/trainer_onboard_screen.dart';
import 'package:fitfusion/screens/trainer/trainer_onboarding_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user.dart';
import '../models/onboard_userData.dart';
import '../main.dart';
import '../screens/gym%20owner/gym_create_screen.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TrainerOnboardingService _trainerOnboardingService =
      TrainerOnboardingService();

  Future<void> registerUser({
    required String username,
    required String email,
    required String password,
    required String name,
    String? photoUrl,
    required UserRole role,
    required BuildContext context,
    bool sendEmailVerification = false,
  }) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      User? firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw Exception('User creation failed');
      }

      // Send email verification if requested
      if (sendEmailVerification && !firebaseUser.emailVerified) {
        await firebaseUser.sendEmailVerification();
      }

      OnBoardUserData defaultOnboardData = OnBoardUserData(
        age: 25,
        weight: 70.0,
        height: 170.0,
        goal: '',
        gender: 'Male',
        weightUnit: 'Kg',
        experienceLevel: 'Beginner',
      );
      UserModel user = UserModel(
        id: firebaseUser.uid,
        username: username,
        email: email,
        role: role,
        name: name,
        registrationDate: DateTime.now(),
        status: AccountStatus.active,
        photoUrl: photoUrl ?? 'https://via.placeholder.com/150',
        fcmToken: '',
        isOnline: true,
        lastSeen: DateTime.now(),
        onBoardData: role == UserRole.trainer ? null : defaultOnboardData,
        emailVerified: firebaseUser.emailVerified,
      );
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(user.toMap());
      Provider.of<UserRoleProvider>(
        context,
        listen: false,
      ).setUserRole(user.role.toString().split('.').last);
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  Future<UserModel?> getCurrentUser() async {
    User? firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;
    DocumentSnapshot doc =
        await _firestore.collection('users').doc(firebaseUser.uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(
      doc.data() as Map<String, dynamic>,
      firebaseUser.uid,
    );
  }

  Future<UserModel?> getUserDetails(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data()! as Map<String, dynamic>, userId);
    }
    return null;
  }

  Future<UserModel?> loginUser({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw Exception('Login failed');
      }

      // Check if email is verified
      if (!firebaseUser.emailVerified) {
        // Send a new verification email if needed
        await firebaseUser.sendEmailVerification();
        throw Exception(
          'Please verify your email before logging in. A new verification link has been sent to your email.',
        );
      }

      UserModel? user = await getCurrentUser();
      if (user == null) {
        throw Exception('User data not found');
      }

      // Update email verification status in Firestore
      if (user.emailVerified != firebaseUser.emailVerified) {
        await _firestore.collection('users').doc(firebaseUser.uid).update({
          'emailVerified': firebaseUser.emailVerified,
        });
      }

      Provider.of<UserRoleProvider>(
        context,
        listen: false,
      ).setUserRole(user.role.toString().split('.').last);
      await _firestore.collection('users').doc(firebaseUser.uid).update({
        'isOnline': true,
        'lastSeen': DateTime.now().toIso8601String(),
      });

      // Check onboarding for trainers
      if (user.role == UserRole.trainer &&
          !(await _trainerOnboardingService.hasCompletedOnboarding(
            firebaseUser.uid,
          ))) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => TrainerSpecialtyScreen()),
        );
      }

      // Check onboarding for gym owners (admins)
      if (user.role == UserRole.admin) {
        final userDoc =
            await _firestore.collection('users').doc(firebaseUser.uid).get();
        final hasSeenOnboarding =
            userDoc.data()?['hasSeenOnboarding'] as bool? ?? false;
        final gymId = userDoc.data()?['gym_id'] as String?;
        if (!hasSeenOnboarding || gymId == null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => GymCreateScreen()),
          );
        }
      }

      return user;
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toMap());
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  Future<void> updateOnboardingData(
    String userId,
    OnBoardUserData onboardData, {
    bool hasSeenOnboarding = true,
  }) async {
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found');
      }
      await _firestore.collection('users').doc(userId).update({
        'onBoardData': onboardData.toMap(),
        'hasSeenOnboarding': hasSeenOnboarding,
      });
    } catch (e) {
      throw Exception('Failed to update onboarding data: $e');
    }
  }

  Future<bool> hasCompletedOnboarding(String userId) async {
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return false;
      }
      return (userDoc.data() as Map<String, dynamic>)['hasSeenOnboarding']
              as bool? ??
          false;
    } catch (e) {
      return false;
    }
  }

  Future<List<UserModel>> getTrainers() async {
    try {
      final trainersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'trainer')
          .where('status', isEqualTo: 'active')
          .get();

      List<UserModel> trainers = [];
      for (var doc in trainersSnapshot.docs) {
        trainers.add(UserModel.fromMap(doc.data(), doc.id));
      }
      return trainers;
    } catch (e) {
      throw Exception('Failed to get trainers: $e');
    }
  }

  // Get the gym owner (admin) of a specific gym
  Future<List<UserModel>> getGymOwner(String gymId) async {
    try {
      final ownerSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .where('gym_id', isEqualTo: gymId)
          .where('status', isEqualTo: 'active')
          .get();

      List<UserModel> owners = [];
      for (var doc in ownerSnapshot.docs) {
        owners.add(UserModel.fromMap(doc.data(), doc.id));
      }
      return owners;
    } catch (e) {
      throw Exception('Failed to get gym owner: $e');
    }
  }

  // Get all trainers of a specific gym
  Future<List<UserModel>> getTrainersByGymId(String gymId) async {
    try {
      final trainersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'trainer')
          .where('gym_id', isEqualTo: gymId)
          .where('status', isEqualTo: 'active')
          .get();

      List<UserModel> trainers = [];
      for (var doc in trainersSnapshot.docs) {
        trainers.add(UserModel.fromMap(doc.data(), doc.id));
      }
      return trainers;
    } catch (e) {
      throw Exception('Failed to get trainers by gym ID: $e');
    }
  }

  // Get all members of a specific gym
  Future<List<UserModel>> getMembersByGymId(String gymId) async {
    try {
      final membersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'member')
          .where('gym_id', isEqualTo: gymId)
          .where('status', isEqualTo: 'active')
          .get();

      List<UserModel> members = [];
      for (var doc in membersSnapshot.docs) {
        members.add(UserModel.fromMap(doc.data(), doc.id));
      }
      return members;
    } catch (e) {
      throw Exception('Failed to get members by gym ID: $e');
    }
  }

  Future<UserModel?> getUserById(String userId) async {
    try {
      final docSnapshot =
          await _firestore.collection('users').doc(userId).get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        return UserModel.fromMap(docSnapshot.data()!, userId);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> logout() async {
    User? firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      await _firestore.collection('users').doc(firebaseUser.uid).update({
        'isOnline': false,
        'lastSeen': DateTime.now().toIso8601String(),
      });
    }
    await _auth.signOut();
  }

  // Google Sign In methods
  Future<void> handleGoogleSignIn(
    User firebaseUser,
    BuildContext context,
  ) async {
    try {
      // Check if user exists in Firestore
      final userDoc =
          await _firestore.collection('users').doc(firebaseUser.uid).get();

      if (!userDoc.exists) {
        // This shouldn't happen for existing users, but handle it just in case
        throw Exception('User account not found. Please register first.');
      }

      // Update user's online status
      await _firestore.collection('users').doc(firebaseUser.uid).update({
        'isOnline': true,
        'lastSeen': DateTime.now().toIso8601String(),
        'emailVerified': firebaseUser.emailVerified,
      });

      // Get user data and set role in provider
      final userData = userDoc.data()!;
      final role = UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == (userData['role'] ?? 'member'),
        orElse: () => UserRole.member,
      );

      Provider.of<UserRoleProvider>(
        context,
        listen: false,
      ).setUserRole(role.toString().split('.').last);

      // Navigate based on role
      switch (role) {
        case UserRole.member:
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/onboarding_member',
            (route) => false,
          );
          break;
        case UserRole.trainer:
          if (await _trainerOnboardingService.hasCompletedOnboarding(
            firebaseUser.uid,
          )) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/trainer_home',
              (route) => false,
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => TrainerSpecialtyScreen()),
            );
          }
          break;
        case UserRole.admin:
          final hasSeenOnboarding =
              userData['hasSeenOnboarding'] as bool? ?? false;
          final gymId = userData['gym_id'] as String?;
          if (!hasSeenOnboarding || gymId == null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => GymCreateScreen()),
            );
          } else {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/admin_home',
              (route) => false,
            );
          }
          break;
      }
    } catch (e) {
      throw Exception('Failed to process Google sign in: $e');
    }
  }

  Future<void> completeGoogleSignUp({
    required User firebaseUser,
    required String username,
    required UserRole role,
    required BuildContext context,
  }) async {
    try {
      // Create default onboarding data
      OnBoardUserData defaultOnboardData = OnBoardUserData(
        age: 25,
        weight: 70.0,
        height: 170.0,
        goal: '',
        gender: 'Male',
        weightUnit: 'Kg',
        experienceLevel: 'Beginner',
      );

      // Create user model
      UserModel user = UserModel(
        id: firebaseUser.uid,
        username: username,
        email: firebaseUser.email ?? '',
        role: role,
        name: firebaseUser.displayName ?? username,
        registrationDate: DateTime.now(),
        status: AccountStatus.active,
        photoUrl: firebaseUser.photoURL ?? 'https://via.placeholder.com/150',
        fcmToken: '',
        isOnline: true,
        lastSeen: DateTime.now(),
        onBoardData: role == UserRole.trainer ? null : defaultOnboardData,
        emailVerified: firebaseUser.emailVerified,
      );

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(user.toMap());

      // Set user role in provider
      Provider.of<UserRoleProvider>(
        context,
        listen: false,
      ).setUserRole(role.toString().split('.').last);

      // Navigate based on role
      switch (role) {
        case UserRole.member:
          // Direct new members to the onboarding screen
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/onboarding_member',
            (route) => false,
          );
          break;
        case UserRole.trainer:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => TrainerSpecialtyScreen()),
          );
          break;
        case UserRole.admin:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => GymCreateScreen()),
          );
          break;
      }
    } catch (e) {
      throw Exception('Failed to complete Google sign up: $e');
    }
  }
}
