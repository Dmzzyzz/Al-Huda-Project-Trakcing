import 'package:flutter/material.dart';

import '../workflow_view_data.dart';

class WorkflowDesktopView extends StatelessWidget {
  const WorkflowDesktopView({required this.data, super.key});

  final WorkflowViewData data;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: data.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          data.heading,
          const SizedBox(height: 18),
          data.summaries,
          const SizedBox(height: 18),
          data.searchField,
          const SizedBox(height: 16),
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
