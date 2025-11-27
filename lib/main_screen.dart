import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Screens
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/inventory/presentation/screens/inventory_screen.dart';
import 'features/transactions/presentation/screens/transaction_list_screen.dart';

// Provider
import 'features/transactions/presentation/providers/recurring_provider.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      builder: (context) => const MainScreenContent(),
    );
  }
}

class MainScreenContent extends ConsumerStatefulWidget {
  const MainScreenContent({super.key});

  @override
  ConsumerState<MainScreenContent> createState() => _MainScreenContentState();
}

class _MainScreenContentState extends ConsumerState<MainScreenContent> {
  int _currentIndex = 0;

  // Keys for Showcase (Optional, kept for future use)
  final GlobalKey _dashboardKey = GlobalKey();
  final GlobalKey _transactionKey = GlobalKey();
  final GlobalKey _inventoryKey = GlobalKey();

  final List<Widget> _screens = [
    const DashboardScreen(),
    const TransactionListScreen(),
    const InventoryScreen(),
  ];

  @override
  void initState() {
    super.initState();

    // 1. Check Recurring Bills (Auto-Deduct)
    Future.microtask(() {
      ref.read(recurringManagerProvider).checkAndRunRecurringTransactions();
    });

    // 2. Check First Time User (Optional Highlight Tour)
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkFirstTime());
  }

  Future<void> _checkFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    bool hasSeen = prefs.getBool('has_seen_tour') ?? false;
    if (!hasSeen) {
      if (mounted) {
        ShowCaseWidget.of(context)
            .startShowCase([_dashboardKey, _transactionKey, _inventoryKey]);
        await prefs.setBool('has_seen_tour', true);
      }
    }
  }

  // --- THE MANUAL TOUR LOGIC ---
  void _startSpecificTutorial(String topic) {
    Navigator.pop(context); // Close the bottom sheet menu

    if (topic == 'Loan/Capital' || topic == 'Income/Expense') {
      // 1. Navigate to Transactions Tab
      setState(() => _currentIndex = 1);

      // 2. Show Instruction Dialog
      _showInstructionDialog(
        title: "Step 1: Transactions Tab",
        content:
            "You are now in the Transaction List.\n\nNEXT STEP:\nClick the (+) Button at the bottom right to add your Loan, Capital, Income, or Expense.",
        icon: Icons.arrow_downward,
      );
    } else if (topic == 'Add Product') {
      // 1. Navigate to Inventory Tab
      setState(() => _currentIndex = 2);

      // 2. Show Instruction Dialog
      _showInstructionDialog(
        title: "Step 1: Inventory Tab",
        content:
            "You are now in the Product List.\n\nNEXT STEP:\nClick the (+) Button at the bottom right to add a new product (Paninda).",
        icon: Icons.arrow_downward,
      );
    } else if (topic == 'Overview') {
      // 1. Navigate to Dashboard Tab
      setState(() => _currentIndex = 0);

      // 2. Show Instruction Dialog
      _showInstructionDialog(
        title: "Dashboard Overview",
        content:
            "This is your Business Status.\n\n• Cash on Hand: Actual money you hold.\n• Net Profit: Your true earnings.\n• Loans: Debt you need to pay.\n• Charts: Visual breakdown of expenses.",
        icon: Icons.dashboard,
      );
    }
  }

  void _showInstructionDialog(
      {required String title,
      required String content,
      required IconData icon}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(icon, size: 40, color: Colors.teal),
        title: Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.teal, fontWeight: FontWeight.bold)),
        content: Text(content,
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Okay, Got it!"),
          )
        ],
      ),
    );
  }

  void _showHelpMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.help_outline, color: Colors.teal),
                  SizedBox(width: 10),
                  Text("What do you want to do?",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 20),
              _buildHelpTile(
                  icon: Icons.monetization_on,
                  color: Colors.orange,
                  title: "Add Loan or Capital",
                  subtitle: "Maglagay ng Puhunan",
                  action: 'Loan/Capital'),
              _buildHelpTile(
                  icon: Icons.receipt_long,
                  color: Colors.red,
                  title: "Record Expense or Sales",
                  subtitle: "Mag-record ng benta o gastos",
                  action: 'Income/Expense'),
              _buildHelpTile(
                  icon: Icons.inventory,
                  color: Colors.blue,
                  title: "Add New Product",
                  subtitle: "Maglagay ng bagong paninda",
                  action: 'Add Product'),
              _buildHelpTile(
                  icon: Icons.dashboard,
                  color: Colors.teal,
                  title: "See Overview",
                  subtitle: "Tignan ang kita at status",
                  action: 'Overview'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHelpTile(
      {required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
      required String action}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      onTap: () => _startSpecificTutorial(action),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // APP BAR with HELP BUTTON
      appBar: AppBar(
        title: const Text("NavalBiz Tracker"),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: "Guide / Help",
            onPressed: _showHelpMenu,
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: Showcase(
              key: _dashboardKey,
              title: 'Dashboard',
              description: 'See your Cash and Profit here.',
              child: const Icon(Icons.dashboard),
            ),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Showcase(
              key: _transactionKey,
              title: 'Transactions',
              description: 'Add Money, Loans, or Expenses here.',
              child: const Icon(Icons.attach_money),
            ),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Showcase(
              key: _inventoryKey,
              title: 'Inventory',
              description: 'Manage your products here.',
              child: const Icon(Icons.inventory),
            ),
            label: 'Inventory',
          ),
        ],
      ),
    );
  }
}
