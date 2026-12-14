import 'package:flutter/material.dart';

import '../../../shared/views/desktop/workflow_desktop_view.dart';
import '../../../shared/views/workflow_view_data.dart';

/// Tampilan daftar Arsip Brankas untuk desktop.
class BrankasDesktopView extends StatelessWidget {
  const BrankasDesktopView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) => WorkflowDesktopView(data: data);
}
