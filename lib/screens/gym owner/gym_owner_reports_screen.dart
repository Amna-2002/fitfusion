import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class GymOwnerReportsScreen extends StatefulWidget {
  const GymOwnerReportsScreen({super.key});

  @override
  State<GymOwnerReportsScreen> createState() => _GymOwnerReportsScreenState();
}

class _GymOwnerReportsScreenState extends State<GymOwnerReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _gymId;
  bool _isLoading = true;
  List<Map<String, dynamic>> _memberships = [];
  Map<String, dynamic> _financials = {
    'total_revenue': 0.0,
    'pending_payments': 0.0,
  };
  int _basicCount = 0;
  int _premiumCount = 0;
  Map<String, double> _monthlyRevenue = {};
  double _basicPlanPrice = 0.0;
  double _premiumPlanPrice = 0.0;
  double _calculatedRevenue = 0.0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args.containsKey('gymId')) {
        _gymId = args['gymId'];
        _fetchReportsData();
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Add these methods to your _GymOwnerReportsScreenState class

  List<Map<String, dynamic>> _getSortedMemberships() {
    return _memberships..sort((a, b) {
      DateTime? dateA = _getDateTimeFromMembership(a);
      DateTime? dateB = _getDateTimeFromMembership(b);

      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA); // Newest first
    });
  }

  DateTime? _getDateTimeFromMembership(Map<String, dynamic> membership) {
    if (membership.containsKey('purchase_date')) {
      final purchaseDateValue = membership['purchase_date'];
      if (purchaseDateValue is Timestamp) {
        return purchaseDateValue.toDate();
      } else if (purchaseDateValue is String) {
        try {
          return DateTime.parse(purchaseDateValue);
        } catch (e) {
          return null;
        }
      }
    } else if (membership.containsKey('start_date')) {
      final startDateValue = membership['start_date'];
      if (startDateValue is Timestamp) {
        return startDateValue.toDate();
      } else if (startDateValue is String) {
        try {
          return DateTime.parse(startDateValue);
        } catch (e) {
          return null;
        }
      }
    }
    return null;
  }

  String _formatMembershipDate(Map<String, dynamic> membership) {
    final date = _getDateTimeFromMembership(membership);
    if (date != null) {
      return DateFormat('MMM dd, yyyy - hh:mm a').format(date);
    }
    return 'Date not available';
  }

  Future<void> _fetchReportsData() async {
    if (_gymId == null) return;

    try {
      // Fetch gym data to get membership plan prices and financials
      final gymDoc =
          await FirebaseFirestore.instance.collection('gyms').doc(_gymId).get();
      if (gymDoc.exists) {
        final gym = gymDoc.data()!;
        // Get membership plan prices
        double basicPrice = 0.0;
        double premiumPrice = 0.0;

        if (gym.containsKey('membership_plans')) {
          final membershipPlans =
              gym['membership_plans'] as Map<String, dynamic>;
          basicPrice =
              membershipPlans['basic'] != null
                  ? (membershipPlans['basic'] as num).toDouble()
                  : 0.0;
          premiumPrice =
              membershipPlans['premium'] != null
                  ? (membershipPlans['premium'] as num).toDouble()
                  : 0.0;
        }

        setState(() {
          _financials = Map<String, dynamic>.from(
            gym['financials'] ??
                {'total_revenue': 0.0, 'pending_payments': 0.0},
          );
          _basicPlanPrice = basicPrice;
          _premiumPlanPrice = premiumPrice;
        });
      }

      // Fetch memberships data
      final membershipsSnapshot =
          await FirebaseFirestore.instance
              .collection('memberships')
              .where('gym_id', isEqualTo: _gymId)
              .get();

      // Also fetch from gym_subscriptions (older format)
      final subscriptionsSnapshot =
          await FirebaseFirestore.instance
              .collection('gym_subscriptions')
              .where('gym_id', isEqualTo: _gymId)
              .get();

      // Process all membership data
      final List<Map<String, dynamic>> memberships = [];
      int basicCount = 0;
      int premiumCount = 0;
      Map<String, double> monthlyRevenue = {};
      double calculatedRevenue = 0.0;
      List<String> trackedUserIds = [];

      // Process gym_subscriptions collection first (to match the home screen)
      // In _fetchReportsData() method, update the plan categorization part:

      // Process gym_subscriptions collection first (to match the home screen)
      for (var doc in subscriptionsSnapshot.docs) {
        final data = doc.data();
        final userId = data['user_id']?.toString() ?? '';
        final status = data['status']?.toString() ?? 'active';

        // Skip inactive subscriptions
        if (status != 'active') continue;
        // Skip if we've already counted this user
        if (userId.isNotEmpty && trackedUserIds.contains(userId)) continue;

        if (userId.isNotEmpty) {
          trackedUserIds.add(userId);
        }

        memberships.add({'id': doc.id, ...data});

        // Count by plan type and calculate revenue - UPDATED TO MATCH HOME SCREEN
        final planString = data['plan'].toString().toUpperCase();

        // Categorize plans based on their names (same as in home screen)
        if (planString.contains('BASIC') ||
            planString.contains('GYM_MONTHLY') ||
            (planString.contains('YEARLY') && planString.contains('BASIC'))) {
          basicCount++;
          calculatedRevenue += _basicPlanPrice;
        } else if (planString.contains('PREMIUM') ||
            (planString.contains('YEARLY') && !planString.contains('BASIC'))) {
          premiumCount++;
          calculatedRevenue += _premiumPlanPrice;
        }
      }

      // Process memberships collection
      for (var doc in membershipsSnapshot.docs) {
        final data = doc.data();
        final userId = data['user_id']?.toString() ?? '';
        final status = data['status']?.toString() ?? 'active';

        // Skip inactive subscriptions
        if (status != 'active') continue;
        // Skip if we've already counted this user
        if (userId.isNotEmpty && trackedUserIds.contains(userId)) continue;

        if (userId.isNotEmpty) {
          trackedUserIds.add(userId);
        }

        memberships.add({'id': doc.id, ...data});

        // Aggregate revenue by month
        if (data.containsKey('purchase_date')) {
          final purchaseDateValue = data['purchase_date'];
          if (purchaseDateValue is Timestamp) {
            final purchaseDate = purchaseDateValue.toDate();
            final monthYear = DateFormat('MMM yyyy').format(purchaseDate);
            double amount = 0.0;

            // Use recorded amount if available, otherwise use plan price
            if (data.containsKey('amount')) {
              amount = (data['amount'] as num).toDouble();
            } else {
              amount =
                  data['plan'] == 'Basic' ? _basicPlanPrice : _premiumPlanPrice;
            }

            if (monthlyRevenue.containsKey(monthYear)) {
              monthlyRevenue[monthYear] =
                  (monthlyRevenue[monthYear] ?? 0.0) + amount;
            } else {
              monthlyRevenue[monthYear] = amount;
            }
          }
        }

        // Count by plan type and calculate revenue
        if (data.containsKey('amount')) {
          calculatedRevenue += (data['amount'] as num).toDouble();
        }

        if (data['plan'] == 'Basic') {
          basicCount++;
          if (!data.containsKey('amount')) {
            calculatedRevenue += _basicPlanPrice;
          }
        } else if (data['plan'] == 'Premium') {
          premiumCount++;
          if (!data.containsKey('amount')) {
            calculatedRevenue += _premiumPlanPrice;
          }
        }
      }

      // Update the gym's financials with the calculated revenue
      try {
        await FirebaseFirestore.instance.collection('gyms').doc(_gymId).update({
          'financials.total_revenue': calculatedRevenue,
        });
      } catch (e) {
      }

      setState(() {
        _memberships = memberships;
        _basicCount = basicCount;
        _premiumCount = premiumCount;
        _monthlyRevenue = monthlyRevenue;
        _calculatedRevenue = calculatedRevenue;
        _financials['total_revenue'] =
            calculatedRevenue; // Update to show current calculated value
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading reports: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gym Reports'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Revenue'),
            Tab(text: 'Memberships'),
          ],
        ),
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildRevenueTab(),
                  _buildMembershipsTab(),
                ],
              ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCards(),
          const SizedBox(height: 24),
          const Text(
            'Membership Distribution',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Container(
            height: 250,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child:
                _basicCount == 0 && _premiumCount == 0
                    ? const Center(child: Text('No membership data available'))
                    : PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value: _basicCount.toDouble(),
                            title: '$_basicCount\nBasic',
                            color: Colors.blue,
                            radius: 100,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PieChartSectionData(
                            value: _premiumCount.toDouble(),
                            title: '$_premiumCount\nPremium',
                            color: Colors.purple,
                            radius: 100,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Total Revenue',
                '\$${(_financials['total_revenue'] as num? ?? 0.0).toStringAsFixed(2)}',
                Icons.attach_money,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                'Calculated Revenue',
                '\$${_calculatedRevenue.toStringAsFixed(2)}',
                Icons.calculate,
                Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Basic Members',
                '$_basicCount (\$${_basicPlanPrice.toStringAsFixed(2)})',
                Icons.people,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                'Premium Members',
                '$_premiumCount (\$${_premiumPlanPrice.toStringAsFixed(2)})',
                Icons.people_outlined,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color),
              ),
              const Spacer(),
              Icon(Icons.more_vert, color: Colors.grey[400]),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildRevenueTab() {
    final sortedMonths =
        _monthlyRevenue.keys.toList()..sort((a, b) {
          // Parse the month and year
          final dateFormatA = DateFormat('MMM yyyy').parse(a);
          final dateFormatB = DateFormat('MMM yyyy').parse(b);
          return dateFormatA.compareTo(dateFormatB);
        });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Monthly Revenue',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                sortedMonths.isEmpty
                    ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Text('No revenue data available'),
                      ),
                    )
                    : Container(
                      height: 300,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY:
                              _monthlyRevenue.values.isEmpty
                                  ? 1000
                                  : (_monthlyRevenue.values.reduce(
                                        (a, b) => a > b ? a : b,
                                      ) *
                                      1.2),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              tooltipBgColor: Colors.blueGrey,
                              getTooltipItem: (
                                group,
                                groupIndex,
                                rod,
                                rodIndex,
                              ) {
                                return BarTooltipItem(
                                  '\$${rod.toY.toStringAsFixed(2)}',
                                  const TextStyle(color: Colors.white),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  if (value < 0 ||
                                      value >= sortedMonths.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      sortedMonths[value.toInt()],
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  );
                                },
                                reservedSize: 40,
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    '\$${value.toInt()}',
                                    style: const TextStyle(fontSize: 10),
                                  );
                                },
                              ),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(sortedMonths.length, (
                            index,
                          ) {
                            final month = sortedMonths[index];
                            final value = _monthlyRevenue[month] ?? 0;
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: value,
                                  color: Colors.blue,
                                  width: 20,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(6),
                                    topRight: Radius.circular(6),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipsTab() {
    final sortedMemberships = _getSortedMemberships();

    return sortedMemberships.isEmpty
        ? const Center(child: Text('No membership data available'))
        : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedMemberships.length,
          itemBuilder: (context, index) {
            final membership = sortedMemberships[index];

            // Determine amount based on plan if not directly stored
            num amount = 0;
            if (membership.containsKey('amount')) {
              amount = membership['amount'] as num;
            } else {
              final planString = membership['plan']?.toString() ?? '';
              if (planString.contains('BASIC') || planString == 'Basic') {
                amount = _basicPlanPrice;
              } else if (planString.contains('PREMIUM') ||
                  planString == 'Premium' ||
                  planString.contains('YEARLY')) {
                amount = _premiumPlanPrice;
              }
            }

            // Determine plan name - categorize consistently with home screen
            String planName = 'Unknown Plan';
            if (membership.containsKey('plan')) {
              final plan = membership['plan']?.toString().toUpperCase() ?? '';
              if (plan.contains('BASIC') ||
                  plan.contains('GYM_MONTHLY') ||
                  (plan.contains('YEARLY') && plan.contains('BASIC'))) {
                planName = 'Basic Plan';
              } else if (plan.contains('PREMIUM') ||
                  (plan.contains('YEARLY') && !plan.contains('BASIC'))) {
                planName = 'Premium Plan';
              } else {
                planName = plan;
              }
            }

            // Determine if premium - consistent with home screen
            bool isPremium = false;
            if (membership.containsKey('plan')) {
              final plan = membership['plan']?.toString().toUpperCase() ?? '';
              isPremium =
                  plan.contains('PREMIUM') ||
                  (plan.contains('YEARLY') && !plan.contains('BASIC'));
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor:
                      isPremium
                          ? Colors.purple.withOpacity(0.2)
                          : Colors.blue.withOpacity(0.2),
                  child: Icon(
                    Icons.fitness_center,
                    color: isPremium ? Colors.purple : Colors.blue,
                  ),
                ),
                title: Text(
                  planName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('Purchase Date: ${_formatMembershipDate(membership)}'),
                    const SizedBox(height: 4),
                    Text('Amount: \$${amount.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    Text(
                      'User ID: ${membership['user_id']?.toString().substring(0, 8) ?? 'Unknown'}...',
                    ),
                  ],
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            );
          },
        );
  }
}
