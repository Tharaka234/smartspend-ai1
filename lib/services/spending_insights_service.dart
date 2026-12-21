
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart' as model;
import 'database_helper.dart';

class CategoryInsight {
  final String category;
  final double amount;
  final double percentage;
  final int transactionCount;

  const CategoryInsight({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });
}

class DailySpending {
  final DateTime date;
  final double amount;

  const DailySpending({
    required this.date,
    required this.amount,
  });
}

class SpendingRecommendation {
  final String title;
  final String description;
  final String type;

  const SpendingRecommendation({
    required this.title,
    required this.description,
    required this.type,
  });
}

class SpendingInsights {
  final double currentMonthTotal;
  final double previousMonthTotal;
  final double monthlyChangePercent;
  final double averageTransaction;
  final double highestExpense;
  final int transactionCount;
  final double projectedMonthTotal;
  final int financialHealthScore;

  final List<CategoryInsight> categories;
  final List<DailySpending> dailySpending;
  final List<SpendingRecommendation> recommendations;

  // V9 Part 3
  final double previousSamePeriodTotal;
  final bool hasPreviousSamePeriodData;
  final double monthlyBudget;
  final double remainingBudget;
  final double projectedBudgetDifference;
  final double dailyAverage;
  final int comparisonDays;
  final int daysInMonth;
  final double budgetUsagePercent;

  const SpendingInsights({
    required this.currentMonthTotal,
    required this.previousMonthTotal,
    required this.monthlyChangePercent,
    required this.averageTransaction,
    required this.highestExpense,
    required this.transactionCount,
    required this.projectedMonthTotal,
    required this.financialHealthScore,
    required this.categories,
    required this.dailySpending,
    required this.recommendations,
    this.previousSamePeriodTotal = 0,
    this.hasPreviousSamePeriodData = false,
    this.monthlyBudget = 0,
    this.remainingBudget = 0,
    this.projectedBudgetDifference = 0,
    this.dailyAverage = 0,
    this.comparisonDays = 0,
    this.daysInMonth = 0,
    this.budgetUsagePercent = 0,
  });
}

class SpendingInsightsService {
  SpendingInsightsService._();

  static Future<SpendingInsights> generateInsights() async {
    final transactions =
    await DatabaseHelper.instance.getTransactions();

    final prefs = await SharedPreferences.getInstance();

    final budget = prefs.getDouble('monthly_budget') ?? 0;

    return calculateInsights(
      transactions,
      DateTime.now(),
      monthlyBudget: budget,
    );
  }

