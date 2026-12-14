import 'package:flutter/material.dart';

import '../layout/app_breakpoints.dart';
import 'desktop/main_layout_desktop.dart';
import 'mobile/main_layout_mobile.dart';

/// Memilih shell desktop atau mobile berdasarkan lebar layar.
///
/// Kode tampilan masing-masing berada di:
/// - `widgets/desktop/main_layout_desktop.dart`
/// - `widgets/mobile/main_layout_mobile.dart`
class MainLayout extends StatelessWidget {
  const MainLayout({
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
    if (AppBreakpoints.isDesktop(context)) {
      return MainLayoutDesktop(
        activeRoute: activeRoute,
        userName: userName,
        userRole: userRole,
        onSelectMenu: onSelectMenu,
        onLogout: onLogout,
        child: child,
      );
    }
    return MainLayoutMobile(
      activeRoute: activeRoute,
      userName: userName,
      userRole: userRole,
      onSelectMenu: onSelectMenu,
      onLogout: onLogout,
      child: child,
    );
  }
}
