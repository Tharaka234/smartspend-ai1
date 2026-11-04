import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart';
import '../services/database_helper.dart';
import '../widgets/new_transaction.dart';
import '../widgets/spending_chart.dart';
import 'transaction_history_screen.dart';

class SpendColors {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const surface2 = Color(0xFF17333A);
  static const emerald = Color(0xFF19C99B);
  static const mint = Color(0xFFB4F7DF);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);
  static const red = Color(0xFFFF8588);
}

class FinanceDashboard extends StatefulWidget {
  const FinanceDashboard({super.key});

  @override
  State<FinanceDashboard> createState() => _FinanceDashboardState();
}

class _FinanceDashboardState extends State<FinanceDashboard> {
  static const budgetKey = 'monthly_budget';

  List<Transaction> _transactions = [];
  double _budget = 0;
  bool _loading = true;
  String _category = 'All';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final transactions =
      await DatabaseHelper.instance.getTransactions();
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;
      setState(() {
        _transactions = transactions;
        _budget = prefs.getDouble(budgetKey) ?? 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('Unable to load expenses: $e', isError: true);
    }
  }

  List<Transaction> get _monthly {
    final now = DateTime.now();
    final items = _transactions.where((tx) =>
    tx.date.year == now.year &&
        tx.date.month == now.month).toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  List<Transaction> get _filtered {
    if (_category == 'All') return _monthly;
    return _monthly
        .where((tx) => tx.category == _category)
        .toList();
  }

  double get _spent => _monthly.fold(
    0.0,
        (sum, tx) => sum + tx.amount,
  );

  double get _remaining => _budget - _spent;

  double get _progress => _budget <= 0
      ? 0
      : (_spent / _budget).clamp(0.0, 1.0);

  String _money(double value) =>
      'Rs. ${value.toStringAsFixed(2)}';

  void _message(String message, {bool isError = false}) {
    if (!mounted) return;

    final backgroundColor = isError
        ? const Color(0xFFB93845)
        : const Color(0xFF19C99B);
    final foregroundColor = isError
        ? Colors.white
        : const Color(0xFF07171E);

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          elevation: 8,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_rounded,
                color: foregroundColor,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _editBudget() async {
    final controller = TextEditingController(
      text: _budget > 0 ? _budget.toStringAsFixed(0) : '',
    );

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: SpendColors.surface,
        title: const Text(
          'Monthly Budget',
          style: TextStyle(color: SpendColors.white),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          style: const TextStyle(color: SpendColors.white),
          decoration: const InputDecoration(
            labelText: 'Amount (Rs.)',
            labelStyle: TextStyle(color: SpendColors.muted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: SpendColors.border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(
                controller.text.trim().replaceAll(',', ''),
              );
              if (value == null ||
                  !value.isFinite ||
                  value <= 0) {
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    // Dispose after the dialog's closing animation.
    // The controller is local to this dialog.
    if (amount == null || !mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setDouble(budgetKey, amount);
      if (!saved) throw Exception('Budget not saved');

      if (!mounted) return;
      setState(() => _budget = amount);
      _message('Budget updated');
    } catch (e) {
      _message('Budget save failed: $e', isError: true);
    }
  }

  Future<bool> _addTransaction(
      String title,
      double amount,
      String category,
      ) async {
    if (title.trim().isEmpty ||
        !amount.isFinite ||
        amount <= 0) {
      _message('Enter valid expense details', isError: true);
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
        _category = 'All';
      });

      _message('Expense saved successfully');
      return true;
    } catch (e) {
      _message('Could not save expense: $e', isError: true);
      return false;
    }
  }

  void _showAddExpense() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Theme(
        data: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(
            seedColor: SpendColors.emerald,
            brightness: Brightness.dark,
          ),
        ),
        child: NewTransaction(onAddTx: _addTransaction),
      ),
    );
  }

  Future<void> _deleteTransaction(Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: SpendColors.surface,
        title: const Text(
          'Delete expense?',
          style: TextStyle(color: SpendColors.white),
        ),
        content: Text(
          'Delete "${tx.title}"?',
          style: const TextStyle(color: SpendColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.deleteTransaction(tx.id);
      if (!mounted) return;

      setState(() {
        _transactions.removeWhere((item) => item.id == tx.id);
      });
      _message('Expense deleted');
    } catch (e) {
      _message('Delete failed: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: SpendColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: SpendColors.emerald,
          brightness: Brightness.dark,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 900;

          return Scaffold(
            backgroundColor: SpendColors.bg,
            body: Row(
              children: [
                if (desktop) _sidebar(),
                Expanded(
                  child: SafeArea(
                    child: _loading
                        ? const Center(
                      child: CircularProgressIndicator(
                        color: SpendColors.emerald,
                      ),
                    )
                        : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: EdgeInsets.all(
                          desktop ? 28 : 16,
                        ),
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 1200,
                              ),
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  _header(desktop),
                                  const SizedBox(height: 20),
                                  _heroCard(desktop),
                                  const SizedBox(height: 16),
                                  _stats(desktop),
                                  const SizedBox(height: 26),
                                  _content(desktop),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: desktop
                ? null
                : _mobileNavigation(),
          );
        },
      ),
    );
  }

  Widget _sidebar() {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: SpendColors.surface,
        border: Border(
          right: BorderSide(color: SpendColors.border),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _logo(),
              const SizedBox(width: 12),
              const Text(
                'SmartSpend',
                style: TextStyle(
                  color: SpendColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 46),
          _sideButton(
            Icons.dashboard_rounded,
            'Overview',
                () {},
            selected: true,
          ),
          _sideButton(
            Icons.account_balance_wallet_outlined,
            'Budget',
            _editBudget,
          ),
          _sideButton(
            Icons.add_circle_outline,
            'Add expense',
            _showAddExpense,
          ),
          const Spacer(),
          _card(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  color: SpendColors.emerald,
                ),
                SizedBox(height: 12),
                Text(
                  'Spend smarter',
                  style: TextStyle(
                    color: SpendColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Every expense tells a story. Keep yours in focus.',
                  style: TextStyle(
                    color: SpendColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideButton(
      IconData icon,
      String label,
      VoidCallback action, {
        bool selected = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? SpendColors.surface2
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          onTap: action,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(
            icon,
            color: selected
                ? SpendColors.emerald
                : SpendColors.muted,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: selected
                  ? SpendColors.emerald
                  : SpendColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            SpendColors.emerald,
            Color(0xFF08765E),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.auto_graph_rounded,
        color: SpendColors.bg,
      ),
    );
  }

  Widget _header(bool desktop) {
    return Row(
      children: [
        if (!desktop) ...[
          _logo(),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                desktop ? 'Financial Overview' : 'Hello, Explorer!',
                style: TextStyle(
                  color: SpendColors.white,
                  fontSize: desktop ? 29 : 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Your money, in focus.',
                style: TextStyle(
                  color: SpendColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        if (desktop)
          FilledButton.icon(
            onPressed: _showAddExpense,
            icon: const Icon(Icons.add),
            label: const Text('Add expense'),
          )
        else
          IconButton(
            onPressed: _editBudget,
            icon: const Icon(
              Icons.tune_rounded,
              color: SpendColors.mint,
            ),
          ),
        IconButton(
          icon: const Icon(Icons.history_rounded),
          tooltip: 'Transaction History',
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                const TransactionHistoryScreen(),
              ),
            );

            if (mounted) {
              await _loadData();
            }
          },
        ),
      ],
    );
  }

  Widget _heroCard(bool desktop) {
    final percent = _budget > 0
        ? (_spent / _budget * 100)
        : 0.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(desktop ? 28 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0C594D),
            Color(0xFF087C65),
            Color(0xFF16B68E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: SpendColors.emerald.withValues(alpha: 0.12),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: SpendColors.mint,
                size: 19,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'MONTHLY BUDGET',
                  style: TextStyle(
                    color: SpendColors.mint,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    fontSize: 11,
                  ),
                ),
              ),
              IconButton(
                onPressed: _editBudget,
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _budget > 0
                ? _money(_remaining)
                : 'Set your budget',
            style: TextStyle(
              color: Colors.white,
              fontSize: desktop ? 37 : 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _budget > 0
                ? 'Remaining from ${_money(_budget)}'
                : 'Plan your spending. Own your future.',
            style: const TextStyle(
              color: Color(0xFFD3F4E9),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation(
                _budget > 0 && _spent >= _budget
                    ? SpendColors.red
                    : SpendColors.mint,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${percent.toStringAsFixed(0)}% used',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  'Spent ${_money(_spent)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: Color(0xFFD3F4E9),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stats(bool desktop) {
    final cards = [
      _statCard(
        'Spent this month',
        _money(_spent),
        Icons.trending_up_rounded,
        SpendColors.red,
      ),
      _statCard(
        'Transactions',
        '${_monthly.length}',
        Icons.receipt_long_rounded,
        SpendColors.emerald,
      ),
      _statCard(
        'Budget remaining',
        _budget > 0 ? _money(_remaining) : 'Not set',
        Icons.savings_outlined,
        const Color(0xFF8FAAFF),
      ),
    ];

    if (desktop) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        cards[2],
      ],
    );
  }

  Widget _statCard(
      String label,
      String value,
      IconData icon,
      Color accent,
      ) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 15),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: SpendColors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: SpendColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(bool desktop) {
    final spending = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Spending insights'),
        const SizedBox(height: 12),
        _monthly.isEmpty
            ? _empty(
          Icons.donut_large_outlined,
          'No spending data',
          'Add an expense to see your chart.',
        )
            : SpendingChart(transactions: _monthly),
        const SizedBox(height: 20),
        _insightCard(),
      ],
    );

    final transactions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Recent transactions'),
        const SizedBox(height: 12),
        _categoryFilters(),
        const SizedBox(height: 12),
        _filtered.isEmpty
            ? _empty(
          Icons.receipt_long_outlined,
          'No transactions',
          'Your expenses will appear here.',
        )
            : _card(
          child: Column(
            children: [
              for (final tx in _filtered.take(8))
                _transactionTile(tx),
            ],
          ),
        ),
      ],
    );

    if (!desktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          spending,
          const SizedBox(height: 26),
          transactions,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 6, child: spending),
        const SizedBox(width: 20),
        Expanded(flex: 5, child: transactions),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: SpendColors.white,
        fontSize: 19,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _categoryFilters() {
    final categories = [
      'All',
      ..._monthly.map((tx) => tx.category).toSet(),
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = _category == category;

          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) {
              setState(() => _category = category);
            },
            backgroundColor: SpendColors.surface,
            selectedColor: SpendColors.emerald,
            labelStyle: TextStyle(
              color: selected
                  ? SpendColors.bg
                  : SpendColors.muted,
              fontWeight: FontWeight.bold,
            ),
            side: BorderSide.none,
          );
        },
      ),
    );
  }

  Widget _transactionTile(Transaction tx) {
    final icon = switch (tx.category.toLowerCase()) {
      'food' => Icons.restaurant_rounded,
      'transport' => Icons.directions_car_rounded,
      'shopping' => Icons.shopping_bag_rounded,
      'bills' => Icons.receipt_long_rounded,
      'entertainment' => Icons.movie_rounded,
      _ => Icons.payments_rounded,
    };

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: SpendColors.surface2,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: SpendColors.emerald),
      ),
      title: Text(
        tx.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: SpendColors.white,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      subtitle: Text(
        '${tx.category} · ${tx.date.day}/${tx.date.month}/${tx.date.year}',
        style: const TextStyle(
          color: SpendColors.muted,
          fontSize: 10,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 95),
            child: Text(
              '-${_money(tx.amount)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SpendColors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert,
              color: SpendColors.muted,
            ),
            onSelected: (value) {
              if (value == 'delete') {
                _deleteTransaction(tx);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete expense'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _insightCard() {
    final text = _budget <= 0
        ? 'Set a monthly budget to unlock spending insights.'
        : _spent >= _budget
        ? 'Your spending has reached the monthly limit.'
        : _spent >= _budget * 0.8
        ? 'You have used over 80% of your budget.'
        : 'Great progress! Your spending is within budget.';

    return _card(
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            color: SpendColors.emerald,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: SpendColors.mint,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(
      IconData icon,
      String title,
      String subtitle,
      ) {
    return _card(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(
                icon,
                size: 36,
                color: SpendColors.emerald,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: SpendColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: SpendColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _showAddExpense,
                icon: const Icon(Icons.add),
                label: const Text('Add expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SpendColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SpendColors.border),
      ),
      child: child,
    );
  }

  Widget _mobileNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: SpendColors.surface,
          border: Border(
            top: BorderSide(color: SpendColors.border),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navButton(
              Icons.home_rounded,
              'Home',
                  () {},
              selected: true,
            ),
            _navButton(
              Icons.pie_chart_outline,
              'Insights',
                  () {
                _message('Scroll down to Spending insights');
              },
            ),
            _navButton(
              Icons.account_balance_wallet_outlined,
              'Budget',
              _editBudget,
            ),
            _navButton(
              Icons.add_circle_rounded,
              'Add',
              _showAddExpense,
            ),
          ],
        ),
      ),
    );
  }

  Widget _navButton(
      IconData icon,
      String label,
      VoidCallback onTap, {
        bool selected = false,
      }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected
                  ? SpendColors.emerald
                  : SpendColors.muted,
              size: 23,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? SpendColors.emerald
                    : SpendColors.muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

