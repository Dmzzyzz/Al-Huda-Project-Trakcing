import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../models/jaminan_model.dart';
import '../../../models/user_model.dart';
import '../services/jaminan_service.dart';
import '../views/desktop/form_terima_jaminan_desktop_view.dart';      
import '../views/mobile/form_terima_jaminan_mobile_view.dart';
import '../widgets/pby_search_dialog.dart';

class FormTerimaJaminanPage extends StatefulWidget {
  const FormTerimaJaminanPage({
    required this.user,
    required this.onSaved,
    super.key,
  });

  final UserModel user;
  final ValueChanged<JaminanModel> onSaved;

  @override
  State<FormTerimaJaminanPage> createState() => _FormTerimaJaminanPageState();
}

class _FormTerimaJaminanPageState extends State<FormTerimaJaminanPage> {
  final _formKey = GlobalKey<FormState>();
  final _noAkad = TextEditingController();
  final _nama = TextEditingController();
  final _nominal = TextEditingController();
  final _identitasJaminan = TextEditingController();
  final _noSerahTerima = TextEditingController();
  final _service = JaminanService();
  final _checklist = <String>{};

  DateTime _tanggal = DateTime.now();
  DateTime? _tglAkad;
  JenisJaminan? _jenisJaminan;
  StatusAkad _statusAkad = StatusAkad.aktif;
  bool _saving = false;
  String? _error;

  static const _checkItems = [
    'Sertifikat asli',
    'Dokumen identitas',
    'Dokumen pendukung',
    'Kelengkapan fisik diperiksa',
  ];

