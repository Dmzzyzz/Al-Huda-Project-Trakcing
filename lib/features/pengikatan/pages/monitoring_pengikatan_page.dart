import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../services/pengikatan_service.dart';
import '../views/desktop/monitoring_pengikatan_desktop_view.dart';
import '../views/mobile/monitoring_pengikatan_mobile_view.dart';

class MonitoringPengikatanPage extends StatefulWidget {
  const MonitoringPengikatanPage({required this.userRole, super.key});

  final String userRole;

  @override
  State<MonitoringPengikatanPage> createState() =>
      _MonitoringPengikatanPageState();
}

class _MonitoringPengikatanPageState extends State<MonitoringPengikatanPage> {
  final _service = PengikatanService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.monitoring();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _payment(Map<String, dynamic> item) async {
    final amount = TextEditingController(
      text: '${item['nominal_bayar'] ?? ''}',
    );
    var status = item['status_pembayaran']?.toString() ?? 'BELUM_BAYAR';
    MultipartFile? proof;
    String? proofName;
    String? fileError;
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text('Pembayaran · ${item['no_akad'] ?? ''}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Nominal dibayar',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Status pembayaran',
                  ),
                  items: const [
                    'BELUM_BAYAR',
                    'MENUNGGU_KONFIRMASI',
                    'SEBAGIAN',
                    'LUNAS',
                  ]
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.replaceAll('_', ' ')),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => refresh(() => status = value ?? status),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
                        withData: true,
                      );
                      final file = result?.files.single;
                      if (file == null) return;
                      if (file.size > 5 * 1024 * 1024 || file.bytes == null) {
                        refresh(
                          () => fileError =
                              'Pilih file JPG, PNG, atau PDF maksimal 5 MB.',
                        );
                        return;
                      }
                      proof = MultipartFile.fromBytes(
                        file.bytes!,
                        filename: file.name,
                      );
                      refresh(() {
                        proofName = file.name;
                        fileError = null;
                      });
                    } catch (error) {
                      refresh(() => fileError = error.toString());
                    }
                  },
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(proofName ?? 'Upload bukti bayar (opsional)'),
                ),
                if (fileError != null)
                  Text(
                    fileError!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, {
                'nominal_bayar': amount.text
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
                'status_pembayaran': status,
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    if (values == null || !mounted) return;
    await _run(
      () => _service.savePayment({
        ...values,
        'pengikatan_id': item['id'],
        if (values['status_pembayaran'] != 'BELUM_BAYAR') 'tgl_bayar': _today(),
      }, proof: proof),
    );
  }

  Future<void> _akta(Map<String, dynamic> item) async {
    var notaryStatus = switch (item['status_notaris']?.toString()) {
      'PROSES' => 'PROSES_NOTARIS',
      'SELESAI' => 'SELESAI_NOTARIS',
      'MENUNGGU' || null => 'TERDAFTAR',
      final value => value,
    };
    var deedStatus = switch (item['status_cek_akta']?.toString()) {
      'MENUNGGU' || null => 'BELUM_CEK',
      final value => value,
    };
    final alhudaDate = TextEditingController(
      text: _dateOnly(item['tgl_kirim_alhuda']),
    );
    final deedNote = TextEditingController(
      text: item['catatan_cek_akta']?.toString() ?? '',
    );
    final completionPicId = TextEditingController(
      text: item['pic_selesai_id']?.toString() ?? '',
    );
    final completionPicName = TextEditingController(
      text: item['nama_pic_selesai']?.toString() ?? '',
    );
    final completedDate = TextEditingController(
      text: _dateOnly(item['tgl_jadi']),
    );
    final isNotaris = widget.userRole.toUpperCase() == 'NOTARIS';
    final biayaPengikatan = TextEditingController(
      text: item['biaya_pengikatan']?.toString() ?? '',
    );
    String? formError;
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text('Cek akta · ${item['no_akad'] ?? ''}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: notaryStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status notaris',
                    ),
                    items: const [
                      'TERDAFTAR',
                      'PROSES_NOTARIS',
                      'SELESAI_NOTARIS',
                    ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        refresh(() => notaryStatus = value ?? notaryStatus),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: alhudaDate,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal kirim Alhuda (YYYY-MM-DD)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: deedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status cek akta',
                    ),
                    items: const ['BELUM_CEK', 'SESUAI', 'REVISI']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        refresh(() => deedStatus = value ?? deedStatus),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: deedNote,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Catatan cek akta',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: completionPicId,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ID PIC selesai (opsional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: completionPicName,
                    decoration: const InputDecoration(
                      labelText: 'Nama PIC selesai',
                    ),
                  ),
                  const SizedBox(height: 12),
                TextField(
                  controller: completedDate,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal jadi (YYYY-MM-DD)',
                  ),
                ),
                if (isNotaris) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: biayaPengikatan,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Biaya pengikatan / pengurusan',
                      prefixText: 'Rp ',
                    ),
                  ),
                ],
                if (formError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      formError!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
              FilledButton(
                onPressed: () {
                  if (completionPicId.text.trim().isNotEmpty &&
                      int.tryParse(completionPicId.text.trim()) == null) {
                    refresh(() => formError = 'ID PIC harus berupa angka.');
                    return;
                  }
                  final biayaText = biayaPengikatan.text
                      .trim()
                      .replaceAll('.', '')
                      .replaceAll(',', '.');
                  if (isNotaris &&
                      biayaText.isNotEmpty &&
                      double.tryParse(biayaText) == null) {
                    refresh(
                      () => formError = 'Nominal biaya harus berupa angka.',
                    );
                    return;
                  }
                  Navigator.pop(context, {
                    'status_notaris': notaryStatus,
                    'tgl_kirim_alhuda': alhudaDate.text.trim(),
                    'status_cek_akta': deedStatus,
                    'catatan_cek_akta': deedNote.text.trim(),
                    'pic_selesai_id': completionPicId.text.trim(),
                    'nama_pic_selesai': completionPicName.text.trim(),
                    'tgl_jadi': completedDate.text.trim(),
                    if (isNotaris) 'biaya_pengikatan': biayaText,
                  });
                },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    alhudaDate.dispose();
    deedNote.dispose();
    completionPicId.dispose();
    completionPicName.dispose();
    completedDate.dispose();
    biayaPengikatan.dispose();
    if (values == null || !mounted) return;
    await _run(
      () => _service.updateAkta({
        ...values,
        'pengikatan_id': item['id'],
        if (values['status_cek_akta'] == 'SESUAI' &&
            values['tgl_jadi'] == '')
          'tgl_jadi': _today(),
      }),
    );
  }

  String _dateOnly(dynamic value) {
    final text = value?.toString() ?? '';
    return text.contains(' ') ? text.split(' ').first : text;
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _today() {
    final today = DateTime.now();
    return '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.error_outline, color: AppColors.danger),
              title: const Text('Monitoring gagal dimuat'),
              subtitle: Text(_error!),
              trailing: IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        ],
      );
    }

    final desktop = AppBreakpoints.isDesktop(context);
    return desktop
        ? MonitoringPengikatanDesktopView(
            items: _items,
            userRole: widget.userRole,
            onPayment: _payment,
            onAkta: _akta,
            onRefresh: _load,
          )
        : MonitoringPengikatanMobileView(
            items: _items,
            userRole: widget.userRole,
            onPayment: _payment,
            onAkta: _akta,
            onRefresh: _load,
          );
  }
}
