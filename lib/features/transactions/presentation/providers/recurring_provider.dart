import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/recurring_model.dart';
import '../../data/models/transaction_model.dart';
import 'transaction_provider.dart';

final recurringBoxProvider = Provider<Box<RecurringTransaction>>((ref) {
  return Hive.box<RecurringTransaction>('recurringBox');
});

class RecurringManager {
  final Box<RecurringTransaction> recurringBox;
  final TransactionNotifier transactionNotifier;

  RecurringManager(this.recurringBox, this.transactionNotifier);

  // Checks dates and adds expense if a month has passed
  Future<void> checkAndRunRecurringTransactions() async {
    final now = DateTime.now();

    for (var i = 0; i < recurringBox.length; i++) {
      final recurring = recurringBox.getAt(i);
      if (recurring == null || !recurring.isActive) continue;

      final last = recurring.lastDeductedDate;
      bool isNewMonth = now.month != last.month || now.year != last.year;

      if (isNewMonth) {
        // 1. Add Expense
        final newTransaction = TransactionModel(
          id: const Uuid().v4(),
          title: "${recurring.title} (Auto-Monthly)",
          amount: recurring.amount,
          date: now,
          type: 'expense',
          quantity: 1,
        );
        await transactionNotifier.addTransaction(newTransaction);

        // 2. Update Date
        final updatedRecurring = recurring.copyWith(lastDeductedDate: now);
        await recurringBox.putAt(i, updatedRecurring);
      }
    }
  }

  Future<void> addRecurringRule(String title, double amount) async {
    final rule = RecurringTransaction(
      id: const Uuid().v4(),
      title: title,
      amount: amount,
      lastDeductedDate: DateTime.now(),
    );
    await recurringBox.add(rule);
  }
}

final recurringManagerProvider = Provider<RecurringManager>((ref) {
  final box = ref.watch(recurringBoxProvider);
  final transNotifier = ref.watch(transactionProvider.notifier);
  return RecurringManager(box, transNotifier);
});
