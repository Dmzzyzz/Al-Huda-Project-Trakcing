import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Form pendaftaran pengikatan desktop: panel panduan di kiri, form di kanan.
class FormDaftarPengikatanDesktopView extends StatelessWidget {
  const FormDaftarPengikatanDesktopView({required this.form, super.key});

  final Widget form;

  @override
  Widget build(BuildContext context) {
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
                      const Icon(
                        Icons.gavel_rounded,
                        color: AppColors.primary,
                        size: 34,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Daftar Pengikatan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Daftarkan jaminan yang akan diikat ke notaris beserta '
                        'jenis dan biaya pengikatan.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      const _GuideStep(
                        number: '1',
                        text: 'Pilih jaminan yang sudah diterima cabang.',
                      ),
                      const _GuideStep(
                        number: '2',
                        text: 'Tentukan jenis pengikatan dan notaris.',
                      ),
                      const _GuideStep(
                        number: '3',
                        text: 'Isi biaya pengikatan lalu simpan.',
                      ),
                      const _GuideStep(
                        number: '4',
                        text: 'Pantau status di menu Monitoring Pengikatan.',
                      ),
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
