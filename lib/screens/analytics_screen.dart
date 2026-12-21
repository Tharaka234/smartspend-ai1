
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/transaction.dart' as model;
import '../services/database_helper.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const surface2 = Color(0xFF17333A);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);
  static const red = Color(0xFFFF8588);

  static const months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  List<model.Transaction> _allTransactions = [];
  bool _loading = true;
  String? _error;

  String? _selectedCategory;

  final Map<String, Color> _categoryColors = {
    'Food': const Color(0xFF19C99B),
    'Transport': const Color(0xFF69B8FF),
    'Shopping': const Color(0xFFD5A5FF),
    'Entertainment': const Color(0xFFFF9AC6),
    'Bills': const Color(0xFFFFBE69),
    'Health': const Color(0xFFFF8588),
    'Education': const Color(0xFF7BA9FF),
    'Groceries': const Color(0xFF9DDF87),
  };

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await DatabaseHelper.instance.getTransactions();

      if (!mounted) return;

      setState(() {
        _allTransactions = data;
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

  void _changeMonth(int offset) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + offset,
      );
      _selectedCategory = null;
    });
  }

  bool _isSameMonth(DateTime date, DateTime month) {
    return date.year == month.year &&
        date.month == month.month;
  }

  List<model.Transaction> _transactionsForMonth(
      DateTime month,
      ) {
    return _allTransactions
        .where((tx) => _isSameMonth(tx.date, month))
        .toList();
  }

  double _sum(List<model.Transaction> transactions) {
    return transactions.fold<double>(
      0,
          (sum, tx) => sum + tx.amount,
    );
  }

  String _money(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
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

  Color _colorFor(String category) {
    final key = category.trim().toLowerCase();

    for (final entry in _categoryColors.entries) {
      if (entry.key.toLowerCase() == key) {
        return entry.value;
      }
    }

    const palette = [
      Color(0xFF45B8AD),
      Color(0xFFB7A3FF),
      Color(0xFFFFB86B),
      Color(0xFF77C8E8),
      Color(0xFFDE8BA9),
    ];

    final hash = category.codeUnits.fold<int>(
      0,
          (value, code) => (value * 31 + code) & 0x7FFFFFFF,
    );

    return palette[hash % palette.length];
  }

  Map<String, double> _categoryTotals(
      List<model.Transaction> transactions,
      ) {
    final totals = <String, double>{};

    for (final tx in transactions) {
      totals.update(
        tx.category,
            (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }

    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Map.fromEntries(entries);
  }

  List<double> _dailyTotals(
      List<model.Transaction> transactions,
      ) {
    final days = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    ).day;

    final values = List<double>.filled(days, 0);

    for (final tx in transactions) {
      values[tx.date.day - 1] += tx.amount;
    }

    return values;
  }

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border),
    );
  }

  Widget _sectionTitle(
      String title,
      String subtitle,
      IconData icon,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: emerald.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: emerald, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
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
  }

  Widget _summaryCard(
      String title,
      String value,
      IconData icon,
      ) {
    return Container(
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
            child: Icon(icon, color: emerald, size: 22),
          ),
          const SizedBox(height: 15),
          Text(
            title,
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
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(
      List<model.Transaction> transactions,
      ) {
    final total = _sum(transactions);
    final count = transactions.length;

    final daysInMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    ).day;

    final dailyAverage = total / daysInMonth;

    final highest = transactions.isEmpty
        ? 0.0
        : transactions
        .map((tx) => tx.amount)
        .reduce(math.max);

    final cards = [
      _summaryCard(
        'Monthly Spending',
        _money(total),
        Icons.account_balance_wallet_outlined,
      ),
      _summaryCard(
        'Transactions',
        '$count',
        Icons.receipt_long_outlined,
      ),
      _summaryCard(
        'Daily Average',
        _money(dailyAverage),
        Icons.analytics_outlined,
      ),
      _summaryCard(
        'Highest Expense',
        _money(highest),
        Icons.trending_up_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 850
            ? 4
            : width >= 330
            ? 2
            : 1;

        const gap = 12.0;

        final itemWidth =
            (width - (columns - 1) * gap) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards.map((card) {
            return SizedBox(
              width: itemWidth,
              child: card,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildMonthSelector() {
    final monthText =
        '${months[_selectedMonth.month - 1]} ${_selectedMonth.year}';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: _panelDecoration(),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => _changeMonth(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: white,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'REPORTING PERIOD',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  monthText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => _changeMonth(1),
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChart(
      List<model.Transaction> transactions,
      ) {
    final totals = _categoryTotals(transactions);
    final total = _sum(transactions);

    final segments = totals.entries.map((entry) {
      return _DonutSegment(
        value: entry.value,
        color: _colorFor(entry.key),
      );
    }).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Category Breakdown',
            'Where your money goes',
            Icons.donut_large_rounded,
          ),
          const SizedBox(height: 25),
          if (total <= 0)
            _emptyChart()
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 520;

                final chart = SizedBox(
                  width: 210,
                  height: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(210, 210),
                        painter: _DonutPainter(
                          segments: segments,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'TOTAL',
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _money(total),
                              style: const TextStyle(
                                color: white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                final legend = Column(
                  children: totals.entries.map((entry) {
                    final percentage =
                        entry.value / total * 100;

                    final selected =
                        _selectedCategory == entry.key;

                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: 10,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _selectedCategory = selected
                                ? null
                                : entry.key;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: selected
                                ? surface2
                                : Colors.transparent,
                            borderRadius:
                            BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _colorFor(entry.key),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    color: white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '${percentage.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );

                if (compact) {
                  return Column(
                    children: [
                      Center(child: chart),
                      const SizedBox(height: 20),
                      legend,
                    ],
                  );
                }

                return Row(
                  children: [
                    chart,
                    const SizedBox(width: 25),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
          if (_selectedCategory != null && total > 0) ...[
            const Divider(color: border),
            const SizedBox(height: 8),
            Text(
              'Selected: $_selectedCategory — '
                  '${_money(totals[_selectedCategory] ?? 0)}',
              style: const TextStyle(
                color: emerald,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyTrend(
      List<model.Transaction> transactions,
      ) {
    final values = _dailyTotals(transactions);
    final maxValue = values.reduce(math.max);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Daily Spending Trend',
            'Daily expense activity for the selected month',
            Icons.show_chart_rounded,
          ),
          const SizedBox(height: 24),
          if (maxValue == 0)
            _emptyChart()
          else ...[
            SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrendPainter(
                  values: values,
                  lineColor: emerald,
                  gridColor: border,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Start of month',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                Text(
                  'End of month',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthlyComparison(
      List<model.Transaction> current,
      ) {
    final previousMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month - 1,
    );

    final previous = _transactionsForMonth(previousMonth);

    final currentTotal = _sum(current);
    final previousTotal = _sum(previous);

    final maxAmount = math.max(
      math.max(currentTotal, previousTotal),
      1.0,
    );

    final difference = currentTotal - previousTotal;

    String comparison;

    if (previousTotal == 0) {
      comparison = currentTotal == 0
          ? 'No spending recorded in either month'
          : 'No spending recorded in the previous month';
    } else {
      final percentage =
          (difference.abs() / previousTotal) * 100;

      comparison =
      '${percentage.toStringAsFixed(1)}% '
          '${difference > 0 ? 'more' : difference < 0 ? 'less' : 'change'} '
          'than previous month';

      if (difference == 0) {
        comparison = 'Same spending as previous month';
      }
    }

    Widget comparisonBar(
        String label,
        double amount,
        Color color,
        ) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                _money(amount),
                style: const TextStyle(
                  color: white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (amount / maxAmount).clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: surface2,
              valueColor: AlwaysStoppedAnimation<Color>(
                color,
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Monthly Comparison',
            'Compare spending with the previous month',
            Icons.compare_arrows_rounded,
          ),
          const SizedBox(height: 25),
          comparisonBar(
            '${months[_selectedMonth.month - 1]} '
                '${_selectedMonth.year}',
            currentTotal,
            emerald,
          ),
          const SizedBox(height: 22),
          comparisonBar(
            '${months[previousMonth.month - 1]} '
                '${previousMonth.year}',
            previousTotal,
            const Color(0xFF69B8FF),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Icon(
                difference > 0
                    ? Icons.trending_up_rounded
                    : difference < 0
                    ? Icons.trending_down_rounded
                    : Icons.remove_rounded,
                color: difference > 0 ? red : emerald,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  comparison,
                  style: const TextStyle(
                    color: white,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyChart() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 45),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.insert_chart_outlined_rounded,
              color: muted,
              size: 42,
            ),
            SizedBox(height: 12),
            Text(
              'No spending data for this month',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions =
    _transactionsForMonth(_selectedMonth);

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
            'Analytics & Reports',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh analytics',
              onPressed: _loading ? null : _loadTransactions,
              icon: const Icon(Icons.refresh_rounded),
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
                      constraints.maxWidth < 650;

                  return ListView(
                    physics:
                    const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      mobile ? 14 : 26,
                      20,
                      mobile ? 14 : 26,
                      30,
                    ),
                    children: [
                      Text(
                        'Understand your spending',
                        style: TextStyle(
                          color: white,
                          fontSize: mobile ? 23 : 29,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Explore your expenses and discover trends.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 22),
                      _buildMonthSelector(),
                      const SizedBox(height: 20),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(60),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: emerald,
                            ),
                          ),
                        )
                      else if (_error != null)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: _panelDecoration(),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: red,
                                size: 32,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Could not load transactions:\n$_error',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: white,
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loadTransactions,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        )
                      else ...[
                          _buildSummary(transactions),
                          const SizedBox(height: 20),
                          if (mobile) ...[
                            _buildCategoryChart(transactions),
                            const SizedBox(height: 20),
                            _buildDailyTrend(transactions),
                          ] else
                            Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildCategoryChart(
                                    transactions,
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: _buildDailyTrend(
                                    transactions,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 20),
                          _buildMonthlyComparison(transactions),
                        ],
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

// ============================================================
// DONUT CHART
// ============================================================

class _DonutSegment {
  final double value;
  final Color color;

  const _DonutSegment({
    required this.value,
    required this.color,
  });
}

class _DonutPainter extends CustomPainter {
  final List<_DonutSegment> segments;

  const _DonutPainter({
    required this.segments,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(
      0,
          (sum, segment) => sum + segment.value,
    );

    if (total <= 0) return;

    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius =
        math.min(size.width, size.height) / 2 - 15;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.butt;

    double startAngle = -math.pi / 2;

    for (final segment in segments) {
      final sweep = segment.value / total * 2 * math.pi;

      paint.color = segment.color;

      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        paint,
      );

      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    if (oldDelegate.segments.length != segments.length) {
      return true;
    }

    for (int i = 0; i < segments.length; i++) {
      if (oldDelegate.segments[i].value != segments[i].value ||
          oldDelegate.segments[i].color != segments[i].color) {
        return true;
      }
    }

    return false;
  }
}

// ============================================================
// DAILY TREND LINE CHART
// ============================================================

class _TrendPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;

  const _TrendPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const left = 12.0;
    const right = 12.0;
    const top = 12.0;
    const bottom = 16.0;

    final width = size.width - left - right;
    final height = size.height - top - bottom;

    if (width <= 0 || height <= 0) return;

    final maxValue = values.reduce(math.max);

    if (maxValue <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final y = top + height * i / 4;

      canvas.drawLine(
        Offset(left, y),
        Offset(left + width, y),
        gridPaint,
      );
    }

    final path = Path();

    for (int i = 0; i < values.length; i++) {
      final x = left +
          (values.length == 1
              ? width / 2
              : i / (values.length - 1) * width);

      final y = top +
          height -
          (values[i] / maxValue * height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;

      final x = left +
          (values.length == 1
              ? width / 2
              : i / (values.length - 1) * width);

      final y = top +
          height -
          (values[i] / maxValue * height);

      canvas.drawCircle(
        Offset(x, y),
        3.5,
        pointPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    if (oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.values.length != values.length) {
      return true;
    }

    for (int i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) {
        return true;
      }
    }

    return false;
  }
}
