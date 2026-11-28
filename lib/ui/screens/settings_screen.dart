import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/pages/settings/account_page.dart';
import 'package:light_novel_reader_client/pages/settings/admin/server_page.dart';
import 'package:light_novel_reader_client/pages/settings/admin/user_management.dart';
import 'package:light_novel_reader_client/pages/settings/categories_page.dart';
import 'package:light_novel_reader_client/pages/settings/logs.dart';
import 'package:light_novel_reader_client/services/offline_store.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/history_screen.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

class _Section {
  final String id;
  final String title;
  final IconData icon;
  final Widget Function() build;
  const _Section(this.id, this.title, this.icon, this.build);
}

/// Settings. On wide screens a section list on the left and the section on
/// the right; on phones a single list that pushes each section.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selected = 'appearance';

  List<_Section> get _sections {
    final admin = authController.auth.isAdmin;
    return [
      _Section('appearance', 'Appearance', Icons.palette_outlined, () => const _AppearanceSection()),
      _Section('reading', 'Reading', Icons.chrome_reader_mode_outlined, () => const _ReadingSection()),
      _Section('categories', 'Categories', Icons.label_outline, () => const CategoriesPage()),
      if (offlineSupported) _Section('offline', 'Downloads', Icons.download_outlined, () => const _OfflineSection()),
      _Section('account', 'Account', Icons.person_outline, () => const AccountPage()),
      _Section('server', 'Server', Icons.dns_outlined, () => const ServerPage()),
      if (admin) _Section('users', 'Users', Icons.group_outlined, () => const UserManagementPage()),
      if (admin) _Section('logs', 'Logs', Icons.notes_rounded, () => const LogScreen()),
      _Section('about', 'About', Icons.info_outline, () => const _AboutSection()),
    ];
  }

  void _push(BuildContext context, _Section s) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(appBar: AppBar(title: Text(s.title)), body: s.build()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sections = _sections;
      if (context.isCompact) return _compact(context, sections);
      final current = sections.firstWhereOrNull((s) => s.id == _selected) ?? sections.first;
      final c = context.colors;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const PageHeader(title: 'Settings'),
        const UpdateBanner(margin: EdgeInsets.fromLTRB(32, 0, 32, 12)),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 260,
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 12, 24), children: [
                _ProfileCard(),
                const SizedBox(height: 12),
                for (final s in sections)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: ListTile(
                      dense: true,
                      selected: s.id == current.id,
                      selectedTileColor: c.primaryContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      leading: Icon(s.icon, size: 20),
                      title: Text(s.title, style: const TextStyle(fontSize: 14)),
                      onTap: () => setState(() => _selected = s.id),
                    ),
                  ),
              ]),
            ),
            VerticalDivider(width: 1, color: c.outline),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 0),
                    child: KeyedSubtree(key: ValueKey(current.id), child: current.build()),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]);
    });
  }

  Widget _compact(BuildContext context, List<_Section> sections) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const UpdateBanner(),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _ProfileCard()),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.schedule_rounded),
          title: const Text('History'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen(showBack: true))),
        ),
        const Divider(indent: 16, endIndent: 16),
        for (final s in sections)
          ListTile(
            leading: Icon(s.icon),
            title: Text(s.title),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _push(context, s),
          ),
      ]),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = authController.auth.username;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.outline)),
      child: Row(children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: c.primaryContainer,
          child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(authController.auth.isAdmin ? 'Admin' : 'Reader', style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
          ]),
        ),
        IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded, size: 20), onPressed: () => confirmSignOut(context)),
      ]),
    );
  }
}

