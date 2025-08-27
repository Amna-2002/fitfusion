import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/utils/themes/app_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ClientProgressGraphScreen extends StatefulWidget {
  const ClientProgressGraphScreen({super.key});

  @override
  _ClientProgressGraphScreenState createState() =>
      _ClientProgressGraphScreenState();
}

class _ClientProgressGraphScreenState extends State<ClientProgressGraphScreen> {
  List<Map<String, dynamic>> _progressData = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProgressData();
  }

  Future<void> _fetchProgressData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final trainerId = FirebaseAuth.instance.currentUser?.uid;
      if (trainerId == null) throw Exception('User not logged in');

      final memberDocs =
          await FirebaseFirestore.instance
              .collection('users')
              .where('trainer_id', isEqualTo: trainerId)
              .get();

      List<Map<String, dynamic>> data = [];
      for (var member in memberDocs.docs) {
        final progressSnapshot =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(member.id)
                .collection('progress_logs')
                .orderBy('date', descending: false)
                .get();

        data.addAll(
          progressSnapshot.docs.map((doc) {
            final log = doc.data();
            return {
              'client': member.data()['name'] ?? 'Unknown',
              'weight': (log['weight'] as num?)?.toDouble() ?? 0.0,
              'date': (log['date'] as Timestamp).toDate(),
            };
          }).toList(),
        );
      }

      setState(() {
        _progressData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error fetching data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress Graph')),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: AppTheme.errorColor),
                ),
              )
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Client Weight Progress',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child:
                          _progressData.isEmpty
                              ? const Center(
                                child: Text('No progress data available'),
                              )
                              : LineChart(
                                LineChartData(
                                  gridData: const FlGridData(show: true),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 40,
                                        getTitlesWidget: (value, meta) {
                                          return Text(
                                            '${value.toInt()} kg',
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                          );
                                        },
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 30,
                                        getTitlesWidget: (value, meta) {
                                          final date =
                                              _progressData[value
                                                      .toInt()]['date']
                                                  as DateTime;
                                          return SideTitleWidget(
                                            axisSide: meta.axisSide,
                                            child: Text(
                                              DateFormat('MM-dd').format(date),
                                              style:
                                                  Theme.of(
                                                    context,
                                                  ).textTheme.bodySmall,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    topTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: true),
                                  minX: 0,
                                  maxX: (_progressData.length - 1).toDouble(),
                                  minY:
                                      _progressData
                                          .map((e) => e['weight'] as double)
                                          .reduce((a, b) => a < b ? a : b) -
                                      5,
                                  maxY:
                                      _progressData
                                          .map((e) => e['weight'] as double)
                                          .reduce((a, b) => a > b ? a : b) +
                                      5,
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: List.generate(
                                        _progressData.length,
                                        (index) => FlSpot(
                                          index.toDouble(),
                                          _progressData[index]['weight']
                                              as double,
                                        ),
                                      ),
                                      isCurved: true,
                                      color: AppTheme.primaryColor,
                                      dotData: const FlDotData(show: true),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: AppTheme.primaryColor
                                            .withOpacity(0.1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                    ),
                  ],
                ),
              ),
    );
  }
}
