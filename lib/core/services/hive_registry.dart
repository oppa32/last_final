import 'package:hive_flutter/hive_flutter.dart'; // <--- IMPORT THIS
import '../../features/transactions/data/models/transaction_model.dart';
import '../../features/inventory/data/models/product_model.dart';
import '../../features/transactions/data/models/recurring_model.dart';

class HiveRegistry {
  static Future<void> init() async {
    await Hive.initFlutter();

    // Register Adapters
    Hive.registerAdapter(TransactionModelAdapter());
    Hive.registerAdapter(ProductModelAdapter());
    Hive.registerAdapter(RecurringTransactionAdapter());

    // Open Boxes
    await Hive.openBox<TransactionModel>('transactionsBox');
    await Hive.openBox<ProductModel>('inventoryBox');
    await Hive.openBox<RecurringTransaction>('recurringBox');
  }
}
