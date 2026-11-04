
import 'package:flutter/material.dart';

import '../models/transaction.dart' as model;
import '../services/database_helper.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends State<TransactionHistoryScreen> {
  // =========================
  // Premium theme
  // =========================

  static const Color bg = Color(0xFF07171E);
  static const Color surface = Color(0xFF10252D);
  static const Color surface2 = Color(0xFF17333A);
  static const Color emerald = Color(0xFF19C99B);
  static const Color white = Color(0xFFF5FFFC);
  static const Color muted = Color(0xFF94B2AE);
  static const Color border = Color(0xFF26434A);
  static const Color danger = Color(0xFFFF8588);

  final TextEditingController _searchController =
  TextEditingController();

  List<model.Transaction> _transactions = [];

  bool _loading = true;

  String _selectedCategory = 'All';
  String _selectedPeriod = 'All time';
  String _selectedSort = 'Newest first';

  DateTimeRange? _customRange;

  // =========================
  // Lifecycle
  // =========================

  @override
  void initState() {
    super.initState();

    _searchController.addListener(_onSearchChanged);
    _loadTransactions();
  }

  void _onSearchChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  // =========================
  // Database
  // =========================

  Future<void> _loadTransactions() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
    });

    try {
      final transactions =
      await DatabaseHelper.instance.getTransactions();

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _loading = false;

        if (_selectedCategory != 'All' &&
            !_transactions.any(
                  (tx) => tx.category == _selectedCategory,
            )) {
          _selectedCategory = 'All';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage(
        'Unable to load transactions: $e',
        isError: true,
      );
    }
  }

  // =========================
  // Formatting
  // =========================

  String _formatMoney(double value) {
    return 'Rs. ${value.toStringAsFixed(2)}';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  void _showMessage(
      String message, {
        bool isError = false,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(
              color: isError ? white : bg,
            ),
          ),
          backgroundColor:
          isError ? const Color(0xFFB93845) : emerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // =========================
  // Categories
  // =========================

  List<String> get _categories {
    final categories = _transactions
        .map((transaction) => transaction.category)
        .where((category) => category != 'All')
        .toSet()
        .toList()
      ..sort();

    return ['All', ...categories];
  }

  // =========================
  // Search / Filter / Sort
  // =========================

  List<model.Transaction> get _filteredTransactions {
    final now = DateTime.now();
    final today = _dateOnly(now);

    final query =
    _searchController.text.trim().toLowerCase();

    final filtered = _transactions.where((transaction) {
      if (_selectedCategory != 'All' &&
          transaction.category != _selectedCategory) {
        return false;
      }

      if (query.isNotEmpty) {
        final title = transaction.title.toLowerCase();
        final category = transaction.category.toLowerCase();

        if (!title.contains(query) &&
            !category.contains(query)) {
          return false;
        }
      }

      final date = _dateOnly(transaction.date);

      switch (_selectedPeriod) {
        case 'Today':
          if (date != today) return false;
          break;

        case 'Last 7 days':
          final start =
          today.subtract(const Duration(days: 6));

          if (date.isBefore(start) ||
              date.isAfter(today)) {
            return false;
          }
          break;

        case 'This month':
          if (transaction.date.year != now.year ||
              transaction.date.month != now.month) {
            return false;
          }
          break;

        case 'Custom range':
          if (_customRange == null) return false;

          final start = _dateOnly(_customRange!.start);
          final end = _dateOnly(_customRange!.end);

          if (date.isBefore(start) ||
              date.isAfter(end)) {
            return false;
          }
          break;
      }

      return true;
    }).toList();

    switch (_selectedSort) {
      case 'Oldest first':
        filtered.sort(
              (a, b) => a.date.compareTo(b.date),
        );
        break;

      case 'Highest amount':
        filtered.sort(
              (a, b) => b.amount.compareTo(a.amount),
        );
        break;

      case 'Lowest amount':
        filtered.sort(
              (a, b) => a.amount.compareTo(b.amount),
        );
        break;

      default:
        filtered.sort(
              (a, b) => b.date.compareTo(a.date),
        );
    }

    return filtered;
  }

  void _resetFilters() {
    _searchController.clear();

    setState(() {
      _selectedCategory = 'All';
      _selectedPeriod = 'All time';
      _selectedSort = 'Newest first';
      _customRange = null;
    });
  }

  // =========================
  // Custom date range
  // =========================

  Future<void> _selectDateRange() async {
    final now = DateTime.now();

    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: _dateOnly(now),
          ),
      helpText: 'Select transaction date range',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: emerald,
              onPrimary: bg,
              surface: surface,
              onSurface: white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || selected == null) return;

    setState(() {
      _customRange = selected;
      _selectedPeriod = 'Custom range';
    });
  }

  // =========================
  // Transaction grouping
  // =========================

  String _getGroupName(DateTime date) {
    final today = _dateOnly(DateTime.now());
    final transactionDate = _dateOnly(date);

    final difference =
        today.difference(transactionDate).inDays;

    if (difference == 0) {
      return 'Today';
    }

    if (difference == 1) {
      return 'Yesterday';
    }

    final startOfWeek = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );

    if (!transactionDate.isBefore(startOfWeek) &&
        !transactionDate.isAfter(today)) {
      return 'This Week';
    }

    return 'Earlier';
  }

  Map<String, List<model.Transaction>> _groupTransactions(
      List<model.Transaction> transactions,
      ) {
    final groups = <String, List<model.Transaction>>{
      'Today': [],
      'Yesterday': [],
      'This Week': [],
      'Earlier': [],
    };

    for (final transaction in transactions) {
      final group = _getGroupName(transaction.date);
      groups[group]!.add(transaction);
    }

    groups.removeWhere(
          (key, transactions) => transactions.isEmpty,
    );

    return groups;
  }

  double _calculateTotal(
      List<model.Transaction> transactions,
      ) {
    return transactions.fold<double>(
      0,
          (sum, transaction) => sum + transaction.amount,
    );
  }

  // =========================
  // UI decorations
  // =========================

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: border),
    );
  }

  // =========================
  // Summary card
  // =========================

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: emerald.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: emerald,
              size: 22,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // Advanced summary section
  // =========================

  Widget _buildSummary(
      List<model.Transaction> transactions,
      ) {
    final total = _calculateTotal(transactions);
    final count = transactions.length;

    final average =
    count == 0 ? 0.0 : total / count;

    final highest = transactions.isEmpty
        ? 0.0
        : transactions
        .map((transaction) => transaction.amount)
        .reduce((a, b) => a > b ? a : b);

    final cards = [
      _summaryCard(
        title: 'Total Spending',
        value: _formatMoney(total),
        icon: Icons.account_balance_wallet_outlined,
      ),
      _summaryCard(
        title: 'Transactions',
        value: '$count',
        icon: Icons.receipt_long_outlined,
      ),
      _summaryCard(
        title: 'Average Expense',
        value: _formatMoney(average),
        icon: Icons.analytics_outlined,
      ),
      _summaryCard(
        title: 'Highest Expense',
        value: _formatMoney(highest),
        icon: Icons.trending_up_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 900
            ? 4
            : width >= 360
            ? 2
            : 1;

        const spacing = 12.0;

        final cardWidth =
            (width - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (card) => SizedBox(
              width: cardWidth,
              child: card,
            ),
          )
              .toList(),
        );
      },
    );
  }

  // =========================
  // Dropdown filter
  // =========================

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      dropdownColor: surface2,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        filled: true,
        fillColor: surface2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      items: options.map((option) {
        return DropdownMenuItem<String>(
          value: option,
          child: Text(
            option,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  // =========================
  // Search and filters
  // =========================

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            style: const TextStyle(color: white),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: muted,
              ),
              hintText: 'Search title or category',
              hintStyle: const TextStyle(color: muted),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(
                  Icons.close_rounded,
                  color: muted,
                ),
                onPressed: _searchController.clear,
              ),
              filled: true,
              fillColor: surface2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final categoryFilter = _dropdown(
                label: 'Category',
                value: _selectedCategory,
                options: _categories,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  }
                },
              );

              final dateFilter = _dropdown(
                label: 'Date',
                value: _selectedPeriod,
                options: const [
                  'All time',
                  'Today',
                  'Last 7 days',
                  'This month',
                  'Custom range',
                ],
                onChanged: (value) {
                  if (value == 'Custom range') {
                    _selectDateRange();
                  } else if (value != null) {
                    setState(() {
                      _selectedPeriod = value;
                    });
                  }
                },
              );

              final sortFilter = _dropdown(
                label: 'Sort by',
                value: _selectedSort,
                options: const [
                  'Newest first',
                  'Oldest first',
                  'Highest amount',
                  'Lowest amount',
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedSort = value;
                    });
                  }
                },
              );

              if (constraints.maxWidth >= 680) {
                return Row(
                  children: [
                    Expanded(child: categoryFilter),
                    const SizedBox(width: 12),
                    Expanded(child: dateFilter),
                    const SizedBox(width: 12),
                    Expanded(child: sortFilter),
                  ],
                );
              }

              if (constraints.maxWidth >= 470) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: categoryFilter),
                        const SizedBox(width: 12),
                        Expanded(child: dateFilter),
                      ],
                    ),
                    const SizedBox(height: 12),
                    sortFilter,
                  ],
                );
              }

              return Column(
                children: [
                  categoryFilter,
                  const SizedBox(height: 12),
                  dateFilter,
                  const SizedBox(height: 12),
                  sortFilter,
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              if (_selectedPeriod == 'Custom range' &&
                  _customRange != null)
                OutlinedButton.icon(
                  onPressed: _selectDateRange,
                  icon: const Icon(
                    Icons.date_range_outlined,
                    size: 18,
                  ),
                  label: Text(
                    '${_formatDate(_customRange!.start)} – '
                        '${_formatDate(_customRange!.end)}',
                  ),
                ),
              TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  size: 18,
                ),
                label: const Text('Reset filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================
  // Edit form input
  // =========================

  Widget _formField(
      TextEditingController controller,
      String label, {
        TextInputType? keyboardType,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        filled: true,
        fillColor: surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
      ),
    );
  }

  // =========================
  // Edit transaction
  // =========================

  Future<void> _editTransaction(
      model.Transaction transaction,
      ) async {
    final formKey = GlobalKey<FormState>();

    final titleController = TextEditingController(
      text: transaction.title,
    );

    final amountController = TextEditingController(
      text: transaction.amount.toStringAsFixed(2),
    );

    final categoryController = TextEditingController(
      text: transaction.category,
    );

    DateTime selectedDate = transaction.date;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, updateDialog) {
            return AlertDialog(
              backgroundColor: surface,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              title: const Text(
                'Edit expense',
                style: TextStyle(color: white),
              ),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _formField(
                          titleController,
                          'Expense title',
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Enter a title';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _formField(
                          amountController,
                          'Amount (Rs.)',
                          keyboardType:
                          const TextInputType
                              .numberWithOptions(
                            decimal: true,
                          ),
                          validator: (value) {
                            final amount = double.tryParse(
                              value?.trim() ?? '',
                            );

                            if (amount == null ||
                                !amount.isFinite ||
                                amount <= 0) {
                              return 'Enter a valid amount';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _formField(
                          categoryController,
                          'Category',
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Enter a category';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                              final picked =
                              await showDatePicker(
                                context: dialogContext,
                                initialDate:
                                selectedDate,
                                firstDate:
                                DateTime(2000),
                                lastDate:
                                DateTime(2100),
                              );

                              if (picked != null) {
                                updateDialog(() {
                                  selectedDate = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    transaction.date.hour,
                                    transaction.date.minute,
                                  );
                                });
                              }
                            },
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                            ),
                            label: Text(
                              _formatDate(selectedDate),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(
                    dialogContext,
                    false,
                  ),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                    foregroundColor: bg,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                    if (!formKey.currentState!
                        .validate()) {
                      return;
                    }

                    updateDialog(() {
                      saving = true;
                    });

                    try {
                      await DatabaseHelper.instance
                          .insertTransaction(
                        model.Transaction(
                          id: transaction.id,
                          title:
                          titleController.text.trim(),
                          amount: double.parse(
                            amountController.text.trim(),
                          ),
                          category:
                          categoryController.text.trim(),
                          date: selectedDate,
                        ),
                      );

                      if (dialogContext.mounted) {
                        Navigator.pop(
                          dialogContext,
                          true,
                        );
                      }
                    } catch (e) {
                      if (dialogContext.mounted) {
                        updateDialog(() {
                          saving = false;
                        });

                        ScaffoldMessenger.of(
                          dialogContext,
                        ).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Save failed: $e',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: Text(
                    saving ? 'Saving...' : 'Save changes',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleController.dispose();
      amountController.dispose();
      categoryController.dispose();
    });

    if (saved == true && mounted) {
      await _loadTransactions();
      _showMessage('Expense updated successfully');
    }
  }

  // =========================
  // Delete transaction
  // =========================

  Future<void> _deleteTransaction(
      model.Transaction transaction,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: surface,
          title: const Text(
            'Delete expense?',
            style: TextStyle(color: white),
          ),
          content: Text(
            'Delete "${transaction.title}" permanently?',
            style: const TextStyle(color: muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                false,
              ),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                true,
              ),
              child: const Text(
                'Delete',
                style: TextStyle(color: danger),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.instance.deleteTransaction(
        transaction.id,
      );

      await _loadTransactions();

      _showMessage('Expense deleted successfully');
    } catch (e) {
      _showMessage(
        'Delete failed: $e',
        isError: true,
      );
    }
  }

  // =========================
  // Transaction card
  // =========================

  Widget _transactionCard(
      model.Transaction transaction,
      ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 480;

        final information = Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: emerald.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.payments_outlined,
                color: emerald,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${transaction.category} • '
                        '${_formatDate(transaction.date)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit expense',
              icon: const Icon(
                Icons.edit_outlined,
                color: emerald,
                size: 20,
              ),
              onPressed: () {
                _editTransaction(transaction);
              },
            ),
            IconButton(
              tooltip: 'Delete expense',
              icon: const Icon(
                Icons.delete_outline,
                color: danger,
                size: 20,
              ),
              onPressed: () {
                _deleteTransaction(transaction);
              },
            ),
          ],
        );

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: mobile
              ? Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              information,
              const SizedBox(height: 10),
              const Divider(
                color: border,
                height: 1,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatMoney(
                        transaction.amount,
                      ),
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  actions,
                ],
              ),
            ],
          )
              : Row(
            children: [
              Expanded(child: information),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment:
                CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatMoney(
                      transaction.amount,
                    ),
                    style: const TextStyle(
                      color: white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  actions,
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================
  // Transaction group header
  // =========================

  Widget _groupHeader(
      String title,
      List<model.Transaction> transactions,
      ) {
    final total = _calculateTotal(transactions);

    return Padding(
      padding: const EdgeInsets.only(
        top: 14,
        bottom: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              color: emerald,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.end,
              children: [
                Text(
                  _formatMoney(total),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: emerald,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${transactions.length} transactions',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // Grouped transaction list
  // =========================

  List<Widget> _buildGroupedTransactions(
      List<model.Transaction> transactions,
      ) {
    final groups = _groupTransactions(transactions);
    final widgets = <Widget>[];

    for (final entry in groups.entries) {
      widgets.add(
        _groupHeader(
          entry.key,
          entry.value,
        ),
      );

      for (final transaction in entry.value) {
        widgets.add(
          _transactionCard(transaction),
        );
      }
    }

    return widgets;
  }

  // =========================
  // Empty state
  // =========================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 58,
        horizontal: 20,
      ),
      decoration: _panelDecoration(),
      child: const Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: muted,
          ),
          SizedBox(height: 12),
          Text(
            'No expenses found',
            style: TextStyle(
              color: white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try another search or filter.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  // =========================
  // Main screen
  // =========================

  @override
  Widget build(BuildContext context) {
    final transactions = _filteredTransactions;

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: emerald,
          surface: surface,
        ),
      ),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          foregroundColor: white,
          title: const Text(
            'Transaction History',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed:
              _loading ? null : _loadTransactions,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: emerald,
          onRefresh: _loadTransactions,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1100,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final mobile =
                      constraints.maxWidth < 600;

                  return ListView(
                    physics:
                    const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      mobile ? 14 : 28,
                      18,
                      mobile ? 14 : 28,
                      28,
                    ),
                    children: [
                      Text(
                        'Track every rupee',
                        style: TextStyle(
                          fontSize: mobile ? 24 : 29,
                          fontWeight: FontWeight.bold,
                          color: white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Search, filter and manage '
                            'your expenses.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 22),

                      // Advanced summary
                      _buildSummary(transactions),

                      const SizedBox(height: 22),

                      // Search and filters
                      _buildFilters(),

                      const SizedBox(height: 18),

                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(50),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: emerald,
                            ),
                          ),
                        )
                      else if (transactions.isEmpty)
                        _buildEmptyState()
                      else
                        ..._buildGroupedTransactions(
                          transactions,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
