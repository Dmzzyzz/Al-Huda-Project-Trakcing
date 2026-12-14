import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Form desktop: panel panduan di kiri dan form di kanan.
///
/// Panel panduan menyesuaikan konteks [isRegistrasi] (Marketing) atau
/// penerimaan jaminan oleh Teller/Admin.
class FormTerimaJaminanDesktopView extends StatelessWidget {
  const FormTerimaJaminanDesktopView({
    required this.form,
    required this.userName,
    this.isRegistrasi = false,
    super.key,
  });

  final Widget form;
  final String userName;
  final bool isRegistrasi;

  @override
  Widget build(BuildContext context) {
    final steps = isRegistrasi
        ? const [
            'Isi nomor akad lalu tarik data Apk Pby.',
            'Lengkapi data jaminan & identitas agunan.',
            'Periksa kelengkapan dokumen pendukung.',
            'Simpan sebagai draft, lalu ajukan dari dashboard.',
          ]
        : const [
            'Isi nomor akad dan tarik data Apk Pby bila tersedia.',
            'Periksa nama anggota dan nominal pembiayaan.',
            'Centang kelengkapan dokumen fisik.',
            'Simpan, lalu cetak bukti serah terima.',
          ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 300,
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isRegistrasi
                            ? Icons.app_registration_rounded
                            : Icons.assignment_turned_in_rounded,
                        color: AppColors.primary,
                        size: 34,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isRegistrasi
                            ? 'Registrasi Jaminan'
                            : 'Penerimaan Jaminan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Petugas: $userName',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isRegistrasi
                              ? 'Tersimpan sebagai draft'
                              : 'Langsung tercatat di cabang',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < steps.length; i++)
                        _GuideStep(number: '${i + 1}', text: steps[i]),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(child: form),
          ],
        ),
      ],
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
