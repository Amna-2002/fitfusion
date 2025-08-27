import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/models/subscription.dart';
import 'package:fitfusion/services/notification_service.dart';
import 'package:fitfusion/services/subscription_service.dart';
import 'package:fitfusion/services/user_service.dart';
import 'package:fitfusion/screens/gym owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TempSubscriptionPurchaseScreen extends StatefulWidget {
  const TempSubscriptionPurchaseScreen({super.key});

  @override
  _TempSubscriptionPurchaseScreenState createState() => _TempSubscriptionPurchaseScreenState();
}

class _TempSubscriptionPurchaseScreenState extends State<TempSubscriptionPurchaseScreen> {
  bool _isLoading = true;
  Subscription? _activeFitnessSubscription;
  Subscription? _activeGymSubscription;
  Gym? _selectedGym;
  Map<String, double> _gymPlans = {};

  @override
  void initState() {
    super.initState();
    _fetchActiveSubscriptions();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Safe to access route parameters here
    final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args.containsKey('gymId')) {
      _fetchGymData(args['gymId']);
    }
  }

  Future<void> _fetchActiveSubscriptions() async {
    try {
      final subscriptionService = Provider.of<SubscriptionService>(context, listen: false);
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final fitnessSub = await subscriptionService.getActiveFitnessSubscription(userId);
      final gymSub = await subscriptionService.getActiveGymSubscription(userId);

      setState(() {
        _activeFitnessSubscription = fitnessSub != null
            ? Subscription(
                id: fitnessSub['id'] ?? '',
                name: fitnessSub['plan'] ?? 'Unknown Plan',
                price: 0.0,
                duration: fitnessSub['plan'].toString().contains('YEARLY') ? '1 year' : '1 month',
                status: fitnessSub['status'] == 'active' ? SubscriptionStatus.active : SubscriptionStatus.expired,
                expiryDate: DateTime.parse(fitnessSub['end_date']),
                userId: userId,
                gymId: null,
              )
            : null;
        _activeGymSubscription = gymSub != null
            ? Subscription(
                id: gymSub['id'] ?? '',
                name: gymSub['plan'] ?? 'Unknown Plan',
                price: 0.0,
                duration: gymSub['plan'].toString().contains('YEARLY') ? '1 year' : '1 month',
                status: gymSub['status'] == 'active' ? SubscriptionStatus.active : SubscriptionStatus.expired,
                expiryDate: DateTime.parse(gymSub['end_date']),
                userId: userId,
                gymId: gymSub['gym_id'],
              )
            : null;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error fetching subscriptions: $e')));
    }
  }

  void _purchasePlan(BuildContext context, String plan, {bool isUpgrade = false}) {
    Navigator.pushNamed(
      context,
      '/temp_payment_done',
      arguments: {
        'plan': plan, 
        'gymId': null, 
        'subscriptionType': 'fitness',
        'isUpgrade': isUpgrade,
        'oldSubscriptionId': isUpgrade ? _activeFitnessSubscription?.id : null,
      },
    );
  }

  void _purchaseGymPlan(BuildContext context, String plan, String gymId, double price, {bool isUpgrade = false}) {
    Navigator.pushNamed(
      context,
      '/temp_payment_done',
      arguments: {
        'plan': plan, 
        'gymId': gymId, 
        'subscriptionType': 'gym',
        'isUpgrade': isUpgrade,
        'oldSubscriptionId': isUpgrade ? _activeGymSubscription?.id : null,
        'price': price,
      },
    );
  }

  Future<void> _fetchGymData(String gymId) async {
    try {
      final gymDoc = await FirebaseFirestore.instance.collection('gyms').doc(gymId).get();
      if (gymDoc.exists) {
        setState(() {
          _selectedGym = Gym.fromMap(gymDoc.data()!, gymDoc.id);
          _gymPlans = _selectedGym!.membershipPlans;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error fetching gym data: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Subscription')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose a Subscription Plan',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  if (_activeFitnessSubscription != null && _activeFitnessSubscription!.status == SubscriptionStatus.active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active plan: ${_activeFitnessSubscription!.name} (expires ${_activeFitnessSubscription!.expiryDate.toLocal()}).',
                            style: const TextStyle(fontSize: 16, color: Colors.blue),
                          ),
                          if (!_activeFitnessSubscription!.name.contains('YEARLY'))
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.upgrade, color: Colors.white),
                                label: const Text('Upgrade to Yearly Plan', style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                ),
                                onPressed: () => _purchasePlan(context, 'FITNESS_YEARLY', isUpgrade: true),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ExpansionTile(
                    title: const Text('Fitness Plans'),
                    children: [
                      ListTile(
                        title: const Text('Monthly Fitness Plan'),
                        subtitle: const Text('Access all features - \$9.99/month'),
                        trailing: ElevatedButton(
                          onPressed: _activeFitnessSubscription != null && _activeFitnessSubscription!.status == SubscriptionStatus.active
                              ? (_activeFitnessSubscription!.duration == '1 year'
                                  ? null
                                  : () => _purchasePlan(context, 'FITNESS_MONTHLY'))
                              : () => _purchasePlan(context, 'FITNESS_MONTHLY'),
                          child: const Text('Select'),
                        ),
                      ),
                      ListTile(
                        title: const Text('Yearly Fitness Plan'),
                        subtitle: const Text('Access all features - \$199.99/year (billed yearly)'),
                        trailing: ElevatedButton(
                          onPressed: _activeFitnessSubscription != null && _activeFitnessSubscription!.status == SubscriptionStatus.active
                              ? (_activeFitnessSubscription!.duration == '1 year'
                                  ? null
                                  : () => _purchasePlan(context, 'FITNESS_YEARLY'))
                              : () => _purchasePlan(context, 'FITNESS_YEARLY'),
                          child: const Text('Select'),
                        ),
                      ),
                    ],
                  ),
                  if (_selectedGym != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: ExpansionTile(
                      initiallyExpanded: true,
                      title: Text('${_selectedGym!.name} Plans'),
                      subtitle: const Text('Choose your gym membership'),
                      children: [
                        if (_gymPlans.containsKey('basic'))
                        ListTile(
                          title: const Text('Basic Monthly Plan'),
                          subtitle: Text('Monthly access - \$${_gymPlans['basic']?.toStringAsFixed(2)}/month\nNo trainer assignment'),
                          trailing: ElevatedButton(
                            onPressed: _activeGymSubscription != null && _activeGymSubscription!.status == SubscriptionStatus.active
                                ? null
                                : () => _purchaseGymPlan(context, 'GYM_BASIC_MONTHLY', _selectedGym!.id, _gymPlans['basic']!),
                            child: const Text('Select'),
                          ),
                        ),
                        if (_gymPlans.containsKey('premium'))
                        ListTile(
                          title: const Text('Premium Monthly Plan'),
                          subtitle: Text('Monthly access - \$${_gymPlans['premium']?.toStringAsFixed(2)}/month\nWith trainer assignment'),
                          trailing: ElevatedButton(
                            onPressed: _activeGymSubscription != null && _activeGymSubscription!.status == SubscriptionStatus.active
                                ? null
                                : () => _purchaseGymPlan(context, 'GYM_PREMIUM_MONTHLY', _selectedGym!.id, _gymPlans['premium']!),
                            child: const Text('Select'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_activeGymSubscription != null && _activeGymSubscription!.status == SubscriptionStatus.active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active gym plan: ${_activeGymSubscription!.name} (expires ${_activeGymSubscription!.expiryDate.toLocal()}).',
                            style: const TextStyle(fontSize: 16, color: Colors.blue),
                          ),
                          if (!_activeGymSubscription!.name.contains('YEARLY') && _activeGymSubscription!.gymId != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.upgrade, color: Colors.white),
                                label: const Text('Upgrade to Yearly Gym Plan', style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                ),
                                onPressed: () {
                                  // Fetch the premium plan price for the upgrade
                                  double upgradePrice = 0.0;
                                  if (_selectedGym != null && _gymPlans.containsKey('premium')) {
                                    upgradePrice = _gymPlans['premium'] ?? 0.0;
                                  } else if (_activeGymSubscription?.gymId != null) {
                                    // Need to fetch gym data to get price
                                    _fetchGymData(_activeGymSubscription!.gymId!).then((_) {
                                      if (_gymPlans.containsKey('premium')) {
                                        _purchaseGymPlan(context, 'GYM_YEARLY', _activeGymSubscription!.gymId!, _gymPlans['premium']!, isUpgrade: true);
                                      }
                                    });
                                    return;
                                  }
                                  _purchaseGymPlan(context, 'GYM_YEARLY', _activeGymSubscription!.gymId!, upgradePrice, isUpgrade: true);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ElevatedButton(
                    onPressed: _activeGymSubscription != null && _activeGymSubscription!.status == SubscriptionStatus.active
                        ? null
                        : () => Navigator.pushNamed(context, '/gym_membership_purchase'),
                    child: const Text('Join a Gym'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class TempPaymentDoneScreen extends StatelessWidget {
  const TempPaymentDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final plan = args['plan'] as String;
    final gymId = args['gymId'] as String?;
    final subscriptionType = args['subscriptionType'] as String;
    final isUpgrade = args['isUpgrade'] as bool? ?? false;
    final oldSubscriptionId = args['oldSubscriptionId'] as String?;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Confirmation')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 100),
            const SizedBox(height: 20),
            Text(
              isUpgrade 
                ? 'Upgrade to $plan Successful!' 
                : 'Payment Successful for $plan!',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (isUpgrade)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Your previous subscription will be replaced with this yearly plan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _confirmPayment(
                context, 
                plan, 
                gymId, 
                subscriptionType, 
                isUpgrade: isUpgrade,
                oldSubscriptionId: oldSubscriptionId,
              ),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmPayment(
    BuildContext context,
    String plan,
    String? gymId,
    String subscriptionType, {
    bool isUpgrade = false,
    String? oldSubscriptionId,
    double? price,
  }) async {
    final subscriptionService = Provider.of<SubscriptionService>(
      context,
      listen: false,
    );
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not logged in')));
      return;
    }

    try {
      if (subscriptionType == 'fitness') {
        if (isUpgrade && oldSubscriptionId != null) {
          // Cancel the old subscription and create a new yearly one
          await subscriptionService.cancelSubscription(oldSubscriptionId);
          await subscriptionService.createFitnessSubscription(userId, plan);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Successfully upgraded to yearly plan!')),
          );
        } else {
          await subscriptionService.createFitnessSubscription(userId, plan);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Subscription purchased successfully!')),
          );
        }
      } else if (subscriptionType == 'gym' && gymId != null) {
        if (isUpgrade && oldSubscriptionId != null) {
          // Cancel the old subscription and create a new yearly one
          await subscriptionService.cancelSubscription(oldSubscriptionId);
          await subscriptionService.createGymSubscription(userId, plan, gymId);
          
          await subscriptionService.assignTrainerToMember(userId, gymId);
          
          // Update gym's revenue if price is provided
          if (price != null) {
            await _updateGymRevenue(gymId, price);
            
            // Send notification after successful upgrade
            final userService = Provider.of<UserService>(context, listen: false);
            final notificationService = Provider.of<NotificationService>(context, listen: false);
            final user = await userService.getUserById(userId);
            if (user != null) {
              await notificationService.notifyMembershipPurchased(
                memberId: userId,
                memberName: user.name,
                planName: 'Yearly ' + plan,
                amount: price,
                gymId: gymId,
              );
            }
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Successfully upgraded to yearly gym plan!')),
          );
        } else {
          // Regular purchase (not an upgrade)
          await subscriptionService.createGymSubscription(userId, plan, gymId);
          
          // Assign trainer if premium plan or yearly plan
          if (plan.toUpperCase().contains('PREMIUM') || plan.toUpperCase().contains('YEARLY')) {
            await subscriptionService.assignTrainerToMember(userId, gymId);
          }
          
          // Update gym's revenue if price is provided
          if (price != null) {
            await _updateGymRevenue(gymId, price);
            
            // Send notification for new gym membership purchase
            final userService = Provider.of<UserService>(context, listen: false);
            final notificationService = Provider.of<NotificationService>(context, listen: false);
            final user = await userService.getUserById(userId);
            if (user != null) {
              await notificationService.notifyMembershipPurchased(
                memberId: userId,
                memberName: user.name,
                planName: plan,
                amount: price,
                gymId: gymId,
              );
            }
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gym subscription purchased successfully!')),
          );
        }
      }
      
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/member_home',
        (route) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _updateGymRevenue(String gymId, double amount) async {
    try {
      // Get current gym data
      final gymDoc = await FirebaseFirestore.instance.collection('gyms').doc(gymId).get();
      if (!gymDoc.exists) return;
      
      // Update the total revenue
      final gymData = gymDoc.data()!;
      Map<String, dynamic> financials = gymData['financials'] ?? {'total_revenue': 0.0, 'pending_payments': 0.0};
      double currentRevenue = financials['total_revenue'] ?? 0.0;
      
      // Update financials with new revenue
      await FirebaseFirestore.instance.collection('gyms').doc(gymId).update({
        'financials': {
          'total_revenue': currentRevenue + amount,
          'pending_payments': financials['pending_payments'] ?? 0.0,
        }
      });
      
      // Add to memberships collection for reporting
      await FirebaseFirestore.instance.collection('memberships').add({
        'gym_id': gymId,
        'user_id': FirebaseAuth.instance.currentUser?.uid,
        'plan': amount == (gymData['membership_plans']['premium'] ?? 0.0) ? 'Premium' : 'Basic',
        'amount': amount,
        'purchase_date': Timestamp.now(),
        'status': 'active'
      });
      
      // Notifications are now handled in the _confirmPayment method
    
      
    } catch (e) {
    }
  }
}