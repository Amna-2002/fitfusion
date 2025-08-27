import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitfusion/models/subscription.dart';
import 'package:flutter/material.dart';

class MemberPlanSupervisionScreen extends StatelessWidget {
  final String memberId;
  final String memberName;

  const MemberPlanSupervisionScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Supervise $memberName')),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('subscriptions')
                .doc(memberId)
                .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final subscription = Subscription.fromJson(
            snapshot.data!.data() as Map<String, dynamic>,
          );
          return ListView(
            children: [
              ListTile(title: Text('Plan: ${subscription.name}')),
              ListTile(title: Text('Status: ${subscription.status}')),
              ElevatedButton(
                onPressed:
                    () => Navigator.pushNamed(
                      context,
                      '/workout_plan_customization',
                      arguments: {'memberId': memberId},
                    ),
                child: const Text('Customize Workout'),
              ),
            ],
          );
        },
      ),
    );
  }
}
