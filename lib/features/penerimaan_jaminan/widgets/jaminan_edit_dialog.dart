import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/jaminan_model.dart';
import '../services/jaminan_service.dart';

const List<String> kChecklistItems = [
  'Sertifikat asli',
  'Dokumen identitas',
  'Dokumen pendukung',
  'Kelengkapan fisik diperiksa',
];

/// Dialog ubah data dokumen jaminan.
///
/// Dipakai oleh Marketing (DRAFT/REVISI) dan Teller (DIAJUKAN). Bila
/// [showPbyCompare] aktif, tampil tombol pembanding data Apk Pby.
Future<bool?> showJaminanEditDialog(
  BuildContext context, {
  required JaminanModel jaminan,
  bool showPbyCompare = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) =>
        _JaminanEditDialog(jaminan: jaminan, showPbyCompare: showPbyCompare),
  );
}

class _JaminanEditDialog extends StatefulWidget {
  const _JaminanEditDialog({
    required this.jaminan,
    required this.showPbyCompare,
  });

  final JaminanModel jaminan;
  final bool showPbyCompare;

  @override
  State<_JaminanEditDialog> createState() => _JaminanEditDialogState();
}

class _JaminanEditDialogState extends State<_JaminanEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _service = JaminanService();
  final _noAkad = TextEditingController();
  final _nama = TextEditingController();
  final _nominal = TextEditingController();
  final _identitasJaminan = TextEditingController();
  final _noSerah = TextEditingController();
  final _catatan = TextEditingController();

  late DateTime _tanggal;
  DateTime? _tglAkad;
  JenisJaminan? _jenisJaminan;
  late StatusAkad _statusAkad;
  late Set<String> _checklist;
  late List<String> _items;
  bool _saving = false;
  bool _lookingUp = false;
  String? _error;
  Map<String, dynamic>? _pby;

  @override
  void initState() {
    super.initState();
    final j = widget.jaminan;
    _noAkad.text = j.noAkad;
    _nama.text = j.namaAnggota;
    _nominal.text = j.nominalPby.round().toString();
    _identitasJaminan.text = j.identitasJaminan ?? '';
    _noSerah.text = j.noSerahTerima ?? '';
    _catatan.text = j.catatan ?? '';
    _tanggal = DateTime.tryParse(j.tglPenyerahan) ?? DateTime.now();
    _tglAkad = DateTime.tryParse(j.tglAkad ?? '');
    _jenisJaminan = JenisJaminan.fromValue(j.jenisJaminan);
    _statusAkad = StatusAkad.fromValue(j.statusAkad) ?? StatusAkad.aktif;
    _checklist = j.checklistFisik.toSet();
    _items = {...kChecklistItems, ...j.checklistFisik}.toList();
  }

  @override
  void dispose() {
    _noAkad.dispose();
    _nama.dispose();
    _nominal.dispose();
    _identitasJaminan.dispose();
    _noSerah.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) setState(() => _tanggal = selected);
  }

  Future<void> _selectTglAkad() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _tglAkad ?? _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) setState(() => _tglAkad = selected);
  }

  Future<void> _lookupPby() async {
    final akad = _noAkad.text.trim();
    if (akad.isEmpty) {
      setState(() => _error = 'Isi no. akad sebelum menarik data Apk Pby.');
      return;
    }
    setState(() {
      _lookingUp = true;
      _error = null;
    });
    try {
      final data = await _service.lookupPby(akad);
      if (mounted) setState(() => _pby = data);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount =
        double.tryParse(_nominal.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final tanggal =
        '${_tanggal.year.toString().padLeft(4, '0')}-'
        '${_tanggal.month.toString().padLeft(2, '0')}-'
        '${_tanggal.day.toString().padLeft(2, '0')}';
    final j = widget.jaminan;
    final updated = JaminanModel(
      id: j.id,
      noAkad: _noAkad.text.trim(),
      namaAnggota: _nama.text.trim(),
      nominalPby: amount,
      cabangId: j.cabangId,
      namaCabang: j.namaCabang,
      createdBy: j.createdBy,
      tglPenyerahan: tanggal,
      tglAkad: _tglAkad == null ? null : _isoDateOf(_tglAkad!),
      jenisJaminan: _jenisJaminan?.value,
      identitasJaminan: _identitasJaminan.text.trim().isEmpty
          ? null
          : _identitasJaminan.text.trim(),
      statusAkad: _statusAkad.value,
      noSerahTerima: _noSerah.text.trim().isEmpty ? null : _noSerah.text.trim(),
      jalurProses: j.jalurProses,
      statusDokumen: j.statusDokumen,
      koorId: j.koorId,
      tglCekKoor: j.tglCekKoor,
      tglVerifikasi: j.tglVerifikasi,
      tglMasukBrankas: j.tglMasukBrankas,
      brankasBy: j.brankasBy,
      validatedBy: j.validatedBy,
      tglValidasi: j.tglValidasi,
      catatan: _catatan.text.trim(),
      catatanRevisi: j.catatanRevisi,
      statusPengirimanTerakhir: j.statusPengirimanTerakhir,
      checklistFisik: _checklist.toList(),
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.updateJaminan(updated);
      if (!mounted) return;
      Navigator.pop(context, true);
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
    return AlertDialog(
      title: Text('Ubah berkas · ${widget.jaminan.noAkad}'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showPbyCompare) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _lookingUp ? null : _lookupPby,
                      icon: _lookingUp
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.compare_arrows_rounded, size: 18),
                      label: Text(
                        _lookingUp
                            ? 'Menarik data Apk Pby...'
                            : 'Bandingkan dengan Apk Pby',
                      ),
                    ),
                  ),
                  if (_pby != null) _buildPbyCompare(),
                  const SizedBox(height: 8),
                ],
                TextFormField(
                  controller: _noAkad,
                  decoration: const InputDecoration(labelText: 'No. akad'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(labelText: 'Nama anggota'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nominal,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Nominal pembiayaan',
                    prefixText: 'Rp ',
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value ?? '');
                    return parsed == null || parsed < 0
                        ? 'Masukkan nominal yang valid.'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Data pendukung & legalitas jaminan',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<JenisJaminan>(
                  initialValue: _jenisJaminan,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Jenis jaminan / agunan',
                    border: OutlineInputBorder(),
                  ),
                  items: JenisJaminan.values
                      .map(
                        (jenis) => DropdownMenuItem(
                          value: jenis,
                          child: Text(
                            jenis.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _jenisJaminan = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _identitasJaminan,
                  decoration: const InputDecoration(
                    labelText:
                        'Identitas jaminan (no. sertifikat / polisi / atas nama)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<StatusAkad>(
                  initialValue: _statusAkad,
                  decoration: const InputDecoration(
                    labelText: 'Status akad / pembiayaan',
                    helperText:
                        'Status pembiayaan hanya dapat diubah oleh Admin Pusat.',
                    border: OutlineInputBorder(),
                  ),
                  items: StatusAkad.values
                      .map(
                        (status) => DropdownMenuItem(
                          value: status,
                          child: Text(status.label),
                        ),
                      )
                      .toList(),
                  onChanged: null,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _selectTglAkad,
                  icon: const Icon(Icons.event_note_outlined),
                  label: Text(
                    _tglAkad == null
                        ? 'Tanggal akad / pencairan (opsional)'
                        : 'Tanggal akad: ${_displayDate(_tglAkad!)}',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noSerah,
                  decoration: const InputDecoration(
                    labelText: 'No. serah terima (opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Tanggal penyerahan: ${formatDate(_isoDate())}'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Checklist pemeriksaan fisik',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                ..._items.map(
                  (item) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(item),
                    value: _checklist.contains(item),
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        _checklist.add(item);
                      } else {
                        _checklist.remove(item);
                      }
                    }),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _catatan,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }

  Widget _buildPbyCompare() {
    final nama = (_pby!['nama_anggota'] ?? _pby!['nama'])?.toString() ?? '-';
    final nominal = _pby!['nominal_pby'] ?? _pby!['nominal'];
    final nominalText = double.tryParse('${nominal ?? ''}');
    final localNominal =
        double.tryParse(_nominal.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final namaCocok =
        nama.trim().toLowerCase() == _nama.text.trim().toLowerCase();
    final nominalCocok = nominalText == null || nominalText == localNominal;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data Apk Pby',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          _compareRow('Nama', nama, namaCocok),
          if (nominalText != null)
            _compareRow('Nominal', formatRupiah(nominalText), nominalCocok),
          if ((_pby!['jenis_jaminan']?.toString() ?? '').isNotEmpty)
            _compareRow(
              'Jenis jaminan',
              _pby!['jenis_jaminan'].toString(),
              _jenisJaminan?.value ==
                  _pby!['jenis_jaminan'].toString().trim().toUpperCase(),
            ),
          if ((_pby!['identitas_jaminan']?.toString() ?? '').isNotEmpty)
            _compareRow(
              'Identitas jaminan',
              _pby!['identitas_jaminan'].toString(),
              _identitasJaminan.text.trim().toLowerCase() ==
                  _pby!['identitas_jaminan'].toString().trim().toLowerCase(),
            ),
          if ((_pby!['status_akad']?.toString() ?? '').isNotEmpty)
            _compareRow(
              'Status akad',
              _pby!['status_akad'].toString(),
              _statusAkad.value ==
                  _pby!['status_akad'].toString().trim().toUpperCase(),
            ),
        ],
      ),
    );
  }

  Widget _compareRow(String label, String value, bool cocok) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(
            cocok ? Icons.check_circle : Icons.error_outline,
            size: 16,
            color: cocok ? AppColors.success : AppColors.danger,
          ),
          const SizedBox(width: 6),
          Text('$label: '),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: cocok ? AppColors.text : AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _isoDate() =>
      '${_tanggal.year.toString().padLeft(4, '0')}-'
      '${_tanggal.month.toString().padLeft(2, '0')}-'
      '${_tanggal.day.toString().padLeft(2, '0')}';

  String _isoDateOf(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _displayDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Field wajib diisi.' : null;
}
