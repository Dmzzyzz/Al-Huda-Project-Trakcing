import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Master data desktop: kartu resource disusun dua kolom.
class MasterDataDesktopView extends StatelessWidget {
  const MasterDataDesktopView({
    required this.sections,
    required this.loading,
    required this.error,
    required this.onRefresh,
    super.key,
  });

  final List<Widget> sections;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Text('Master Data', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text(
            'Kelola cabang, notaris, pengguna, dan jenis pengikatan.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (error != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.error_outline,
                  color: AppColors.danger,
                ),
                title: const Text('Data master gagal dimuat'),
                subtitle: Text(error!),
                trailing: IconButton(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 14) / 2;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: sections
                      .map((section) => SizedBox(width: cardWidth, child: section))
                      .toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}
