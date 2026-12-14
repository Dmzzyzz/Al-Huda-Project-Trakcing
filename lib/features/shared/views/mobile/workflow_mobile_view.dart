import 'package:flutter/material.dart';

import '../workflow_view_data.dart';

class WorkflowMobileView extends StatelessWidget {
  const WorkflowMobileView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: data.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          data.heading,
          const SizedBox(height: 14),
          data.summaries,
          const SizedBox(height: 14),
          data.searchField,
          const SizedBox(height: 12),
          if (data.loading)
            data.loadingWidget
          else if (data.errorWidget != null)
            data.errorWidget!
          else if (data.emptyWidget != null)
            data.emptyWidget!
          else if (data.cards.isNotEmpty)
            ...data.cards
          else if (data.table != null)
            data.table!,
        ],
      ),
    );
  }
}
