import 'package:flutter/material.dart';

/// Form pendaftaran pengikatan mobile: satu kolom penuh.
class FormDaftarPengikatanMobileView extends StatelessWidget {
  const FormDaftarPengikatanMobileView({required this.form, super.key});

  final Widget form;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [form],
    );
  }
}
