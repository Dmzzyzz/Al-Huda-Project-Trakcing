import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../services/jaminan_service.dart';

/// Menampilkan data Apk Pby yang bisa dicari, lalu mengembalikan baris pilihan.
///
/// Dipangkas dari form registrasi Marketing saat menekan "Tarik data Apk Pby".
Future<Map<String, dynamic>?> showPbySearchDialog(
  BuildContext context, {
  String initialQuery = '',
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => PbySearchDialog(initialQuery: initialQuery),
  );
}

class PbySearchDialog extends StatefulWidget {
  const PbySearchDialog({this.initialQuery = '', super.key});

  final String initialQuery;

  @override
  State<PbySearchDialog> createState() => _PbySearchDialogState();
}

class _PbySearchDialogState extends State<PbySearchDialog> {
  final _service = JaminanService();
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _results = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _service.searchPby(_searchController.text.trim());
      if (!mounted || requestId != _requestId) return;
      setState(() => _results = rows);
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _loading = false);
      }
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.cloud_download_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          const Expanded(child: Text('Tarik Data Apk Pby')),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Tutup',
          ),
        ],
      ),
      content: SizedBox(
        width: 540,
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: (_) {
                _debounce?.cancel();
                _load();
              },
              decoration: InputDecoration(
                labelText: 'Cari data pembiayaan',
                hintText: 'No. akad, nama anggota, atau identitas jaminan',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _debounce?.cancel();
                          _load();
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                        tooltip: 'Hapus pencarian',
                      ),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih salah satu baris untuk mengisi form registrasi.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Expanded(child: _buildResults()),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.danger,
                size: 32,
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.search_off_rounded, color: AppColors.muted, size: 32),
            SizedBox(height: 8),
            Text(
              'Tidak ada data yang cocok.\nCoba kata kunci lain.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ListView.separated(
          itemCount: _results.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, indent: 12, endIndent: 12),
          itemBuilder: (context, index) {
            final row = _results[index];
            final nominal = double.tryParse('${row['nominal_pby'] ?? 0}') ?? 0;
            final jenis = (row['jenis_jaminan'] ?? '-').toString();
            final status = (row['status_akad'] ?? '-').toString();
            final tgl = formatDate((row['tgl_penyerahan'] ?? '').toString());
            return ListTile(
              dense: true,
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              title: Text(
                '${row['nama_anggota'] ?? '-'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${row['no_akad'] ?? '-'}  ·  $jenis  ·  '
                '${formatRupiah(nominal)}  ·  $tgl',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  status,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              onTap: () => Navigator.pop(context, row),
            );
          },
        ),
      ),
    );
  }
}
