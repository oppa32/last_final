import 'package:hive/hive.dart';

part 'recurring_model.g.dart';

@HiveType(typeId: 3) // Unique ID (Transaction is 2, Product is 1)
class RecurringTransaction extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title; // e.g., "Store Rent"

  @HiveField(2)
  final double amount; // e.g., 5000

  @HiveField(3)
  final DateTime lastDeductedDate; // When was the last time we paid?

  @HiveField(4)
  final bool isActive; // Is this auto-deduct turned on?

  RecurringTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.lastDeductedDate,
    this.isActive = true,
  });

  // Helper to update the date
  RecurringTransaction copyWith({DateTime? lastDeductedDate, bool? isActive}) {
    return RecurringTransaction(
      id: id,
      title: title,
      amount: amount,
      lastDeductedDate: lastDeductedDate ?? this.lastDeductedDate,
      isActive: isActive ?? this.isActive,
    );
  }
}
