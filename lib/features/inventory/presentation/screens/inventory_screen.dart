import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

// --- IMPORTS ---
import '../providers/inventory_provider.dart';
import '../../data/models/product_model.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';
import '../../../transactions/data/models/transaction_model.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(inventoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Inventory Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddProductDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text("New Product"),
      ),
      body: products.isEmpty
          ? const Center(
              child: Text(
                "No products yet.\nClick 'New Product' to start.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  elevation: 2,
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      child: Text(product.name.isNotEmpty
                          ? product.name[0].toUpperCase()
                          : '?'),
                    ),
                    title: Text(
                      product.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: Text(
                      'Stock: ${product.stockQuantity} pcs',
                      style: TextStyle(
                          color: product.stockQuantity < 5
                              ? Colors.red
                              : Colors.grey[700],
                          fontWeight: FontWeight.w500),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Price Text
                        Text(
                          '₱${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                        const SizedBox(width: 5),

                        // EDIT BUTTON (NEW)
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          tooltip: "Edit Details",
                          onPressed: () {
                            _showEditProductDialog(context, ref, product);
                          },
                        ),

                        // DELETE BUTTON
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          tooltip: "Delete Product",
                          onPressed: () {
                            _showDeleteConfirm(
                                context, ref, product.id, product.name);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  // --- EDIT DIALOG (NEW FEATURE) ---
  void _showEditProductDialog(
      BuildContext context, WidgetRef ref, ProductModel product) {
    final nameCtrl = TextEditingController(text: product.name);
    final priceCtrl = TextEditingController(text: product.price.toString());
    final stockCtrl =
        TextEditingController(text: product.stockQuantity.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Product"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Product Name"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              decoration:
                  const InputDecoration(labelText: "Selling Price (SRP)"),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: stockCtrl,
              decoration: const InputDecoration(
                labelText: "Stock Count",
                helperText: "Manual adjustment (e.g. Recount)",
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isEmpty ||
                  priceCtrl.text.isEmpty ||
                  stockCtrl.text.isEmpty) return;

              // Create updated object
              final updatedProduct = product.copyWith(
                name: nameCtrl.text,
                price: double.parse(priceCtrl.text),
                stockQuantity: int.parse(stockCtrl.text),
              );

              // Save to Database
              ref
                  .read(inventoryProvider.notifier)
                  .updateProduct(updatedProduct);

              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Product details updated!")),
              );
            },
            child: const Text("Save Changes"),
          ),
        ],
      ),
    );
  }

  // --- DELETE CONFIRMATION ---
  void _showDeleteConfirm(BuildContext context, WidgetRef ref, String productId,
      String productName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Product?"),
        content: Text(
          "Warning: Deleting '$productName' will also delete ALL its transaction history (Income & Expenses).\n\nThis action cannot be undone.",
          style: const TextStyle(color: Colors.redAccent),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await ref
                  .read(transactionProvider.notifier)
                  .deleteTransactionsByProductId(productId);
              await ref
                  .read(inventoryProvider.notifier)
                  .deleteProduct(productId);

              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Deleted $productName.")),
                );
              }
            },
            child: const Text("Confirm Delete"),
          ),
        ],
      ),
    );
  }

  // --- ADD PRODUCT DIALOG ---
  void _showAddProductDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final sellingPriceController = TextEditingController();
    final costPriceController = TextEditingController();
    final stockController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New Product Line"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                    labelText: "Product Name (e.g. Apple)"),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockController,
                      decoration:
                          const InputDecoration(labelText: "Initial Stock"),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: costPriceController,
                      decoration: const InputDecoration(
                          labelText: "Buying Cost (Puhunan)"),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sellingPriceController,
                decoration:
                    const InputDecoration(labelText: "Selling Price (SRP)"),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              const Text(
                "Note: This will automatically deduct the total cost from your Cash/Capital.",
                style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange,
                    fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isEmpty ||
                  stockController.text.isEmpty ||
                  costPriceController.text.isEmpty) {
                return;
              }

              final String newId = const Uuid().v4();
              final String name = nameController.text;
              final int stock = int.parse(stockController.text);
              final double sellingPrice =
                  double.tryParse(sellingPriceController.text) ?? 0;
              final double costPrice = double.parse(costPriceController.text);
              final double totalExpense = stock * costPrice;

              // 1. Create Product
              final product = ProductModel(
                id: newId,
                name: name,
                price: sellingPrice,
                stockQuantity: stock,
              );
              ref.read(inventoryProvider.notifier).addProduct(product);

              // 2. Record Expense
              final transaction = TransactionModel(
                id: const Uuid().v4(),
                title: "Initial Stock: $name",
                amount: totalExpense,
                date: DateTime.now(),
                type: 'expense',
                category: 'inventory',
                productId: newId,
                quantity: stock,
              );
              ref
                  .read(transactionProvider.notifier)
                  .addTransaction(transaction);

              Navigator.pop(ctx);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text("Added $name. Deducted ₱$totalExpense.")),
              );
            },
            child: const Text("Add & Buy"),
          ),
        ],
      ),
    );
  }
}
