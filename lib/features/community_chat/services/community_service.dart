import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/community_chat/models/community_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/message_model.dart';
import 'package:uuid/uuid.dart';

class CommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create a new community
  Future<String> createCommunity({
    required String name,
    required String description,
    required String category,
    required bool isPublic,
    String? photoUrl,
  }) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityId = const Uuid().v4();
      
      final community = CommunityModel(
        id: communityId,
        name: name,
        description: description,
        creatorId: currentUserId,
        createdAt: DateTime.now(),
        photoUrl: photoUrl ?? 'https://via.placeholder.com/150',
        members: [currentUserId],
        moderators: [currentUserId],
        category: category,
        isPublic: isPublic,
        memberCount: 1,
        lastMessageContent: '',
        lastMessageTime: DateTime.now(),
        lastMessageSenderId: '',
      );
      
      await _firestore
          .collection('communities')
          .doc(communityId)
          .set(community.toMap());
      
      return communityId;
    } catch (e) {
      throw Exception('Failed to create community: $e');
    }
  }
  
  // Get all communities
  Stream<List<CommunityModel>> getCommunities() {
    return _firestore
        .collection('communities')
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CommunityModel.fromMap(doc.data()))
              .toList(),
        );
  }
  
  // Get communities by category
  Stream<List<CommunityModel>> getCommunityByCategory(String category) {
    return _firestore
        .collection('communities')
        .where('category', isEqualTo: category)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CommunityModel.fromMap(doc.data()))
              .toList(),
        );
  }
  
  // Get communities created by user
  Stream<List<CommunityModel>> getCommunitiesCreatedByUser() {
    final currentUserId = _auth.currentUser!.uid;
    return _firestore
        .collection('communities')
        .where('creatorId', isEqualTo: currentUserId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CommunityModel.fromMap(doc.data()))
              .toList(),
        );
  }
  
  // Get communities joined by user
  Stream<List<CommunityModel>> getCommunitiesJoinedByUser() {
    final currentUserId = _auth.currentUser!.uid;
    return _firestore
        .collection('communities')
        .where('members', arrayContains: currentUserId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CommunityModel.fromMap(doc.data()))
              .toList(),
        );
  }
  
  // Get community by ID
  Future<CommunityModel> getCommunityById(String communityId) async {
    try {
      final doc = await _firestore
          .collection('communities')
          .doc(communityId)
          .get();
      
      if (!doc.exists) {
        throw Exception('Community not found');
      }
      
      return CommunityModel.fromMap(doc.data()!);
    } catch (e) {
      throw Exception('Failed to get community: $e');
    }
  }
  
  // Join a community
  Future<void> joinCommunity(String communityId) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityRef = _firestore.collection('communities').doc(communityId);
      
      await _firestore.runTransaction((transaction) async {
        final communityDoc = await transaction.get(communityRef);
        
        if (!communityDoc.exists) {
          throw Exception('Community not found');
        }
        
        final communityData = communityDoc.data()!;
        final members = List<String>.from(communityData['members'] ?? []);
        
        if (!members.contains(currentUserId)) {
          members.add(currentUserId);
          transaction.update(communityRef, {
            'members': members,
            'memberCount': members.length,
          });
        }
      });
    } catch (e) {
      throw Exception('Failed to join community: $e');
    }
  }
  
  // Leave a community
  Future<void> leaveCommunity(String communityId) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityRef = _firestore.collection('communities').doc(communityId);
      
      await _firestore.runTransaction((transaction) async {
        final communityDoc = await transaction.get(communityRef);
        
        if (!communityDoc.exists) {
          throw Exception('Community not found');
        }
        
        final communityData = communityDoc.data()!;
        final members = List<String>.from(communityData['members'] ?? []);
        final moderators = List<String>.from(communityData['moderators'] ?? []);
        
        if (members.contains(currentUserId)) {
          members.remove(currentUserId);
          if (moderators.contains(currentUserId)) {
            moderators.remove(currentUserId);
          }
          
          transaction.update(communityRef, {
            'members': members,
            'moderators': moderators,
            'memberCount': members.length,
          });
        }
      });
    } catch (e) {
      throw Exception('Failed to leave community: $e');
    }
  }
  
  // Add moderator to community
  Future<void> addModerator(String communityId, String userId) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityRef = _firestore.collection('communities').doc(communityId);
      
      await _firestore.runTransaction((transaction) async {
        final communityDoc = await transaction.get(communityRef);
        
        if (!communityDoc.exists) {
          throw Exception('Community not found');
        }
        
        final communityData = communityDoc.data()!;
        
        // Check if current user is creator or moderator
        if (communityData['creatorId'] != currentUserId && 
            !(List<String>.from(communityData['moderators'] ?? [])).contains(currentUserId)) {
          throw Exception('Not authorized to add moderators');
        }
        
        final moderators = List<String>.from(communityData['moderators'] ?? []);
        final members = List<String>.from(communityData['members'] ?? []);
        
        if (!moderators.contains(userId)) {
          moderators.add(userId);
          
          // Ensure the user is also a member
          if (!members.contains(userId)) {
            members.add(userId);
          }
          
          transaction.update(communityRef, {
            'moderators': moderators,
            'members': members,
            'memberCount': members.length,
          });
        }
      });
    } catch (e) {
      throw Exception('Failed to add moderator: $e');
    }
  }
  
  // Remove moderator from community
  Future<void> removeModerator(String communityId, String userId) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityRef = _firestore.collection('communities').doc(communityId);
      
      await _firestore.runTransaction((transaction) async {
        final communityDoc = await transaction.get(communityRef);
        
        if (!communityDoc.exists) {
          throw Exception('Community not found');
        }
        
        final communityData = communityDoc.data()!;
        
        // Check if current user is creator
        if (communityData['creatorId'] != currentUserId) {
          throw Exception('Only the creator can remove moderators');
        }
        
        final moderators = List<String>.from(communityData['moderators'] ?? []);
        
        if (moderators.contains(userId)) {
          moderators.remove(userId);
          transaction.update(communityRef, {
            'moderators': moderators,
          });
        }
      });
    } catch (e) {
      throw Exception('Failed to remove moderator: $e');
    }
  }
  
  // Send a message to community
  Future<void> sendMessage(
    String communityId,
    String content,
    MessageType type,
  ) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final messageId = const Uuid().v4();
      
      // Check if user is a member
      final communityDoc = await _firestore
          .collection('communities')
          .doc(communityId)
          .get();
      
      if (!communityDoc.exists) {
        throw Exception('Community not found');
      }
      
      final members = List<String>.from(communityDoc.data()?['members'] ?? []);
      
      if (!members.contains(currentUserId)) {
        throw Exception('You must be a member to send messages');
      }
      
      final message = MessageModel(
        id: messageId,
        chatId: communityId,
        senderId: currentUserId,
        content: content,
        type: type,
        timestamp: DateTime.now(),
        readBy: [currentUserId],
      );
      
      await _firestore
          .collection('communities')
          .doc(communityId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());
      
      await _firestore.collection('communities').doc(communityId).update({
        'lastMessageContent': content,
        'lastMessageTime': message.timestamp.toIso8601String(),
        'lastMessageSenderId': currentUserId,
      });
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }
  
  // Get messages from community
  Stream<List<MessageModel>> getMessages(String communityId) {
    return _firestore
        .collection('communities')
        .doc(communityId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromMap(doc.data()))
              .toList(),
        );
  }
  
  // Delete a community (only creator can do this)
  Future<void> deleteCommunity(String communityId) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityDoc = await _firestore
          .collection('communities')
          .doc(communityId)
          .get();
      
      if (!communityDoc.exists) {
        throw Exception('Community not found');
      }
      
      if (communityDoc.data()?['creatorId'] != currentUserId) {
        throw Exception('Only the creator can delete the community');
      }
      
      // Delete all messages
      final messagesSnapshot = await _firestore
          .collection('communities')
          .doc(communityId)
          .collection('messages')
          .get();
      
      final batch = _firestore.batch();
      
      for (var doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      
      // Delete the community
      batch.delete(_firestore.collection('communities').doc(communityId));
      
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete community: $e');
    }
  }
  
  // Update community details
  Future<void> updateCommunity({
    required String communityId,
    String? name,
    String? description,
    String? category,
    bool? isPublic,
    String? photoUrl,
  }) async {
    try {
      final currentUserId = _auth.currentUser!.uid;
      final communityRef = _firestore.collection('communities').doc(communityId);
      
      final communityDoc = await communityRef.get();
      
      if (!communityDoc.exists) {
        throw Exception('Community not found');
      }
      
      final communityData = communityDoc.data()!;
      final moderators = List<String>.from(communityData['moderators'] ?? []);
      
      // Check if current user is creator or moderator
      if (communityData['creatorId'] != currentUserId && !moderators.contains(currentUserId)) {
        throw Exception('Not authorized to update community');
      }
      
      final updates = <String, dynamic>{};
      
      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (category != null) updates['category'] = category;
      if (isPublic != null) updates['isPublic'] = isPublic;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      
      if (updates.isNotEmpty) {
        await communityRef.update(updates);
      }
    } catch (e) {
      throw Exception('Failed to update community: $e');
    }
  }
}
