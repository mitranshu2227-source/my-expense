import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../database/database_helper.dart';
import '../providers/settings_provider.dart';
import '../providers/transaction_provider.dart';
import '../services/csv_service.dart';
import '../services/file_service.dart';
import '../widgets/common.dart';
import 'pin_lock_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // ---------- PIN ----------

  Future<void> _setPin(BuildContext context) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.set)),
    );
    if (ok == true && context.mounted) {
      showSnack(context, context.tr('pin_set_done'));
    }
  }

  Future<void> _changePin(BuildContext context) async {
    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.verify)),
    );
    if (verified != true || !context.mounted) return;
    await _setPin(context);
  }

  Future<void> _disablePin(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.verify)),
    );
    if (verified != true) return;
    await settings.disablePin();
    if (context.mounted) showSnack(context, context.tr('pin_off_done'));
  }

  // ---------- Data ----------

  Future<void> _exportCsv(BuildContext context) async {
    final tp = context.read<TransactionProvider>();
    final settings = context.read<SettingsProvider>();
    final title = context.tr('export_csv');
    final emptyMsg = context.tr('nothing_to_export');
    final doneMsg = context.tr('export_done');
    final cancelMsg = context.tr('export_cancel');
    final errMsg = context.tr('error');
    final lang = context.lang;
    final messenger = ScaffoldMessenger.of(context);

    void say(String m) => messenger.showSnackBar(
        SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

    if (tp.all.isEmpty) {
      say(emptyMsg);
      return;
    }
    settings.suppressNextLock();
    try {
      final bytes = CsvService.build(tp.all, lang);
      final name =
          'my_expense_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
      final ok = await FileService.saveBytes(
          dialogTitle: title, fileName: name, bytes: bytes);
      say(ok ? doneMsg : cancelMsg);
    } catch (_) {
      say(errMsg);
    } finally {
      settings.clearSuppress();
    }
  }

  Future<void> _backup(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final title = context.tr('backup');
    final doneMsg = context.tr('export_done');
    final cancelMsg = context.tr('export_cancel');
    final errMsg = context.tr('error');
    final messenger = ScaffoldMessenger.of(context);

    void say(String m) => messenger.showSnackBar(
        SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

    settings.suppressNextLock();
    try {
      final bytes = await DatabaseHelper.instance.readDatabaseBytes();
      final name =
          'my_expense_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.db';
      final ok = await FileService.saveBytes(
          dialogTitle: title, fileName: name, bytes: bytes);
      say(ok ? doneMsg : cancelMsg);
    } catch (_) {
      say(errMsg);
    } finally {
      settings.clearSuppress();
    }
  }

  Future<void> _restore(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final tp = context.read<TransactionProvider>();
    final doneMsg = context.tr('restore_done');
    final invalidMsg = context.tr('restore_invalid');
    final cancelMsg = context.tr('export_cancel');
    final errMsg = context.tr('error');
    final messenger = ScaffoldMessenger.of(context);

    void say(String m) => messenger.showSnackBar(
        SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

    final ok = await confirmDialog(
      context,
      title: context.tr('restore'),
      body: context.tr('restore_confirm'),
      confirmLabel: context.tr('continue'),
    );
    if (!ok) return;

    settings.suppressNextLock();
    try {
      final bytes = await FileService.pickBytes();
      if (bytes == null) {
        say(cancelMsg);
        return;
      }
      await DatabaseHelper.instance.restoreFromBytes(bytes);
      await tp.load();
      say(doneMsg);
    } on FormatException {
      say(invalidMsg);
    } catch (_) {
      say(errMsg);
    } finally {
      settings.clearSuppress();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          PageTitle(context.tr('settings')),

          _SectionTitle(context.tr('appearance')),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('language'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('English')),
                      ButtonSegment(value: 'gu', label: Text('ગુજરાતી')),
                    ],
                    selected: {s.lang},
                    onSelectionChanged: (v) => s.setLanguage(v.first),
                  ),
                ),
                const SizedBox(height: 18),
                Text(context.tr('theme'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(context.tr('system'))),
                      ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(context.tr('light'))),
                      ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(context.tr('dark'))),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (v) => s.setThemeMode(v.first),
                  ),
                ),
              ],
            ),
          ),

          _SectionTitle(context.tr('security')),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lock_outline, color: cs.primary),
                  title: Text(context.tr('pin_lock')),
                  subtitle: Text(context
                      .tr(s.pinEnabled ? 'pin_on_sub' : 'pin_off_sub')),
                  trailing: s.pinEnabled
                      ? null
                      : const Icon(Icons.chevron_right),
                  onTap: s.pinEnabled ? null : () => _setPin(context),
                ),
                if (s.pinEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.password, color: cs.primary),
                    title: Text(context.tr('change_pin')),
                    onTap: () => _changePin(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.lock_open, color: cs.error),
                    title: Text(context.tr('disable_pin')),
                    onTap: () => _disablePin(context),
                  ),
                ],
              ],
            ),
          ),

          _SectionTitle(context.tr('data')),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.table_chart_outlined, color: cs.primary),
                  title: Text(context.tr('export_csv')),
                  subtitle: Text(context.tr('export_csv_sub')),
                  onTap: () => _exportCsv(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.backup_outlined, color: cs.primary),
                  title: Text(context.tr('backup')),
                  subtitle: Text(context.tr('backup_sub')),
                  onTap: () => _backup(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.restore, color: cs.primary),
                  title: Text(context.tr('restore')),
                  subtitle: Text(context.tr('restore_sub')),
                  onTap: () => _restore(context),
                ),
              ],
            ),
          ),

          _SectionTitle(context.tr('about')),
          AppCard(
            child: Row(
              children: [
                Icon(Icons.cloud_off_outlined, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(context.tr('offline_note'))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: 13,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
