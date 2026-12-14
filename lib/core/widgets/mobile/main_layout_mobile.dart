import 'package:flutter/material.dart';

import '../../navigation/nav_menu.dart';
import '../notification_bell.dart';
import '../server_settings_dialog.dart';

/// Shell mobile/tablet: app bar, konten, dan bottom navigation bar.
///
/// Navigasi memakai satu pola: bottom navigation bar. Menu yang tidak muat
/// (lebih dari 4) dikumpulkan pada tab "Lainnya" yang membuka bottom sheet.
class MainLayoutMobile extends StatelessWidget {
  const MainLayoutMobile({
    super.key,
    required this.activeRoute,
    required this.userName,
    required this.userRole,
    required this.onSelectMenu,
    required this.onLogout,
    required this.child,
  });

  final String activeRoute;
  final String userName;
  final String userRole;
  final ValueChanged<String> onSelectMenu;
  final VoidCallback onLogout;
  final Widget child;

  static const int _maxPrimary = 4;

  /// Route turunan (form) tetap menyorot menu induknya di bottom bar.
  static const Map<String, String> _parentRoute = {
    'penerimaan_form': 'penerimaan',
    'pengikatan_form': 'pengikatan',
  };

  String get _effectiveRoute => _parentRoute[activeRoute] ?? activeRoute;

  String get _pageTitle {
    if (activeRoute == 'dashboard') return 'Beranda';
    if (_parentRoute.containsKey(activeRoute)) return routeTitle(activeRoute);
    for (final m in visibleNavMenus(userRole)) {
      if (m.routeKey == activeRoute) return m.title;
    }
    return 'HudaTrack';
  }

  @override
  Widget build(BuildContext context) {
    final menus = visibleNavMenus(userRole);
    final primary = menus.take(_maxPrimary).toList(growable: false);
    final overflow = menus.skip(_maxPrimary).toList(growable: false);
    final hasOverflow = overflow.isNotEmpty;

    var selectedIndex = 0;
    final primaryIndex = primary.indexWhere(
      (menu) => menu.routeKey == _effectiveRoute,
    );
    if (primaryIndex >= 0) {
      selectedIndex = primaryIndex;
    } else if (hasOverflow &&
        overflow.any((menu) => menu.routeKey == _effectiveRoute)) {
      // Menu aktif ada di "Lainnya".
      selectedIndex = primary.length;
    }

    final destinations = <Widget>[
      ...primary.map(
        (menu) => NavigationDestination(
          icon: Icon(menu.icon),
          label: _tabLabel(menu.title),
        ),
      ),
      if (hasOverflow)
        const NavigationDestination(
          icon: Icon(Icons.more_horiz_rounded),
          label: 'Lainnya',
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2942),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _pageTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              userName,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          NotificationBell(iconColor: Colors.white),
          IconButton(
            tooltip: 'Pengaturan Server',
            onPressed: () => showServerSettingsDialog(context),
            icon: const Icon(Icons.dns_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: destinations.isEmpty
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) {
                if (index < primary.length) {
                  onSelectMenu(primary[index].routeKey);
                  return;
                }
                _showOverflowSheet(context, overflow);
              },
              destinations: destinations,
            ),
    );
  }

  String _tabLabel(String title) =>
      title.length > 12 ? '${title.substring(0, 11)}…' : title;

  Future<void> _showOverflowSheet(
    BuildContext context,
    List<NavMenuItem> items,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) =>
          _MenuSheet(activeRoute: _effectiveRoute, items: items),
    );
    if (selected != null) {
      onSelectMenu(selected);
    }
  }
}

/// Konten bottom sheet untuk menu "Lainnya".
class _MenuSheet extends StatelessWidget {
  const _MenuSheet({required this.activeRoute, required this.items});

  final String activeRoute;
  final List<NavMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              'Menu Lainnya',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = item.routeKey == activeRoute;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  selected: isSelected,
                  selectedTileColor: const Color(0xFFEFF6FF),
                  leading: Icon(
                    item.icon,
                    color: isSelected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF64748B),
                  ),
                  title: Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: isSelected
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF1E293B),
                    ),
                  ),
                  onTap: () => Navigator.pop(context, item.routeKey),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
