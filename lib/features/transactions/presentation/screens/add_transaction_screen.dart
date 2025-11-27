import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

// --- IMPORTS ---
import '../../data/models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../providers/recurring_provider.dart';
import '../../../inventory/data/models/product_model.dart';
import '../../../inventory/presentation/providers/inventory_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  // Standard Controllers
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _quantityController = TextEditingController();

  // New Product Specific Controllers
  final _newProductNameController = TextEditingController();
  final _newProductSRPController = TextEditingController(); // Selling Price
  final _newProductCostController =
      TextEditingController(); // Buying Cost (Puhunan)

  // State Variables
  String _selectedType = 'income';
  String _expenseCategory = 'bills';
  ProductModel? _selectedProduct;
  bool _isRecurring = false;

  // Toggle: Existing vs New
  bool _isCreatingNewProduct = false;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _quantityController.dispose();
    _newProductNameController.dispose();
    _newProductSRPController.dispose();
    _newProductCostController.dispose();
    super.dispose();
  }

  // --- INTELLIGENT CALCULATOR ---
  void _calculateTotal() {
    final qty = int.tryParse(_quantityController.text) ?? 0;

    // CASE A: Creating NEW Product (Expense)
    if (_isCreatingNewProduct && _selectedType == 'expense') {
      final cost = double.tryParse(_newProductCostController.text) ?? 0;
      if (qty > 0 && cost > 0) {
        _amountController.text = (qty * cost).toStringAsFixed(2);
      }
    }

    // CASE B: Selling (Income)
    else if (_selectedType == 'income' && _selectedProduct != null) {
      final price = _selectedProduct!.price;
      if (qty > 0) {
        _amountController.text = (qty * price).toStringAsFixed(2);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryList = ref.watch(inventoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('New Transaction')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // --- 1. TRANSACTION TYPE ---
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration:
                    const InputDecoration(labelText: 'Transaction Type'),
                items: const [
                  DropdownMenuItem(
                      value: 'income', child: Text('Income (Sales)')),
                  DropdownMenuItem(
                      value: 'expense', child: Text('Expense (Gastos)')),
                  DropdownMenuItem(
                      value: 'loan', child: Text('Loan (Inutang)')),
                  DropdownMenuItem(
                      value: 'equity', child: Text('Capital (Sariling Pera)')),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedType = val!;
                    _selectedProduct = null;
                    _isCreatingNewProduct = false;
                    _quantityController.clear();
                    _amountController.clear();
                    _titleController.clear();
                    _newProductCostController.clear();
                    _newProductSRPController.clear();
                    _isRecurring = false;
                    if (_selectedType == 'expense') _expenseCategory = 'bills';
                  });
                },
              ),
              const SizedBox(height: 20),

              // --- 2. EXPENSE CATEGORY ---
              if (_selectedType == 'expense') ...[
                const Text("Expense Category:",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButtonFormField<String>(
                  value: _expenseCategory,
                  decoration:
                      const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: 'bills',
                        child: Text('Monthly Bills (Rent/Kuryente)')),
                    DropdownMenuItem(
                        value: 'construction',
                        child: Text('Construction (Store Building)')),
                    DropdownMenuItem(
                        value: 'inventory',
                        child: Text('Buy Stocks (Inventory)')),
                    DropdownMenuItem(
                        value: 'others', child: Text('Others (Misc)')),
                  ],
                  onChanged: (val) => setState(() => _expenseCategory = val!),
                ),
                const SizedBox(height: 15),
              ],

              // ============================================================
              // SCENARIO: BUY STOCKS (INVENTORY EXPENSE)
              // ============================================================
              if (_selectedType == 'expense' &&
                  _expenseCategory == 'inventory') ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      // TOGGLE: RESTOCK vs NEW
                      Row(
                        children: [
                          Expanded(
                            child: RadioListTile<bool>(
                              title: const Text("Restock Old"),
                              value: false,
                              groupValue: _isCreatingNewProduct,
                              onChanged: (val) =>
                                  setState(() => _isCreatingNewProduct = val!),
                            ),
                          ),
                          Expanded(
                            child: RadioListTile<bool>(
                              title: const Text("New Item"),
                              value: true,
                              groupValue: _isCreatingNewProduct,
                              onChanged: (val) =>
                                  setState(() => _isCreatingNewProduct = val!),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),

                      // A. IF RESTOCKING OLD ITEM
                      if (!_isCreatingNewProduct)
                        DropdownButtonFormField<ProductModel>(
                          decoration: const InputDecoration(
                              labelText: "Select Product to Restock"),
                          value: _selectedProduct,
                          isExpanded: true,
                          items: inventoryList.map((product) {
                            return DropdownMenuItem(
                              value: product,
                              child: Text(
                                  "${product.name} (Current Stock: ${product.stockQuantity})"),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedProduct = val;
                              _titleController.text = "Restock ${val!.name}";
                            });
                          },
                        ),

                      // B. IF CREATING NEW ITEM
                      if (_isCreatingNewProduct) ...[
                        TextFormField(
                          controller: _newProductNameController,
                          decoration: const InputDecoration(
                              labelText: "Product Name",
                              hintText: "e.g. Coca Cola"),
                          onChanged: (val) =>
                              _titleController.text = "Initial Stock: $val",
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _newProductCostController,
                                decoration: const InputDecoration(
                                    labelText: "Buying Price",
                                    helperText: "Puhunan (Cost)"),
                                keyboardType: TextInputType.number,
                                onChanged: (val) => _calculateTotal(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _newProductSRPController,
                                decoration: const InputDecoration(
                                    labelText: "Selling Price",
                                    helperText: "SRP (Benta)"),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 15),
              ],

              // ============================================================
              // SCENARIO: INCOME (Selling)
              // ============================================================
              if (_selectedType == 'income') ...[
                DropdownButtonFormField<ProductModel>(
                  decoration: const InputDecoration(
                      labelText: "Select Product to Sell"),
                  value: _selectedProduct,
                  isExpanded: true,
                  items: inventoryList.map((product) {
                    return DropdownMenuItem(
                      value: product,
                      child: Text("${product.name} (SRP: ₱${product.price})"),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedProduct = val;
                      _titleController.text = "Sold ${val!.name}";
                      _calculateTotal();
                    });
                  },
                ),
                const SizedBox(height: 10),
              ],

              // --- QUANTITY ---
              if (_selectedType == 'income' ||
                  (_selectedType == 'expense' &&
                      (_expenseCategory == 'inventory' ||
                          _expenseCategory == 'others'))) ...[
                TextFormField(
                  controller: _quantityController,
                  decoration: const InputDecoration(
                    labelText: 'Quantity (Ilang piraso?)',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => _calculateTotal(),
                ),
                const SizedBox(height: 10),
              ],

              // --- TITLE & AMOUNT ---
              TextFormField(
                controller: _titleController,
                decoration:
                    const InputDecoration(labelText: 'Description / Title'),
                validator: (val) => val!.isEmpty ? 'Please enter title' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Total Amount (₱)',
                  helperText: _isCreatingNewProduct
                      ? "Auto-calculated: Qty x Buying Price"
                      : null,
                ),
                keyboardType: TextInputType.number,
                validator: (val) => val!.isEmpty ? 'Please enter amount' : null,
              ),

              // --- AUTO-DEDUCT CHECKBOX ---
              if (_selectedType == 'expense' &&
                  _expenseCategory == 'bills') ...[
                const SizedBox(height: 10),
                SwitchListTile(
                  title: const Text("Monthly Auto-Deduct?"),
                  subtitle: const Text("For recurring bills like Rent"),
                  value: _isRecurring,
                  activeColor: Colors.orange,
                  onChanged: (val) => setState(() => _isRecurring = val),
                ),
              ],

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save Transaction',
                      style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveTransaction() async {
    if (_formKey.currentState!.validate()) {
      try {
        final amount = double.parse(_amountController.text);
        final qty = _quantityController.text.isNotEmpty
            ? int.parse(_quantityController.text)
            : 1;
        String productId = "";

        // =================================================================
        // LOGIC FIX: CREATE NEW PRODUCT (Directly with Stock)
        // =================================================================
        if (_selectedType == 'expense' &&
            _expenseCategory == 'inventory' &&
            _isCreatingNewProduct) {
          if (_newProductNameController.text.isEmpty ||
              _newProductSRPController.text.isEmpty) {
            throw Exception("Please enter Product Name and Selling Price");
          }

          // 1. CREATE: Isang beses lang, kasama na ang Quantity agad.
          // Hindi na tayo tatawag ng updateStock para dito.
          final newId = const Uuid().v4();
          final newProduct = ProductModel(
            id: newId,
            name: _newProductNameController.text,
            price: double.parse(_newProductSRPController.text), // SRP
            stockQuantity: qty, // <--- SAVED DIRECTLY! No need for updateStock
          );

          await ref.read(inventoryProvider.notifier).addProduct(newProduct);
          productId = newId;
        }
        // B. HANDLE EXISTING PRODUCT
        else if (_selectedProduct != null) {
          productId = _selectedProduct!.id;

          // 2. UPDATE STOCK (Only for existing items)
          // Kung existing item lang, saka tayo mag-a-add/subtract
          if (qty > 0 &&
              (_selectedType == 'income' ||
                  (_selectedType == 'expense' &&
                      _expenseCategory == 'inventory'))) {
            await ref
                .read(inventoryProvider.notifier)
                .updateStock(productId, qty, _selectedType);
          }
        }

        // 3. SAVE TRANSACTION RECORD
        String finalCategory = 'others';
        if (_selectedType == 'expense')
          finalCategory = _expenseCategory;
        else if (_selectedType == 'income')
          finalCategory = 'sales';
        else if (_selectedType == 'loan')
          finalCategory = 'loan';
        else if (_selectedType == 'equity') finalCategory = 'capital';

        final newTransaction = TransactionModel(
          id: const Uuid().v4(),
          title: _titleController.text,
          amount: amount,
          date: DateTime.now(),
          type: _selectedType,
          productId: productId.isNotEmpty ? productId : null,
          quantity: qty,
          category: finalCategory,
        );

        await ref
            .read(transactionProvider.notifier)
            .addTransaction(newTransaction);

        // 4. RECURRING RULE
        if (_isRecurring && _selectedType == 'expense') {
          await ref
              .read(recurringManagerProvider)
              .addRecurringRule(_titleController.text, amount);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Saved Successfully!")));
          Navigator.pop(context);
        }
      } catch (e) {
        showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
                title: const Text("Error"),
                content: Text(e.toString().replaceAll("Exception: ", ""))));
      }
    }
  }
}
