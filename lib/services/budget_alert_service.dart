
import 'package:shared_preferences/shared_preferences.dart';

import 'database_helper.dart';

class BudgetAlert {
  final String id;
  final String category;
  final String title;
  final String message;
  final double percentage;
  final String level;

  const BudgetAlert({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.percentage,
    required this.level,
  });
}

class BudgetAlertSettings {
  final double warningPercent;
  final bool warningEnabled;
  final bool limitEnabled;
  final bool exceededEnabled;

  const BudgetAlertSettings({
    this.warningPercent = 80,
    this.warningEnabled = true,
    this.limitEnabled = true,
    this.exceededEnabled = true,
  });
}

class BudgetAlertService {
  BudgetAlertService._();

  static const categories = [
    'Food',
    'Transport',
    'Shopping',
    'Entertainment',
    'Bills',
    'Health',
    'Education',
    'Groceries',
  ];

  static const _warningPercentKey =
      'budget_alert_warning_percent';
  static const _warningEnabledKey =
      'budget_alert_warning_enabled';
  static const _limitEnabledKey =
      'budget_alert_limit_enabled';
  static const _exceededEnabledKey =
      'budget_alert_exceeded_enabled';

  static String get monthId {
    final now = DateTime.now();
    return '${now.year}_${now.month}';
  }

  static String get readKey =>
      'budget_alerts_read_$monthId';

  static String budgetKey(String category) {
    final now = DateTime.now();
    return 'category_budget_${now.year}_${now.month}_$category';
  }

  static Future<BudgetAlertSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    return BudgetAlertSettings(
      warningPercent:
      prefs.getDouble(_warningPercentKey) ?? 80,
      warningEnabled:
      prefs.getBool(_warningEnabledKey) ?? true,
      limitEnabled:
      prefs.getBool(_limitEnabledKey) ?? true,
      exceededEnabled:
      prefs.getBool(_exceededEnabledKey) ?? true,
    );
  }

  static Future<void> saveSettings(
      BudgetAlertSettings settings,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(
      _warningPercentKey,
      settings.warningPercent,
    );

    await prefs.setBool(
      _warningEnabledKey,
      settings.warningEnabled,
    );

    await prefs.setBool(
      _limitEnabledKey,
      settings.limitEnabled,
    );

    await prefs.setBool(
      _exceededEnabledKey,
      settings.exceededEnabled,
    );
  }

  static Future<List<BudgetAlert>> getActiveAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = await loadSettings();
    final transactions =
    await DatabaseHelper.instance.getTransactions();

    final now = DateTime.now();
    final alerts = <BudgetAlert>[];

    for (final category in categories) {
      final budget =
          prefs.getDouble(budgetKey(category)) ?? 0.0;

      if (budget <= 0) continue;

      final spent = transactions.where((tx) {
        return tx.date.year == now.year &&
            tx.date.month == now.month &&
            tx.category.trim().toLowerCase() ==
                category.toLowerCase();
      }).fold<double>(
        0,
            (sum, tx) => sum + tx.amount,
      );

      final percentage = spent / budget * 100;

      late final String level;
      late final String title;
      late final String message;

      if (percentage > 100) {
        if (!settings.exceededEnabled) continue;

        level = 'exceeded';
        title = '$category budget exceeded';
        message =
        'You exceeded your $category budget by '
            'Rs. ${(spent - budget).toStringAsFixed(2)}.';
      } else if (percentage >= 100) {
        if (!settings.limitEnabled) continue;

        level = 'limit';
        title = '$category budget reached';
        message =
        'You have reached your $category budget '
            'of Rs. ${budget.toStringAsFixed(2)}.';
      } else if (percentage >= settings.warningPercent) {
        if (!settings.warningEnabled) continue;

        level = 'warning';
        title = '$category budget warning';
        message =
        'You have used ${percentage.toStringAsFixed(1)}% '
            'of your $category budget. '
            'Rs. ${(budget - spent).toStringAsFixed(2)} remains.';
      } else {
        continue;
      }

      alerts.add(
        BudgetAlert(
          id: '${monthId}_${category}_$level',
          category: category,
          title: title,
          message: message,
          percentage: percentage,
          level: level,
        ),
      );
    }

    alerts.sort(
          (a, b) => b.percentage.compareTo(a.percentage),
    );

    return alerts;
  }

  static Future<Set<String>> getReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(readKey) ?? []).toSet();
  }

  static Future<void> markRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = await getReadIds();

    ids.add(id);

    await prefs.setStringList(
      readKey,
      ids.toList(),
    );
  }

  static Future<void> markAllRead(
      List<BudgetAlert> alerts,
      ) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = await getReadIds();

    ids.addAll(alerts.map((alert) => alert.id));

    await prefs.setStringList(
      readKey,
      ids.toList(),
    );
  }

  static Future<int> getUnreadCount() async {
    final alerts = await getActiveAlerts();
    final readIds = await getReadIds();

    return alerts
        .where((alert) => !readIds.contains(alert.id))
        .length;
  }
}
