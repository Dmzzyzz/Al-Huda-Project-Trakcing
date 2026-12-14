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

/// Halaman khusus Teller/Karyawan untuk memeriksa dan memvalidasi berkas
/// yang diajukan Marketing. Dipisahkan dari dashboard monitoring agar fokus
/// pada antrean berkas DIAJUKAN (validasi) dan berkas REVISI.
class ValidasiBerkasPage extends StatefulWidget {
  const ValidasiBerkasPage({required this.user, super.key});

  final UserModel user;

  @override
  State<ValidasiBerkasPage> createState() => _ValidasiBerkasPageState();
}

class _ValidasiBerkasPageState extends State<ValidasiBerkasPage> {
  final _service = JaminanService();
  final _searchController = TextEditingController();
  List<JaminanModel> _items = const [];
  bool _loading = true;
  String? _error;
  bool _busy = false;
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

  bool _isValidated(JaminanModel item) {
    return !const {'DRAFT', 'DIAJUKAN', 'REVISI'}.contains(item.statusDokumen);
  }

  DateTime? _tanggalValidasi(JaminanModel item) {
    return DateTime.tryParse(item.tglValidasi ?? '') ??
        DateTime.tryParse(item.tglVerifikasi ?? '') ??
        DateTime.tryParse(item.tglPenyerahan);
  }

  int get _totalDivalidasi => _items.where(_isValidated).length;

  List<JaminanModel> get _riwayatValidasi {
    final rows = _filtered.where(_isValidated).toList();
    rows.sort((a, b) {
      final da = _tanggalValidasi(a) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = _tanggalValidasi(b) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });
    return rows;
  }

  int get _divalidasiHariIni {
    final now = DateTime.now();
    return _items.where((item) {
      if (!_isValidated(item)) return false;
      final tgl = _tanggalValidasi(item);
      if (tgl == null) return false;
      return tgl.year == now.year &&
          tgl.month == now.month &&
          tgl.day == now.day;
    }).length;
  }

  List<JaminanModel> get _filtered {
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

  Future<void> _validasi(JaminanModel jaminan) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Validasi berkas'),
        content: Text(
          'Validasi berkas ${jaminan.noAkad} (${jaminan.namaAnggota})? '
          'Status akan menjadi DITERIMA CABANG.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Validasi'),
          ),
        ],
      ),
    );
    if (konfirmasi != true) return;
    await _runAction(
      () => _service.validasiJaminan(jaminan.id),
      'Berkas berhasil divalidasi.',
    );
  }

  Future<void> _revisi(JaminanModel jaminan) async {
    final controller = TextEditingController();
    final catatan = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kembalikan untuk revisi'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Catatan revisi',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Kembalikan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (catatan == null || catatan.isEmpty) return;
    await _runAction(
      () => _service.revisiJaminan(jaminan.id, catatan),
      'Berkas dikembalikan ke Marketing untuk revisi.',
    );
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final queue = filtered
        .where((item) => item.statusDokumen == 'DIAJUKAN' && !item.isLunas)
        .toList(growable: false);
    final revisi = filtered
        .where((item) => item.statusDokumen == 'REVISI' && !item.isLunas)
        .toList(growable: false);
    final riwayat = _riwayatValidasi;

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
              'Antrean validasi',
              queue.length,
              'Berkas DIAJUKAN yang menunggu pemeriksaan Teller.',
            ),
            if (queue.isEmpty)
              _buildEmpty('Tidak ada berkas yang menunggu validasi.')
            else
              ...queue.map((item) => _buildItem(item, showActions: true)),
            const SizedBox(height: 24),
            _sectionTitle(
              'Dikembalikan untuk revisi',
              revisi.length,
              'Berkas yang sudah dikembalikan ke Marketing untuk diperbaiki.',
            ),
            if (revisi.isEmpty)
              _buildEmpty('Tidak ada berkas yang sedang direvisi.')
            else
              ...revisi.map(_buildItem),
            const SizedBox(height: 24),
            _sectionTitle(
              'Riwayat validasi',
              riwayat.length,
              'Semua berkas yang sudah divalidasi Teller, termasuk yang '
                  'sudah lanjut ke proses berikutnya.',
            ),
            if (riwayat.isEmpty)
              _buildEmpty('Belum ada berkas yang divalidasi.')
            else
              ...riwayat.map((item) => _buildItem(item, showEdit: false)),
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
                    'Validasi Berkas',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Validasi berkas masuk, pantau berkas revisi, dan lihat '
                    'riwayat berkas yang sudah divalidasi Teller.',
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
        'Divalidasi hari ini',
        _divalidasiHariIni,
        Icons.verified_rounded,
        AppColors.success,
      ),
      (
        'Total divalidasi',
        _totalDivalidasi,
        Icons.task_alt_rounded,
        AppColors.primary,
      ),
      (
        'Revisi',
        _count('REVISI'),
        Icons.assignment_return_rounded,
        AppColors.danger,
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

  Widget _buildItem(
    JaminanModel item, {
    bool showActions = false,
    bool showEdit = true,
  }) {
    final tglValidasi = (item.tglValidasi ?? '').trim().isNotEmpty
        ? item.tglValidasi
        : item.tglVerifikasi;
    final labelValidasi = (item.tglValidasi ?? '').trim().isNotEmpty
        ? 'Divalidasi'
        : 'Terverifikasi';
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
                        '${item.noAkad} · ${formatDate(item.tglPenyerahan)}',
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
            if ((tglValidasi ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    size: 14,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '$labelValidasi ${formatDate(tglValidasi!)}',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            JaminanPendukungInfo(jaminan: item),
            if (item.catatanRevisi != null &&
                item.catatanRevisi!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Catatan Teller: ${item.catatanRevisi}',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
            if (showEdit || showActions) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  if (showEdit)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _edit(item),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit data'),
                    ),
                  if (showActions) ...[
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _validasi(item),
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Validasi'),
                    ),
                    TextButton.icon(
                      onPressed: _busy ? null : () => _revisi(item),
                      icon: const Icon(
                        Icons.assignment_return_outlined,
                        size: 18,
                      ),
                      label: const Text('Revisi'),
                    ),
                  ],
                ],
              ),
            ],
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
