import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/screens/chat_screen.dart';
import 'package:provider/provider.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({Key? key}) : super(key: key);

  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late UserService _userService;

  @override
  void initState() {
    super.initState();
    _userService = Provider.of<UserService>(context, listen: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          
        ],
      ),
      body: _buildChatList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showUserSelectionDialog(context),
        child: const Icon(Icons.chat),
      ),
    );
  }

  Widget _buildChatList() {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) {
      return const Center(child: Text('Please log in to view chats'));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('chats')
          .where('participants', arrayContains: currentUserId)
          .orderBy('lastMessageTime', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.data?.docs.isEmpty ?? true) {
          return const Center(child: Text('No chats available'));
        }

        return ListView.builder(
          itemCount: snapshot.data?.docs.length,
          itemBuilder: (context, index) {
            final chatDoc = snapshot.data?.docs[index];
            final chatData = chatDoc?.data() as Map<String, dynamic>? ?? {};
            final participants = List<String>.from(chatData['participants'] ?? []);
            final otherUserId = participants.firstWhere(
              (id) => id != currentUserId,
              orElse: () => '',
            );
            final isGroup = chatData['isGroup'] ?? false;

            return FutureBuilder<UserModel?>(
              future: isGroup ? null : _userService.getUserDetails(otherUserId),
              builder: (context, userSnapshot) {
                if (!isGroup && userSnapshot.connectionState == ConnectionState.waiting) {
                  return const ListTile(
                    leading: CircleAvatar(child: Icon(Icons.person)),
                    title: Text('Loading...'),
                  );
                }

                return ListTile(
                  leading: isGroup
                      ? const CircleAvatar(child: Icon(Icons.group))
                      : CircleAvatar(
                          backgroundImage: NetworkImage(
                            userSnapshot.data?.photoUrl ??
                                'https://via.placeholder.com/150',
                          ),
                        ),
                  title: Text(
                    isGroup
                        ? chatData['groupName'] ?? 'Group Chat'
                        : userSnapshot.data?.name ?? 'Unknown User',
                  ),
                  subtitle: Text(
                    chatData['lastMessage']?.toString() ?? 'No messages yet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    _formatTimestamp(chatData['lastMessageTime']),
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    if (chatDoc != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            chatId: chatDoc.id,
                            isGroup: isGroup,
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '';
    
    DateTime date;
    
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is String) {
      try {
        // Try to parse the string as a timestamp
        date = DateTime.parse(timestamp);
      } catch (e) {
        return timestamp.toString(); // Return the string if parsing fails
      }
    } else {
      return ''; // Return empty string for unsupported types
    }
    
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _showUserSelectionDialog(BuildContext context) async {
    final currentUser = await _userService.getCurrentUser();
    if (currentUser == null) return;

    List<UserModel> usersToShow = [];

    try {
      switch (currentUser.role) {
        case UserRole.member:
          final gymSubscription = await _getActiveGymSubscription(currentUser.id);
          if (gymSubscription != null && gymSubscription['gym_id'] != null) {
            final gymId = gymSubscription['gym_id'] as String;
            
            final trainerId = gymSubscription['trainer_id'] as String?;
            if (trainerId != null) {
              final trainer = await _userService.getUserDetails(trainerId);
              if (trainer != null) usersToShow.add(trainer);
            }
            
            final gymOwners = await _userService.getGymOwner(gymId);
            usersToShow.addAll(gymOwners);
          }
          break;

        case UserRole.trainer:
          final currentUserDoc = await _firestore.collection('users').doc(currentUser.id).get();
          final gymId = currentUserDoc.data()?['gym_id'] as String?;
          
          if (gymId != null) {
            final gymOwners = await _userService.getGymOwner(gymId);
            usersToShow.addAll(gymOwners);
            
            final members = await _getAssignedMembers(currentUser.id, gymId);
            usersToShow.addAll(members);
          }
          break;

        case UserRole.admin:
          final currentUserDoc = await _firestore.collection('users').doc(currentUser.id).get();
          final gymId = currentUserDoc.data()?['gym_id'] as String?;
          
          if (gymId != null) {
            final trainers = await _userService.getTrainersByGymId(gymId);
            usersToShow.addAll(trainers);
            
            final members = await _userService.getMembersByGymId(gymId);
            usersToShow.addAll(members);
          }
          break;
      }

      usersToShow = usersToShow
          .where((user) => user.id != currentUser.id)
          .toSet()
          .toList();

      if (usersToShow.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No users available to chat with')),
        );
        return;
      }

      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Start a new chat'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: usersToShow.length,
              itemBuilder: (context, index) {
                final user = usersToShow[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: NetworkImage(
                      user.photoUrl,
                    ),
                  ),
                  title: Text(user.name),
                  subtitle: Text(
                    '${user.role.toString().split('.').last} - ${user.email}',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _startChat(context, user.id);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching users: $e')),
      );
    }
  }

  Future<Map<String, dynamic>?> _getActiveGymSubscription(String userId) async {
    final snapshot = await _firestore
        .collection('gym_subscriptions')
        .where('user_id', isEqualTo: userId)
        .where('status', isEqualTo: 'active')
        .limit(1)
        .get();
    return snapshot.docs.isEmpty ? null : snapshot.docs.first.data();
  }

  Future<List<UserModel>> _getAssignedMembers(String trainerId, String gymId) async {
    final subscriptions = await _firestore
        .collection('gym_subscriptions')
        .where('gym_id', isEqualTo: gymId)
        .where('trainer_id', isEqualTo: trainerId)
        .where('status', isEqualTo: 'active')
        .get();

    final members = <UserModel>[];
    for (var doc in subscriptions.docs) {
      final userId = doc.data()['user_id'] as String?;
      if (userId != null) {
        final user = await _userService.getUserDetails(userId);
        if (user != null) members.add(user);
      }
    }
    return members;
  }

  Future<void> _startChat(BuildContext context, String otherUserId) async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      final chatsSnapshot = await _firestore
          .collection('chats')
          .where('participants', arrayContains: currentUserId)
          .get();

      String? existingChatId;
      for (var doc in chatsSnapshot.docs) {
        final chatData = doc.data();
        if (!(chatData['isGroup'] ?? false) &&
            (chatData['participants'] as List).contains(otherUserId)) {
          existingChatId = doc.id;
          break;
        }
      }

      if (existingChatId != null) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatId: existingChatId != null ? existingChatId : '',
              isGroup: false,
            ),
          ),
        );
        return;
      }

      final chatDoc = await _firestore.collection('chats').add({
        'participants': [currentUserId, otherUserId],
        'isGroup': false,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chatId: chatDoc.id,
            isGroup: false,
          ),
        ),
      );
    } catch (e) {
      
      
    }
  }
}