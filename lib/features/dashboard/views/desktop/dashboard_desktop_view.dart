import 'package:flutter/material.dart';

import '../dashboard_view_data.dart';

/// Layout dashboard desktop: padding lega dan tabel data.
class DashboardDesktopView extends StatelessWidget {
  const DashboardDesktopView({required this.data, super.key});

  final DashboardViewData data;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: data.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          data.header,
          const SizedBox(height: 18),
          data.metrics,
          const SizedBox(height: 20),
          data.quickActions,
          const SizedBox(height: 20),
          data.filterBar,
          const SizedBox(height: 14),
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
