import 'package:flutter/material.dart';

import '../../../shared/views/mobile/workflow_mobile_view.dart';
import '../../../shared/views/workflow_view_data.dart';

/// Tampilan daftar Penerimaan Jaminan untuk mobile/tablet.
class PenerimaanListMobileView extends StatelessWidget {
  const PenerimaanListMobileView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) => WorkflowMobileView(data: data);
}
