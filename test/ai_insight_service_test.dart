import 'package:flutter_test/flutter_test.dart';
import 'package:smart_spend/services/ai_insight_service.dart';
import 'package:smart_spend/services/spending_insights_service.dart';

SpendingInsights _sample({int categoryCount = 7}) {
  return SpendingInsights(
    currentMonthTotal: 12345.678,
    previousMonthTotal: 10000,
    monthlyChangePercent: 23.45678,
    averageTransaction: 500,
    highestExpense: 4000,
    transactionCount: 25,
    projectedMonthTotal: 30000,
    financialHealthScore: 72,
    categories: [
      for (var i = 0; i < categoryCount; i++)
        CategoryInsight(
          category: 'Category $i',
          amount: 1000.0 * (categoryCount - i),
          percentage: 10.123456,
          transactionCount: 3,
        ),
    ],
    dailySpending: [
      DailySpending(date: DateTime(2026, 11, 1), amount: 250),
    ],
    recommendations: const [
      SpendingRecommendation(
        title: 'Private title',
        description: 'Private description',
        type: 'tip',
      ),
    ],
    monthlyBudget: 40000,
    remainingBudget: 27654.32,
    dailyAverage: 587.9,
    budgetUsagePercent: 30.86,
  );
}

void main() {
  group('AiInsightService.buildSummary', () {
    test('rounds numbers to two decimals', () {
      final summary = AiInsightService.buildSummary(_sample());

      expect(summary['currentMonthTotal'], 12345.68);
      expect(summary['changeVsPreviousMonthPercent'], 23.46);
      expect(summary['budgetUsedPercent'], 30.86);
    });

    test('sends at most the top 5 categories', () {
      final summary = AiInsightService.buildSummary(_sample());

      expect((summary['topCategories'] as List).length, 5);
    });

    test('does not include raw or free-text data', () {
      final summary = AiInsightService.buildSummary(_sample());
      final text = summary.toString();

      expect(summary.containsKey('dailySpending'), isFalse);
      expect(summary.containsKey('recommendations'), isFalse);
      expect(text.contains('Private title'), isFalse);
      expect(text.contains('Private description'), isFalse);
    });
  });
}
