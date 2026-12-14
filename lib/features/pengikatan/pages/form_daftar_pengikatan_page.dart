import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../models/jaminan_model.dart';
import '../../ekspedisi/services/ekspedisi_service.dart';
import '../../master_data/services/master_service.dart';
import '../../penerimaan_jaminan/services/jaminan_service.dart';
import '../services/pengikatan_service.dart';
import '../views/desktop/form_daftar_pengikatan_desktop_view.dart';
import '../views/mobile/form_daftar_pengikatan_mobile_view.dart';

class FormDaftarPengikatanPage extends StatefulWidget {
  const FormDaftarPengikatanPage({required this.onSaved, super.key});

  final VoidCallback onSaved;

  @override
  State<FormDaftarPengikatanPage> createState() =>
      _FormDaftarPengikatanPageState();
}

class _FormDaftarPengikatanPageState extends State<FormDaftarPengikatanPage> {
  final _jaminanService = JaminanService();
  final _masterService = MasterService();
  final _pengikatanService = PengikatanService();
  final _ekspedisiService = EkspedisiService();

  List<JaminanModel> _jaminan = [];
  List<Map<String, dynamic>> _jenis = [];
  List<Map<String, dynamic>> _notaris = [];
  List<Map<String, dynamic>> _pics = [];
  int? _jaminanId;
  int? _jenisId;
  int? _notarisId;
  int? _picId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _jaminanService.getAllJaminan(jalurProses: 'PENGIKATAN'),
        _masterService.getList('jenis'),
        _masterService.getList('notaris'),
        _ekspedisiService.getPicList(),
      ]);
      if (!mounted) return;
      setState(() {
        _jaminan = (results[0] as List<JaminanModel>)
            .where((item) => item.pengikatanId == null && !item.isLunas)
            .toList();
        _jenis = results[1] as List<Map<String, dynamic>>;
        _notaris = results[2] as List<Map<String, dynamic>>;
        _pics = results[3] as List<Map<String, dynamic>>;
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

  Future<void> _save() async {
    if (_jaminanId == null ||
        _jenisId == null ||
        _notarisId == null ||
        _picId == null) {
      setState(() => _error = 'Lengkapi jaminan, jenis, notaris, dan PIC pengiriman.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = DateTime.now();
    final date =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    try {
      await _pengikatanService.create({
        'jaminan_id': _jaminanId,
        'jenis_pengikatan_id': _jenisId,
        'notaris_id': _notarisId,
        'pic_id': _picId,
        'biaya_pengikatan': 0,
        'tgl_daftar': date,
      });
      if (mounted) widget.onSaved();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _loading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar pengikatan notaris',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.danger),
                          ),
                        ),
                      DropdownButtonFormField<int>(
                        initialValue: _jaminanId,
                        decoration: const InputDecoration(
                          labelText: 'Jaminan',
                          border: OutlineInputBorder(),
                        ),
                        items: _jaminan
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  '${item.noAkad} · ${item.namaAnggota}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _jaminanId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _jenisId,
                        decoration: const InputDecoration(
                          labelText: 'Jenis pengikatan',
                          border: OutlineInputBorder(),
                        ),
                        items: _jenis
                            .map(
                              (item) => DropdownMenuItem(
                                value: int.tryParse('${item['id']}'),
                                child: Text('${item['nama']}'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _jenisId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _notarisId,
                        decoration: const InputDecoration(
                          labelText: 'Notaris',
                          border: OutlineInputBorder(),
                        ),
                        items: _notaris
                            .map(
                              (item) => DropdownMenuItem(
                                value: int.tryParse('${item['id']}'),
                                child: Text('${item['nama']}'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _notarisId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _picId,
                        decoration: const InputDecoration(
                          labelText: 'PIC Pengiriman (untuk kirim ke notaris)',
                          border: OutlineInputBorder(),
                        ),
                        items: _pics
                            .map(
                              (item) => DropdownMenuItem(
                                value: int.tryParse('${item['id']}'),
                                child: Text('${item['nama']} (${item['nama_cabang'] ?? ''})'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _picId = value),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _saving || _loading ? null : _save,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          _saving ? 'Menyimpan...' : 'Simpan pengikatan',
                        ),
                      ),
                    ],
                  ),
          ),
      ),
    );

    return AppBreakpoints.isDesktop(context)
        ? FormDaftarPengikatanDesktopView(form: form)
        : FormDaftarPengikatanMobileView(form: form);
  }
}
