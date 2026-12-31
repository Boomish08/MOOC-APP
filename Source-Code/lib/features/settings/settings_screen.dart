import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/services/backup_export_service.dart';
import 'package:notifyloop/state/settings_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settingsController,
    required this.bookings,
    required this.onRestoreBookings,
    BackupExportService? backupExportService,
  }) : _backupExportService = backupExportService;

  final SettingsController settingsController;
  final List<Booking> bookings;
  final Future<void> Function(List<Booking> bookings) onRestoreBookings;
  final BackupExportService? _backupExportService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final BackupExportService _backupService =
      widget._backupExportService ?? BackupExportService();
  String _appVersion = '1.0.0 (1)';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _appVersion = '${info.version} (${info.buildNumber})';
      });
    } catch (_) {
      // Keep default version string in test/unsupported environments.
    }
  }

  Future<void> _pickNotificationTime() async {
    final current = widget.settingsController.settings.notificationTime;
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null) return;
    await widget.settingsController.updateNotificationTime(picked);
  }

  Future<void> _exportJsonBackup() async {
    final json = _backupService.exportJson(widget.bookings);
    try {
      await _backupService.shareTextFile(
        content: json,
        fileName: 'notifyloop_backup.json',
        mimeType: 'application/json',
        subject: 'Notifyloop JSON Backup',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('JSON backup ready to share.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to share backup on this device.')),
        );
      }
    }
  }

  Future<void> _restoreJsonBackup() async {
    try {
      final raw = await _backupService.pickJsonBackupFile();
      if (raw == null) return;
      final parsed = _backupService.parseJsonBackup(raw);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore backup?'),
          content: Text(
            'This will replace your current ${widget.bookings.length} booking(s) with ${parsed.length} booking(s) from the backup.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await widget.onRestoreBookings(parsed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restored ${parsed.length} booking(s).')),
        );
      }
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid backup file format.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read the selected file.')),
        );
      }
    }
  }

  Future<void> _exportCsv() async {
    final csv = _backupService.exportCsv(widget.bookings);
    try {
      await _backupService.shareTextFile(
        content: csv,
        fileName: 'notifyloop_bookings.csv',
        mimeType: 'text/csv',
        subject: 'Notifyloop Bookings CSV',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV export ready to share.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to share CSV on this device.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsController,
      builder: (context, _) {
        final settings = widget.settingsController.settings;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 2),
            Text(
              'Manage your workspace preferences.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Notifications & Reminders',
              children: [
                SwitchListTile(
                  title: const Text('Enable local notifications'),
                  subtitle: const Text('Schedule reminders on this device'),
                  value: settings.notificationsEnabled,
                  onChanged:
                      widget.settingsController.updateNotificationsEnabled,
                ),
                SwitchListTile(
                  title: const Text('Event reminders'),
                  subtitle: const Text('Notify before upcoming events'),
                  value: settings.eventRemindersEnabled,
                  onChanged: settings.notificationsEnabled
                      ? widget.settingsController.updateEventRemindersEnabled
                      : null,
                ),
                SwitchListTile(
                  title: const Text('Payment deadline reminders'),
                  subtitle: const Text('Notify before unpaid due dates'),
                  value: settings.paymentRemindersEnabled,
                  onChanged: settings.notificationsEnabled
                      ? widget.settingsController.updatePaymentRemindersEnabled
                      : null,
                ),
                ListTile(
                  title: const Text('Advance reminder days'),
                  subtitle: Text(
                    settings.advanceDays == 0
                        ? 'On the same day'
                        : '${settings.advanceDays} day(s) before',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.advanceDays,
                    underline: const SizedBox.shrink(),
                    items: const [0, 1, 2, 3, 7]
                        .map(
                          (days) => DropdownMenuItem(
                            value: days,
                            child: Text(days == 0 ? 'Same day' : '$days d'),
                          ),
                        )
                        .toList(),
                    onChanged: settings.notificationsEnabled
                        ? (value) {
                            if (value != null) {
                              widget.settingsController.updateAdvanceDays(
                                value,
                              );
                            }
                          }
                        : null,
                  ),
                ),
                ListTile(
                  title: const Text('Notification time'),
                  subtitle: Text(settings.notificationTime.format(context)),
                  trailing: const Icon(Icons.schedule_rounded),
                  onTap: settings.notificationsEnabled
                      ? _pickNotificationTime
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              title: 'Backup & Export',
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_rounded),
                  title: const Text('Export JSON backup'),
                  subtitle: Text(
                    'Save ${widget.bookings.length} booking(s) and payments',
                  ),
                  onTap: _exportJsonBackup,
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore JSON backup'),
                  subtitle: const Text('Import bookings from a JSON file'),
                  onTap: _restoreJsonBackup,
                ),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Share booking records as CSV'),
                  onTap: _exportCsv,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              title: 'App Information',
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Notifyloop'),
                  subtitle: Text(
                    'Booking, payment, and reminder management for event professionals.',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_outlined),
                  title: const Text('Version'),
                  subtitle: Text(_appVersion),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.softShadow,
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: AppTheme.purple),
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}
