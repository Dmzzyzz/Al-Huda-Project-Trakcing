import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../shared/login_form_card.dart';

/// Tampilan login mobile: satu kolom, form di tengah.
class LoginMobileView extends StatelessWidget {
  const LoginMobileView({required this.form, super.key});

  final LoginFormCard form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: form,
            ),
          ),
        ),
      ),
    );
  }
}
