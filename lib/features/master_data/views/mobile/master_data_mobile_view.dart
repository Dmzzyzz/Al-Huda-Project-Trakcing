import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Master data mobile: kartu resource disusun satu kolom.
class MasterDataMobileView extends StatelessWidget {
  const MasterDataMobileView({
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
        padding: const EdgeInsets.all(16),
        children: [
          Text('Master Data', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Kelola cabang, notaris, pengguna, dan jenis pengikatan.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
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
            ...sections,
        ],
      ),
    );
  }
}
