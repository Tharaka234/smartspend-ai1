
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart';
import '../services/database_helper.dart';
import '../widgets/new_transaction.dart';
import '../widgets/spending_chart.dart';

// ============================================================
// SMARTSPEND COLORS
// ============================================================

const _ink = Color(0xFF122A28);
const _green = Color(0xFF087F69);
const _mint = Color(0xFFB9F4DC);
const _canvas = Color(0xFFF4F7F6);

// ============================================================
// FINANCE DASHBOARD
// ============================================================

class FinanceDashboard extends StatefulWidget {
  const FinanceDashboard({super.key});

  @override
  State<FinanceDashboard> createState() =>
      _FinanceDashboardState();
}

class _FinanceDashboardState extends State<FinanceDashboard> {
  static const _budgetKey = 'monthly_budget';

  final List<Transaction> _transactions = [];

  bool _loading = true;
  double _budget = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ==========================================================
  // LOAD TRANSACTIONS AND BUDGET
  // ==========================================================

  Future<void> _load() async {
    try {
      final items =
      await DatabaseHelper.instance.getTransactions();

      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _transactions
          ..clear()
          ..addAll(items);

        _budget = prefs.getDouble(_budgetKey) ?? 0;
        _loading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Load error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage('Unable to load financial data: $error');
    }
  }

  // ==========================================================
  // MONTHLY TRANSACTIONS
  // ==========================================================

  List<Transaction> get _monthTransactions {
    final now = DateTime.now();

    final items = _transactions.where((transaction) {
      return transaction.date.year == now.year &&
          transaction.date.month == now.month;
    }).toList();

    items.sort((a, b) => b.date.compareTo(a.date));

    return items;
  }

  double get _spent {
    return _monthTransactions.fold<double>(
      0,
          (sum, transaction) => sum + transaction.amount,
    );
  }

  double get _remaining => _budget - _spent;

  double get _progress {
    if (_budget <= 0) return 0;

    return (_spent / _budget).clamp(0.0, 1.0);
  }

  String _money(double amount) {
    return 'Rs. ${amount.toStringAsFixed(2)}';
  }

  // ==========================================================
  // SNACKBAR
  // ==========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ==========================================================
  // EDIT MONTHLY BUDGET - FIXED CONTROLLER LIFECYCLE
  // ==========================================================

