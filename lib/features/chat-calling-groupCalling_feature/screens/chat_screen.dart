import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/call_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/message_model.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/call_service.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/services/chat_service.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/utils/responsive_utils.dart';
import 'package:fitfusion/common_widget/responsive_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final bool isGroup;

  const ChatScreen({super.key, required this.chatId, required this.isGroup});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
  
  // Performance optimization: Cache users to avoid redundant fetches
  final Map<String, UserModel> _userCache = {};
  
  @override
  void initState() {
    super.initState();
    // Add scroll listener for lazy loading optimization
    _scrollController.addListener(_onScroll);
  }
  
  void _onScroll() {
    // Memory management: Clear cache when scrolling far away
    if (_scrollController.position.pixels > 5000) {
      setState(() {
        // Keep only the most recent users in cache
        if (_userCache.length > 20) {
          final keysToKeep = _userCache.keys.take(10).toList();
          final newCache = <String, UserModel>{};
          for (final key in keysToKeep) {
            newCache[key] = _userCache[key]!;
          }
          _userCache.clear();
          _userCache.addAll(newCache);
        }
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _userCache.clear();
    super.dispose();
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    final chatService = Provider.of<ChatService>(context, listen: false);
    try {
      await chatService.sendMessage(
        widget.chatId,
        _messageController.text.trim(),
        MessageType.text,
      );
      _messageController.clear();
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    if (time.day == now.day &&
        time.month == now.month &&
        time.year == now.year) {
      return DateFormat.Hm().format(time);
    } else if (time.year == now.year) {
      return DateFormat.MMMd().add_Hm().format(time);
    } else {
      return DateFormat.yMMMd().add_Hm().format(time);
    }
  }

  // Optimized message item widget with responsive design
  Widget _buildMessageItem(MessageModel message) {
    final isMe = message.senderId == currentUserId;
    final theme = Theme.of(context);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          // Responsive width constraint based on screen size
          maxWidth: context.screenWidth * 0.75,
        ),
        margin: EdgeInsets.only(
          top: context.rHeight(8),
          bottom: context.rHeight(8),
          left: isMe ? context.rWidth(64) : context.rWidth(16),
          right: isMe ? context.rWidth(16) : context.rWidth(64),
        ),
        padding: context.rPadding(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? theme.colorScheme.primary : theme.cardColor,
          borderRadius: BorderRadius.circular(context.rRadius(20)).copyWith(
            bottomRight:
                isMe ? Radius.circular(0) : Radius.circular(context.rRadius(20)),
            bottomLeft:
                isMe ? Radius.circular(context.rRadius(20)) : Radius.circular(0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: context.rHeight(3),
              offset: Offset(0, context.rHeight(1)),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ResponsiveText(
              message.content,
              style: TextStyle(
                color: isMe ? Colors.white : theme.textTheme.bodyMedium?.color,
                fontSize: context.rFontSize(16),
              ),
            ),
            context.vSpace(4),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _formatTime(message.timestamp),
                  style: TextStyle(
                    color: isMe ? Colors.white70 : theme.textTheme.bodySmall?.color,
                    fontSize: context.rFontSize(12),
                  ),
                ),
                if (isMe) ...[
                  context.hSpace(5),
                  Icon(
                    message.readBy.length > 1 ? Icons.done_all : Icons.done,
                    size: context.rIconSize(14),
                    color: Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatService = Provider.of<ChatService>(context, listen: false);
    final userService = Provider.of<UserService>(context, listen: false);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title:
            widget.isGroup
                ? FutureBuilder<DocumentSnapshot>(
                  future:
                      FirebaseFirestore.instance
                          .collection('chats')
                          .doc(widget.chatId)
                          .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting ||
                        !snapshot.hasData ||
                        snapshot.data == null) {
                      return ResponsiveText('Group Chat', style: TextStyle(fontSize: context.rFontSize(18)));
                    }
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    return ResponsiveText(
                      data['groupName'] ?? 'Group Chat', 
                      style: TextStyle(fontSize: context.rFontSize(18))
                    );
                  },
                )
                : FutureBuilder<UserModel?>(
                  future: () async {
                    // Performance improvement: Check cache first
                    final chatDoc = await FirebaseFirestore.instance
                        .collection('chats')
                        .doc(widget.chatId)
                        .get();
                    final participants = List<String>.from(
                      chatDoc.data()!['participants'],
                    );
                    final otherUserId = participants.firstWhere(
                      (id) => id != currentUserId,
                    );
                    
                    // Check if user is in cache
                    if (_userCache.containsKey(otherUserId)) {
                      return _userCache[otherUserId];
                    }
                    
                    // Fetch user details and cache
                    final user = await userService.getUserDetails(otherUserId);
                    if (user != null) {
                      _userCache[otherUserId] = user;
                    }
                    return user;
                  }(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return ResponsiveText('Loading...', style: TextStyle(fontSize: context.rFontSize(18)));
                    }
                    if (snapshot.hasError ||
                        !snapshot.hasData ||
                        snapshot.data == null) {
                      return ResponsiveText('Chat', style: TextStyle(fontSize: context.rFontSize(18)));
                    }
                    final user = snapshot.data!;
                    return Row(
                      children: [
                        CircleAvatar(
                          backgroundImage: NetworkImage(user.photoUrl),
                          radius: context.rRadius(16),
                        ),
                        context.hSpace(8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ResponsiveText(
                              user.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: context.rFontSize(16),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            ResponsiveText(
                              user.isOnline
                                  ? 'Online'
                                  : 'Last seen ${user.lastSeen != null ? _formatTime(user.lastSeen!) : 'unknown'}',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: context.rFontSize(12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
        backgroundColor: theme.colorScheme.primary,
        elevation: 2,
        actions: [
          IconButton(
            icon: Icon(Icons.videocam, size: context.rIconSize(24)),
            onPressed: () => _startCall(context, true),
          ),
          IconButton(
            icon: Icon(Icons.call, size: context.rIconSize(24)),
            onPressed: () => _startCall(context, false),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, size: context.rIconSize(24)),
            onSelected: (value) {
              if (value == 'search') {
                // Implement search functionality
              } else if (value == 'clear') {
                // Implement clear chat
              }
            },
            itemBuilder:
                (context) => [
                  PopupMenuItem(
                    value: 'search',
                    child: Row(
                      children: [
                        Icon(Icons.search, size: context.rIconSize(20)),
                        context.hSpace(8),
                        ResponsiveText('Search', style: TextStyle(fontSize: context.rFontSize(14))),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Row(
                      children: [
                        Icon(Icons.clear_all, size: context.rIconSize(20)),
                        context.hSpace(8),
                        ResponsiveText('Clear chat', style: TextStyle(fontSize: context.rFontSize(14))),
                      ],
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Responsive date indicator
          Container(
            padding: context.rPadding(vertical: 8),
            child: Center(
              child: Container(
                padding: context.rPadding(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(context.rRadius(16)),
                ),
                child: ResponsiveText('Today', style: theme.textTheme.bodySmall),
              ),
            ),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                image: DecorationImage(
                  image: AssetImage(
                    theme.brightness == Brightness.dark
                        ? 'assets/images/chat_bg_dark.png'
                        : 'assets/images/chat_bg_light.png',
                  ),
                  opacity: 0.05,
                  repeat: ImageRepeat.repeat,
                ),
              ),
              child: StreamBuilder<List<MessageModel>>(
                stream: chatService.getMessages(widget.chatId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading messages: ${snapshot.error}',
                            style: theme.textTheme.titleMedium,
                          ),
                          TextButton(
                            onPressed: () => setState(() {}),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  final messages = snapshot.data ?? [];

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 64,
                            color: theme.colorScheme.primary.withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Say hello to start the conversation!',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    );
                  }

                  // Using ListView.separated with cacheExtent for better performance
                  return ListView.separated(
                    controller: _scrollController,
                    reverse: true,
                    padding: context.rPadding(horizontal: 8, vertical: 4),
                    itemCount: messages.length,
                    cacheExtent: 500, // Cache more messages for smoother scrolling
                    // Adding keys to message items helps Flutter optimize redraws
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return KeyedSubtree(
                        key: ValueKey(message.id),
                        child: _buildMessageItem(message),
                      );
                    },
                    separatorBuilder: (context, index) => SizedBox(height: context.rHeight(0)), // Minimal separator
                  );
                },
              ),
            ),
          ),
          // Optimized message input area with responsive design
          Container(
            padding: context.rPadding(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: Offset(0, context.rHeight(-1)),
                  blurRadius: context.rHeight(3),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.add, 
                        color: theme.colorScheme.primary,
                        size: context.rIconSize(24),
                      ),
                      onPressed: () {},
                    ),
                  ),
                  context.hSpace(8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.inputDecorationTheme.fillColor,
                        borderRadius: BorderRadius.circular(context.rRadius(24)),
                      ),
                      child: Row(
                        children: [
                          context.hSpace(16),
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              maxLines: 5,
                              minLines: 1,
                              style: TextStyle(fontSize: context.rFontSize(16)),
                              decoration: InputDecoration(
                                hintText: 'Type a message...',
                                border: InputBorder.none,
                                hintStyle: TextStyle(fontSize: context.rFontSize(16)),
                                contentPadding: context.rPadding(
                                  vertical: 12,
                                  horizontal: 12,
                                ),
                              ),
                              textCapitalization: TextCapitalization.sentences,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.camera_alt_outlined,
                              size: context.rIconSize(24),
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  context.hSpace(8),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      padding: context.rPadding(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.send,
                        color: Colors.white,
                        size: context.rIconSize(24),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Optimized call handling with error management and state indicators
  Future<void> _startCall(BuildContext context, bool isVideo) async {
    // Show loading indicator
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            context.hSpace(16),
            ResponsiveText('Initiating ${isVideo ? 'video' : 'audio'} call...'),
          ],
        ),
        duration: Duration(seconds: 2),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
    );

    final callService = Provider.of<CallService>(context, listen: false);
    try {
      // Performance optimization: Reuse cached data if available
      late List<String> participants;
      
      // Get participants - try to use existing data if possible
      if (widget.isGroup) {
        final chatDoc = await FirebaseFirestore.instance
            .collection('chats')
            .doc(widget.chatId)
            .get();
        participants = List<String>.from(chatDoc.data()!['participants']);
      } else {
        // For 1:1 chats, we can potentially optimize by avoiding a Firestore call if we have the user
        final otherUserId = _userCache.keys.firstWhere(
          (id) => id != currentUserId, 
          orElse: () => ""
        );
        
        if (otherUserId.isNotEmpty) {
          // We have the user in cache, don't need to query Firestore
          participants = [currentUserId, otherUserId];
        } else {
          // Fall back to Firestore query
          final chatDoc = await FirebaseFirestore.instance
              .collection('chats')
              .doc(widget.chatId)
              .get();
          participants = List<String>.from(chatDoc.data()!['participants']);
        }
      }
      
      // Start the call
      final callId = await callService.startCall(
        participants
            .where((id) => id != FirebaseAuth.instance.currentUser!.uid)
            .toList(),
        isVideo ? CallType.video : CallType.audio,
      );
      
      if (!mounted) return; // Safety check if widget is disposed
      
      // Navigate to call screen
      Navigator.pushNamed(
        context,
        '/call',
        arguments: {
          'callId': callId,
          'isVideo': isVideo,
          'otherUser':
              widget.isGroup
                  ? null
                  : participants.firstWhere(
                    (id) => id != FirebaseAuth.instance.currentUser!.uid,
                    orElse: () => "",
                  ),
        },
      );
    } catch (e) {
      if (!mounted) return; // Safety check if widget is disposed
      
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: ResponsiveText('Failed to start call: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: Duration(seconds: 3),
        )
      );
    }
  }
}
