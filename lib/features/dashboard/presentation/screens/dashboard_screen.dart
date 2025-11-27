import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/dashboard_provider.dart';

// IMPORT SETTINGS SCREEN
import '../../../settings/presentation/screens/settings_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      // APP BAR WITH SETTINGS BUTTON
      appBar: AppBar(
        title: const Text('Business Overview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Settings & Backup",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==================================================
              // 1. ACTUAL CASH
              // ==================================================
              _buildSummaryCard(
                  'Actual Cash on Hand', summary.cashOnHand, Colors.teal,
                  isBig: true, icon: Icons.account_balance_wallet),
              const SizedBox(height: 16),

              // ==================================================
              // 2. INCOME vs EXPENSE
              // ==================================================
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                        'Total Sales', summary.totalIncome, Colors.green,
                        icon: Icons.arrow_upward),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard(
                        'Total Expenses', summary.totalExpense, Colors.red,
                        icon: Icons.arrow_downward),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ==================================================
              // 3. FUND SOURCES
              // ==================================================
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard('My Capital (Savings)',
                        summary.totalEquity, Colors.blue[700]!,
                        icon: Icons.savings),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard('Total Loans (Utang)',
                        summary.totalDebt, Colors.orange[800]!,
                        icon: Icons.credit_card),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ==================================================
              // 4. PERFORMANCE
              // ==================================================
              _buildSummaryCard(
                  'Net Profit (Tubò)',
                  summary.netProfit,
                  summary.netProfit >= 0
                      ? Colors.green[700]!
                      : Colors.red[700]!,
                  icon: Icons.trending_up),

              const SizedBox(height: 30),

              // ==================================================
              // 5. UNIFIED CHART
              // ==================================================
              const Text("Overall Money Flow Breakdown",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text(
                "Sales (Green) vs Expenses Categories",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 20),

              _buildUnifiedChart(summary),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnifiedChart(DashboardSummary summary) {
    final Map<String, double> unifiedData = {};

    summary.incomeBreakdown
        .forEach((key, value) => unifiedData["(IN) $key"] = value);
    summary.expenseBreakdown
        .forEach((key, value) => unifiedData["(OUT) $key"] = value);

    if (unifiedData.isEmpty || unifiedData.values.every((e) => e == 0)) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        color: Colors.grey[100],
        child: const Text("No transactions yet to show chart."),
      );
    }

    Color getColor(String key) {
      final lowerKey = key.toLowerCase();
      if (lowerKey.contains("(in)")) return Colors.green;
      if (lowerKey.contains("bills")) return Colors.redAccent;
      if (lowerKey.contains("construction")) return Colors.orange;
      if (lowerKey.contains("inventory")) return Colors.blue;
      if (lowerKey.contains("others")) return Colors.purple;
      return Colors.grey;
    }

    final totalVolume = unifiedData.values.reduce((a, b) => a + b);

    final List<PieChartSectionData> sections = unifiedData.entries
        .map((entry) {
          final percent = (entry.value / totalVolume) * 100;
          final color = getColor(entry.key);

          if (entry.value <= 0) return null;

          return PieChartSectionData(
            color: color,
            value: entry.value,
            title: '${percent.toStringAsFixed(0)}%',
            radius: 60,
            titleStyle: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
          );
        })
        .whereType<PieChartSectionData>()
        .toList();

    final legendItems = unifiedData.entries.map((entry) {
      if (entry.value <= 0) return const SizedBox.shrink();

      String label = entry.key
          .replaceAll('(IN) ', '')
          .replaceAll('(OUT) ', '')
          .toUpperCase();

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 12, height: 12, color: getColor(entry.key)),
            const SizedBox(width: 6),
            Text(
              "$label: ₱${entry.value.toStringAsFixed(0)}",
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: sections,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          children: legendItems,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color color,
      {bool isBig = false, IconData? icon}) {
    return Card(
      elevation: 3,
      shadowColor: color.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: EdgeInsets.all(isBig ? 20.0 : 14.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.1)),
          color: Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: isBig ? 26 : 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                      fontSize: isBig ? 16 : 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '₱${amount.toStringAsFixed(2)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isBig ? 28 : 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
