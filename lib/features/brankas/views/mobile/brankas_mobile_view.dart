import 'package:flutter/material.dart';

import '../../../shared/views/mobile/workflow_mobile_view.dart';
import '../../../shared/views/workflow_view_data.dart';

/// Tampilan daftar Arsip Brankas untuk mobile/tablet.
class BrankasMobileView extends StatelessWidget {
  const BrankasMobileView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) => WorkflowMobileView(data: data);
}
