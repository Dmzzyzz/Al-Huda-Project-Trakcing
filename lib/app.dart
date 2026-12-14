import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'core/network/api_client.dart';
import 'core/routing/app_router.dart';
import 'core/widgets/main_layout.dart';
import 'features/auth/pages/login_page.dart';
import 'features/auth/services/auth_service.dart';
import 'features/dashboard/pages/dashboard_page.dart';
import 'features/dashboard/pages/marketing_dashboard_page.dart';
import 'features/dashboard/pages/riwayat_transaksi_page.dart';
import 'features/dashboard/pages/teller_dashboard_page.dart';
import 'features/dashboard/pages/validasi_berkas_page.dart';
import 'features/master_data/pages/master_data_page.dart';
import 'features/pengikatan/pages/form_daftar_pengikatan_page.dart';
import 'features/pengikatan/pages/monitoring_pengikatan_page.dart';
import 'features/penerimaan_jaminan/pages/form_terima_jaminan_page.dart';
import 'features/shared/pages/workflow_page.dart';
import 'models/user_model.dart';

class JaminanApp extends StatefulWidget {
  const JaminanApp({super.key});

  @override
  State<JaminanApp> createState() => _JaminanAppState();
}

class _JaminanAppState extends State<JaminanApp> {
  String _activeRoute = 'dashboard';
  UserModel? _user;
  bool _restoringSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      await ApiClient.instance.initializeSession();
      final user = await ApiClient.instance.getSavedUser();
      if (user != null && mounted) {
        setState(() {
          _user = user;
        });
      }
    } catch (_) {
      // Abaikan error restorasi sesi
    } finally {
      if (mounted) {
        setState(() {
          _restoringSession = false;
        });
      }
    }
  }

  void _navigate(String routeKey) {
    if (_user == null || !AppRouter.canAccess(routeKey, _user!.role)) return;
    setState(() {
      _activeRoute = routeKey;
    });
  }

  Future<void> _logout() async {
    try {
      await AuthService().logout();
    } catch (_) {
      await ApiClient.instance.clearSession();
    } finally {
      if (mounted) {
        setState(() => _user = null);
      }
    }
  }

  Widget _buildActivePage() {
    switch (_activeRoute) {
      case 'dashboard':
        return _buildDashboardPage();
      case 'penerimaan_form':
        final user = _user;
        if (user == null) return const SizedBox.shrink();
        return FormTerimaJaminanPage(
          user: user,
          onSaved: (_) => setState(() => _activeRoute = 'dashboard'),
        );
      case 'registrasi':
        final registrasiUser = _user;
        if (registrasiUser == null) return const SizedBox.shrink();
        return FormTerimaJaminanPage(
          user: registrasiUser,
          onSaved: (_) => setState(() => _activeRoute = 'dashboard'),
        );
      case 'validasi_berkas':
        final tellerUser = _user;
        if (tellerUser == null) return const SizedBox.shrink();
        return ValidasiBerkasPage(user: tellerUser);
      case 'riwayat':
        final riwayatUser = _user;
        if (riwayatUser == null) return const SizedBox.shrink();
        return RiwayatTransaksiPage(user: riwayatUser);
      case 'master':
        return const MasterDataPage();
      case 'pengikatan':
        return MonitoringPengikatanPage(userRole: _user?.role ?? '');
      case 'pengikatan_form':
        return FormDaftarPengikatanPage(
          onSaved: () => setState(() => _activeRoute = 'pengikatan'),
        );
      default:
        final route = AppRouter.routes.where(
          (item) => item.key == _activeRoute,
        );
        if (route.isEmpty) return const SizedBox.shrink();
        final config = route.first;
        return _buildWorkflowPage(
          title: config.title,
          description: config.description,
          icon: config.icon,
          filterStatus: config.filterStatus,
          filterJalur: config.filterJalur,
          loadBrankas: config.key == 'brankas',
        );
    }
  }

  Widget _buildDashboardPage() {
    final user = _user;
    if (user == null) return const SizedBox.shrink();
    if (user.role == 'MARKETING') {
      return MarketingDashboardPage(
        user: user,
        onRegistrasi: () => _navigate('registrasi'),
      );
    }
    if (user.role == 'KARYAWAN') {
      return TellerDashboardPage(user: user);
    }
    return DashboardPage(
      onTapTambahJaminan: () => _navigate('penerimaan_form'),
      onNavigateMenu: _navigate,
      canCreateJaminan: AppRouter.canAccess('penerimaan_form', user.role),
      user: user,
    );
  }

  Widget _buildWorkflowPage({
    required String title,
    required String description,
    required IconData icon,
    String? filterStatus,
    String? filterJalur,
    bool loadBrankas = false,
  }) {
    final List<({String label, String route, IconData icon})> candidates =
        title == 'Penerimaan Jaminan'
        ? const [
            (
              label: 'Terima jaminan',
              route: 'penerimaan_form',
              icon: Icons.add_box_outlined,
            ),
          ]
        : title == 'Validasi Koordinator'
        ? const [
            (
              label: 'Daftar Pengikatan',
              route: 'pengikatan_form',
              icon: Icons.post_add_rounded,
            ),
          ]
        : title == 'Ekspedisi & Tracking'
        ? const []
        : const [
            (
              label: 'Penerimaan',
              route: 'penerimaan',
              icon: Icons.assignment_outlined,
            ),
            (label: 'Brankas', route: 'brankas', icon: Icons.lock_outline),
          ];
    final actions = candidates
        .where(
          (action) =>
              _user != null && AppRouter.canAccess(action.route, _user!.role),
        )
        .toList();
    return WorkflowPage(
      title: title,
      description: description,
      icon: icon,
      onNavigate: _navigate,
      userRole: _user?.role ?? '',
      moduleKey: switch (title) {
        'Penerimaan Jaminan' => 'penerimaan',
        'Ekspedisi & Tracking' => 'ekspedisi',
        'Validasi Koordinator' => 'validasi',
        'Arsip Brankas' => 'brankas',
        _ => '',
      },
      filterStatus: filterStatus,
      filterJalur: filterJalur,
      loadBrankas: loadBrankas,
      actions: actions,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HudaTrack - Sistem Tracking Jaminan Bank Al-Huda',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: AppColors.primary, useMaterial3: true),
      home: _restoringSession
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _user == null
          ? LoginPage(
              onLoggedIn: (user) => setState(() {
                _user = user;
                _activeRoute = 'dashboard';
              }),
            )
          : MainLayout(
              activeRoute: _activeRoute,
              userName: _user!.name,
              userRole: _user!.role,
              onSelectMenu: _navigate,
              onLogout: _logout,
              child: _buildActivePage(),
            ),
    );
  }
}
