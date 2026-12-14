import 'package:flutter/material.dart';

import '../../../shared/views/desktop/workflow_desktop_view.dart';
import '../../../shared/views/workflow_view_data.dart';

/// Tampilan daftar Validasi Koordinator untuk desktop.
class ValidasiDesktopView extends StatelessWidget {
  const ValidasiDesktopView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) => WorkflowDesktopView(data: data);
}
