import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/chat_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/message_model.dart';
import 'package:fitfusion/services/notification_service.dart' as notif_service;
import 'package:fitfusion/services/user_service.dart';
import 'package:uuid/uuid.dart';

// Chat Service
class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();
  final notif_service.NotificationService _notificationService = notif_service.NotificationService();

  // Start a new chat or get existing chat
  Future<String> startChat(
    List<String> participantIds,
    bool isGroup, {
    String? groupName,
  }) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      participantIds.add(currentUserId);
      participantIds.sort(); // Ensure consistent chat ID

      final chatId = isGroup ? const Uuid().v4() : participantIds.join('_');
      final chatRef = _firestore.collection('chats').doc(chatId);

      final chatSnapshot = await chatRef.get();
      if (!chatSnapshot.exists) {
        final newChat = ChatModel(
          id: chatId,
          participants: participantIds,
          lastMessage: '',
          lastMessageTime: DateTime.now(),
          lastMessageSenderId: '',
          isGroup: isGroup,
          groupName: groupName,
          groupPhotoUrl: isGroup ? 'https://via.placeholder.com/150' : null,
        );
        await chatRef.set(newChat.toMap());
      }
      return chatId;
    } catch (e) {
      throw Exception('Failed to start chat: $e');
    }
  }

  // Send a message
  Future<void> sendMessage(
    String chatId,
    String content,
    MessageType type,
  ) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final messageId = const Uuid().v4();
      final message = MessageModel(
        id: messageId,
        chatId: chatId,
        senderId: currentUserId,
        content: content,
        type: type,
        timestamp: DateTime.now(),
        readBy: [currentUserId],
      );

      // Get chat document to check participants
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();
      final chatData = chatDoc.data();
      
      if (chatData == null) {
        throw Exception('Chat not found');
      }
      
      // Save the message
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());

      // Update chat with last message info
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': content,
        'lastMessageTime': message.timestamp.toIso8601String(),
        'lastMessageSenderId': currentUserId,
      });
      
      // Get sender details for the notification
      final sender = await _userService.getUserById(currentUserId);
      if (sender == null) return;
      
      // Send notifications to all participants except the sender
      List<String> participants = List<String>.from(chatData['participants'] ?? []);
      bool isGroup = chatData['isGroup'] ?? false;
      String chatName = isGroup ? (chatData['groupName'] ?? 'Group Chat') : sender.name;
      
      for (String participantId in participants) {
        if (participantId != currentUserId) {
          // Create notification in database
          await _notificationService.createNotification(
            userId: participantId,
            senderId: currentUserId,
            title: 'New message from $chatName',
            message: type == MessageType.text ? content : 'Sent you a ${type.toString().split('.').last}',
            type: notif_service.NotificationType.newMessage,
            additionalData: {
              'chatId': chatId,
              'messageId': messageId,
              'senderId': currentUserId,
              'senderName': sender.name,
              'isGroup': isGroup,
              'groupName': isGroup ? chatName : null,
            },
          );
        }
      }
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  // Stream for chat messages
  Stream<List<MessageModel>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => MessageModel.fromMap(doc.data()))
                  .toList(),
        );
  }

  // Stream for chat list
  Stream<List<ChatModel>> getChats() {
    final currentUserId = _auth.currentUser!.uid;
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ChatModel.fromMap(doc.data()))
                  .toList(),
        );
  }
}
