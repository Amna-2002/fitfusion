import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fitfusion/models/subscription.dart';
import 'package:fitfusion/services/subscription_service.dart';
import 'package:fitfusion/widgets/custom_button.dart';
import 'package:provider/provider.dart';

// Implements UC-7: Subscription Management
// Allows members to view, renew, or cancel their subscriptions
class SubscriptionManagementScreen extends StatefulWidget {
  const SubscriptionManagementScreen({super.key});

  @override
  _SubscriptionManagementScreenState createState() =>
      _SubscriptionManagementScreenState();
}

class _SubscriptionManagementScreenState
    extends State<SubscriptionManagementScreen> {
  List<Subscription> _subscriptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSubscriptions();
  }

  Future<void> _fetchSubscriptions() async {
    try {
      final subscriptionService = Provider.of<SubscriptionService>(
        context,
        listen: false,
      );
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      // Fetch both fitness and gym subscriptions
      final fitnessQuery = await subscriptionService
          .getActiveFitnessSubscription(userId);
      final gymQuery = await subscriptionService.getActiveGymSubscription(
        userId,
      );

      final List<Map<String, dynamic>> rawSubscriptions = [];
      if (fitnessQuery != null) rawSubscriptions.add(fitnessQuery);
      if (gymQuery != null) rawSubscriptions.add(gymQuery);

      setState(() {
        _subscriptions =
            rawSubscriptions
                .map(
                  (data) => Subscription(
                    id: data['id'] ?? '',
                    name: data['plan'] ?? 'Unknown Plan',
                    price: 0.0, // Placeholder, adjust if price is stored
                    duration:
                        data['plan'].toString().contains('YEARLY')
                            ? '1 year'
                            : '1 month',
                    status:
                        data['status'] == 'active'
                            ? SubscriptionStatus.active
                            : SubscriptionStatus.expired,
                    expiryDate: DateTime.parse(data['end_date']),
                    userId: userId,
                    gymId: data['gym_id'], // Add gym ID for gym subscriptions
                  ),
                )
                .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching subscriptions: $e')),
      );
    }
  }

  // Cancel a subscription
  Future<void> _cancelSubscription(Subscription subscription) async {
    try {
      if (subscription.id.isEmpty) {
        throw Exception('Cannot cancel: Subscription ID is missing');
      }

      final subscriptionService = Provider.of<SubscriptionService>(
        context,
        listen: false,
      );

      // Show confirmation dialog
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel Subscription'),
          content: Text('Are you sure you want to cancel ${subscription.name}? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Yes'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        // Cancel the subscription
        await subscriptionService.cancelSubscription(subscription.id);

        // Close loading dialog
        Navigator.of(context).pop();

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${subscription.name} successfully cancelled'),
            backgroundColor: Colors.green,
          ),
        );

        // Refresh subscriptions
        _fetchSubscriptions();
        Navigator.pushNamed(context, '/member_home');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cancelling subscription: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Management')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Expanded(
                    child: _subscriptions.isEmpty
                        ? const Center(
                            child: Text(
                              'No active subscriptions found',
                              style: TextStyle(fontSize: 16),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _subscriptions.length,
                            itemBuilder: (context, index) {
                              final subscription = _subscriptions[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                elevation: 2,
                                child: ListTile(
                                  title: Text(
                                    subscription.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Status: ${subscription.status.toString().split('.').last} | Expires: ${subscription.expiryDate.toLocal().toString().split(' ')[0]}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (subscription.status ==
                                          SubscriptionStatus.active)
                                        CustomButton(
                                          text: 'Cancel',
                                          onPressed: () => _cancelSubscription(
                                              subscription),
                                          backgroundColor: Colors.red.shade600,
                                          textColor: Colors.white,
                                        ),
                                      if (subscription.status ==
                                          SubscriptionStatus.expired)
                                        CustomButton(
                                          text: 'Renew',
                                          onPressed: () {
                                            Navigator.pushNamed(
                                              context,
                                              '/subscription_purchase',
                                              arguments: subscription,
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: 'Back to Home',
                    onPressed: () =>
                        Navigator.pushNamed(context, '/member_home'),
                    backgroundColor: Theme.of(context).primaryColor,
                    textColor: Colors.white,
                  ),
                ],
              ),
            ),
    );
  }
}