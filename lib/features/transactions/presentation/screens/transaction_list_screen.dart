import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import 'add_transaction_screen.dart';

class TransactionListScreen extends ConsumerStatefulWidget {
  const TransactionListScreen({super.key});

  @override
  ConsumerState<TransactionListScreen> createState() =>
      _TransactionListScreenState();
}

class _TransactionListScreenState extends ConsumerState<TransactionListScreen> {
  // Search & Filter State
  final TextEditingController _searchController = TextEditingController();
  DateTimeRange? _selectedDateRange;
  String _filterType = 'All'; // Options: 'All', 'Income', 'Expense', 'Loan'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- FILTER LOGIC ---
  List<TransactionModel> _getFilteredTransactions(
      List<TransactionModel> allTransactions) {
    return allTransactions.where((t) {
      // 1. Filter by Search Text (Case insensitive)
      final searchMatch =
          t.title.toLowerCase().contains(_searchController.text.toLowerCase());

      // 2. Filter by Type
      bool typeMatch = true;
      if (_filterType == 'Income')
        typeMatch = t.type == 'income';
      else if (_filterType == 'Expense')
        typeMatch = t.type == 'expense';
      else if (_filterType == 'Loan') typeMatch = t.type == 'loan';

      // 3. Filter by Date Range
      bool dateMatch = true;
      if (_selectedDateRange != null) {
        // Check if date is ON or AFTER start AND ON or BEFORE end
        dateMatch = t.date.isAfter(_selectedDateRange!.start
                .subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(
                _selectedDateRange!.end.add(const Duration(seconds: 1)));
      }

      return searchMatch && typeMatch && dateMatch;
    }).toList();
  }

  // --- DATE PICKER ---
  Future<void> _pickDateRange() async {
    final newRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.teal,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (newRange != null) {
      setState(() {
        _selectedDateRange = newRange;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTransactions = ref.watch(transactionProvider);

    // Sort by Date (Newest first) before filtering
    allTransactions.sort((a, b) => b.date.compareTo(a.date));

    final filteredTransactions = _getFilteredTransactions(allTransactions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          // Date Filter Button
          IconButton(
            icon: Icon(Icons.calendar_today,
                color:
                    _selectedDateRange != null ? Colors.orange : Colors.white),
            tooltip: "Filter by Date",
            onPressed: _pickDateRange,
          ),
          // Clear Filters Button (Only show if filters are active)
          if (_selectedDateRange != null ||
              _filterType != 'All' ||
              _searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off),
              tooltip: "Clear Filters",
              onPressed: () {
                setState(() {
                  _selectedDateRange = null;
                  _filterType = 'All';
                  _searchController.clear();
                });
              },
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
        ),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // --- SEARCH & FILTER BAR ---
          Container(
            color: Colors.teal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Search Field
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: 'Search records (e.g., "Coke", "Rent")...',
                    prefixIcon: const Icon(Icons.search, color: Colors.teal),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => setState(() {}), // Re-build to filter
                ),
                const SizedBox(height: 12),

                // Quick Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Income'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Expense'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Loan'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- RESULTS LIST ---
          Expanded(
            child: filteredTransactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off,
                            size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 10),
                        Text(
                          "No transactions found.",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final transaction = filteredTransactions[index];

                      // Determine Color & Icon based on Type
                      Color color = Colors.grey;
                      IconData icon = Icons.circle;
                      String sign = "";

                      if (transaction.type == 'income') {
                        color = Colors.green;
                        icon = Icons.arrow_upward;
                        sign = "+";
                      } else if (transaction.type == 'expense') {
                        color = Colors.red;
                        icon = Icons.arrow_downward;
                        sign = "-";
                      } else if (transaction.type == 'loan') {
                        color = Colors.orange;
                        icon = Icons.warning_amber_rounded;
                        sign = "+";
                      } else if (transaction.type == 'equity') {
                        color = Colors.blue;
                        icon = Icons.savings;
                        sign = "+";
                      }

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        elevation: 2,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withOpacity(0.1),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          title: Text(
                            transaction.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(DateFormat.yMMMd().format(transaction.date)),
                              if (transaction.quantity != null &&
                                  transaction.quantity! > 1)
                                Text(
                                  "Qty: ${transaction.quantity}",
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey),
                                ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$sign₱${transaction.amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                transaction.type.toUpperCase(),
                                style: TextStyle(
                                  color: color.withOpacity(0.7),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          onLongPress: () {
                            _showDeleteDialog(context, ref, transaction.id);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterType == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterType = label;
        });
      },
      selectedColor: Colors.white,
      backgroundColor: Colors.teal[700],
      labelStyle: TextStyle(
        color: isSelected ? Colors.teal : Colors.white,
        fontWeight: FontWeight.bold,
      ),
      checkmarkColor: Colors.teal,
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Transaction?"),
        content: const Text(
            "This will verify your records but won't restore inventory counts."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              ref.read(transactionProvider.notifier).deleteTransaction(id);
              Navigator.pop(ctx);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
