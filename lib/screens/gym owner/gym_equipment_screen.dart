import 'package:flutter/material.dart';

class GymEquipmentScreen extends StatelessWidget {
  const GymEquipmentScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipment')),
      body: const Center(child: Text('Equipment Management')),
    );
  }
}
