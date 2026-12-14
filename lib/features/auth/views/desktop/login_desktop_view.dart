import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../shared/login_form_card.dart';

/// Tampilan login desktop: panel brand di kiri, form di kanan.
class LoginDesktopView extends StatelessWidget {
  const LoginDesktopView({required this.form, super.key});

  final LoginFormCard form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F2942), Color(0xFF1E40AF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo lengkap HudaTrack; fallback ke teks + ikon perisai
                  // sebelum file logo dimasukkan.
                  Image.asset(
                    'assets/images/logo/hudatrack_logo.png',
                    height: 96,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                    errorBuilder: (context, error, stackTrace) => const Row(
                      children: [
                        Icon(
                          Icons.shield_rounded,
                          color: Color(0xFF7DD3FC),
                          size: 64,
                        ),
                        SizedBox(width: 14),
                        Text(
                          'HudaTrack',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Penerimaan, ekspedisi, validasi, pengikatan, pembayaran, '
                    'dan arsip brankas dalam satu alur kerja.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                  const _FeatureLine(
                    icon: Icons.receipt_long_rounded,
                    text: 'Penerimaan jaminan cabang',
                  ),
                  const _FeatureLine(
                    icon: Icons.local_shipping_rounded,
                    text: 'Chain of custody dokumen',
                  ),
                  const _FeatureLine(
                    icon: Icons.gavel_rounded,
                    text: 'Pengikatan & cek akta notaris',
                  ),
                  const _FeatureLine(
                    icon: Icons.lock_rounded,
                    text: 'Arsip brankas terkontrol',
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: form,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF7DD3FC), size: 20),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
