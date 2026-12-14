import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/data_table_wrapper.dart';
import '../../../../core/widgets/status_badge.dart';

/// Tabel monitoring pengikatan untuk layar desktop.
class MonitoringPengikatanDesktopView extends StatelessWidget {
  const MonitoringPengikatanDesktopView({
    required this.items,
    required this.userRole,
    required this.onPayment,
    required this.onAkta,
    required this.onRefresh,
    super.key,
  });

  final List<Map<String, dynamic>> items;
  final String userRole;
  final ValueChanged<Map<String, dynamic>> onPayment;
  final ValueChanged<Map<String, dynamic>> onAkta;
  final Future<void> Function() onRefresh;

  bool get _canPay => const {'ADMIN_PUSAT', 'KOORDINATOR', 'NOTARIS'}.contains(userRole);
  bool get _canCheckAkta =>
      const {'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'}.contains(userRole);

  String _shipmentLabel(dynamic status) => switch ('$status') {
    'MENUNGGU' => 'Menunggu PIC',
    'DIKIRIM' => 'Dikirim ke Notaris',
    'DITERIMA' => 'Diterima di Notaris',
    'TERKENDALA' => 'Terkendala',
    _ => '-',
  };

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Monitoring Pengikatan',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text(
            'Pantau pembayaran notaris, bukti bayar, status notaris, pengiriman, dan cek akta.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('Belum ada data pengikatan.')),
              ),
            )
          else
            DataTableWrapper(
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF8FAFC),
                ),
                columns: const [
                  DataColumn(label: Text('No Akad')),
                  DataColumn(label: Text('Nama Anggota')),
                  DataColumn(label: Text('Nominal Pby')),
                  DataColumn(label: Text('Jenis')),
                  DataColumn(label: Text('Notaris')),
                  DataColumn(label: Text('Biaya Pengikatan')),
                  DataColumn(label: Text('Pembayaran')),
                  DataColumn(label: Text('Status Notaris')),
                  DataColumn(label: Text('Cek Akta')),
                  DataColumn(label: Text('Status Pengiriman')),
                  DataColumn(label: Text('Aksi')),
                ],
                rows: items.map((item) {
                  return DataRow(
                    cells: [
                      DataCell(Text('${item['no_akad'] ?? '-'}')),
                      DataCell(Text('${item['nama_anggota'] ?? '-'}')),
                      DataCell(
                        Text(
                          formatRupiah(
                            double.tryParse('${item['nominal_pby']}') ?? 0,
                          ),
                        ),
                      ),
                      DataCell(Text('${item['jenis_pengikatan'] ?? '-'}')),
                      DataCell(Text('${item['nama_notaris'] ?? '-'}')),
                      DataCell(
                        Text(
                          formatRupiah(
                            double.tryParse('${item['biaya_pengikatan']}') ?? 0,
                          ),
                        ),
                      ),
                      DataCell(
                        StatusBadge(
                          label:
                              '${item['status_pembayaran'] ?? 'BELUM_BAYAR'}',
                        ),
                      ),
                      DataCell(
                        StatusBadge(
                          label: '${item['status_notaris'] ?? 'TERDAFTAR'}',
                        ),
                      ),
                      DataCell(
                        StatusBadge(
                          label: '${item['status_cek_akta'] ?? 'BELUM_CEK'}',
                        ),
                      ),
                      DataCell(
                        StatusBadge(
                          label: _shipmentLabel(item['status_pengiriman']),
                        ),
                      ),
                      DataCell(
                        Wrap(
                          spacing: 4,
                          children: [
                            if (_canPay)
                              TextButton(
                                onPressed: () => onPayment(item),
                                child: const Text('Bayar'),
                              ),
                            if (_canCheckAkta)
                              TextButton(
                                onPressed: () => onAkta(item),
                                child: const Text('Cek Akta'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
