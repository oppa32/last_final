import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

class DashboardSummary {
  final double cashOnHand;
  final double totalIncome;
  final double totalExpense;
  final double netProfit;
  final double totalDebt;
  final double totalEquity;

  // Maps for Charts
  final Map<String, double> expenseBreakdown;
  final Map<String, double> incomeBreakdown;

  DashboardSummary({
    required this.cashOnHand,
    required this.totalIncome,
    required this.totalExpense,
    required this.netProfit,
    required this.totalDebt,
    required this.totalEquity,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
  });
}

final dashboardSummaryProvider = Provider<DashboardSummary>((ref) {
  final transactions = ref.watch(transactionProvider);

  double income = 0;
  double expense = 0;
  double loans = 0;
  double equity = 0;

  Map<String, double> expenseCats = {};
  Map<String, double> incomeCats = {};

  for (var t in transactions) {
    // 1. CALCULATE TOTALS
    if (t.type == 'income')
      income += t.amount;
    else if (t.type == 'expense')
      expense += t.amount;
    else if (t.type == 'loan')
      loans += t.amount;
    else if (t.type == 'equity') equity += t.amount;

    // 2. GROUP BY CATEGORY FOR CHARTS
    if (t.type == 'expense') {
      final cat = t.category ?? 'others';
      expenseCats[cat] = (expenseCats[cat] ?? 0) + t.amount;
    }

    if (t.type == 'income') {
      final cat = t.category ?? 'sales';
      incomeCats[cat] = (incomeCats[cat] ?? 0) + t.amount;
    }
  }

  return DashboardSummary(
    cashOnHand: (income + loans + equity) - expense,
    totalIncome: income,
    totalExpense: expense,
    netProfit: income - expense,
    totalDebt: loans,
    totalEquity: equity,
    expenseBreakdown: expenseCats,
    incomeBreakdown: incomeCats,
  );
});
