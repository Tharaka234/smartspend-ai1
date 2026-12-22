import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart' as model;
import '../services/database_helper.dart';

class CategoryBudgetScreen extends StatefulWidget {
  const CategoryBudgetScreen({super.key});

  @override
  State<CategoryBudgetScreen> createState() =>
      _CategoryBudgetScreenState();
}

class _BudgetCategory {
  final String name;
  final IconData icon;
  final Color color;

  const _BudgetCategory(this.name, this.icon, this.color);
}

class _CategoryBudgetScreenState
    extends State<CategoryBudgetScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const surface2 = Color(0xFF17333A);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);
  static const danger = Color(0xFFFF8588);
  static const warning = Color(0xFFFFBE69);

  bool _isEditingBudget = false;

  static const categories = [
    _BudgetCategory('Food', Icons.restaurant_rounded, emerald),
    _BudgetCategory(
      'Transport',
      Icons.directions_car_rounded,
      Color(0xFF69B8FF),
    ),
    _BudgetCategory(
      'Shopping',
      Icons.shopping_bag_rounded,
      Color(0xFFD5A5FF),
    ),
    _BudgetCategory(
      'Entertainment',
      Icons.movie_rounded,
      Color(0xFFFF9AC6),
    ),
    _BudgetCategory('Bills', Icons.receipt_long_rounded, warning),
    _BudgetCategory('Health', Icons.favorite_rounded, danger),
    _BudgetCategory(
      'Education',
      Icons.school_rounded,
      Color(0xFF7BA9FF),
    ),
    _BudgetCategory(
      'Groceries',
      Icons.local_grocery_store_rounded,
      Color(0xFF9DDF87),
    ),
  ];

  static const monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  DateTime _month = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  List<model.Transaction> _transactions = [];
  Map<String, double> _budgets = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _budgetKey(String category) {
    return 'category_budget_${_month.year}_${_month.month}_$category';
  }

  String _money(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final digits = parts[0];
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }

    return 'Rs. ${buffer.toString()}.${parts[1]}';
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final transactions =
      await DatabaseHelper.instance.getTransactions();

      final prefs = await SharedPreferences.getInstance();

      final budgets = <String, double>{};

      for (final category in categories) {
        budgets[category.name] =
            prefs.getDouble(_budgetKey(category.name)) ?? 0;
      }

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _budgets = budgets;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _changeMonth(int offset) async {
    if (_loading) return;

    setState(() {
      _month = DateTime(
        _month.year,
        _month.month + offset,
      );
    });

    await _loadData();
  }

  List<model.Transaction> get _monthlyTransactions {
    return _transactions.where((tx) {
      return tx.date.year == _month.year &&
          tx.date.month == _month.month;
    }).toList();
  }

  double _spentFor(String category) {
    return _monthlyTransactions
        .where(
          (tx) =>
      tx.category.trim().toLowerCase() ==
          category.toLowerCase(),
    )
        .fold<double>(0, (sum, tx) => sum + tx.amount);
  }

  double get _totalBudget {
    return _budgets.values.fold<double>(0, (a, b) => a + b);
  }

  double get _totalSpent {
    return _monthlyTransactions.fold<double>(
      0,
          (sum, tx) => sum + tx.amount,
    );
  }

  double get _remaining => _totalBudget - _totalSpent;

  Future<void> _editBudget(_BudgetCategory category) async {
    if (_isEditingBudget || !mounted) return;

    _isEditingBudget = true;

    final current = _budgets[category.name] ?? 0;

    final controller = TextEditingController(
      text: current > 0 ? current.toStringAsFixed(0) : '',
    );

    double? amount;

    try {
      amount = await showDialog<double>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          String? validationError;
          bool submitted = false;

          return StatefulBuilder(
            builder: (context, updateDialog) {
              return AlertDialog(
                scrollable: true,
                backgroundColor: surface,
                title: Text(
                  '${category.name} Budget',
                  style: const TextStyle(
                    color: white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Set your spending limit for this month.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: controller,
                        autofocus: false,
                        maxLines: 1,
                        keyboardType:
                        const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.]'),
                          ),
                        ],
                        style: const TextStyle(color: white),
                        decoration: InputDecoration(
                          labelText: 'Budget amount (Rs.)',
                          labelStyle:
                          const TextStyle(color: muted),
                          errorText: validationError,
                          enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: border),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderSide:
                            BorderSide(color: emerald),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Enter 0 to remove this category budget.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: submitted
                        ? null
                        : () {
                      submitted = true;
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: submitted
                        ? null
                        : () {
                      final parsed = double.tryParse(
                        controller.text.trim(),
                      );

                      if (parsed == null ||
                          !parsed.isFinite ||
                          parsed < 0) {
                        updateDialog(() {
                          validationError =
                          'Enter a valid amount (0 or more)';
                        });
                        return;
                      }

                      submitted = true;
                      Navigator.pop(dialogContext, parsed);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: emerald,
                      foregroundColor: bg,
                    ),
                    child: const Text('Save Budget'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
      _isEditingBudget = false;
    }

    if (amount == null || !mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      final saved = await prefs.setDouble(
        _budgetKey(category.name),
        amount,
      );

      if (!saved) {
        throw Exception('Unable to save budget');
      }

      if (!mounted) return;

      setState(() {
        _budgets[category.name] = amount!;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${category.name} budget updated'),
          backgroundColor: emerald,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Budget save failed: $e'),
          backgroundColor: danger,
        ),
      );
    }
  }

  BoxDecoration _decoration() {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border),
    );
  }

  Widget _summaryCard(
      String label,
      String value,
      IconData icon,
      Color accent,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 15),
          Text(
            label,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final cards = [
      _summaryCard(
        'Total Budget',
        _money(_totalBudget),
        Icons.account_balance_wallet_outlined,
        emerald,
      ),
      _summaryCard(
        'Total Spent',
        _money(_totalSpent),
        Icons.trending_up_rounded,
        warning,
      ),
      _summaryCard(
        'Remaining',
        _money(_remaining),
        Icons.savings_outlined,
        _remaining < 0 ? danger : emerald,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720
            ? 3
            : constraints.maxWidth >= 320
            ? 2
            : 1;

        const gap = 12.0;

        final itemWidth =
            (constraints.maxWidth - gap * (columns - 1)) /
                columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(
                width: itemWidth,
                child: card,
              ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryCard(_BudgetCategory category) {
    final budget = _budgets[category.name] ?? 0;
    final spent = _spentFor(category.name);
    final remaining = budget - spent;

    final progress = budget > 0 ? spent / budget : 0.0;
    final percentage = progress * 100;

    final overBudget = budget > 0 && spent >= budget;

    final nearLimit =
        budget > 0 && spent >= budget * 0.8 && !overBudget;

    final statusColor = overBudget
        ? danger
        : nearLimit
        ? warning
        : category.color;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  category.icon,
                  color: category.color,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  category.name,
                  style: const TextStyle(
                    color: white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit ${category.name} budget',
                onPressed: _isEditingBudget
                    ? null
                    : () => _editBudget(category),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Spent ${_money(spent)}',
                  style: const TextStyle(
                    color: white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                budget > 0
                    ? '${percentage.toStringAsFixed(0)}%'
                    : 'Not set',
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: surface2,
              valueColor:
              AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  budget > 0
                      ? 'Budget: ${_money(budget)}'
                      : 'No budget configured',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ),
              if (budget > 0)
                Text(
                  _money(remaining),
                  style: TextStyle(
                    color: remaining < 0 ? danger : emerald,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          if (nearLimit || overBudget) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: statusColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      overBudget
                          ? spent > budget
                          ? 'Budget exceeded by ${_money(spent - budget)}'
                          : 'Budget limit reached'
                          : 'You have used over 80% of your budget',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: _decoration(),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed:
            _loading ? null : () => _changeMonth(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: white,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'BUDGET PERIOD',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${monthNames[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed:
            _loading ? null : () => _changeMonth(1),
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallProgress() {
    if (_totalBudget <= 0) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: _decoration(),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: emerald),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Set category budgets to start tracking your spending limits.',
                style: TextStyle(color: muted),
              ),
            ),
          ],
        ),
      );
    }

    final progress = _totalSpent / _totalBudget;

    final color = progress >= 1
        ? danger
        : progress >= 0.8
        ? warning
        : emerald;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overall Budget Progress',
            style: TextStyle(
              color: white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_money(_totalSpent)} of ${_money(_totalBudget)}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: surface2,
              valueColor:
              AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: emerald,
          brightness: Brightness.dark,
        ),
      ),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          foregroundColor: white,
          title: const Text(
            'Budget Planner',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh budgets',
              onPressed: _loading ? null : _loadData,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: emerald,
          onRefresh: _loadData,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1100,
              ),
              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'Plan your spending',
                    style: TextStyle(
                      color: white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Create budgets and stay in control of your expenses.',
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 22),
                  _buildMonthSelector(),
                  const SizedBox(height: 20),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(50),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: emerald,
                        ),
                      ),
                    )
                  else if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: _decoration(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Unable to load budgets:\n$_error',
                            textAlign: TextAlign.center,
                            style:
                            const TextStyle(color: danger),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                      _buildSummary(),
                      const SizedBox(height: 20),
                      _buildOverallProgress(),
                      const SizedBox(height: 26),
                      const Text(
                        'Category Budgets',
                        style: TextStyle(
                          color: white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap the edit icon to set a spending limit.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns =
                          constraints.maxWidth >= 720 ? 2 : 1;

                          const gap = 14.0;

                          final itemWidth =
                              (constraints.maxWidth -
                                  (columns - 1) * gap) /
                                  columns;

                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final category in categories)
                                SizedBox(
                                  width: itemWidth,
                                  child:
                                  _buildCategoryCard(category),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Budgets are saved separately for each month. Expenses are loaded from your local database.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
