import 'package:flutter/material.dart';

import '../../../shared/views/mobile/workflow_mobile_view.dart';
import '../../../shared/views/workflow_view_data.dart';

/// Tampilan daftar Ekspedisi & Tracking untuk mobile/tablet.
class EkspedisiMobileView extends StatelessWidget {
  const EkspedisiMobileView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) => WorkflowMobileView(data: data);
}
