import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../data/models/transaction_model.dart';
import '../../data/datasources/transaction_local_datasource.dart';
import '../../data/repositories/transaction_repository_impl.dart';

// 1. Data Source
final transactionLocalDataSourceProvider =
    Provider<TransactionLocalDataSource>((ref) {
  final box = Hive.box<TransactionModel>('transactionsBox');
  return TransactionLocalDataSourceImpl(box);
});

// 2. Repository
final transactionRepositoryProvider =
    Provider<TransactionRepositoryImpl>((ref) {
  final localDataSource = ref.watch(transactionLocalDataSourceProvider);
  return TransactionRepositoryImpl(localDataSource);
});

// 3. Notifier
class TransactionNotifier extends StateNotifier<List<TransactionModel>> {
  final TransactionRepositoryImpl repository;

  TransactionNotifier(this.repository) : super([]) {
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    final result = await repository.getTransactions();
    result.fold(
        (failure) => state = [], (transactions) => state = transactions);
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    final result = await repository.addTransaction(transaction);
    result.fold((failure) => null, (_) => loadTransactions());
  }

  Future<void> deleteTransaction(String id) async {
    final result = await repository.deleteTransaction(id);
    result.fold((failure) => null, (_) => loadTransactions());
  }

  // --- NEW FEATURE: CASCADE DELETE ---
  // Removes all records associated with a specific Product ID
  Future<void> deleteTransactionsByProductId(String productId) async {
    // 1. Find all transactions linked to this product
    final targets = state.where((t) => t.productId == productId).toList();

    // 2. Delete them one by one
    for (var t in targets) {
      await repository.deleteTransaction(t.id);
    }

    // 3. Refresh the list
    await loadTransactions();
  }
}

// 4. Provider
final transactionProvider =
    StateNotifierProvider<TransactionNotifier, List<TransactionModel>>((ref) {
  final repository = ref.watch(transactionRepositoryProvider);
  return TransactionNotifier(repository);
});
