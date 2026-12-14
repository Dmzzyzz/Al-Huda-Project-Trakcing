import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Form login yang dipakai bersama oleh tampilan desktop dan mobile.
class LoginFormCard extends StatelessWidget {
  const LoginFormCard({
    super.key,
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
    required this.loading,
    required this.error,
    required this.obscurePassword,
    required this.onToggleObscure,
    required this.onSubmit,
    this.onOpenSettings,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool loading;
  final String? error;
  final bool obscurePassword;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo lengkap HudaTrack; fallback ke ikon perisai + teks sebelum
            // file logo dimasukkan.
            Image.asset(
              'assets/images/logo/hudatrack_logo.png',
              height: 88,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Column(
                children: [
                  Icon(
                    Icons.shield_rounded,
                    color: AppColors.primary,
                    size: 44,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'HudaTrack',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sistem Tracking Jaminan Bank Al-Huda',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 6),
              const Text(
                'Masuk menggunakan akun yang terdaftar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username atau email',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                    ? 'Masukkan username atau email.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: passwordController,
                obscureText: obscurePassword,
                onFieldSubmitted: (_) => onSubmit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: onToggleObscure,
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Masukkan password.'
                    : null,
              ),
              if (error != null) ...[
                const SizedBox(height: 14),
                Text(
                  error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: loading ? null : onSubmit,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Masuk'),
              ),
              if (onOpenSettings != null) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: loading ? null : onOpenSettings,
                  icon: const Icon(Icons.dns_rounded, size: 18),
                  label: const Text('Pengaturan Server'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