  static SpendingInsights calculateInsights(
      List<model.Transaction> transactions,
      DateTime now, {
        double monthlyBudget = 0,
      }) {
    final currentStart = DateTime(now.year, now.month);
    final nextStart = DateTime(now.year, now.month + 1);
    final previousStart = DateTime(now.year, now.month - 1);

    final daysInMonth =
        DateTime(now.year, now.month + 1, 0).day;

    final previousDaysInMonth =
        DateTime(now.year, now.month, 0).day;

    final comparisonDays =
    now.day < previousDaysInMonth
        ? now.day
        : previousDaysInMonth;

    final previousComparisonEnd = DateTime(
      previousStart.year,
      previousStart.month,
      comparisonDays + 1,
    );

    bool validExpense(model.Transaction tx) {
      return tx.amount.isFinite && tx.amount > 0;
    }

    final current = transactions.where((tx) {
      return validExpense(tx) &&
          !tx.date.isBefore(currentStart) &&
          tx.date.isBefore(nextStart) &&
          !tx.date.isAfter(now);
    }).toList();

    final previous = transactions.where((tx) {
      return validExpense(tx) &&
          !tx.date.isBefore(previousStart) &&
          tx.date.isBefore(currentStart);
    }).toList();

    final previousSamePeriod = previous.where((tx) {
      return tx.date.isBefore(previousComparisonEnd);
    }).toList();

    double total(List<model.Transaction> items) {
      return items.fold<double>(
        0,
            (sum, tx) => sum + tx.amount,
      );
    }

    final currentTotal = total(current);
    final previousTotal = total(previous);
    final previousSamePeriodTotal =
    total(previousSamePeriod);

    final hasPreviousData =
        previousSamePeriod.isNotEmpty;

    final count = current.length;

    final averageTransaction =
    count == 0 ? 0.0 : currentTotal / count;

    final highestExpense = current.isEmpty
        ? 0.0
        : current
        .map((tx) => tx.amount)
        .reduce((a, b) => a > b ? a : b);

    // Same elapsed calendar-day comparison.
    // A zero baseline cannot produce a meaningful
    // percentage increase.
    final monthlyChange =
    previousSamePeriodTotal > 0
        ? ((currentTotal - previousSamePeriodTotal) /
        previousSamePeriodTotal) *
        100
        : 0.0;

    // Calendar-day average projection.
    final dailyAverage = currentTotal / now.day;
    final projectedTotal =
        dailyAverage * daysInMonth;

    final hasBudget =
        monthlyBudget.isFinite && monthlyBudget > 0;

    final safeBudget = hasBudget ? monthlyBudget : 0.0;

    final remainingBudget =
    hasBudget ? safeBudget - currentTotal : 0.0;

    final projectedBudgetDifference =
    hasBudget ? safeBudget - projectedTotal : 0.0;

    final budgetUsagePercent =
    hasBudget ? currentTotal / safeBudget * 100 : 0.0;

    // CATEGORY BREAKDOWN
    final categoryTotals = <String, double>{};
    final categoryCounts = <String, int>{};

    for (final tx in current) {
      final category = tx.category.trim().isEmpty
          ? 'Other'
          : tx.category.trim();

      categoryTotals[category] =
          (categoryTotals[category] ?? 0) + tx.amount;

      categoryCounts[category] =
          (categoryCounts[category] ?? 0) + 1;
    }

    final categories = categoryTotals.entries.map((entry) {
      return CategoryInsight(
        category: entry.key,
        amount: entry.value,
        percentage: currentTotal > 0
            ? entry.value / currentTotal * 100
            : 0,
        transactionCount:
        categoryCounts[entry.key] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    // DAILY SPENDING
    final dailyTotals = <int, double>{};

    for (final tx in current) {
      dailyTotals[tx.date.day] =
          (dailyTotals[tx.date.day] ?? 0) + tx.amount;
    }

    final dailySpending = List.generate(
      now.day,
          (index) {
        final day = index + 1;

        return DailySpending(
          date: DateTime(now.year, now.month, day),
          amount: dailyTotals[day] ?? 0,
        );
      },
    );

    // FINANCIAL HEALTH SCORE
    //
    // This is an app-defined budget/spending
    // indicator, not a credit score.
    //
    // 50 base points
    // + up to 35 for budget control
    // + up to 15 for spending trend
    //
    // No score is calculated without a budget
    // and recorded expenses.

    int healthScore = 0;

    if (hasBudget && count > 0) {
      int budgetPoints;

      if (projectedTotal <= safeBudget * 0.8) {
        budgetPoints = 35;
      } else if (projectedTotal <= safeBudget) {
        budgetPoints = 28;
      } else if (projectedTotal <= safeBudget * 1.1) {
        budgetPoints = 18;
      } else if (projectedTotal <= safeBudget * 1.25) {
        budgetPoints = 8;
      } else {
        budgetPoints = 0;
      }

      // Actual overspending overrides
      // favorable projection points.
      if (currentTotal > safeBudget) {
        budgetPoints = 0;
      }

      int trendPoints = 8;

      if (previousSamePeriodTotal > 0) {
        if (monthlyChange <= -10) {
          trendPoints = 15;
        } else if (monthlyChange <= 10) {
          trendPoints = 12;
        } else if (monthlyChange <= 25) {
          trendPoints = 6;
        } else {
          trendPoints = 0;
        }
      }

      healthScore =
          (50 + budgetPoints + trendPoints).clamp(0, 100);
    }

    // RULE-BASED RECOMMENDATIONS
    final recommendations =
    <SpendingRecommendation>[];

    if (count == 0) {
      recommendations.add(
        const SpendingRecommendation(
          title: 'Start tracking expenses',
          description:
          'Record your expenses to unlock '
              'personalized spending insights.',
          type: 'info',
        ),
      );
    } else {
      if (!hasBudget) {
        recommendations.add(
          const SpendingRecommendation(
            title: 'Set a monthly budget',
            description:
            'Add a monthly budget to unlock '
                'budget-aware health scoring and forecasts.',
            type: 'info',
          ),
        );
      } else if (currentTotal > safeBudget) {
        recommendations.add(
          SpendingRecommendation(
            title: 'Monthly budget exceeded',
            description:
            'Your spending is Rs. '
                '${(currentTotal - safeBudget).toStringAsFixed(2)} '
                'above your monthly budget.',
            type: 'warning',
          ),
        );
      } else if (projectedTotal > safeBudget) {
        recommendations.add(
          SpendingRecommendation(
            title: 'Possible budget overspending',
            description:
            'At your current spending rate, '
                'you may exceed your budget by Rs. '
                '${(projectedTotal - safeBudget).toStringAsFixed(2)}.',
            type: 'warning',
          ),
        );
      } else {
        recommendations.add(
          const SpendingRecommendation(
            title: 'Budget forecast is on track',
            description:
            'Your projected monthly spending '
                'is within your current budget.',
            type: 'success',
          ),
        );
      }

      if (categories.isNotEmpty &&
          categories.first.percentage >= 35) {
        final top = categories.first;

        recommendations.add(
          SpendingRecommendation(
            title: 'Review ${top.category} spending',
            description:
            '${top.category} represents '
                '${top.percentage.toStringAsFixed(1)}% '
                'of your spending. Consider a '
                'category-specific weekly target.',
            type: 'warning',
          ),
        );
      }

      if (previousSamePeriodTotal > 0) {
        if (monthlyChange > 10) {
          recommendations.add(
            SpendingRecommendation(
              title: 'Spending increased',
              description:
              'You spent '
                  '${monthlyChange.toStringAsFixed(1)}% '
                  'more than the same period '
                  'last month.',
              type: 'warning',
            ),
          );
        } else if (monthlyChange < -10) {
          recommendations.add(
            SpendingRecommendation(
              title: 'Spending decreased',
              description:
              'You spent '
                  '${monthlyChange.abs().toStringAsFixed(1)}% '
                  'less than the same period '
                  'last month.',
              type: 'success',
            ),
          );
        }
      }

      if (count >= 3 &&
          highestExpense > averageTransaction * 3) {
        recommendations.add(
          const SpendingRecommendation(
            title: 'Large transaction detected',
            description:
            'Your largest expense is over three '
                'times your average transaction. '
                'Check whether it was planned.',
            type: 'info',
          ),
        );
      }
    }

    return SpendingInsights(
      currentMonthTotal: currentTotal,
      previousMonthTotal: previousTotal,
      previousSamePeriodTotal: previousSamePeriodTotal,
      hasPreviousSamePeriodData: hasPreviousData,
      monthlyChangePercent: monthlyChange,
      averageTransaction: averageTransaction,
      highestExpense: highestExpense,
      transactionCount: count,
      projectedMonthTotal: projectedTotal,
      financialHealthScore: healthScore,
      monthlyBudget: safeBudget,
      remainingBudget: remainingBudget,
      projectedBudgetDifference:
      projectedBudgetDifference,
      dailyAverage: dailyAverage,
      comparisonDays: comparisonDays,
      daysInMonth: daysInMonth,
      budgetUsagePercent: budgetUsagePercent,
      categories: categories,
      dailySpending: dailySpending,
      recommendations: recommendations,
    );
  }
}
