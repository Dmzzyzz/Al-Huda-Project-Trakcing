import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/jaminan_model.dart';

/// Ringkasan data pendukung & legalitas jaminan yang ditampilkan pada kartu
/// berkas di dashboard Marketing dan Teller.
class JaminanPendukungInfo extends StatelessWidget {
  const JaminanPendukungInfo({required this.jaminan, super.key});

  final JaminanModel jaminan;

  @override
  Widget build(BuildContext context) {
    final jenis = JenisJaminan.fromValue(_text(jaminan.jenisJaminan));
    final jenisLabel = jenis?.label ?? _text(jaminan.jenisJaminan);
    final identitas = _text(jaminan.identitasJaminan);
    final statusAkad = _text(jaminan.statusAkad);
    final tglAkadRaw = _text(jaminan.tglAkad);
    final tglAkad = tglAkadRaw.isEmpty ? '' : formatDate(tglAkadRaw);

    final rows = <Widget>[];
    void add(String label, String value) {
      if (value.isEmpty) return;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: Text(
                  label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    add('Jenis jaminan', jenisLabel);
    add('Identitas', identitas);
    add('Status akad', statusAkad);
    add('Tgl akad', tglAkad);

    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }

  static String _text(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return '';
    return text;
  }
}
