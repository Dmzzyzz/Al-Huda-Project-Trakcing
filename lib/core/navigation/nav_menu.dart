import 'package:flutter/material.dart';

import '../routing/app_router.dart';

class NavMenuItem {
  const NavMenuItem({
    required this.title,
    required this.icon,
    required this.routeKey,
  });

  final String title;
  final IconData icon;
  final String routeKey;
}

/// Semua menu aplikasi. Visibilitas tetap ditentukan oleh [AppRouter].
const List<NavMenuItem> appNavMenus = [
  NavMenuItem(
    title: 'Dashboard',
    icon: Icons.dashboard_rounded,
    routeKey: 'dashboard',
  ),
  NavMenuItem(
    title: 'Registrasi Jaminan',
    icon: Icons.add_box_outlined,
    routeKey: 'registrasi',
  ),
  NavMenuItem(
    title: 'Validasi Berkas',
    icon: Icons.fact_check_rounded,
    routeKey: 'validasi_berkas',
  ),
  NavMenuItem(
    title: 'Riwayat Transaksi',
    icon: Icons.history_rounded,
    routeKey: 'riwayat',
  ),
  NavMenuItem(
    title: 'Penerimaan Jaminan',
    icon: Icons.assignment_turned_in_rounded,
    routeKey: 'penerimaan',
  ),
  NavMenuItem(
    title: 'Ekspedisi & Tracking',
    icon: Icons.local_shipping_rounded,
    routeKey: 'ekspedisi',
  ),
  NavMenuItem(
    title: 'Validasi Koordinator',
    icon: Icons.fact_check_rounded,
    routeKey: 'validasi',
  ),
  NavMenuItem(
    title: 'Monitoring Pengikatan',
    icon: Icons.gavel_rounded,
    routeKey: 'pengikatan',
  ),
  NavMenuItem(
    title: 'Arsip Brankas',
    icon: Icons.lock_rounded,
    routeKey: 'brankas',
  ),
  NavMenuItem(
    title: 'Master Data',
    icon: Icons.settings_outlined,
    routeKey: 'master',
  ),
];

List<NavMenuItem> visibleNavMenus(String role) => appNavMenus
    .where((item) => AppRouter.canAccess(item.routeKey, role))
    .toList(growable: false);

/// Judul halaman untuk route yang bukan menu utama (form turunan).
String routeTitle(String routeKey) => switch (routeKey) {
  'penerimaan_form' => 'Terima Jaminan Baru',
  'registrasi' => 'Registrasi Jaminan',
  'validasi_berkas' => 'Validasi Berkas',
  'riwayat' => 'Riwayat Transaksi',
  'pengikatan_form' => 'Daftar Pengikatan',
  _ => routeKey,
};
