import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/chat-calling-groupCalling_feature/models/message_model.dart';
import 'package:fitfusion/features/community_chat/models/community_model.dart';
import 'package:fitfusion/features/community_chat/services/community_service.dart';
import 'package:fitfusion/models/user.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class CommunityChatScreen extends StatefulWidget {
  final String communityId;

  const CommunityChatScreen({super.key, required this.communityId});

  @override
  _CommunityChatScreenState createState() => _CommunityChatScreenState();
}

class _CommunityChatScreenState extends State<CommunityChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final CommunityService _communityService = CommunityService();
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late Future<CommunityModel> _communityFuture;
  bool _isMember = false;

  @override
  void initState() {
    super.initState();
    _communityFuture = _loadCommunity();
  }

  Future<CommunityModel> _loadCommunity() async {
    final community = await _communityService.getCommunityById(widget.communityId);
    setState(() {
      _isMember = community.members.contains(currentUserId);
    });
    return community;
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    
    try {
      await _communityService.sendMessage(
        widget.communityId,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    if (time.day == now.day && time.month == now.month && time.year == now.year) {
      return DateFormat.Hm().format(time);
    } else if (time.year == now.year) {
      return DateFormat.MMMd().add_Hm().format(time);
    } else {
      return DateFormat.yMMMd().add_Hm().format(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userService = Provider.of<UserService>(context, listen: false);
    
    return FutureBuilder<CommunityModel>(
      future: _communityFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Community')),
            body: Center(
              child: Text(
                'Error loading community: ${snapshot.error}',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          );
        }
        
        final community = snapshot.data!;
        final isCreator = community.creatorId == currentUserId;
        final isModerator = community.moderators.contains(currentUserId);
        
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                CircleAvatar(
                  backgroundImage: NetworkImage(community.photoUrl),
                  radius: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        community.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${community.memberCount} members',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showCommunityInfo(context, community),
                tooltip: 'Community Info',
              ),
              if (isCreator || isModerator)
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'members',
                      child: Text('Manage Members'),
                    ),
                    if (isCreator)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit Community'),
                      ),
                  ],
                  onSelected: (value) {
                    if (value == 'members') {
                      _showMembersDialog(context, community);
                    } else if (value == 'edit') {
                      _showEditCommunityDialog(context, community);
                    }
                  },
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: _isMember
                    ? StreamBuilder<List<MessageModel>>(
                        stream: _communityService.getMessages(widget.communityId),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                'Error loading messages: ${snapshot.error}',
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                            );
                          }
                          
                          final messages = snapshot.data ?? [];
                          
                          if (messages.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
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
                                    'Be the first to start the conversation!',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            );
                          }
                          
                          return ListView.builder(
                            controller: _scrollController,
                            reverse: true,
                            padding: const EdgeInsets.all(16),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final message = messages[index];
                              return FutureBuilder<UserModel?>(
                                future: userService.getUserById(message.senderId),
                                builder: (context, userSnapshot) {
                                  final sender = userSnapshot.data;
                                  return _buildMessageItem(
                                    message,
                                    sender?.name ?? 'Unknown',
                                    sender?.photoUrl ?? '',
                                  );
                                },
                              );
                            },
                          );
                        },
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 64,
                              color: theme.colorScheme.primary.withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Join to see messages',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () async {
                                try {
                                  await _communityService.joinCommunity(widget.communityId);
                                  setState(() {
                                    _isMember = true;
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Joined ${community.name}')),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Failed to join: $e')),
                                  );
                                }
                              },
                              child: const Text('Join Community'),
                            ),
                          ],
                        ),
                      ),
              ),
              if (_isMember)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        offset: const Offset(0, -1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                          ),
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primary,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageItem(MessageModel message, String senderName, String senderPhotoUrl) {
    final isMe = message.senderId == currentUserId;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              backgroundImage: NetworkImage(senderPhotoUrl),
              radius: 16,
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, bottom: 2.0),
                    child: Text(
                      senderName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isMe ? theme.colorScheme.primary : theme.cardColor,
                    borderRadius: BorderRadius.circular(18).copyWith(
                      bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(18),
                      bottomLeft: isMe ? const Radius.circular(18) : const Radius.circular(0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      color: isMe ? Colors.white : theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0, left: 4.0, right: 4.0),
                  child: Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundImage: NetworkImage(FirebaseAuth.instance.currentUser?.photoURL ?? ''),
              radius: 16,
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
            ),
          ],
        ],
      ),
    );
  }

  void _showCommunityInfo(BuildContext context, CommunityModel community) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: CircleAvatar(
                        radius: 50,
                        backgroundImage: NetworkImage(community.photoUrl),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        community.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        '${community.memberCount} members • ${community.category}',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(community.description),
                    const SizedBox(height: 24),
                    const Text(
                      'Created',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(DateFormat.yMMMMd().format(community.createdAt)),
                    const SizedBox(height: 24),
                    if (!_isMember)
                      Center(
                        child: ElevatedButton(
                          onPressed: () async {
                            try {
                              await _communityService.joinCommunity(widget.communityId);
                              setState(() {
                                _isMember = true;
                              });
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Joined ${community.name}')),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to join: $e')),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(200, 45),
                          ),
                          child: const Text('Join Community'),
                        ),
                      ),
                    if (_isMember && community.creatorId != currentUserId)
                      Center(
                        child: TextButton(
                          onPressed: () async {
                            try {
                              await _communityService.leaveCommunity(widget.communityId);
                              setState(() {
                                _isMember = false;
                              });
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Left ${community.name}')),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to leave: $e')),
                              );
                            }
                          },
                          style: TextButton.styleFrom(
                            minimumSize: const Size(200, 45),
                          ),
                          child: const Text('Leave Community'),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showMembersDialog(BuildContext context, CommunityModel community) {
    final userService = Provider.of<UserService>(context, listen: false);
    final isCreator = community.creatorId == currentUserId;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Community Members'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: FutureBuilder<List<UserModel>>(
              future: Future.wait(
                community.members.map((userId) => userService.getUserById(userId)).whereType<Future<UserModel>>(),
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading members: ${snapshot.error}',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  );
                }
                
                final members = snapshot.data ?? [];
                
                return ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final isModerator = community.moderators.contains(member.id);
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(member.photoUrl),
                      ),
                      title: Row(
                        children: [
                          Expanded(child: Text(member.name)),
                          if (member.id == community.creatorId)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Creator',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          if (isModerator && member.id != community.creatorId)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Mod',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.amber,
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(member.email),
                      trailing: (isCreator && member.id != currentUserId)
                          ? PopupMenuButton(
                              icon: const Icon(Icons.more_vert),
                              itemBuilder: (context) => [
                                if (!isModerator)
                                  const PopupMenuItem(
                                    value: 'mod',
                                    child: Text('Make Moderator'),
                                  ),
                                if (isModerator)
                                  const PopupMenuItem(
                                    value: 'unmod',
                                    child: Text('Remove as Moderator'),
                                  ),
                                const PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Remove from Community', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                              onSelected: (value) async {
                                try {
                                  if (value == 'mod') {
                                    await _communityService.addModerator(widget.communityId, member.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('${member.name} is now a moderator')),
                                    );
                                  } else if (value == 'unmod') {
                                    await _communityService.removeModerator(widget.communityId, member.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('${member.name} is no longer a moderator')),
                                    );
                                  } else if (value == 'remove') {
                                    // This would require additional functionality in the service
                                    // For now, we'll just show a message
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('This feature is not implemented yet')),
                                    );
                                  }
                                  Navigator.pop(context);
                                  setState(() {
                                    _communityFuture = _loadCommunity();
                                  });
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              },
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showEditCommunityDialog(BuildContext context, CommunityModel community) {
    final formKey = GlobalKey<FormState>();
    String name = community.name;
    String description = community.description;
    String category = community.category;
    bool isPublic = community.isPublic;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Community'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    decoration: const InputDecoration(
                      labelText: 'Community Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a name';
                      }
                      return null;
                    },
                    onChanged: (value) => name = value,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: description,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                    maxLines: 3,
                    onChanged: (value) => description = value,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    value: category,
                    items: [
                      'Fitness',
                      'Nutrition',
                      'Weight Loss',
                      'Muscle Building',
                      'Yoga',
                      'Running',
                      'Wellness',
                    ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        category = value;
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Public Community'),
                    subtitle: const Text('Anyone can join'),
                    value: isPublic,
                    onChanged: (value) {
                      isPublic = value;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    Navigator.pop(context);
                    await _communityService.updateCommunity(
                      communityId: community.id,
                      name: name,
                      description: description,
                      category: category,
                      isPublic: isPublic,
                    );
                    
                    setState(() {
                      _communityFuture = _loadCommunity();
                    });
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Community "$name" updated')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update community: $e')),
                    );
                  }
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }
}
