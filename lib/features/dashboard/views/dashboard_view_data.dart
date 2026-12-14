import 'package:flutter/material.dart';

/// Kumpulan bagian dashboard yang sudah dihitung oleh halaman.
///
/// Tampilan desktop dan mobile hanya mengatur susunannya, sehingga logika
/// pengambilan data dan aksi tetap berada di satu tempat.
class DashboardViewData {
  const DashboardViewData({
    required this.header,
    required this.metrics,
    required this.quickActions,
    required this.filterBar,
    required this.loading,
    required this.loadingWidget,
    required this.errorWidget,
    required this.emptyWidget,
    required this.table,
    required this.cards,
    required this.onRefresh,
  });

  final Widget header;
  final Widget metrics;
  final Widget quickActions;
  final Widget filterBar;
  final bool loading;
  final Widget loadingWidget;
  final Widget? errorWidget;
  final Widget? emptyWidget;
  final Widget? table;
  final List<Widget> cards;
  final Future<void> Function() onRefresh;
}
