import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

// Implements UC-14: Equipment Reservation
// Allows members to reserve gym equipment
class EquipmentReservationScreen extends StatelessWidget {
  const EquipmentReservationScreen({super.key});

  // Mock equipment
  static const List<Map<String, dynamic>> equipment = [
    {'id': 1, 'name': 'Treadmill', 'available': '2025-05-07 10:00 AM'},
    {'id': 2, 'name': 'Weight Bench', 'available': '2025-05-07 11:00 AM'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipment Reservation')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: equipment.length,
                itemBuilder: (context, index) {
                  final item = equipment[index];
                  return Card(
                    child: ListTile(
                      title: Text(item['name']),
                      subtitle: Text('Available: ${item['available']}'),
                      trailing: CustomButton(
                        text: 'Reserve',
                        onPressed: () {
                          // Simulate reservation
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Reserved ${item['name']}')),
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
