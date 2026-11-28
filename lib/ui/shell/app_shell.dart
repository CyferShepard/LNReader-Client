import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/browse_screen.dart';
import 'package:light_novel_reader_client/ui/screens/history_screen.dart';
import 'package:light_novel_reader_client/ui/screens/library_screen.dart';
import 'package:light_novel_reader_client/ui/screens/settings_screen.dart';
import 'package:light_novel_reader_client/ui/screens/updates_screen.dart';

/// Top-level destinations. History is a destination on wide layouts and
/// lives under More on phones so the bottom bar keeps four items.
class AppDestination {
  static const library = 0;
  static const updates = 1;
  static const browse = 2;
  static const history = 3;
  static const settings = 4;
}

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final size = context.windowSize;
      var tab = uiController.selectedTab;
      if (size == WindowSize.compact && tab == AppDestination.history) tab = AppDestination.settings;
      final body = IndexedStack(
        index: tab,
        children: const [
          LibraryScreen(),
          UpdatesScreen(),
          BrowseScreen(),
          HistoryScreen(),
          SettingsScreen(),
        ],
      );
      switch (size) {
        case WindowSize.compact:
          return Scaffold(
            body: SafeArea(bottom: false, child: body),
            bottomNavigationBar: _BottomBar(selected: tab),
          );
        case WindowSize.medium:
          return Scaffold(
            body: SafeArea(child: Row(children: [_Rail(selected: tab), const VerticalDivider(width: 1), Expanded(child: body)])),
          );
        case WindowSize.expanded:
          return Scaffold(
            body: Row(children: [_Sidebar(selected: tab), Expanded(child: body)]),
          );
      }
    });
  }
}

class _NavIcon {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int destination;
  const _NavIcon(this.icon, this.selectedIcon, this.label, this.destination);
}

const _library = _NavIcon(Icons.auto_stories_outlined, Icons.auto_stories, 'Library', AppDestination.library);
const _updates = _NavIcon(Icons.notifications_none_rounded, Icons.notifications_rounded, 'Updates', AppDestination.updates);
const _history = _NavIcon(Icons.schedule_rounded, Icons.schedule_rounded, 'History', AppDestination.history);
const _browse = _NavIcon(Icons.explore_outlined, Icons.explore, 'Browse', AppDestination.browse);
const _more = _NavIcon(Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'More', AppDestination.settings);
const _settings = _NavIcon(Icons.settings_outlined, Icons.settings, 'Settings', AppDestination.settings);

Widget _badged(Widget icon, int count) {
  if (count <= 0) return icon;
  return Badge(label: Text(count > 99 ? '99+' : '$count'), child: icon);
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.selected});
  final int selected;

  @override
  Widget build(BuildContext context) {
    const items = [_library, _updates, _browse, _more];
    final index = items.indexWhere((i) => i.destination == selected).clamp(0, items.length - 1);
    return Obx(() {
      final unread = LibraryData.unreadUpdates;
      return NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => uiController.selectedTab = items[i].destination,
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: item == _updates ? _badged(Icon(item.icon), unread) : Icon(item.icon),
              selectedIcon: item == _updates ? _badged(Icon(item.selectedIcon), unread) : Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      );
    });
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.selected});
  final int selected;

  @override
  Widget build(BuildContext context) {
    const items = [_library, _updates, _history, _browse, _settings];
    final index = items.indexWhere((i) => i.destination == selected).clamp(0, items.length - 1);
    return Obx(() {
      final unread = LibraryData.unreadUpdates;
      return NavigationRail(
        selectedIndex: index,
        labelType: NavigationRailLabelType.all,
        backgroundColor: context.colors.surface,
        indicatorColor: context.colors.primaryContainer,
        onDestinationSelected: (i) => uiController.selectedTab = items[i].destination,
        destinations: [
          for (final item in items)
            NavigationRailDestination(
              icon: item == _updates ? _badged(Icon(item.icon), unread) : Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon, color: context.colors.primary),
              label: Text(item.label),
            ),
        ],
      );
    });
  }
}

/// Desktop sidebar: destinations, library categories, pinned sources and the
/// account card that opens Settings.
class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected});
  final int selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 248,
      decoration: BoxDecoration(color: c.surface, border: Border(right: BorderSide(color: c.outline))),
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
      child: Obx(() {
        final unread = LibraryData.unreadUpdates;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
              child: Row(children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.menu_book_rounded, size: 18, color: c.onPrimary),
                ),
                const SizedBox(width: 10),
                const Text('LNReader', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ]),
            ),
            _SideItem(item: _library, selected: selected == AppDestination.library),
            _SideItem(item: _updates, selected: selected == AppDestination.updates, count: unread),
            _SideItem(item: _history, selected: selected == AppDestination.history),
            _SideItem(item: _browse, selected: selected == AppDestination.browse),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (selected == AppDestination.library) ..._categories(context),
                  if (uiController.pinnedSources.isNotEmpty) ..._pinned(context),
                ],
              ),
            ),
            _AccountCard(selected: selected == AppDestination.settings),
          ],
        );
      }),
    );
  }

  List<Widget> _categories(BuildContext context) {
    final names = LibraryData.categoryNames;
    final current = LibraryData.selectedCategory;
    return [
      _sideLabel(context, 'Categories'),
      for (final name in names)
        _SideRow(
          label: name,
          trailing: '${LibraryData.countIn(name)}',
          selected: name == current,
          onTap: () => uiController.selectedCategory = name,
        ),
    ];
  }

  List<Widget> _pinned(BuildContext context) {
    return [
      _sideLabel(context, 'Pinned sources'),
      for (final name in uiController.pinnedSources)
        _SideRow(
          label: name,
          selected: false,
          onTap: () => openSource(context, name),
        ),
    ];
  }

  Widget _sideLabel(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 22, 12, 6),
        child: Text(label.toUpperCase(),
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.9, color: context.colors.onSurfaceVariant)),
      );
}

class _SideItem extends StatelessWidget {
  const _SideItem({required this.item, required this.selected, this.count = 0});
  final _NavIcon item;
  final bool selected;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? c.surfaceContainerHighest : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => uiController.selectedTab = item.destination,
          child: SizedBox(
            height: 42,
            child: Row(children: [
              const SizedBox(width: 12),
              Icon(selected ? item.selectedIcon : item.icon, size: 19, color: selected ? c.primary : c.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(item.label,
                    style: TextStyle(fontSize: 14, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
              ),
              if (count > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(99)),
                  child: Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.onPrimary)),
                ),
                const SizedBox(width: 10),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _SideRow extends StatelessWidget {
  const _SideRow({required this.label, required this.selected, required this.onTap, this.trailing});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.surfaceContainerHighest : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Row(children: [
            const SizedBox(width: 12),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: selected ? c.primary : c.onSurfaceVariant, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14))),
            if (trailing != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(trailing!, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = authController.auth.username;
    return Material(
      color: selected ? c.surfaceContainerHighest : c.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => uiController.selectedTab = AppDestination.settings,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: c.primaryContainer,
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                Text(authController.auth.isAdmin ? 'Admin' : 'Reader',
                    style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
              ]),
            ),
            Icon(Icons.settings_outlined, size: 18, color: c.onSurfaceVariant),
          ]),
        ),
      ),
    );
  }
}
