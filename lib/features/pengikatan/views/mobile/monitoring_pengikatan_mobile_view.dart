import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/status_badge.dart';

/// Daftar kartu monitoring pengikatan untuk layar mobile/tablet.
class MonitoringPengikatanMobileView extends StatelessWidget {
  const MonitoringPengikatanMobileView({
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
    _ => 'Belum dikirim',
  };

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Monitoring Pengikatan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          const Text(
            'Pantau pembayaran, notaris, pengiriman, dan cek akta.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('Belum ada data pengikatan.')),
              ),
            )
          else
            ...items.map(
              (item) => Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item['no_akad'] ?? ''} · ${item['nama_anggota'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${item['jenis_pengikatan'] ?? '-'} · '
                        '${formatRupiah(double.tryParse('${item['nominal_pby']}') ?? 0)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'Biaya pengikatan: '
                        '${formatRupiah(double.tryParse('${item['biaya_pengikatan']}') ?? 0)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusBadge(
                            label:
                                '${item['status_pembayaran'] ?? 'BELUM_BAYAR'}',
                          ),
                          StatusBadge(
                            label:
                                '${item['status_notaris'] ?? 'MENUNGGU'}',
                          ),
                          StatusBadge(
                            label:
                                '${item['status_cek_akta'] ?? 'MENUNGGU'}',
                          ),
                          StatusBadge(
                            label: _shipmentLabel(item['status_pengiriman']),
                          ),
                        ],
                      ),
                      if (_canPay || _canCheckAkta) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (_canPay)
                              OutlinedButton.icon(
                                onPressed: () => onPayment(item),
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('Pembayaran'),
                              ),
                            if (_canCheckAkta)
                              OutlinedButton.icon(
                                onPressed: () => onAkta(item),
                                icon: const Icon(Icons.fact_check_outlined),
                                label: const Text('Cek akta'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
