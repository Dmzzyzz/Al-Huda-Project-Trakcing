import 'package:flutter/material.dart';

import '../dashboard_view_data.dart';

/// Layout dashboard mobile/tablet: satu kolom dan daftar kartu.
class DashboardMobileView extends StatelessWidget {
  const DashboardMobileView({required this.data, super.key});

  final DashboardViewData data;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: data.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          data.header,
          const SizedBox(height: 14),
          data.metrics,
          const SizedBox(height: 16),
          data.quickActions,
          const SizedBox(height: 16),
          data.filterBar,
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
