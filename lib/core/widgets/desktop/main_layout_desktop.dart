import 'package:flutter/material.dart';

import '../../navigation/nav_menu.dart';
import '../notification_bell.dart';
import '../server_settings_dialog.dart';

/// Shell desktop: sidebar tetap + top bar + konten.
class MainLayoutDesktop extends StatelessWidget {
  const MainLayoutDesktop({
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Row(
        children: [
          SizedBox(
            width: 260,
            child: _Sidebar(
              activeRoute: activeRoute,
              userRole: userRole,
              onSelectMenu: onSelectMenu,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  activeRoute: activeRoute,
                  userName: userName,
                  userRole: userRole,
                  onLogout: onLogout,
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.activeRoute,
    required this.userName,
    required this.userRole,
    required this.onLogout,
  });

  final String activeRoute;
  final String userName;
  final String userRole;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final menus = visibleNavMenus(userRole);
    final matched = menus.where((menu) => menu.routeKey == activeRoute);
    final currentTitle = matched.isEmpty ? null : matched.first.title;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          Text(
            currentTitle ?? routeTitle(activeRoute),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$userName • $userRole',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ),
          const SizedBox(width: 12),
          NotificationBell(),
          IconButton(
            tooltip: 'Pengaturan Server',
            onPressed: () => showServerSettingsDialog(context),
            icon: const Icon(Icons.dns_rounded, color: Color(0xFF64748B)),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.activeRoute,
    required this.userRole,
    required this.onSelectMenu,
  });

  final String activeRoute;
  final String userRole;
  final ValueChanged<String> onSelectMenu;

  @override
  Widget build(BuildContext context) {
    final menus = visibleNavMenus(userRole);
    return Container(
      color: const Color(0xFF0F2942),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Row(
                children: [
                  // Logo HudaTrack: pakai asset jika tersedia, fallback ke
                  // ikon perisai bawaan sebelum file logo dimasukkan.
                  ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: ColoredBox(
                        color: Colors.white,
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Image.asset(
                            'assets/images/logo/hudatrack_icon.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.shield_rounded,
                              color: Color(0xFF0F2942),
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'HudaTrack',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          'Bank Al-Huda',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: menus.length,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemBuilder: (context, index) {
                  final item = menus[index];
                  final selected = item.routeKey == activeRoute;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      tileColor: selected
                          ? const Color(0xFF1E40AF)
                          : Colors.transparent,
                      leading: Icon(
                        item.icon,
                        color: selected ? Colors.white : Colors.white70,
                        size: 21,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                      onTap: () => onSelectMenu(item.routeKey),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'DB: jaminan_legal_db',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
