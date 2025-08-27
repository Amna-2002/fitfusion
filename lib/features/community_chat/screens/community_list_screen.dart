import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/features/community_chat/models/community_model.dart';
import 'package:fitfusion/features/community_chat/services/community_service.dart';
import 'package:fitfusion/main.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class CommunityListScreen extends StatefulWidget {
  const CommunityListScreen({super.key});

  @override
  _CommunityListScreenState createState() => _CommunityListScreenState();
}

class _CommunityListScreenState extends State<CommunityListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CommunityService _communityService = CommunityService();
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
  String _selectedCategory = 'All';
  
  final List<String> _categories = [
    'All',
    'Fitness',
    'Nutrition',
    'Weight Loss',
    'Muscle Building',
    'Yoga',
    'Running',
    'Wellness',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    if (time.day == now.day && time.month == now.month && time.year == now.year) {
      return DateFormat.Hm().format(time);
    } else if (time.year == now.year) {
      return DateFormat.MMMd().format(time);
    } else {
      return DateFormat.yMMMd().format(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userRoleProvider = Provider.of<UserRoleProvider>(context, listen: false);
    final isAdmin = userRoleProvider.userRole == 'admin';
    final isTrainer = userRoleProvider.userRole == 'trainer';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Communities'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white, // Setting text color to white
          unselectedLabelColor: Colors.white.withOpacity(0.7), 
          tabs: const [
            Tab(text: 'Discover',),
            Tab(text: 'My Communities'),
            Tab(text: 'Created by Me'),
          ],
        ),
        actions: [
          if (isAdmin || isTrainer)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showCreateCommunityDialog(context),
              tooltip: 'Create Community',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((category) {
                  final isSelected = _selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                      backgroundColor: theme.cardColor,
                      selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                      checkmarkColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? theme.colorScheme.primary : theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Discover Tab
                _buildCommunityList(
                  _selectedCategory == 'All'
                      ? _communityService.getCommunities()
                      : _communityService.getCommunityByCategory(_selectedCategory),
                ),
                
                // My Communities Tab
                _buildCommunityList(_communityService.getCommunitiesJoinedByUser()),
                
                // Created by Me Tab
                _buildCommunityList(_communityService.getCommunitiesCreatedByUser()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunityList(Stream<List<CommunityModel>> communitiesStream) {
    return StreamBuilder<List<CommunityModel>>(
      stream: communitiesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading communities: ${snapshot.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }
        
        final communities = snapshot.data ?? [];
        
        if (communities.isEmpty) {
          return const Center(
            child: Text('No communities found'),
          );
        }
        
        return ListView.builder(
          itemCount: communities.length,
          itemBuilder: (context, index) {
            final community = communities[index];
            return _buildCommunityTile(community);
          },
        );
      },
    );
  }

  Widget _buildCommunityTile(CommunityModel community) {
    final theme = Theme.of(context);
    final isCreator = community.creatorId == currentUserId;
    final isMember = community.members.contains(currentUserId);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.pushNamed(
            context,
            '/community_chat',
            arguments: {'communityId': community.id},
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundImage: NetworkImage(community.photoUrl),
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                community.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isCreator)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Creator',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${community.memberCount} members • ${community.category}',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                community.description,
                style: theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              if (community.lastMessageContent.isNotEmpty)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        community.lastMessageContent,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _formatTime(community.lastMessageTime),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!isMember)
                    ElevatedButton(
                      onPressed: () async {
                        try {
                          await _communityService.joinCommunity(community.id);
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
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text('Join'),
                    ),
                  if (isMember && !isCreator)
                    TextButton(
                      onPressed: () async {
                        try {
                          await _communityService.leaveCommunity(community.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Left ${community.name}')),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to leave: $e')),
                          );
                        }
                      },
                      child: const Text('Leave'),
                    ),
                  if (isCreator)
                    PopupMenuButton(
                      icon: const Icon(Icons.more_vert),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 18),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 18, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditCommunityDialog(context, community);
                        } else if (value == 'delete') {
                          _showDeleteConfirmation(context, community);
                        }
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateCommunityDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    String name = '';
    String description = '';
    String category = 'Fitness';
    bool isPublic = true;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Community'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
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
                    items: _categories
                        .where((c) => c != 'All')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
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
                  // Store community data
                  final communityName = name;
                  final communityDesc = description;
                  final communityCategory = category;
                  final communityIsPublic = isPublic;
                  
                  // Close dialog first before async operation
                  Navigator.pop(context);
                  
                  try {
                    // Create community after dialog is closed
                    final communityId = await _communityService.createCommunity(
                      name: communityName,
                      description: communityDesc,
                      category: communityCategory,
                      isPublic: communityIsPublic,
                    );
                    
                    // Check if widget is still mounted before using context
                    if (!mounted) return;
                    
                    // Use the safe _showSnackBar method
                    _showSnackBar('Community "$communityName" created');
                    
                    // Navigate to the new community
                    Navigator.pushNamed(
                      context,
                      '/community_chat',
                      arguments: {'communityId': communityId},
                    );
                  } catch (e) {
                    if (!mounted) return;
                    _showSnackBar('Failed to create community: $e', isError: true);
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
  if (!mounted) return; // Check if widget is still in the tree
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError 
          ? Theme.of(context).colorScheme.error 
          : null,
    ),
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
                    items: _categories
                        .where((c) => c != 'All')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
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
                  // Store community data locally
                  final communityId = community.id;
                  final communityName = name;
                  final communityDesc = description;
                  final communityCategory = category;
                  final communityIsPublic = isPublic;
                  
                  // Close dialog first before async operation
                  Navigator.pop(context);
                  
                  try {
                    // Update community after dialog is closed
                    await _communityService.updateCommunity(
                      communityId: communityId,
                      name: communityName,
                      description: communityDesc,
                      category: communityCategory,
                      isPublic: communityIsPublic,
                    );
                    
                    // Check if widget is still mounted before using context
                    if (!mounted) return;
                    
                    // Use the safe _showSnackBar method
                    _showSnackBar('Community "$communityName" updated');
                  } catch (e) {
                    if (!mounted) return;
                    _showSnackBar('Failed to update community: $e', isError: true);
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

  void _showDeleteConfirmation(BuildContext context, CommunityModel community) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Community'),
          content: Text(
            'Are you sure you want to delete "${community.name}"? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                // Store community data locally
                final communityId = community.id;
                final communityName = community.name;
                
                // Close dialog first before async operation
                Navigator.pop(context);
                
                try {
                  // Delete community after dialog is closed
                  await _communityService.deleteCommunity(communityId);
                  
                  // Check if widget is still mounted before using context
                  if (!mounted) return;
                  
                  // Use the safe _showSnackBar method
                  _showSnackBar('Community "$communityName" deleted');
                } catch (e) {
                  if (!mounted) return;
                  _showSnackBar('Failed to delete community: $e', isError: true);
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
