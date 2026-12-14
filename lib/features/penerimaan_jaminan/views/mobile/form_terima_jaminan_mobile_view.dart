import 'package:flutter/material.dart';

/// Form penerimaan mobile: satu kolom penuh.
class FormTerimaJaminanMobileView extends StatelessWidget {
  const FormTerimaJaminanMobileView({required this.form, super.key});

  final Widget form;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [form],
    );
  }
}
