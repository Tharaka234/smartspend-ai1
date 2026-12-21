
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ============================================================
// SMARTSPEND AI - PREMIUM ADD EXPENSE V2
// Responsive Android / Desktop / Web
// ============================================================

class NewTransaction extends StatefulWidget {
  final Future<bool> Function(
      String title,
      double amount,
      String category,
      ) onAddTx;

  const NewTransaction({
    super.key,
    required this.onAddTx,
  });

  @override
  State<NewTransaction> createState() => _NewTransactionState();
}

class _NewTransactionState extends State<NewTransaction> {
  // ==========================================================
  // COLORS
  // ==========================================================

  static const Color primary = Color(0xFF087F69);
  static const Color darkGreen = Color(0xFF123E36);
  static const Color background = Color(0xFFF6F9F8);
  static const Color textDark = Color(0xFF122A28);
  static const Color textGrey = Color(0xFF71847E);
  static const Color fieldBorder = Color(0xFFE7EFEB);

  // ==========================================================
  // CONTROLLERS
  // ==========================================================

  final TextEditingController _titleController =
  TextEditingController();

  final TextEditingController _amountController =
  TextEditingController();

  final GlobalKey<FormState> _formKey =
  GlobalKey<FormState>();

  String _selectedCategory = 'Food';
  bool _isSaving = false;

