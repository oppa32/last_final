import 'package:hive/hive.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: 2)
class TransactionModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String type; // 'income', 'expense', 'loan', 'equity'

  @HiveField(5)
  final String? productId;

  @HiveField(6)
  final int? quantity;

  // --- NEW FIELD ---
  @HiveField(7)
  final String? category; // e.g., 'bills', 'construction', 'inventory', 'sales'

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    this.productId,
    this.quantity,
    this.category, // Added to constructor
  });
}
