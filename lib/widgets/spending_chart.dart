
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/transaction.dart';

class SpendingChart extends StatefulWidget {
  final List<Transaction> transactions;

  const SpendingChart({
    super.key,
    required this.transactions,
  });

  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart> {
  int touchedIndex = -1;

  static const Color background = Color(0xFF062B27);
  static const Color mint = Color(0xFF21D6A5);
  static const Color secondaryText = Color(0xFF9BBAB1);

  static const List<Color> chartColors = [
    Color(0xFF20D6A5),
    Color(0xFF319BFF),
    Color(0xFFFFA726),
    Color(0xFFFF5B62),
    Color(0xFFA56BFF),
    Color(0xFFFF70B8),
    Color(0xFF24C6D9),
  ];

  String money(double amount) {
    return 'Rs. ${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, double> totals = {};

    for (final tx in widget.transactions) {
      if (tx.amount <= 0) continue;

      totals.update(
        tx.category,
            (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }

    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final totalSpent = entries.fold<double>(
      0,
          (sum, item) => sum + item.value,
    );

    if (entries.isEmpty || totalSpent <= 0) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Center(
          child: Text(
            'No spending data yet',
            style: TextStyle(color: secondaryText),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 520;

        final chart = SizedBox(
          height: wide ? 260 : 225,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  centerSpaceRadius: wide ? 65 : 58,
                  sectionsSpace: 3,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response?.touchedSection == null) {
                        setState(() => touchedIndex = -1);
                        return;
                      }

                      setState(() {
                        touchedIndex = response!
                            .touchedSection!
                            .touchedSectionIndex;
                      });
                    },
                  ),
                  sections: List.generate(entries.length, (i) {
                    final entry = entries[i];
                    final percentage =
                        (entry.value / totalSpent) * 100;
                    final selected = touchedIndex == i;

                    return PieChartSectionData(
                      color: chartColors[i % chartColors.length],
                      value: entry.value,
                      title: percentage >= 7
                          ? '${percentage.toStringAsFixed(0)}%'
                          : '',
                      radius: selected ? 43 : 35,
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ),

              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'TOTAL SPENT',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      money(totalSpent),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final legend = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(entries.length, (i) {
            final entry = entries[i];
            final percentage =
                (entry.value / totalSpent) * 100;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: chartColors[i % chartColors.length],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.key,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: mint,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFF145047),
            ),
          ),
          child: wide
              ? Row(
            children: [
              Expanded(flex: 3, child: chart),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: legend),
            ],
          )
              : Column(
            children: [
              chart,
              const SizedBox(height: 8),
              legend,
            ],
          ),
        );
      },
    );
  }
}
