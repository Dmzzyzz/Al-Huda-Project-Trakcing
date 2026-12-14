import 'package:flutter/material.dart';

/// Bagian-bagian halaman daftar modul (penerimaan/ekspedisi/validasi/brankas).
class WorkflowViewData {
  const WorkflowViewData({
    required this.heading,
    required this.summaries,
    required this.searchField,
    required this.loading,
    required this.loadingWidget,
    required this.errorWidget,
    required this.emptyWidget,
    required this.table,
    required this.cards,
    required this.onRefresh,
  });

  final Widget heading;
  final Widget summaries;
  final Widget searchField;
  final bool loading;
  final Widget loadingWidget;
  final Widget? errorWidget;
  final Widget? emptyWidget;
  final Widget? table;
  final List<Widget> cards;
  final Future<void> Function() onRefresh;
}
