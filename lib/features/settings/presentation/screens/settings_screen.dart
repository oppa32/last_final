import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

// Imports to access data
import '../../../transactions/presentation/providers/transaction_provider.dart';
import '../../../inventory/presentation/providers/inventory_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings & Backup")),
      body: ListView(
        children: [
          const SizedBox(height: 20),

          // --- SECTION 1: DATA MANAGEMENT ---
          _buildSectionHeader("Data Management"),

          // Export Data Tile
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(Icons.file_download, color: Colors.white),
            ),
            title: const Text("Export Data to Excel (CSV)"),
            subtitle: const Text("Backup your transactions and inventory."),
            onTap: () => _exportData(context, ref),
          ),

          const Divider(),

          // Reset Data Tile (Dangerous!)
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.red,
              child: Icon(Icons.delete_forever, color: Colors.white),
            ),
            title: const Text("Reset All Data"),
            subtitle: const Text("Delete everything and start fresh."),
            onTap: () => _confirmReset(context, ref),
          ),

          const SizedBox(height: 20),

          // --- SECTION 2: APP INFO ---
          _buildSectionHeader("About"),

          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.teal),
            title: Text("NavalBiz Tracker"),
            subtitle: Text("Version 1.0.0"),
          ),
          const ListTile(
            leading: Icon(Icons.code, color: Colors.grey),
            title: Text("Developed by"),
            subtitle: Text("NavalBiz Team"),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.grey,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  // --- LOGIC: EXPORT TO CSV ---
  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      // 1. Get Data from Providers
      final transactions = ref.read(transactionProvider);
      final inventory = ref.read(inventoryProvider);

      // 2. Create CSV Data Structure
      List<List<dynamic>> rows = [];

      // -- Part A: Transactions --
      rows.add(["--- TRANSACTION HISTORY ---"]);
      rows.add(["Date", "Title", "Type", "Category", "Amount", "Qty"]);

      for (var t in transactions) {
        rows.add([
          DateFormat('yyyy-MM-dd').format(t.date),
          t.title,
          t.type.toUpperCase(),
          t.category ?? 'N/A',
          t.amount,
          t.quantity ?? 0
        ]);
      }

      rows.add([]); // Empty Row for spacing

      // -- Part B: Inventory --
      rows.add(["--- INVENTORY STATUS ---"]);
      rows.add(["Product Name", "Price (SRP)", "Stock Qty"]);

      for (var p in inventory) {
        rows.add([p.name, p.price, p.stockQuantity]);
      }

      // 3. Convert to CSV String
      String csvData = const ListToCsvConverter().convert(rows);

      // 4. Save to Temporary File
      final directory = await getTemporaryDirectory();
      final path =
          "${directory.path}/navalbiz_backup_${DateTime.now().millisecondsSinceEpoch}.csv";
      final file = File(path);
      await file.writeAsString(csvData);

      // 5. Share the File
      // This opens the "Share Sheet" (Gmail, Drive, Save to Files, etc.)
      await Share.shareXFiles([XFile(path)],
          text: 'Here is my business data backup.');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Export Failed: $e")),
      );
    }
  }

  // --- LOGIC: RESET DATA ---
  void _confirmReset(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Reset Everything?"),
        content: const Text(
          "WARNING: This will delete ALL transactions and products permanently.\n\nAre you sure?",
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              // Manual clearing logic using existing delete methods
              // Ideally, add clear() methods to your providers later for efficiency.

              // 1. Clear Transactions
              final transNotifier = ref.read(transactionProvider.notifier);
              final transactions = ref.read(transactionProvider);
              for (var t in transactions) {
                await transNotifier.deleteTransaction(t.id);
              }

              // 2. Clear Inventory
              final invNotifier = ref.read(inventoryProvider.notifier);
              final products = ref.read(inventoryProvider);
              for (var p in products) {
                await invNotifier.deleteProduct(p.id);
              }

              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("All data has been wiped.")),
                );
              }
            },
            child: const Text("YES, WIPE DATA"),
          ),
        ],
      ),
    );
  }
}