  Future<void> _editBudget() async {
    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return _BudgetDialog(
          initialBudget: _budget,
        );
      },
    );

    if (value == null || !mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      final saved = await prefs.setDouble(
        _budgetKey,
        value,
      );

      if (!saved) {
        throw Exception('Budget could not be saved');
      }

      if (!mounted) return;

      setState(() {
        _budget = value;
      });

      _showMessage('Monthly budget updated successfully!');
    } catch (error, stackTrace) {
      debugPrint('Budget save error: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Could not save budget: $error');
    }
  }

  // ==========================================================
  // ADD EXPENSE
  // ==========================================================

  Future<bool> _addTransaction(
      String title,
      double amount,
      String category,
      ) async {
    if (title.trim().isEmpty ||
        !amount.isFinite ||
        amount <= 0) {
      _showMessage('Enter a valid expense title and amount.');
      return false;
    }

    final item = Transaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim(),
      amount: amount,
      category: category,
      date: DateTime.now(),
    );

    try {
      await DatabaseHelper.instance.insertTransaction(item);

      if (!mounted) return true;

      setState(() {
        _transactions.insert(0, item);
      });

      _showMessage('Expense saved successfully!');

      return true;
    } catch (error, stackTrace) {
      debugPrint('Expense insert failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Could not save expense: $error');

      return false;
    }
  }

  // ==========================================================
  // SHOW ADD EXPENSE
  // ==========================================================

  void _showAddExpense() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return NewTransaction(
          onAddTx: _addTransaction,
        );
      },
    );
  }

  // ==========================================================
  // DELETE EXPENSE
  // ==========================================================

  Future<void> _deleteTransaction(Transaction item) async {
    try {
      await DatabaseHelper.instance.deleteTransaction(
        item.id,
      );

      if (!mounted) return;

      setState(() {
        _transactions.removeWhere(
              (transaction) => transaction.id == item.id,
        );
      });

      _showMessage('Expense deleted successfully.');
    } catch (error, stackTrace) {
      debugPrint('Delete error: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Could not delete expense: $error');
    }
  }

  Future<void> _confirmDelete(Transaction item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Delete Expense?'),
          content: Text(
            'Are you sure you want to delete "${item.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteTransaction(item);
    }
  }

  // ==========================================================
  // MAIN UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,

      body: _loading
          ? const Center(
        child: CircularProgressIndicator(
          color: _green,
        ),
      )
          : SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: _green,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              18,
              20,
              110,
            ),
            children: [
              _header(),

              const SizedBox(height: 25),

              _heroCard(),

              const SizedBox(height: 22),

              Row(
                children: [
                  Expanded(
                    child: _metric(
                      'Spent this month',
                      _money(_spent),
                      Icons.arrow_upward_rounded,
                      const Color(0xFFFFE9E3),
                      const Color(0xFFD56B50),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _metric(
                      'Transactions',
                      '${_monthTransactions.length}',
                      Icons.receipt_long_rounded,
                      const Color(0xFFE2F4ED),
                      _green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 26),

              _sectionTitle(
                'Spending overview',
                'This month',
              ),

              const SizedBox(height: 12),

              _surface(
                child: _monthTransactions.isEmpty
                    ? const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 25,
                  ),
                  child: Center(
                    child: Text(
                      'Add an expense to see your spending breakdown.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
                    : SpendingChart(
                  transactions: _monthTransactions,
                ),
              ),

              const SizedBox(height: 25),

              _sectionTitle(
                'Smart spending tip',
                'Budget health',
              ),

              const SizedBox(height: 12),

              _tipCard(),

              const SizedBox(height: 25),

              _sectionTitle(
                'Recent transactions',
                '${_monthTransactions.length} this month',
              ),

              const SizedBox(height: 12),

              if (_monthTransactions.isEmpty)
                _surface(
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: 30,
                    ),
                    child: Center(
                      child: Text(
                        'No expenses this month. Tap + to add one.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                _surface(
                  child: Column(
                    children: [
                      for (final item
                      in _monthTransactions.take(6))
                        _transactionTile(item),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpense,
        backgroundColor: _green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
      ),

      floatingActionButtonLocation:
      FloatingActionButtonLocation.centerFloat,

      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDDF3EA),
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            _editBudget();
          } else if (index == 2) {
            _showAddExpense();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'Add',
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.auto_graph_rounded,
            color: _mint,
          ),
        ),

        const SizedBox(width: 12),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SMARTSPEND',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                  color: _green,
                ),
              ),
              Text(
                'Your money, in focus.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF667C78),
                ),
              ),
            ],
          ),
        ),

        IconButton(
          onPressed: _editBudget,
          tooltip: 'Edit budget',
          icon: const Icon(
            Icons.tune_rounded,
            color: _ink,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // PREMIUM BUDGET CARD
  // ==========================================================

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF123E36),
            Color(0xFF087F69),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'MONTHLY BUDGET',
                  style: TextStyle(
                    color: _mint,
                    fontSize: 12,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: _editBudget,
                tooltip: 'Set monthly budget',
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          Text(
            _budget > 0
                ? _money(_remaining)
                : 'Set your budget',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _budget > 0
                ? 'Remaining of ${_money(_budget)}'
                : 'Start tracking your monthly limit',
            style: const TextStyle(
              color: Color(0xFFC8E8DD),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 25),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                _budget > 0 && _spent >= _budget
                    ? const Color(0xFFFFC1AD)
                    : _mint,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(_budget > 0 ? _spent / _budget * 100 : 0).toStringAsFixed(0)}% used',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _money(_spent),
                style: const TextStyle(
                  color: Color(0xFFC8E8DD),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // METRIC CARD
  // ==========================================================

  Widget _metric(
      String label,
      String value,
      IconData icon,
      Color tint,
      Color iconColor,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 20,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontWeight: FontWeight.w800,
              fontSize: 19,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF72827F),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  Widget _sectionTitle(
      String title,
      String detail,
      ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
        ),
        Text(
          detail,
          style: const TextStyle(
            fontSize: 12,
            color: _green,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // WHITE SURFACE CARD
  // ==========================================================

  Widget _surface({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
  }

  // ==========================================================
  // SMART BUDGET TIP
  // ==========================================================

  Widget _tipCard() {
    final String tip;

    if (_budget <= 0) {
      tip =
      'Set a monthly budget to see how your expenses compare with your limit.';
    } else if (_spent >= _budget) {
      tip =
      'Your spending has reached your budget. Review recent expenses before making new purchases.';
    } else if (_spent >= _budget * 0.8) {
      tip =
      'You have used over 80% of your budget. Consider limiting non-essential expenses.';
    } else {
      tip =
      'You are currently within your budget. Keep tracking your expenses to stay on course.';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE4F4ED),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: _green,
            size: 25,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Budget insight',
                  style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  tip,
                  style: const TextStyle(
                    color: Color(0xFF4A625B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // TRANSACTION TILE
  // ==========================================================

  Widget _transactionTile(Transaction tx) {
    const icons = <String, IconData>{
      'Food': Icons.restaurant_rounded,
      'Transport': Icons.directions_car_rounded,
      'Entertainment': Icons.movie_rounded,
      'Bills': Icons.receipt_long_rounded,
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 2,
      ),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5F0),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icons[tx.category] ?? Icons.payments_outlined,
          color: _green,
        ),
      ),
      title: Text(
        tx.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
      ),
      subtitle: Text(
        '${tx.category} · ${tx.date.day}/${tx.date.month}/${tx.date.year}',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              '-${_money(tx.amount)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _ink,
                fontSize: 12,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Transaction actions',
            onSelected: (value) {
              if (value == 'delete') {
                _confirmDelete(tx);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MONTHLY BUDGET DIALOG
// Separate StatefulWidget prevents premature controller disposal
// ============================================================

class _BudgetDialog extends StatefulWidget {
  final double initialBudget;

  const _BudgetDialog({
    required this.initialBudget,
  });

  @override
  State<_BudgetDialog> createState() =>
      _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _controller;

  String? _errorText;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.initialBudget > 0
          ? widget.initialBudget.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _saveBudget() {
    final amount = double.tryParse(
      _controller.text.trim().replaceAll(',', ''),
    );

    if (amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      setState(() {
        _errorText =
        'Enter a valid amount greater than zero';
      });
      return;
    }

    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: const Text(
        'Monthly Budget',
        style: TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() {
              _errorText = null;
            });
          }
        },
        decoration: InputDecoration(
          labelText: 'Budget Amount (Rs.)',
          prefixIcon: const Icon(
            Icons.account_balance_wallet_outlined,
          ),
          errorText: _errorText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onSubmitted: (_) => _saveBudget(),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _saveBudget,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Save Budget'),
        ),
      ],
    );
  }
}
