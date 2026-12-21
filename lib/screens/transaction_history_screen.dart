import 'package:flutter/material.dart';
import '../models/transaction.dart' as model;
import '../services/database_helper.dart';

// ==========================================================
// SMARTSPEND AI V7 - ADVANCED TRANSACTION HISTORY
// ==========================================================

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends State<TransactionHistoryScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const surface2 = Color(0xFF17333A);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);
  static const danger = Color(0xFFFF8588);
  static const warning = Color(0xFFFFBE69);

  static const expenseCategories = [
    'Food',
    'Transport',
    'Shopping',
    'Entertainment',
    'Bills',
    'Health',
    'Education',
    'Groceries',
  ];

  final _searchController = TextEditingController();

  List<model.Transaction> _transactions = [];

  bool _loading = true;
  String? _loadError;

  String _category = 'All';
  String _period = 'All time';
  String _sort = 'Newest first';

  DateTimeRange? _range;
  double? _minimumAmount;
  double? _maximumAmount;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_refresh);
    _load();
  }

  @override
  void dispose() {
    _searchController.removeListener(_refresh);
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // ==========================================================
  // SQLITE LOAD
  // ==========================================================

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final data =
      await DatabaseHelper.instance.getTransactions();

      if (!mounted) return;

      setState(() {
        _transactions = data;
        _loading = false;

        if (_category != 'All' &&
            !data.any((tx) => tx.category == _category)) {
          _category = 'All';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _loadError = e.toString();
      });

      _message('Unable to load expenses: $e', error: true);
    }
  }

  // ==========================================================
  // HELPERS
  // ==========================================================

  String _money(double value) =>
      'Rs. ${value.toStringAsFixed(2)}';

  String _date(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  void _message(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(
              color: error ? white : bg,
            ),
          ),
          backgroundColor: error ? danger : emerald,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  BoxDecoration _panel() {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: border),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.trim().toLowerCase()) {
      case 'food':
      case 'dining':
      case 'restaurants':
        return Icons.restaurant_rounded;
      case 'transport':
      case 'travel':
      case 'fuel':
        return Icons.directions_car_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      case 'bills':
      case 'utilities':
        return Icons.receipt_long_rounded;
      case 'health':
      case 'medical':
        return Icons.favorite_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'groceries':
        return Icons.local_grocery_store_rounded;
      case 'rent':
      case 'housing':
        return Icons.home_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Color _categoryColor(String category) {
    switch (category.trim().toLowerCase()) {
      case 'transport':
        return const Color(0xFF69B8FF);
      case 'shopping':
        return const Color(0xFFD5A5FF);
      case 'entertainment':
        return const Color(0xFFFF9AC6);
      case 'bills':
        return warning;
      case 'health':
        return danger;
      case 'education':
        return const Color(0xFF7BA9FF);
      case 'groceries':
        return const Color(0xFF9DDF87);
      default:
        return emerald;
    }
  }

  // ==========================================================
  // FILTERING
  // ==========================================================

  List<String> get _categories {
    final values = _transactions
        .map((tx) => tx.category)
        .where((value) => value != 'All')
        .toSet()
        .toList()
      ..sort();

    return ['All', ...values];
  }

  List<model.Transaction> get _filtered {
    final today = _day(DateTime.now());
    final query = _searchController.text.trim().toLowerCase();

    final result = _transactions.where((tx) {
      if (_category != 'All' &&
          tx.category != _category) {
        return false;
      }

      if (query.isNotEmpty &&
          !tx.title.toLowerCase().contains(query) &&
          !tx.category.toLowerCase().contains(query) &&
          !tx.amount.toString().contains(query)) {
        return false;
      }

      if (_minimumAmount != null &&
          tx.amount < _minimumAmount!) {
        return false;
      }

      if (_maximumAmount != null &&
          tx.amount > _maximumAmount!) {
        return false;
      }

      final date = _day(tx.date);

      switch (_period) {
        case 'Today':
          if (date != today) return false;
          break;

        case 'Last 7 days':
          final start =
          today.subtract(const Duration(days: 6));

          if (date.isBefore(start) || date.isAfter(today)) {
            return false;
          }
          break;

        case 'This month':
          if (date.year != today.year ||
              date.month != today.month) {
            return false;
          }
          break;

        case 'Custom range':
          if (_range == null) return false;

          if (date.isBefore(_day(_range!.start)) ||
              date.isAfter(_day(_range!.end))) {
            return false;
          }
          break;
      }

      return true;
    }).toList();

    switch (_sort) {
      case 'Oldest first':
        result.sort((a, b) => a.date.compareTo(b.date));
        break;
      case 'Highest amount':
        result.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'Lowest amount':
        result.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      default:
        result.sort((a, b) => b.date.compareTo(a.date));
    }

    return result;
  }

  void _resetFilters() {
    _searchController.clear();

    setState(() {
      _category = 'All';
      _period = 'All time';
      _sort = 'Newest first';
      _range = null;
      _minimumAmount = null;
      _maximumAmount = null;
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();

    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _range ??
          DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: _day(now),
          ),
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
      _range = selected;
      _period = 'Custom range';
    });
  }

  // ==========================================================
  // AMOUNT RANGE FILTER
  // ==========================================================

  Future<void> _showAmountFilter() async {
    final minController = TextEditingController(
      text: _minimumAmount?.toStringAsFixed(2) ?? '',
    );

    final maxController = TextEditingController(
      text: _maximumAmount?.toStringAsFixed(2) ?? '',
    );

    final result = await showDialog<List<double?>>(
      context: context,
      builder: (dialogContext) {
        String? error;

        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: surface,
              title: const Text(
                'Filter by amount',
                style: TextStyle(color: white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _input(
                    minController,
                    'Minimum amount (Rs.)',
                    keyboard:
                    const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _input(
                    maxController,
                    'Maximum amount (Rs.)',
                    keyboard:
                    const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: const TextStyle(color: danger),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      <double?>[null, null],
                    );
                  },
                  child: const Text('Clear'),
                ),
                FilledButton(
                  onPressed: () {
                    final minText = minController.text.trim();
                    final maxText = maxController.text.trim();

                    final min = minText.isEmpty
                        ? null
                        : double.tryParse(minText);

                    final max = maxText.isEmpty
                        ? null
                        : double.tryParse(maxText);

                    if ((minText.isNotEmpty && min == null) ||
                        (maxText.isNotEmpty && max == null) ||
                        (min != null &&
                            (!min.isFinite || min < 0)) ||
                        (max != null &&
                            (!max.isFinite || max < 0)) ||
                        (min != null &&
                            max != null &&
                            min > max)) {
                      updateDialog(() {
                        error = 'Enter a valid amount range';
                      });
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      <double?>[min, max],
                    );
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );

    // Controllers are local to the completed dialog.
    if (!mounted || result == null) return;

    setState(() {
      _minimumAmount = result[0];
      _maximumAmount = result[1];
    });
  }

  // ==========================================================
  // INPUT FIELD
  // ==========================================================

  Widget _input(
      TextEditingController controller,
      String label, {
        TextInputType? keyboard,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: validator,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        filled: true,
        fillColor: surface2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: emerald),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger),
        ),
      ),
    );
  }

  // ==========================================================
  // EDIT TRANSACTION
  // ==========================================================

  Future<void> _editTransaction(model.Transaction tx) async {
    final formKey = GlobalKey<FormState>();

    final titleController =
    TextEditingController(text: tx.title);

    final amountController = TextEditingController(
      text: tx.amount.toStringAsFixed(2),
    );

    final existingCategory = tx.category.trim();

    final availableCategories = [
      ...expenseCategories,
      if (!expenseCategories.contains(existingCategory))
        existingCategory,
    ];

    String selectedCategory = existingCategory;
    DateTime selectedDate = tx.date;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: surface,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              title: const Row(
                children: [
                  Icon(Icons.edit_note_rounded, color: emerald),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Edit Expense',
                      style: TextStyle(color: white),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 430,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _input(
                          titleController,
                          'Expense title',
                          validator: (value) =>
                          value == null ||
                              value.trim().isEmpty
                              ? 'Enter a title'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _input(
                          amountController,
                          'Amount (Rs.)',
                          keyboard:
                          const TextInputType.numberWithOptions(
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
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: selectedCategory,
                          isExpanded: true,
                          dropdownColor: surface2,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            labelStyle:
                            const TextStyle(color: muted),
                            filled: true,
                            fillColor: surface2,
                            border: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                          ),
                          items: availableCategories.map((name) {
                            return DropdownMenuItem(
                              value: name,
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: saving
                              ? null
                              : (value) {
                            if (value != null) {
                              updateDialog(() {
                                selectedCategory = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                              final picked =
                              await showDatePicker(
                                context: dialogContext,
                                initialDate: selectedDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );

                              if (picked == null) return;

                              updateDialog(() {
                                selectedDate = DateTime(
                                  picked.year,
                                  picked.month,
                                  picked.day,
                                  tx.date.hour,
                                  tx.date.minute,
                                  tx.date.second,
                                );
                              });
                            },
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                            ),
                            label: Text(_date(selectedDate)),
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
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                    foregroundColor: bg,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    updateDialog(() => saving = true);

                    try {
                      final updated = model.Transaction(
                        id: tx.id,
                        title: titleController.text.trim(),
                        amount: double.parse(
                          amountController.text.trim(),
                        ),
                        category: selectedCategory,
                        date: selectedDate,
                      );

                      await DatabaseHelper.instance
                          .updateTransaction(updated);

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (e) {
                      if (!dialogContext.mounted) return;

                      updateDialog(() => saving = false);

                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(
                        SnackBar(
                          content: Text('Save failed: $e'),
                          backgroundColor: danger,
                        ),
                      );
                    }
                  },
                  icon: saving
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    saving ? 'Saving...' : 'Save Changes',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      await _load();
      _message('Expense updated successfully');
    }
  }

  // ==========================================================
  // DELETE TRANSACTION
  // ==========================================================

  Future<void> _deleteTransaction(
      model.Transaction tx,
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
            'Are you sure you want to delete "${tx.title}"?\n\n'
                'This action cannot be undone.',
            style: const TextStyle(color: muted),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton.icon(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              style: TextButton.styleFrom(
                foregroundColor: danger,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.instance
          .deleteTransaction(tx.id);

      if (!mounted) return;

      await _load();

      _message('Expense deleted successfully');
    } catch (e) {
      _message('Delete failed: $e', error: true);
    }
  }

  // ==========================================================
  // TRANSACTION DETAILS
  // ==========================================================

  Future<void> _showDetails(model.Transaction tx) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 550,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surface2,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        _categoryIcon(tx.category),
                        color: _categoryColor(tx.category),
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      tx.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _money(tx.amount),
                      style: const TextStyle(
                        color: emerald,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _detailLine('Category', tx.category),
                    _detailLine('Date', _date(tx.date)),
                    _detailLine('Transaction ID', tx.id),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _editTransaction(tx);
                            },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _deleteTransaction(tx);
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: danger,
                              side: const BorderSide(color: danger),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: muted),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SUMMARY CARDS
  // ==========================================================

  Widget _statCard(
      String label,
      String value,
      IconData icon,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: emerald, size: 24),
          const SizedBox(height: 12),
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

  Widget _summary(List<model.Transaction> items) {
    final total = items.fold<double>(
      0,
          (sum, tx) => sum + tx.amount,
    );

    final count = items.length;
    final average = count == 0 ? 0.0 : total / count;

    final highest = items.isEmpty
        ? 0.0
        : items
        .map((tx) => tx.amount)
        .reduce((a, b) => a > b ? a : b);

    final cards = [
      _statCard(
        'Total Spending',
        _money(total),
        Icons.wallet_outlined,
      ),
      _statCard(
        'Transactions',
        '$count',
        Icons.receipt_long_outlined,
      ),
      _statCard(
        'Average Expense',
        _money(average),
        Icons.analytics_outlined,
      ),
      _statCard(
        'Highest Expense',
        _money(highest),
        Icons.trending_up_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 360
            ? 2
            : 1;

        const gap = 12.0;
        final width =
            (constraints.maxWidth - gap * (columns - 1)) /
                columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }

  // ==========================================================
  // FILTER CONTROLS
  // ==========================================================

  Widget _dropdown(
      String label,
      String value,
      List<String> options,
      ValueChanged<String?> onChanged,
      ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      key: ValueKey('$label:$value'),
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
        return DropdownMenuItem(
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

  Widget _filters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panel(),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            style: const TextStyle(color: white),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.search,
                color: muted,
              ),
              hintText: 'Search title, category or amount',
              hintStyle: const TextStyle(color: muted),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                onPressed: _searchController.clear,
                icon: const Icon(
                  Icons.close,
                  color: muted,
                ),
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
                'Category',
                _category,
                _categories,
                    (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              );

              final dateFilter = _dropdown(
                'Date',
                _period,
                const [
                  'All time',
                  'Today',
                  'Last 7 days',
                  'This month',
                  'Custom range',
                ],
                    (value) {
                  if (value == 'Custom range') {
                    _pickRange();
                  } else if (value != null) {
                    setState(() => _period = value);
                  }
                },
              );

              final sortFilter = _dropdown(
                'Sort by',
                _sort,
                const [
                  'Newest first',
                  'Oldest first',
                  'Highest amount',
                  'Lowest amount',
                ],
                    (value) {
                  if (value != null) {
                    setState(() => _sort = value);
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _showAmountFilter,
                icon: const Icon(
                  Icons.filter_alt_outlined,
                  size: 18,
                ),
                label: Text(
                  _minimumAmount != null ||
                      _maximumAmount != null
                      ? 'Amount filter active'
                      : 'Amount range',
                ),
              ),
              if (_period == 'Custom range' &&
                  _range != null)
                OutlinedButton.icon(
                  onPressed: _pickRange,
                  icon: const Icon(
                    Icons.date_range_outlined,
                    size: 18,
                  ),
                  label: Text(
                    '${_date(_range!.start)} - '
                        '${_date(_range!.end)}',
                  ),
                ),
              TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(
                  Icons.restart_alt_rounded,
                ),
                label: const Text('Reset filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // TRANSACTION CARD
  // ==========================================================

  Widget _transactionCard(model.Transaction tx) {
    final color = _categoryColor(tx.category);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _panel(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showDetails(tx),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _categoryIcon(tx.category),
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${tx.category} • ${_date(tx.date)}',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _money(tx.amount),
                      style: const TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit expense',
                          onPressed: () =>
                              _editTransaction(tx),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: emerald,
                            size: 19,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete expense',
                          onPressed: () =>
                              _deleteTransaction(tx),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: danger,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // GROUP BY DATE
  // ==========================================================

  String _groupName(DateTime date) {
    final today = _day(DateTime.now());
    final current = _day(date);

    final difference = today.difference(current).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';

    final weekStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );

    if (!current.isBefore(weekStart) &&
        !current.isAfter(today)) {
      return 'This Week';
    }

    return 'Earlier';
  }

  List<Widget> _groupedList(
      List<model.Transaction> items,
      ) {
    final groups = <String, List<model.Transaction>>{
      'Today': [],
      'Yesterday': [],
      'This Week': [],
      'Earlier': [],
    };

    for (final tx in items) {
      groups[_groupName(tx.date)]!.add(tx);
    }

    final widgets = <Widget>[];

    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;

      final total = entry.value.fold<double>(
        0,
            (sum, tx) => sum + tx.amount,
      );

      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    color: white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                _money(total),
                style: const TextStyle(
                  color: emerald,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );

      for (final tx in entry.value) {
        widgets.add(_transactionCard(tx));
      }
    }

    return widgets;
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: _panel(),
      child: const Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            color: muted,
            size: 46,
          ),
          SizedBox(height: 14),
          Text(
            'No expenses found',
            style: TextStyle(
              color: white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try changing your search or filters.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // MAIN SCREEN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final transactions = _filtered;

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
            'Transaction History',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: emerald,
          onRefresh: _load,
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
                    padding: EdgeInsets.all(
                      mobile ? 14 : 28,
                    ),
                    children: [
                      Text(
                        'Track every rupee',
                        style: TextStyle(
                          color: white,
                          fontSize: mobile ? 24 : 29,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Search, filter and manage your expenses.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 22),
                      _summary(transactions),
                      const SizedBox(height: 22),
                      _filters(),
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
                      else if (_loadError != null)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: _panel(),
                          child: Column(
                            children: [
                              Text(
                                'Could not load transactions:\n'
                                    '$_loadError',
                                style: const TextStyle(
                                  color: danger,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _load,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      else if (transactions.isEmpty)
                          _emptyState()
                        else
                          ..._groupedList(transactions),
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
