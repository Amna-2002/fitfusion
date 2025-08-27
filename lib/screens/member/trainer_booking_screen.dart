import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-15: Trainer Booking
// Allows members to book sessions with available trainers
class TrainerBookingScreen extends StatelessWidget {
  const TrainerBookingScreen({super.key});

  // Mock trainers
  static const List<Map<String, dynamic>> trainers = [
    {'id': 1, 'name': 'Alice Johnson', 'availability': '2025-05-07 10:00 AM'},
    {'id': 2, 'name': 'Bob Smith', 'availability': '2025-05-07 11:00 AM'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trainer Booking')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: trainers.length,
                itemBuilder: (context, index) {
                  final trainer = trainers[index];
                  return Card(
                    child: ListTile(
                      title: Text(trainer['name']),
                      subtitle: Text('Available: ${trainer['availability']}'),
                      trailing: CustomButton(
                        text: 'Book',
                        onPressed: () {
                          // Simulate booking trainer
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Booked session with ${trainer['name']}',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            CustomButton(
              text: 'Back',
              onPressed: () => Navigator.pushNamed(context, '/member_home'),
            ),
          ],
        ),
      ),
    );
  }
}
