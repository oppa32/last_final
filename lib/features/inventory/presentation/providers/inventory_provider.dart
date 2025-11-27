import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../data/models/product_model.dart';
import '../../data/datasources/inventory_local_datasource.dart';
import '../../data/repositories/inventory_repository_impl.dart';

// 1. Dependency Injection
final inventoryLocalDataSourceProvider =
    Provider<InventoryLocalDataSource>((ref) {
  final box = Hive.box<ProductModel>('inventoryBox');
  return InventoryLocalDataSourceImpl(box);
});

final inventoryRepositoryProvider = Provider<InventoryRepositoryImpl>((ref) {
  final dataSource = ref.watch(inventoryLocalDataSourceProvider);
  return InventoryRepositoryImpl(dataSource);
});

// 2. StateNotifier
class InventoryNotifier extends StateNotifier<List<ProductModel>> {
  final InventoryRepositoryImpl repository;

  InventoryNotifier(this.repository) : super([]) {
    loadProducts();
  }

  Future<void> loadProducts() async {
    final result = await repository.getProducts();
    result.fold((failure) => state = [], (products) => state = products);
  }

  Future<void> addProduct(ProductModel product) async {
    final result = await repository.addProduct(product);
    result.fold((failure) => null, (_) => loadProducts());
  }

  Future<void> deleteProduct(String id) async {
    final result = await repository.deleteProduct(id);
    result.fold((failure) => null, (_) => loadProducts());
  }

  Future<void> updateProduct(ProductModel product) async {
    final result = await repository.updateProduct(product);
    result.fold((failure) => null, (_) => loadProducts());
  }

  // --- UPDATED STOCK LOGIC (THE FIX) ---
  Future<void> updateStock(String productId, int qtyChange, String type) async {
    // 1. Find the product
    final index = state.indexWhere((p) => p.id == productId);
    if (index == -1) throw Exception("Product not found");

    final oldProduct = state[index];
    int newStock = oldProduct.stockQuantity;

    // 2. Calculate based on Transaction Type
    if (type == 'income') {
      // SELLING: Stocks DECREASE (-)
      if (oldProduct.stockQuantity < qtyChange) {
        throw Exception(
            "Not enough stock! Available: ${oldProduct.stockQuantity}");
      }
      newStock -= qtyChange;
    } else if (type == 'expense') {
      // BUYING / RESTOCKING: Stocks INCREASE (+)
      newStock += qtyChange;
    }

    // 3. Save Update
    final updatedProduct = oldProduct.copyWith(stockQuantity: newStock);
    await updateProduct(updatedProduct);
  }
}

// 3. Provider
final inventoryProvider =
    StateNotifierProvider<InventoryNotifier, List<ProductModel>>((ref) {
  final repository = ref.watch(inventoryRepositoryProvider);
  return InventoryNotifier(repository);
});
