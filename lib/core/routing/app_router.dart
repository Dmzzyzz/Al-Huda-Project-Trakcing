import 'package:flutter/material.dart';

import '../constants/app_enums.dart';

class AppRoute {
  const AppRoute({
    required this.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.roles,
    this.filterStatus,
    this.filterJalur,
  });

  final String key;
  final String title;
  final String description;
  final IconData icon;
  final Set<UserRole> roles;
  final String? filterStatus;
  final String? filterJalur;

  bool allows(String role) => roles.any((item) => item.value == role);
}

abstract final class AppRouter {
  static const allRoles = {
    UserRole.marketing,
    UserRole.karyawan,
    UserRole.adminCabang,
    UserRole.adminPusat,
    UserRole.koordinator,
    UserRole.pic,
    UserRole.notaris,
  };
  static const staffRoles = {
    UserRole.adminCabang,
    UserRole.adminPusat,
    UserRole.koordinator,
    UserRole.pic,
  };

  static final List<AppRoute> routes = [
    AppRoute(
      key: 'penerimaan',
      title: 'Penerimaan Jaminan',
      description: 'Daftar penerimaan, data akad, dan status awal jaminan.',
      icon: Icons.assignment_turned_in_rounded,
      roles: {UserRole.karyawan, UserRole.adminPusat},
      filterStatus: 'DITERIMA_CABANG',
    ),
    AppRoute(
      key: 'penerimaan_form',
      title: 'Terima Jaminan Baru',
      description: 'Catat penerimaan dokumen jaminan di cabang.',
      icon: Icons.add_box_outlined,
      roles: {UserRole.adminCabang},
    ),
    AppRoute(
      key: 'registrasi',
      title: 'Registrasi Jaminan',
      description:
          'Input data customer, tarik data Apk Pby, lalu ajukan ke Teller.',
      icon: Icons.add_box_outlined,
      roles: {UserRole.marketing},
    ),
    AppRoute(
      key: 'validasi_berkas',
      title: 'Validasi Berkas',
      description: 'Antrean berkas Marketing yang menunggu validasi Teller.',
      icon: Icons.fact_check_rounded,
      roles: {UserRole.karyawan, UserRole.adminCabang},
    ),
    AppRoute(
      key: 'riwayat',
      title: 'Riwayat Transaksi',
      description:
          'Seluruh riwayat transaksi jaminan cabang, termasuk yang sudah lunas.',
      icon: Icons.history_rounded,
      roles: {UserRole.marketing, UserRole.karyawan},
    ),
    AppRoute(
      key: 'ekspedisi',
      title: 'Ekspedisi & Tracking',
      description: 'Pantau perpindahan dokumen dan status chain of custody.',
      icon: Icons.local_shipping_rounded,
      roles: staffRoles,
    ),
    AppRoute(
      key: 'validasi',
      title: 'Validasi Koordinator',
      description: 'Antrean pemeriksaan dan pembagian jalur proses.',
      icon: Icons.fact_check_rounded,
      roles: {UserRole.adminPusat, UserRole.koordinator},
    ),
    AppRoute(
      key: 'pengikatan',
      title: 'Monitoring Pengikatan',
      description: 'Pantau proses notaris, pembayaran, dan cek akta.',
      icon: Icons.gavel_rounded,
      roles: {
        UserRole.adminCabang,
        UserRole.adminPusat,
        UserRole.koordinator,
        UserRole.pic,
        UserRole.notaris,
      },
      filterJalur: 'PENGIKATAN',
    ),
    AppRoute(
      key: 'pengikatan_form',
      title: 'Daftar Pengikatan',
      description:
          'Daftarkan jaminan ke notaris dan buat data pembayaran awal.',
      icon: Icons.post_add_rounded,
      roles: {UserRole.adminCabang, UserRole.adminPusat, UserRole.koordinator},
    ),
    AppRoute(
      key: 'brankas',
      title: 'Arsip Brankas',
      description: 'Daftar jaminan yang sudah diarsipkan atau siap disimpan.',
      icon: Icons.lock_rounded,
      roles: {UserRole.adminCabang, UserRole.adminPusat, UserRole.koordinator},
      filterStatus: 'DI_BRANKAS',
    ),
    AppRoute(
      key: 'master',
      title: 'Master Data',
      description:
          'Pengelolaan pengguna, cabang, jenis pengikatan, dan notaris.',
      icon: Icons.settings_outlined,
      roles: {UserRole.adminPusat},
    ),
  ];

  static bool canAccess(String key, String role) {
    if (key == 'dashboard') return allRoles.any((item) => item.value == role);
    for (final route in routes) {
      if (route.key == key) return route.allows(role);
    }
    return false;
  }
}
