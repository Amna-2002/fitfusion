import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class GymMembershipPurchaseScreen extends StatefulWidget {
  const GymMembershipPurchaseScreen({super.key});

  @override
  _GymMembershipPurchaseScreenState createState() =>
      _GymMembershipPurchaseScreenState();
}

class _GymMembershipPurchaseScreenState
    extends State<GymMembershipPurchaseScreen> {
  String? _selectedGymId;
  List<Map<String, dynamic>> _gyms = [];

  @override
  void initState() {
    super.initState();
    _fetchGyms();
  }

  Future<void> _fetchGyms() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('gyms').get();
      List<Map<String, dynamic>> processedGyms = [];
      
      // Process each gym document
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final membershipPlans = data['membership_plans'] as Map<String, dynamic>? ?? {};
        
        // Get members and trainers lists from the gym document
        final List<dynamic> membersRaw = data['members'] ?? [];
        final List<dynamic> trainersRaw = data['trainers'] ?? [];
        
        // Count active members from memberships collection
        final membershipsSnapshot = await FirebaseFirestore.instance
            .collection('memberships')
            .where('gym_id', isEqualTo: doc.id)
            .where('status', isEqualTo: 'active')
            .get();
        
        // Extract member IDs from memberships collection
        final activeMembersIds = membershipsSnapshot.docs
            .map((doc) => doc.data()['user_id'] as String?)
            .where((id) => id != null)
            .toSet();
        
        // Combine members from gym document and memberships collection
        final totalMemberCount = {...activeMembersIds, ...membersRaw.cast<String>()}.length;
        
        processedGyms.add({
          'id': doc.id,
          'name': data['name'] ?? 'Unnamed Gym',
          'location_string': data['location_string'] ?? 'Location not specified',
          'monthly_price': membershipPlans['basic'] ?? 0.0,
          'yearly_price': membershipPlans['premium'] ?? 0.0,
          'member_count': totalMemberCount,
          'trainer_count': trainersRaw.length,
          'membership_plans': membershipPlans,
        });
      }
      
      setState(() {
        _gyms = processedGyms;
      });
    } catch (e) {
      // Show error state if needed
    }
  }

  void _showGymPlansDialog(BuildContext context, Map<String, dynamic> gym) {
    final hasTrainers = gym['trainer_count'] > 0;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Plans for ${gym['name']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text('${gym['name']} Monthly Plan'),
                  subtitle: Text(
                    'Access all features - \$${gym['monthly_price']}/month',
                  ),
                  trailing: ElevatedButton(
                    onPressed:
                        () => _purchasePlan(
                          context,
                          'GYM_MONTHLY',
                          gymId: gym['id'],
                        ),
                    child: const Text('Select'),
                  ),
                ),
                if (hasTrainers)
                  ListTile(
                    title: Text('${gym['name']} Yearly Plan'),
                    subtitle: Text(
                      'Access all features - \$${gym['yearly_price']}/month (billed yearly)',
                    ),
                    trailing: ElevatedButton(
                      onPressed:
                          () => _purchasePlan(
                            context,
                            'GYM_YEARLY',
                            gymId: gym['id'],
                          ),
                      child: const Text('Select'),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // Token redemption controller and state
  final TextEditingController _tokenController = TextEditingController();
  bool _isTokenLoading = false;
  String? _tokenError;
  String? _tokenSuccess;
  
  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }
  
  // Validate and redeem token
  Future<void> _redeemToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _tokenError = 'Please enter a token';
        _tokenSuccess = null;
      });
      return;
    }
    
    setState(() {
      _isTokenLoading = true;
      _tokenError = null;
      _tokenSuccess = null;
    });
    
    try {
      // Check if token exists and is unused
      final tokenDoc = await FirebaseFirestore.instance
          .collection('subscription_tokens')
          .doc(token)
          .get();
      
      if (!tokenDoc.exists) {
        setState(() {
          _tokenError = 'Invalid token. Please check and try again.';
          _isTokenLoading = false;
        });
        return;
      }
      
      final tokenData = tokenDoc.data()!;
      if (tokenData['is_used'] == true) {
        setState(() {
          _tokenError = 'This token has already been used.';
          _isTokenLoading = false;
        });
        return;
      }
      
      // Get current user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        setState(() {
          _tokenError = 'You must be logged in to redeem a token.';
          _isTokenLoading = false;
        });
        return;
      }
      
      // Get gym info
      final gymId = tokenData['gym_id'] as String;
      final gymDoc = await FirebaseFirestore.instance
          .collection('gyms')
          .doc(gymId)
          .get();
      
      if (!gymDoc.exists) {
        setState(() {
          _tokenError = 'The gym associated with this token no longer exists.';
          _isTokenLoading = false;
        });
        return;
      }
      
      // Get gym name
      final gymName = gymDoc.data()?['name'] as String? ?? 'Unknown Gym';
      
      // Create membership
      final planType = tokenData['plan_type'] as String;
      final now = DateTime.now();
      final endDate = planType == 'premium' 
          ? now.add(const Duration(days: 365)) // 1 year for premium
          : now.add(const Duration(days: 30)); // 1 month for basic
      
      // Add user to gym members if not already there
      final gymMembers = List<String>.from(gymDoc.data()?['members'] ?? []);
      if (!gymMembers.contains(currentUser.uid)) {
        gymMembers.add(currentUser.uid);
        await FirebaseFirestore.instance
            .collection('gyms')
            .doc(gymId)
            .update({'members': gymMembers});
      }
      
      // Create membership record
      await FirebaseFirestore.instance.collection('memberships').add({
        'user_id': currentUser.uid,
        'gym_id': gymId,
        'plan': planType == 'premium' ? 'Premium' : 'Basic',
        'start_date': Timestamp.now(),
        'end_date': Timestamp.fromDate(endDate),
        'status': 'active',
        'payment_method': 'token',
        'token': token,
      });
      
      // Mark token as used
      await FirebaseFirestore.instance
          .collection('subscription_tokens')
          .doc(token)
          .update({
            'is_used': true,
            'used_by': currentUser.uid,
            'used_at': Timestamp.now(),
          });
      
      // Update user profile with gym_id if not already set
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      
      if (userDoc.exists && userDoc.data()?['gym_id'] == null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({'gym_id': gymId});
      }
      
      // Clear the loading state and token input
      setState(() {
        _isTokenLoading = false;
        _tokenController.clear();
      });
      
      // Navigate to the same confirmation screen used by the regular subscription flow
      // This provides a consistent user experience regardless of payment method
      Navigator.pushNamed(
        context,
        '/temp_payment_done',
        arguments: {
          'plan': planType == 'premium' ? 'GYM_YEARLY' : 'GYM_MONTHLY',
          'gymId': gymId,
          'subscriptionType': 'gym',
          'paymentMethod': 'token',
          'gymName': gymName,
        },
      );
      
    } catch (e) {
      setState(() {
        _tokenError = 'Error redeeming token: $e';
        _isTokenLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join a Gym')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Token redemption section
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.card_giftcard, color: Theme.of(context).primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          'Have a subscription token?',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'If you received a token from your gym owner, enter it below to activate your membership.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _tokenController,
                            decoration: InputDecoration(
                              hintText: 'Enter token (e.g., ABCD-12345678)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            style: const TextStyle(letterSpacing: 1),
                            textCapitalization: TextCapitalization.characters,
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isTokenLoading ? null : _redeemToken,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          ),
                          child: _isTokenLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('REDEEM'),
                        ),
                      ],
                    ),
                    if (_tokenError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _tokenError!,
                        style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w500),
                      ),
                    ],
                    if (_tokenSuccess != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green[700]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _tokenSuccess!,
                                style: TextStyle(color: Colors.green[700]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            const Text(
              'Or select a gym to join',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            
            const SizedBox(height: 16),
            
            Expanded(
              child:
                  _gyms.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                        itemCount: _gyms.length,
                        itemBuilder: (context, index) {
                          final gym = _gyms[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _showGymPlansDialog(context, gym),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            gym['name'],
                                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).primaryColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.attach_money, 
                                                size: 16, 
                                                color: Theme.of(context).primaryColor,
                                              ),
                                              Text(
                                                'From \$${gym['monthly_price']}',
                                                style: TextStyle(color: Theme.of(context).primaryColor),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoRow(context, Icons.location_on, gym['location_string']),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildInfoRow(context, Icons.person, '${gym['member_count']} Members'),
                                        ),
                                        Expanded(
                                          child: _buildInfoRow(context, Icons.fitness_center, '${gym['trainer_count']} Trainers'),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Spacer(),
                                        Text(
                                          'View Membership Plans',
                                          style: TextStyle(color: Theme.of(context).primaryColor),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_forward,
                                          size: 16,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }

  void _purchasePlan(BuildContext context, String plan, {String? gymId}) {
    Navigator.pushNamed(
      context,
      '/temp_payment_done',
      arguments: {'plan': plan, 'gymId': gymId, 'subscriptionType': 'gym'},
    );
  }
}