  @override
  void dispose() {
    _noAkad.dispose();
    _nama.dispose();
    _nominal.dispose();
    _identitasJaminan.dispose();
    _noSerahTerima.dispose();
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
    final data = await showPbySearchDialog(
      context,
      initialQuery: _noAkad.text.trim(),
    );
    if (data == null || !mounted) return;

    final nama = (data['nama_anggota'] ?? data['nama'])?.toString();
    final nominal = data['nominal_pby'] ?? data['nominal'];
    final tanggal = DateTime.tryParse(
      '${data['tgl_penyerahan'] ?? data['tanggal'] ?? ''}',
    );
    final noAkad = data['no_akad']?.toString();
    final jenis = JenisJaminan.fromValue(data['jenis_jaminan']?.toString());
    final identitas = data['identitas_jaminan']?.toString();
    final status = StatusAkad.fromValue(data['status_akad']?.toString());
    final tglAkad = DateTime.tryParse('${data['tgl_akad'] ?? ''}');

    setState(() {
      _error = null;
      if (noAkad != null && noAkad.trim().isNotEmpty) {
        _noAkad.text = noAkad.trim();
      }
      if (nama != null && nama.trim().isNotEmpty) {
        _nama.text = nama.trim();
      }
      if (nominal != null) _nominal.text = '$nominal';
      if (tanggal != null) _tanggal = tanggal;
      if (jenis != null) _jenisJaminan = jenis;
      if (identitas != null && identitas.trim().isNotEmpty) {
        _identitasJaminan.text = identitas.trim();
      }
      if (status != null) _statusAkad = status;
      if (tglAkad != null) _tglAkad = tglAkad;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Data ${_noAkad.text} berhasil dimuat.')),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.user.cabangId == null) {
      setState(() => _error = 'Akun ini belum terhubung ke cabang.');
      return;
    }

    final amount = double.parse(
      _nominal.text.replaceAll('.', '').replaceAll(',', '.'),
    );
    final tanggal =
        '${_tanggal.year.toString().padLeft(4, '0')}-'
        '${_tanggal.month.toString().padLeft(2, '0')}-'
        '${_tanggal.day.toString().padLeft(2, '0')}';
    final jaminan = JaminanModel(
      id: 0,
      noAkad: _noAkad.text.trim(),
      namaAnggota: _nama.text.trim(),
      nominalPby: amount,
      cabangId: widget.user.cabangId!,
      createdBy: widget.user.id,
      tglPenyerahan: tanggal,
      tglAkad: _tglAkad == null ? null : _isoDate(_tglAkad!),
      jenisJaminan: _jenisJaminan?.value,
      identitasJaminan: _identitasJaminan.text.trim().isEmpty
          ? null
          : _identitasJaminan.text.trim(),
      statusAkad: _statusAkad.value,
      noSerahTerima: _noSerahTerima.text.trim().isEmpty
          ? null
          : _noSerahTerima.text.trim(),
      jalurProses: 'BELUM_DITENTUKAN',
      // Marketing menyimpan draft (DRAFT -> ajukan -> DIAJUKAN -> validasi
      // Teller -> DITERIMA_CABANG). Petugas cabang langsung DITERIMA_CABANG.
      statusDokumen: widget.user.role == 'MARKETING'
          ? 'DRAFT'
          : 'DITERIMA_CABANG',
      checklistFisik: _checklist.toList(),
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _service.createJaminan(jaminan);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            widget.user.role == 'MARKETING'
                ? 'Data jaminan tersimpan'
                : 'Penerimaan tersimpan',
          ),
          content: Text(
            'Status: ${saved.statusDokumen}\n'
            'No. serah terima: ${saved.noSerahTerima ?? '-'}'
            '${widget.user.role == 'MARKETING' ? "\n\nData tersimpan sebagai DRAFT. Tekan tombol Ajukan di dashboard Marketing agar masuk antrean validasi Teller." : ""}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
      if (mounted) widget.onSaved(saved);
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
    final isRegistrasi = widget.user.role == 'MARKETING';
    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 840),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFormHeader(isRegistrasi),
                const SizedBox(height: 8),
                const Divider(height: 28),
                _sectionHeader(
                  Icons.receipt_long_outlined,
                  'Data akad & pembiayaan',
                  'Isi nomor akad lalu tarik data Apk Pby agar data terisi '
                      'otomatis.',
                ),
                const SizedBox(height: 12),
                _buildNoAkadField(),
                const SizedBox(height: 12),
                _fieldPair(
                  TextFormField(
                    controller: _nama,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('Nama anggota'),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: _nominal,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                    ],
                    decoration: _decoration(
                      'Nominal pembiayaan',
                      prefixText: 'Rp ',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(
                        (value ?? '').replaceAll('.', '').replaceAll(',', '.'),
                      );
                      return parsed == null || parsed < 0
                          ? 'Masukkan nominal yang valid.'
                          : null;
                    },
                  ),
                ),
                const Divider(height: 32),
                _sectionHeader(
                  Icons.description_outlined,
                  'Data pendukung & legalitas jaminan',
                  'Lengkapi jenis agunan dan identitas jaminan sesuai dokumen.',
                ),
                const SizedBox(height: 12),
                _fieldPair(
                  DropdownButtonFormField<JenisJaminan>(
                    initialValue: _jenisJaminan,
                    isExpanded: true,
                    decoration: _decoration('Jenis jaminan / agunan'),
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
                  TextFormField(
                    controller: _identitasJaminan,
                    decoration: _decoration(
                      'Identitas jaminan',
                      hint: 'No. sertifikat / polisi / atas nama',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<StatusAkad>(
                  initialValue: _statusAkad,
                  decoration: _decoration(
                    'Status akad / pembiayaan',
                    helper:
                        'Terisi dari Apk Pby. Perubahan status hanya oleh '
                        'Admin Pusat.',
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
                _buildDateButton(
                  onPressed: _selectTglAkad,
                  icon: Icons.event_note_outlined,
                  label: _tglAkad == null
                      ? 'Tanggal akad / pencairan (opsional)'
                      : 'Tanggal akad: ${_displayDate(_tglAkad!)}',
                  isSet: _tglAkad != null,
                ),
                const Divider(height: 32),
                _sectionHeader(
                  Icons.fact_check_outlined,
                  'Serah terima & pemeriksaan fisik',
                  'Catat tanggal penyerahan dan centang dokumen yang sudah '
                      'diperiksa.',
                ),
                const SizedBox(height: 12),
                _fieldPair(
                  TextFormField(
                    controller: _noSerahTerima,
                    decoration: _decoration(
                      'No. serah terima',
                      hint: 'Opsional',
                    ),
                  ),
                  _buildDateButton(
                    onPressed: _selectDate,
                    icon: Icons.calendar_today_outlined,
                    label:
                        'Tanggal penyerahan: '
                        '${_tanggal.day.toString().padLeft(2, '0')}/'
                        '${_tanggal.month.toString().padLeft(2, '0')}/'
                        '${_tanggal.year}',
                    isSet: true,
                  ),
                ),
                const SizedBox(height: 16),
                _buildChecklist(),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _buildErrorMessage(),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isRegistrasi
                                ? Icons.save_as_outlined
                                : Icons.save_outlined,
                          ),
                    label: Text(
                      _saving
                          ? 'Menyimpan...'
                          : isRegistrasi
                          ? 'Simpan sebagai draft'
                          : 'Simpan penerimaan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return AppBreakpoints.isDesktop(context)
        ? FormTerimaJaminanDesktopView(
            form: form,
            userName: widget.user.name,
            isRegistrasi: isRegistrasi,
          )
        : FormTerimaJaminanMobileView(form: form);
  }

  Widget _buildFormHeader(bool isRegistrasi) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Icon(
            isRegistrasi
                ? Icons.app_registration_rounded
                : Icons.assignment_turned_in_rounded,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRegistrasi ? 'Registrasi Jaminan' : 'Terima Jaminan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 2),
              Text(
                isRegistrasi
                    ? 'Petugas: ${widget.user.name} · data tersimpan sebagai '
                          'draft dan diajukan dari dashboard.'
                    : 'Petugas: ${widget.user.name} · data penerimaan langsung '
                          'masuk ke cabang.',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _decoration(
    String label, {
    String? hint,
    String? helper,
    String? prefixText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      prefixText: prefixText,
      filled: true,
      fillColor: AppColors.background,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: border,
      enabledBorder: border,
    );
  }

  Widget _buildNoAkadField() {
    final field = TextFormField(
      controller: _noAkad,
      textInputAction: TextInputAction.next,
      decoration: _decoration('No. akad', hint: 'Nomor akad pembiayaan'),
      validator: _required,
    );
    final lookup = OutlinedButton.icon(
      onPressed: _saving ? null : _lookupPby,
      icon: const Icon(Icons.cloud_download_outlined, size: 18),
      label: const Text('Tarik data Apk Pby'),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field,
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: lookup),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: field),
            const SizedBox(width: 12),
            SizedBox(height: 48, child: lookup),
          ],
        );
      },
    );
  }

  Widget _fieldPair(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 12), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _buildDateButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required bool isSet,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          foregroundColor: isSet ? AppColors.text : AppColors.muted,
          side: const BorderSide(color: AppColors.border),
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        label: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildChecklist() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _checkItems.length; i++) ...[
            CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 0,
              ),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(_checkItems[i]),
              value: _checklist.contains(_checkItems[i]),
              onChanged: (value) => setState(() {
                if (value == true) {
                  _checklist.add(_checkItems[i]);
                } else {
                  _checklist.remove(_checkItems[i]);
                }
              }),
            ),
            if (i != _checkItems.length - 1)
              const Divider(height: 1, indent: 12, endIndent: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Field wajib diisi.' : null;

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _displayDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
