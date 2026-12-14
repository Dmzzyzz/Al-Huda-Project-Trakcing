import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/jaminan_model.dart';
import '../../../models/user_model.dart';
import '../../penerimaan_jaminan/services/jaminan_service.dart';
import '../../penerimaan_jaminan/widgets/jaminan_edit_dialog.dart';
import '../../shared/widgets/jaminan_pendukung_info.dart';

/// Dashboard khusus role KARYAWAN (Teller).
///
/// Teller memeriksa/mengubah berkas yang diajukan Marketing lalu memvalidasi
/// atau mengembalikannya untuk revisi. Teller juga dapat memantau seluruh
/// berkas cabang (belum lunas & riwayat lunas). Teller tidak membuat data.
class TellerDashboardPage extends StatefulWidget {
  const TellerDashboardPage({required this.user, super.key});

  final UserModel user;

  @override
  State<TellerDashboardPage> createState() => _TellerDashboardPageState();
}

class _TellerDashboardPageState extends State<TellerDashboardPage> {
  final _service = JaminanService();
  final _searchController = TextEditingController();
  List<JaminanModel> _items = const [];
  bool _loading = true;
  String? _error;
  String _statusFilter = 'SEMUA';
  String _jenisFilter = 'SEMUA';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.getAllJaminan();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _count(String status) =>
      _items.where((item) => item.statusDokumen == status).length;

  List<JaminanModel> get _baseFiltered {
    final query = _searchController.text.trim().toLowerCase();
    return _items.where((item) {
      if (_jenisFilter != 'SEMUA' &&
          item.jenisJaminan?.toUpperCase() != _jenisFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = [
          item.noAkad,
          item.namaAnggota,
          item.namaCabang ?? '',
          item.identitasJaminan ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  List<JaminanModel> _applyStatusFilter(List<JaminanModel> input) {
    if (_statusFilter == 'SEMUA') return input;
    return input.where((item) => item.statusDokumen == _statusFilter).toList();
  }

  Future<void> _edit(JaminanModel jaminan) async {
    final changed = await showJaminanEditDialog(
      context,
      jaminan: jaminan,
      showPbyCompare: true,
    );
    if (changed == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perubahan data tersimpan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseFiltered = _baseFiltered;
    final sectionItems = _applyStatusFilter(baseFiltered);
    final activeItems = sectionItems.where((item) => !item.isLunas).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          _buildMetrics(),
          const SizedBox(height: 16),
          _buildFilters(),
          const SizedBox(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _buildError()
          else ...[
            _sectionTitle(
              'Berkas aktif (belum lunas)',
              activeItems.length,
              'Seluruh berkas cabang yang masih berjalan dan belum lunas. '
                  'Gunakan menu Validasi Berkas untuk memeriksa berkas baru.',
            ),
            if (activeItems.isEmpty)
              _buildEmpty('Tidak ada berkas aktif yang cocok.')
            else
              ...activeItems.map(_buildItem),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.warning,
              child: Icon(Icons.fact_check_rounded, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dashboard Teller',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pantau seluruh berkas jaminan cabang dan progresnya. '
                    'Validasi berkas baru dilakukan di menu Validasi Berkas.',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetrics() {
    final metrics = [
      ('Menunggu', _count('DIAJUKAN'), Icons.inbox_rounded, AppColors.warning),
      (
        'Revisi',
        _count('REVISI'),
        Icons.assignment_return_rounded,
        AppColors.danger,
      ),
      (
        'Belum lunas',
        _items.where((item) => item.isBelumLunas).length,
        Icons.hourglass_bottom_rounded,
        AppColors.primary,
      ),
      (
        'Lunas',
        _items.where((item) => item.isLunas).length,
        Icons.verified_rounded,
        Colors.green,
      ),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: metrics
          .map(
            (metric) => SizedBox(
              width: 190,
              child: _MetricCard(
                label: metric.$1,
                value: metric.$2,
                icon: metric.$3,
                color: metric.$4,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildFilters() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Cari',
                  hintText: 'No akad, nama, cabang, identitas',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                initialValue: _statusFilter,
                decoration: const InputDecoration(
                  labelText: 'Status dokumen',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items:
                    const [
                          ('SEMUA', 'Semua status'),
                          ('DIAJUKAN', 'Diajukan'),
                          ('DITERIMA_CABANG', 'Diterima cabang'),
                          ('REVISI', 'Revisi'),
                          ('DIKIRIM_KE_PUSAT', 'Dikirim ke pusat'),
                        ]
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.$1,
                            child: Text(entry.$2),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _statusFilter = value ?? 'SEMUA'),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                initialValue: _jenisFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Jenis jaminan',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'SEMUA',
                    child: Text('Semua jenis'),
                  ),
                  ...JenisJaminan.values.map(
                    (jenis) => DropdownMenuItem(
                      value: jenis.value,
                      child: Text(
                        jenis.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _jenisFilter = value ?? 'SEMUA'),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _searchController.clear();
                _statusFilter = 'SEMUA';
                _jenisFilter = 'SEMUA';
              }),
              icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Reset filter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, int count, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(JaminanModel item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.namaAnggota,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.noAkad} Â· ${formatDate(item.tglPenyerahan)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      if (item.namaCabang != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Cabang ${item.namaCabang}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      StatusBadge(label: item.statusDokumen),
                      StatusBadge(label: item.statusAkad),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              formatRupiah(item.nominalPby),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            JaminanPendukungInfo(jaminan: item),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _edit(item),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit data'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Card(
      elevation: 0,
      color: AppColors.danger.withValues(alpha: 0.06),
      child: ListTile(
        leading: const Icon(Icons.error_outline, color: AppColors.danger),
        title: Text(_error!),
        trailing: TextButton(onPressed: _load, child: const Text('Coba lagi')),
      ),
    );
  }

  Widget _buildEmpty(String message) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(message, style: const TextStyle(color: AppColors.muted)),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
