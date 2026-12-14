import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, super.key});

  final String label;

  /// Label ramah pengguna untuk kode status dari API.
  static const Map<String, String> _labels = {
    'DRAFT': 'Draft',
    'DIAJUKAN': 'Diajukan',
    'REVISI': 'Perlu Revisi',
    'DITERIMA_CABANG': 'Diterima Cabang',
    'DIKIRIM_KE_PUSAT': 'Dikirim ke Pusat',
    'DITERIMA_PUSAT': 'Diterima Pusat',
    'NON_PENGIKATAN': 'Non Pengikatan',
    'PENGIKATAN': 'Pengikatan',
    'DI_BRANKAS': 'Di Brankas',
    'BELUM_DITENTUKAN': 'Belum Ditentukan',
    'MENUNGGU': 'Menunggu',
    'DIKIRIM': 'Dikirim',
    'DITERIMA': 'Diterima',
    'TERKENDALA': 'Terkendala',
    'TERDAFTAR': 'Terdaftar',
    'PROSES_NOTARIS': 'Proses Notaris',
    'SELESAI_NOTARIS': 'Selesai Notaris',
    'PROSES': 'Proses',
    'SELESAI': 'Selesai',
    'BELUM_CEK': 'Belum Cek',
    'SESUAI': 'Sesuai',
    'BELUM_BAYAR': 'Belum Bayar',
    'MENUNGGU_KONFIRMASI': 'Menunggu Konfirmasi',
    'SEBAGIAN': 'Sebagian',
    'LUNAS': 'Lunas',
    'AKTIF': 'Aktif',
    'REALISASI': 'Realisasi',
    'PENCAIRAN': 'Pencairan',
  };

  static String prettyLabel(String raw) {
    final value = raw.trim().toUpperCase();
    return _labels[value] ??
        value
            .split('_')
            .where((part) => part.isNotEmpty)
            .map(
              (part) =>
                  part[0].toUpperCase() +
                  part.substring(1).toLowerCase(),
            )
            .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final value = label.toUpperCase();
    final color =
        value.contains('BRANKAS') ||
            value.contains('LUNAS') ||
            value.contains('DITERIMA') ||
            value.contains('SELESAI') ||
            value.contains('NON_PENGIKATAN')
        ? AppColors.success
        : value.contains('DIAJUKAN') ||
              value.contains('PENGIKATAN') ||
              value.contains('PROSES') ||
              value.contains('MENUNGGU')
        ? AppColors.warning
        : value.contains('KENDALA') || value.contains('REVISI')
        ? AppColors.danger
        : value.contains('DRAFT')
        ? AppColors.muted
        : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        prettyLabel(label),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
