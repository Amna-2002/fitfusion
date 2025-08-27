import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/progress_service.dart';

// Implements UC-11: Progress Tracking
// Allows members to view their fitness progress via charts and logs
class ProgressTrackingScreen extends StatefulWidget {
  const ProgressTrackingScreen({super.key});

  @override
  _ProgressTrackingScreenState createState() => _ProgressTrackingScreenState();
}

class _ProgressTrackingScreenState extends State<ProgressTrackingScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _progressRecords = [];
  String _selectedMetric = 'weight';
  final List<String> _availableMetrics = ['weight', 'body_fat', 'muscle_mass', 'workout_duration'];
  
  final _weightController = TextEditingController();
  final _bodyFatController = TextEditingController();
  final _muscleMassController = TextEditingController();
  final _workoutDurationController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _fetchProgressData();
  }
  
  @override
  void dispose() {
    _weightController.dispose();
    _bodyFatController.dispose();
    _muscleMassController.dispose();
    _workoutDurationController.dispose();
    super.dispose();
  }
  
  Future<void> _fetchProgressData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final progressService = Provider.of<ProgressService>(context, listen: false);
      final records = await progressService.getUserProgressRecords();
      
      setState(() {
        _progressRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching progress data: $e')),
      );
    }
  }
  
  void _showAddProgressDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Add Progress Record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _weightController,
                  decoration: const InputDecoration(labelText: 'Weight (kg)'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: _bodyFatController,
                  decoration: const InputDecoration(labelText: 'Body Fat (%)'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: _muscleMassController,
                  decoration: const InputDecoration(labelText: 'Muscle Mass (kg)'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: _workoutDurationController,
                  decoration: const InputDecoration(labelText: 'Workout Duration (minutes)'),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => _saveProgressRecord(),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
  
  Future<void> _saveProgressRecord() async {
    try {
      final progressService = Provider.of<ProgressService>(context, listen: false);
      
      final progressData = {
        'weight': _weightController.text.isNotEmpty ? double.parse(_weightController.text) : null,
        'body_fat': _bodyFatController.text.isNotEmpty ? double.parse(_bodyFatController.text) : null,
        'muscle_mass': _muscleMassController.text.isNotEmpty ? double.parse(_muscleMassController.text) : null,
        'workout_duration': _workoutDurationController.text.isNotEmpty ? int.parse(_workoutDurationController.text) : null,
      };
      
      // Remove null values
      progressData.removeWhere((key, value) => value == null);
      
      if (progressData.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter at least one progress metric')),
        );
        return;
      }
      
      await progressService.addProgressRecord(progressData);
      
      // Clear text fields
      _weightController.clear();
      _bodyFatController.clear();
      _muscleMassController.clear();
      _workoutDurationController.clear();
      
      Navigator.of(context).pop(); // Close dialog
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress record saved successfully')),
      );
      
      // Refresh data
      _fetchProgressData();
    } catch (e) {
      Navigator.of(context).pop(); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving progress record: $e')),
      );
    }
  }
  
  List<FlSpot> _getChartData() {
    // Filter records that have the selected metric
    final filteredRecords = _progressRecords
        .where((record) => record.containsKey(_selectedMetric))
        .toList();
    
    // Sort by timestamp
    filteredRecords.sort((a, b) => 
        DateTime.parse(a['timestamp']).compareTo(DateTime.parse(b['timestamp'])));
    
    // Convert to FlSpot for the chart
    return filteredRecords.asMap().entries.map((entry) {
      final index = entry.key.toDouble();
      final value = entry.value[_selectedMetric] as num;
      return FlSpot(index, value.toDouble());
    }).toList();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress Tracking')),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProgressDialog,
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Metric selector
                  DropdownButton<String>(
                    value: _selectedMetric,
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedMetric = newValue;
                        });
                      }
                    },
                    items: _availableMetrics.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value.replaceAll('_', ' ').toUpperCase()),
                      );
                    }).toList(),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Progress chart
                  if (_progressRecords.isNotEmpty) ...[                  
                    const Text('Progress Chart', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Container(
                      height: 200,
                      padding: const EdgeInsets.all(8.0),
                      child: LineChart(
                        LineChartData(
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: true),
                          lineBarsData: [
                            LineChartBarData(
                              spots: _getChartData(),
                              isCurved: true,
                              color: Theme.of(context).primaryColor,
                              barWidth: 3,
                              belowBarData: BarAreaData(show: true, color: Theme.of(context).primaryColor.withOpacity(0.2)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[                  
                    Center(
                      child: Text(
                        'No ${_selectedMetric.replaceAll('_', ' ')} data available',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                  
                  // Progress logs
                  const Text('Progress Logs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Expanded(
                    child: _progressRecords.isEmpty
                        ? const Center(child: Text('No progress records found'))
                        : ListView.builder(
                            itemCount: _progressRecords.length,
                            itemBuilder: (context, index) {
                              final record = _progressRecords[index];
                              final date = DateFormat('yyyy-MM-dd').format(
                                DateTime.parse(record['timestamp']),
                              );
                              
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Date: $date',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 8),
                                      if (record.containsKey('weight'))
                                        Text('Weight: ${record['weight']} kg'),
                                      if (record.containsKey('body_fat'))
                                        Text('Body Fat: ${record['body_fat']}%'),
                                      if (record.containsKey('muscle_mass'))
                                        Text('Muscle Mass: ${record['muscle_mass']} kg'),
                                      if (record.containsKey('workout_duration'))
                                        Text('Workout Duration: ${record['workout_duration']} minutes'),
                                    ],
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
}