Widget _group(BuildContext context, String title, List<Widget> children) {
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel(title, padding: const EdgeInsets.fromLTRB(4, 8, 0, 8)),
      // Material (not a coloured Container) so the switch tiles inside can paint their ink.
      Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.colors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ),
      ),
    ]),
  );
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final pad = context.isCompact ? const EdgeInsets.all(16) : EdgeInsets.zero;
    return Obx(() => ListView(padding: pad, children: [
          _group(context, 'Theme', [
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text('System')),
              ],
              selected: {themeMode.value},
              onSelectionChanged: (s) => uiController.setThemeMode(s.first),
            ),
            const SizedBox(height: 16),
            const Text('Accent colour'),
            const SizedBox(height: 10),
            Wrap(spacing: 12, children: [
              for (int i = 0; i < AppTheme.accents.length; i++)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => uiController.accentIndex = i,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.accents[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: uiController.accentIndex == i ? context.colors.onSurface : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: uiController.accentIndex == i ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                  ),
                ),
            ]),
            const SizedBox(height: 12),
          ]),
          _group(context, 'Layout', [
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'auto', label: Text('Automatic')),
                ButtonSegment(value: 'compact', label: Text('Phone')),
                ButtonSegment(value: 'wide', label: Text('Desktop')),
              ],
              selected: {uiController.layoutMode},
              onSelectionChanged: (s) => uiController.layoutMode = s.first,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Automatic picks a layout from the window width.',
                  style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
            ),
          ]),
        ]));
  }
}

class _ReadingSection extends StatelessWidget {
  const _ReadingSection();

  @override
  Widget build(BuildContext context) {
    final pad = context.isCompact ? const EdgeInsets.all(16) : EdgeInsets.zero;
    return Obx(() => ListView(padding: pad, children: [
          _group(context, 'Reader defaults', [
            const SizedBox(height: 8),
            const Text('Reader theme'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in ReaderTheme.values)
                ChoiceChip(
                  label: Text(ReaderPalette.label(t)),
                  selected: uiController.readerTheme == t,
                  onSelected: (_) => uiController.readerTheme = t,
                ),
            ]),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: true, label: Text('Serif')), ButtonSegment(value: false, label: Text('Sans'))],
              selected: {uiController.readerSerif},
              onSelectionChanged: (s) => uiController.readerSerif = s.first,
            ),
            const SizedBox(height: 10),
            Text('Text size · ${uiController.fontSize.round()}'),
            Slider(min: 12, max: 30, divisions: 18, value: uiController.fontSize.clamp(12, 30), onChanged: (v) => uiController.fontSize = v),
            Text('Line spacing · ${uiController.lineHeight.toStringAsFixed(1)}'),
            Slider(min: 1.2, max: 2.4, divisions: 12, value: uiController.lineHeight.clamp(1.2, 2.4), onChanged: (v) => uiController.lineHeight = v),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Justify text'),
              value: uiController.readerJustify,
              onChanged: (v) => uiController.readerJustify = v,
            ),
            if (offlineSupported)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Volume keys turn pages'),
                value: uiController.volumeKeyPaging,
                onChanged: (v) => uiController.volumeKeyPaging = v,
              ),
          ]),
          _group(context, 'Chapter list', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Oldest chapters first'),
              value: apiController.sortAsc,
              onChanged: (v) => apiController.sortAsc = v,
            ),
          ]),
        ]));
  }
}

class _OfflineSection extends StatelessWidget {
  const _OfflineSection();

  @override
  Widget build(BuildContext context) {
    final store = OfflineStore.instance;
    final pad = context.isCompact ? const EdgeInsets.all(16) : EdgeInsets.zero;
    return Obx(() => ListView(padding: pad, children: [
          _group(context, 'Offline chapters', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.download_done_rounded),
              title: Text('${store.downloadedCount} chapters downloaded'),
              subtitle: store.queued > 0 ? Text('${store.queued} downloading…') : const Text('Available without a connection on this device'),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                onPressed: store.downloadedCount == 0
                    ? null
                    : () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete all downloads?'),
                            content: const Text('Downloaded chapters will be removed from this device.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (ok == true) await store.clear();
                      },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete all downloads'),
              ),
            ),
          ]),
        ]));
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    final pad = context.isCompact ? const EdgeInsets.all(16) : EdgeInsets.zero;
    return Obx(() => ListView(padding: pad, children: [
          _group(context, 'About', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Version'),
              trailing: Text('v$appVersion'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Server'),
              subtitle: Text(client.baseUrl, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (uiController.hasUpdates)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(onPressed: openUpdateUrl, child: const Text('Download update')),
              ),
          ]),
        ]));
  }
}
