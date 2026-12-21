
import 'package:flutter/material.dart';

import '../services/budget_alert_service.dart';
import 'budget_notification_settings_screen.dart';

class BudgetNotificationScreen extends StatefulWidget {
  const BudgetNotificationScreen({super.key});

  @override
  State<BudgetNotificationScreen> createState() =>
      _BudgetNotificationScreenState();
}

class _BudgetNotificationScreenState
    extends State<BudgetNotificationScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const surface2 = Color(0xFF17333A);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);
  static const warning = Color(0xFFFFBE69);
  static const danger = Color(0xFFFF8588);

  bool _loading = true;
  String? _error;
  List<BudgetAlert> _alerts = [];
  Set<String> _readIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final alerts =
      await BudgetAlertService.getActiveAlerts();
      final readIds =
      await BudgetAlertService.getReadIds();

      if (!mounted) return;

      setState(() {
        _alerts = alerts;
        _readIds = readIds;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  int get _unreadCount => _alerts
      .where((alert) => !_readIds.contains(alert.id))
      .length;

  Future<void> _markRead(String id) async {
    try {
      await BudgetAlertService.markRead(id);

      if (!mounted) return;
      setState(() => _readIds.add(id));
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await BudgetAlertService.markAllRead(_alerts);

      if (!mounted) return;

      setState(() {
        _readIds.addAll(
          _alerts.map((alert) => alert.id),
        );
      });
    } catch (e) {
      _showError(e);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Unable to save: $error'),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
        const BudgetNotificationSettingsScreen(),
      ),
    );

    if (!mounted) return;
    await _load();
  }

  Color _color(BudgetAlert alert) =>
      alert.level == 'warning' ? warning : danger;

  IconData _icon(BudgetAlert alert) {
    return alert.level == 'warning'
        ? Icons.notifications_active_outlined
        : Icons.error_outline_rounded;
  }

  Widget _alertCard(BudgetAlert alert) {
    final read = _readIds.contains(alert.id);
    final color = _color(alert);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: read ? surface : surface2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: read
              ? border
              : color.withValues(alpha: 0.45),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _markRead(alert.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _icon(alert),
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            alert.title,
                            style: const TextStyle(
                              color: white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (!read)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: emerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      alert.message,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          '${alert.percentage.toStringAsFixed(1)}% used',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          read ? 'Read' : 'Tap to mark read',
                          style: const TextStyle(
                            color: muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (alert.percentage / 100)
                            .clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: border,
                        valueColor:
                        AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
          title: const Text('Notifications'),
          actions: [
            IconButton(
              tooltip: 'Notification Settings',
              onPressed: _openSettings,
              icon: const Icon(
                Icons.settings_outlined,
              ),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: emerald,
          onRefresh: _load,
          child: Center(
            child: ConstrainedBox(
              constraints:
              const BoxConstraints(maxWidth: 900),
              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF17463F),
                          Color(0xFF10252D),
                        ],
                      ),
                      borderRadius:
                      BorderRadius.circular(22),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: emerald,
                          size: 32,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Budget Notifications',
                                style: TextStyle(
                                  color: white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '$_unreadCount unread • '
                                    '${_alerts.length} active alerts',
                                style: const TextStyle(
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Active Alerts',
                          style: TextStyle(
                            color: white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (_unreadCount > 0)
                        TextButton(
                          onPressed: _markAllRead,
                          child: const Text('Mark all read'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                    Column(
                      children: [
                        Text(
                          'Unable to load alerts: $_error',
                          style: const TextStyle(
                            color: danger,
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  else if (_alerts.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(36),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius:
                          BorderRadius.circular(20),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: emerald,
                              size: 48,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'All budgets are on track!',
                              style: TextStyle(
                                color: white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No active budget alerts.',
                              style: TextStyle(color: muted),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._alerts.map(_alertCard),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
