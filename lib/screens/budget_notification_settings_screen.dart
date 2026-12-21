
import 'package:flutter/material.dart';

import '../services/budget_alert_service.dart';

class BudgetNotificationSettingsScreen
    extends StatefulWidget {
  const BudgetNotificationSettingsScreen({super.key});

  @override
  State<BudgetNotificationSettingsScreen> createState() =>
      _BudgetNotificationSettingsScreenState();
}

class _BudgetNotificationSettingsScreenState
    extends State<BudgetNotificationSettingsScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);

  bool _loading = true;
  bool _saving = false;

  double _warningPercent = 80;
  bool _warningEnabled = true;
  bool _limitEnabled = true;
  bool _exceededEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings =
      await BudgetAlertService.loadSettings();

      if (!mounted) return;

      setState(() {
        _warningPercent = settings.warningPercent;
        _warningEnabled = settings.warningEnabled;
        _limitEnabled = settings.limitEnabled;
        _exceededEnabled = settings.exceededEnabled;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Could not load settings: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await BudgetAlertService.saveSettings(
        BudgetAlertSettings(
          warningPercent: _warningPercent,
          warningEnabled: _warningEnabled,
          limitEnabled: _limitEnabled,
          exceededEnabled: _exceededEnabled,
        ),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Unable to save settings: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _settingSwitch({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 5,
      ),
      activeThumbColor: emerald,
      secondary: Icon(icon, color: emerald),
      title: Text(
        title,
        style: const TextStyle(
          color: white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: muted,
          fontSize: 12,
        ),
      ),
      value: value,
      onChanged: onChanged,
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
          title: const Text('Notification Settings'),
        ),
        body: _loading
            ? const Center(
          child: CircularProgressIndicator(
            color: emerald,
          ),
        )
            : Center(
          child: ConstrainedBox(
            constraints:
            const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Budget Alerts',
                  style: TextStyle(
                    color: white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Customize how SmartSpend warns you '
                      'about your spending.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 22),
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius:
                    BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      _settingSwitch(
                        title: 'Budget Warnings',
                        subtitle:
                        'Alert when spending approaches '
                            'your budget.',
                        icon: Icons.warning_amber_rounded,
                        value: _warningEnabled,
                        onChanged: (value) {
                          setState(() =>
                          _warningEnabled = value);
                        },
                      ),
                      const Divider(color: border),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Warning Threshold',
                                    style: TextStyle(
                                      color: white,
                                      fontWeight:
                                      FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_warningPercent.toInt()}%',
                                  style: const TextStyle(
                                    color: emerald,
                                    fontWeight:
                                    FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              min: 50,
                              max: 95,
                              divisions: 9,
                              value: _warningPercent,
                              onChanged: _warningEnabled
                                  ? (value) {
                                setState(() {
                                  _warningPercent =
                                      value;
                                });
                              }
                                  : null,
                            ),
                            const Text(
                              'Choose between 50% and 95%.',
                              style: TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(color: border),
                      _settingSwitch(
                        title: 'Budget Limit Alerts',
                        subtitle:
                        'Alert when spending reaches 100%.',
                        icon: Icons.notifications_active_outlined,
                        value: _limitEnabled,
                        onChanged: (value) {
                          setState(() =>
                          _limitEnabled = value);
                        },
                      ),
                      const Divider(color: border),
                      _settingSwitch(
                        title: 'Overspending Alerts',
                        subtitle:
                        'Alert when spending exceeds 100%.',
                        icon: Icons.error_outline_rounded,
                        value: _exceededEnabled,
                        onChanged: (value) {
                          setState(() =>
                          _exceededEnabled = value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: emerald,
                      foregroundColor: bg,
                    ),
                    icon: const Icon(
                      Icons.save_outlined,
                    ),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : 'Save Settings',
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
}
