import 'package:fitfusion/screens/gym%20owner/models/gym_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GymFinancesScreen extends StatefulWidget {
  final String? gymId;

  const GymFinancesScreen({Key? key, this.gymId}) : super(key: key);

  @override
  _GymFinancesScreenState createState() => _GymFinancesScreenState();
}

class _GymFinancesScreenState extends State<GymFinancesScreen> {
  Gym? _gym;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.gymId != null) _fetchGymDetails();
  }

  Future<void> _fetchGymDetails() async {
    try {
      final gymDoc =
          await FirebaseFirestore.instance
              .collection('gyms')
              .doc(widget.gymId)
              .get();
      if (!gymDoc.exists) {
        setState(() {
          _errorMessage = 'Gym not found';
          _isLoading = false;
        });
        return;
      }
      setState(() {
        _gym = Gym.fromMap(gymDoc.data()!, gymDoc.id);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load finances: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finances')),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red),
                ),
              )
              : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Financial Overview',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Card(
                      child: ListTile(
                        title: const Text('Total Revenue'),
                        trailing: Text(
                          '\$${_gym?.financials?['total_revenue']?.toStringAsFixed(2) ?? '0.00'}',
                        ),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        title: const Text('Pending Payments'),
                        trailing: Text(
                          '\$${_gym?.financials?['pending_payments']?.toStringAsFixed(2) ?? '0.00'}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