  // ==========================================================
  // EXPENSE CATEGORIES
  // ==========================================================

  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Food',
      'icon': Icons.restaurant_rounded,
      'color': const Color(0xFFFFF0E5),
      'iconColor': const Color(0xFFE88945),
    },
    {
      'name': 'Transport',
      'icon': Icons.directions_car_rounded,
      'color': const Color(0xFFE8F1FF),
      'iconColor': const Color(0xFF528CE0),
    },
    {
      'name': 'Shopping',
      'icon': Icons.shopping_bag_rounded,
      'color': const Color(0xFFF2E9FF),
      'iconColor': const Color(0xFF9567D8),
    },
    {
      'name': 'Entertainment',
      'icon': Icons.movie_rounded,
      'color': const Color(0xFFFFE8F3),
      'iconColor': const Color(0xFFD66AA1),
    },
    {
      'name': 'Bills',
      'icon': Icons.receipt_long_rounded,
      'color': const Color(0xFFFFE9E9),
      'iconColor': const Color(0xFFE06C6C),
    },
    {
      'name': 'Health',
      'icon': Icons.favorite_rounded,
      'color': const Color(0xFFFFE8ED),
      'iconColor': const Color(0xFFE75F77),
    },
    {
      'name': 'Education',
      'icon': Icons.school_rounded,
      'color': const Color(0xFFE7F0FF),
      'iconColor': const Color(0xFF508BE6),
    },
    {
      'name': 'Groceries',
      'icon': Icons.local_grocery_store_rounded,
      'color': const Color(0xFFE1F6ED),
      'iconColor': const Color(0xFF279C72),
    },
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  // ==========================================================
  // SAVE EXPENSE - PRESERVE EXISTING SQLITE CALLBACK
  // ==========================================================

  Future<void> _saveExpense() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String title = _titleController.text.trim();

    final double? amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showError('Please enter a valid amount.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Existing FinanceDashboard callback.
      // SQLite saving is handled by the parent screen.
      final bool success = await widget.onAddTx(
        title,
        amount,
        _selectedCategory,
      );

      if (!mounted) return;

      if (success) {
        Navigator.of(context).pop();
      } else {
        _showError('Expense could not be saved. Please try again.');
      }
    } catch (error, stackTrace) {
      debugPrint('Add expense error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _showError('Could not save expense: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ==========================================================
  // ERROR MESSAGE
  // ==========================================================

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFB93845),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ==========================================================
  // MAIN BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final double keyboardHeight = media.viewInsets.bottom;
    final double screenHeight = media.size.height;
    final double screenWidth = media.size.width;

    final double maxSheetWidth =
    screenWidth >= 800 ? 720 : screenWidth;

    final double maxSheetHeight =
    (screenHeight * 0.92 - keyboardHeight)
        .clamp(0.0, screenHeight)
        .toDouble();

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxSheetWidth,
            maxHeight: maxSheetHeight,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(30),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(),

                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      24,
                      22,
                      30,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          _buildAmountSection(),

                          const SizedBox(height: 28),

                          _buildTitleSection(),

                          const SizedBox(height: 28),

                          _buildCategorySection(),

                          const SizedBox(height: 28),

                          _buildDateSection(),

                          const SizedBox(height: 32),

                          _buildSaveButton(),

                          const SizedBox(height: 14),

                          const Center(
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 14,
                                  color: textGrey,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Your expense is stored locally on this device',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: textGrey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // PREMIUM HEADER
  // ==========================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            darkGreen,
            primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white38,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.add_card_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add New Expense',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Keep track of every rupee',
                      style: TextStyle(
                        color: Color(0xFFC9E8DE),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Close',
                onPressed: _isSaving
                    ? null
                    : () => Navigator.of(context).pop(),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // AMOUNT INPUT
  // ==========================================================

  Widget _buildAmountSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: fieldBorder),
      ),
      child: Column(
        children: [
          const Text(
            'HOW MUCH DID YOU SPEND?',
            style: TextStyle(
              color: textGrey,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Rs.',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),

              const SizedBox(width: 10),

              Flexible(
                child: TextFormField(
                  controller: _amountController,
                  enabled: !_isSaving,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}$'),
                    ),
                  ],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: Color(0xFFB8C9C3),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(
                      (value ?? '').trim(),
                    );

                    if (amount == null ||
                        !amount.isFinite ||
                        amount <= 0) {
                      return 'Enter a valid amount';
                    }

                    return null;
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          const Text(
            'Enter the amount in Sri Lankan Rupees',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textGrey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // EXPENSE TITLE
  // ==========================================================

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          'Expense Details',
          Icons.edit_note_rounded,
        ),

        const SizedBox(height: 12),

        TextFormField(
          controller: _titleController,
          enabled: !_isSaving,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 60,
          style: const TextStyle(
            color: textDark,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: 'e.g. Lunch, Fuel, Shopping',
            hintStyle: const TextStyle(
              color: textGrey,
              fontSize: 13,
              fontWeight: FontWeight.normal,
            ),
            prefixIcon: const Icon(
              Icons.receipt_long_outlined,
              color: primary,
            ),
            filled: true,
            fillColor: Colors.white,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              vertical: 20,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: primary,
                width: 1.5,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter an expense title';
            }

            return null;
          },
        ),
      ],
    );
  }

  // ==========================================================
  // RESPONSIVE CATEGORY SELECTOR
  // ==========================================================

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          'Select Category',
          Icons.grid_view_rounded,
        ),

        const SizedBox(height: 14),

        LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;

            final int columns = width >= 650
                ? 4
                : width >= 470
                ? 3
                : width >= 270
                ? 2
                : 1;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _categories.length,
              gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 94,
              ),
              itemBuilder: (context, index) {
                final category = _categories[index];

                final String name =
                category['name'] as String;

                final IconData icon =
                category['icon'] as IconData;

                final Color bgColor =
                category['color'] as Color;

                final Color iconColor =
                category['iconColor'] as Color;

                final bool selected =
                    _selectedCategory == name;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _isSaving
                        ? null
                        : () {
                      setState(() {
                        _selectedCategory = name;
                      });

                      HapticFeedback.selectionClick();
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedContainer(
                      duration:
                      const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE7F7F0)
                            : Colors.white,
                        borderRadius:
                        BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? primary
                              : fieldBorder,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                            child: Icon(
                              icon,
                              color: iconColor,
                              size: 20,
                            ),
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected
                                    ? primary
                                    : textDark,
                              ),
                            ),
                          ),

                          if (selected)
                            const Padding(
                              padding: EdgeInsets.only(left: 3),
                              child: Icon(
                                Icons.check_circle_rounded,
                                color: primary,
                                size: 17,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: primary,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Selected: $_selectedCategory',
                style: const TextStyle(
                  color: primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  // TRANSACTION DATE
  // ==========================================================

  Widget _buildDateSection() {
    final now = DateTime.now();

    final String date =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          'Transaction Date',
          Icons.calendar_month_rounded,
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: fieldBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.today_rounded,
                color: primary,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  date,
                  style: const TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F7F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Today',
                  style: TextStyle(
                    color: primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SAVE BUTTON
  // ==========================================================

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: FilledButton(
        onPressed: _isSaving ? null : _saveExpense,
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          disabledBackgroundColor:
          primary.withValues(alpha: 0.6),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child: _isSaving
            ? const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 21,
              height: 21,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Saving Expense...',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 22,
            ),
            SizedBox(width: 10),
            Text(
              'Save Expense',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // SECTION LABEL
  // ==========================================================

  Widget _sectionLabel(
      String title,
      IconData icon,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: primary,
          size: 20,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: textDark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
