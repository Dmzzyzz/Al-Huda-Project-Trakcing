import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/proof_photo_capture.dart';
import '../../../core/widgets/data_table_wrapper.dart';
import '../../../core/widgets/signature_pad_dialog.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/jaminan_model.dart';
import '../../brankas/services/brankas_service.dart';
import '../../brankas/views/desktop/brankas_desktop_view.dart';
import '../../brankas/views/mobile/brankas_mobile_view.dart';
import '../../ekspedisi/services/ekspedisi_service.dart';
import '../../ekspedisi/views/desktop/ekspedisi_desktop_view.dart';
import '../../ekspedisi/views/mobile/ekspedisi_mobile_view.dart';
import '../../penerimaan_jaminan/services/jaminan_service.dart';
import '../../penerimaan_jaminan/views/desktop/penerimaan_list_desktop_view.dart';
import '../../penerimaan_jaminan/views/mobile/penerimaan_list_mobile_view.dart';
import '../../validasi_koor/services/validasi_service.dart';
import '../../validasi_koor/views/desktop/validasi_desktop_view.dart';
import '../../validasi_koor/views/mobile/validasi_mobile_view.dart';
import '../views/desktop/workflow_desktop_view.dart';
import '../views/mobile/workflow_mobile_view.dart';
import '../views/workflow_view_data.dart';

class WorkflowPage extends StatefulWidget {
  const WorkflowPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.onNavigate,
    required this.userRole,
    this.moduleKey = '',
    this.filterStatus,
    this.filterJalur,
    this.loadBrankas = false,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;
  final ValueChanged<String> onNavigate;
  final String userRole;
  final String moduleKey;
  final String? filterStatus;
  final String? filterJalur;
  final bool loadBrankas;
  final List<({String label, String route, IconData icon})> actions;

  @override
  State<WorkflowPage> createState() => _WorkflowPageState();
}

class _WorkflowPageState extends State<WorkflowPage> {
  final _service = JaminanService();
  final _brankasService = BrankasService();
  final _ekspedisiService = EkspedisiService();
  final _validasiService = ValidasiService();
  final _search = TextEditingController();
  bool _loading = true;
  int? _busyId;
  String? _error;
  List<JaminanModel> _items = [];
  /// Jaminan yang sudah dicatat ekspedisinya oleh PIC (kunci input ulang).
  final Set<int> _lockedShipments = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = widget.loadBrankas
          ? await _brankasService.getReadyAndArchived()
          : await _service.getAllJaminan(
              statusDokumen: widget.filterStatus,
              jalurProses: widget.filterJalur,
            );
      if (!mounted) return;
      setState(() {
        _items = result;
        _loading = false;
        _busyId = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
        _busyId = null;
      });
    }
  }

  List<JaminanModel> get _visibleItems {
    final search = _search.text.trim().toLowerCase();
    Iterable<JaminanModel> items = _items;
    if (widget.moduleKey == 'ekspedisi' && widget.userRole == 'PIC') {
      // Tugas aktif PIC: sembunyikan jaminan yang sudah dikirim ke pusat
      // (status DIKIRIM_KE_PUSAT). Riwayatnya tampil di Dashboard Utama.
      items = items.where((item) =>
          !_lockedShipments.contains(item.id) &&
          item.statusDokumen != 'DIKIRIM_KE_PUSAT');
    }
    if (search.isEmpty) return items.toList();
    return items.where((item) {
      return item.noAkad.toLowerCase().contains(search) ||
          item.namaAnggota.toLowerCase().contains(search) ||
          (item.namaCabang ?? '').toLowerCase().contains(search);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final desktop = AppBreakpoints.isDesktop(context);
    final items = _visibleItems;
    final data = WorkflowViewData(
      heading: _buildHeading(desktop),
      summaries: _buildSummaries(),
      searchField: _buildSearchField(),
      loading: _loading,
      loadingWidget: const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      ),
      errorWidget: _error != null ? _errorPanel() : null,
      emptyWidget: items.isEmpty ? _emptyPanel() : null,
      table: _desktopTable(items),
      cards: items.map(_mobileCard).toList(),
      onRefresh: _load,
    );

    return desktop ? _desktopView(data) : _mobileView(data);
  }

  Widget _desktopView(WorkflowViewData data) => switch (widget.moduleKey) {
    'ekspedisi' => EkspedisiDesktopView(data: data),
    'validasi' => ValidasiDesktopView(data: data),
    'brankas' => BrankasDesktopView(data: data),
    'penerimaan' => PenerimaanListDesktopView(data: data),
    _ => WorkflowDesktopView(data: data),
  };

  Widget _mobileView(WorkflowViewData data) => switch (widget.moduleKey) {
    'ekspedisi' => EkspedisiMobileView(data: data),
    'validasi' => ValidasiMobileView(data: data),
    'brankas' => BrankasMobileView(data: data),
    'penerimaan' => PenerimaanListMobileView(data: data),
    _ => WorkflowMobileView(data: data),
  };

  Widget _buildSummaries() => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      _summary(
        'Total dalam daftar',
        '${_items.length}',
        Icons.folder_copy_outlined,
      ),
      if (widget.moduleKey != 'ekspedisi')
        _summary(
          'Sudah di brankas',
          '${_items.where((item) => item.statusDokumen == 'DI_BRANKAS').length}',
          Icons.lock_outline,
        ),
      _summary(
        'Butuh tindak lanjut',
        '${_items.where((item) => item.statusDokumen != 'DI_BRANKAS').length}',
        Icons.pending_actions,
      ),
    ],
  );

  Widget _buildSearchField() => TextField(
    controller: _search,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      hintText: 'Cari No Akad, nama anggota, atau cabang',
      prefixIcon: const Icon(Icons.search),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
  );

  Widget _buildHeading(bool desktop) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.navy, AppColors.primary],
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(widget.icon, size: 34, color: Colors.white),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.description,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        if (desktop && widget.actions.isNotEmpty) ...[
          const SizedBox(width: 16),
          Wrap(
            spacing: 8,
            children: widget.actions
                .map(
                  (action) => OutlinedButton.icon(
                    onPressed: () => widget.onNavigate(action.route),
                    icon: Icon(action.icon, size: 18),
                    label: Text(action.label),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    ),
  );

  Widget _summary(String title, String value, IconData icon) => SizedBox(
    width: 220,
    child: Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _desktopTable(List<JaminanModel> items) => DataTableWrapper(
    child: DataTable(
      headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
      columns: const [
        DataColumn(label: Text('No Akad')),
        DataColumn(label: Text('Anggota')),
        DataColumn(label: Text('Nominal Pby')),
        DataColumn(label: Text('Cabang')),
        DataColumn(label: Text('Tgl Serah')),
        DataColumn(label: Text('Jalur')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Aksi')),
      ],
      rows: items
          .map(
            (item) => DataRow(
              cells: [
                DataCell(Text(item.noAkad)),
                DataCell(Text(item.namaAnggota)),
                DataCell(Text(formatRupiah(item.nominalPby))),
                DataCell(Text(item.namaCabang ?? 'Cabang ${item.cabangId}')),
                DataCell(Text(formatDate(item.tglPenyerahan))),
                DataCell(StatusBadge(label: item.jalurProses)),
                DataCell(StatusBadge(label: item.statusDokumen)),
                DataCell(_itemActions(item)),
              ],
            ),
          )
          .toList(),
    ),
  );

  Widget _mobileCard(JaminanModel item) => Card(
    elevation: 0,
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
                child: Text(
                  item.noAkad,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              StatusBadge(label: item.statusDokumen),
            ],
          ),
          const SizedBox(height: 6),
          Text(item.namaAnggota),
          const SizedBox(height: 6),
          Text(
            '${formatRupiah(item.nominalPby)} · ${item.namaCabang ?? 'Cabang ${item.cabangId}'}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          StatusBadge(label: item.jalurProses),
          if (widget.moduleKey == 'validasi' ||
              widget.moduleKey == 'brankas' ||
              widget.moduleKey == 'ekspedisi') ...[
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerRight, child: _itemActions(item)),
          ],
        ],
      ),
    ),
  );

  Widget _itemActions(JaminanModel item) {
    if (_busyId == item.id) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (widget.moduleKey == 'validasi' &&
        item.statusDokumen == 'DITERIMA_PUSAT') {
      return Wrap(
        spacing: 6,
        children: [
          TextButton(
            onPressed: () => _setRoute(item, 'NON_PENGIKATAN'),
            child: const Text('Non Pengikatan'),
          ),
          TextButton(
            onPressed: () => _setRoute(item, 'PENGIKATAN'),
            child: const Text('Pengikatan'),
          ),
        ],
      );
    }
    if (widget.moduleKey == 'validasi' &&
        item.statusDokumen == 'NON_PENGIKATAN') {
      return FilledButton.tonal(
        onPressed: () => _verifyNonBinding(item),
        child: const Text('Verifikasi'),
      );
    }
    if (widget.moduleKey == 'brankas' &&
        const {'ADMIN_CABANG', 'ADMIN_PUSAT'}.contains(widget.userRole) &&
        item.statusDokumen == 'SIAP_DI_BRANKAS') {
      return FilledButton.tonalIcon(
        onPressed: () => _storeInBrankas(item),
        icon: const Icon(Icons.lock_outline),
        label: const Text('Simpan'),
      );
    }
    if (widget.moduleKey == 'ekspedisi' &&
        const {
          'ADMIN_CABANG',
          'ADMIN_PUSAT',
          'PIC',
        }.contains(widget.userRole) &&
        (widget.userRole != 'ADMIN_CABANG' ||
            item.statusDokumen == 'DITERIMA_CABANG')) {
      return OutlinedButton.icon(
        onPressed: () => _createShipment(item),
        icon: const Icon(Icons.local_shipping_outlined, size: 18),
        label: Text(
          widget.userRole == 'ADMIN_CABANG'
              ? 'Tugaskan PIC'
              : 'Catat ekspedisi',
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _setRoute(JaminanModel item, String jalur) async {
    await _runAction(
      item,
      () => _validasiService.validate(jaminanId: item.id, jalurProses: jalur),
    );
    // Jalur Pengikatan: langsung arahkan koordinator ke form Daftar
    // Pengikatan (jenis pengikatan diambil dari database) agar pengikatan
    // langsung terdaftar dan masuk Monitoring.
    if (jalur == 'PENGIKATAN' && _error == null && mounted) {
      widget.onNavigate('pengikatan_form');
    }
  }

  Future<void> _verifyNonBinding(JaminanModel item) =>
      _runAction(item, () => _validasiService.verifyNonBinding(item.id));

  Future<void> _storeInBrankas(JaminanModel item) =>
      _runAction(item, () => _brankasService.store(item.id));

  Future<void> _runAction(
    JaminanModel item,
    Future<void> Function() action,
  ) async {
    setState(() {
      _busyId = item.id;
      _error = null;
    });
    try {
      await action();
      if (widget.moduleKey == 'ekspedisi' && widget.userRole == 'PIC') {
        // Input PIC selesai: keluarkan dari daftar tugas aktif, riwayatnya
        // tampil di Dashboard Utama.
        _lockedShipments.add(item.id);
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _busyId = null;
      });
    }
  }

  Future<void> _createShipment(JaminanModel item) async {
    List<Map<String, dynamic>> picList;
    try {
      picList = await _ekspedisiService.getPicList(cabangId: item.cabangId);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
      return;
    }
    if (!mounted) return;

    final isAdminCabang = widget.userRole == 'ADMIN_CABANG';
    final isPicRole = widget.userRole == 'PIC';
    const stageLabels = {
      'KE_PUSAT': 'EKS CABANG KE PUSAT',
      'EKS_1_PUSAT_KE_PIC': 'EKS 1 PUSAT KE PIC',
      'EKS_2_PIC_KE_CABANG': 'EKS 2 PIC KE CABANG',
      'EKS_3_CABANG_KE_NOTARIS': 'EKS 3 CABANG KE NOTARIS',
    };
    final stageOptions = isPicRole
        ? const [
            'KE_PUSAT',
            'EKS_1_PUSAT_KE_PIC',
            'EKS_2_PIC_KE_CABANG',
            'EKS_3_CABANG_KE_NOTARIS',
          ]
        : const [
            'KE_PUSAT',
            'EKS_1_PUSAT_KE_PIC',
            'EKS_2_PIC_KE_CABANG',
            'EKS_3_CABANG_KE_NOTARIS',
          ];
    var stage = isAdminCabang ? 'KE_PUSAT' : stageOptions.first;
    var documentForm = 'FISIK';
    int? selectedPicId = picList.isEmpty
        ? null
        : int.tryParse('${picList.first['id']}');
    MultipartFile? signature;
    MultipartFile? photo;
    String? signatureName;
    String? photoName;
    String? fileError;
    String? picError;
    var siapKirim = false;
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: Text(isAdminCabang ? 'Tugaskan PIC' : 'Catat ekspedisi'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isAdminCabang)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Tahap: pengiriman ke kantor pusat',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: stage,
                      decoration: const InputDecoration(labelText: 'Tahap'),
                      items: stageOptions
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(stageLabels[value] ?? value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          refreshDialog(() => stage = value ?? stage),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: documentForm,
                    decoration: const InputDecoration(
                      labelText: 'Bentuk dokumen',
                    ),
                    items: const ['FISIK', 'DIGITAL', 'FISIK_DAN_DIGITAL']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => refreshDialog(
                      () => documentForm = value ?? documentForm,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isPicRole)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'PIC: akun Anda (otomatis)',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: selectedPicId,
                      decoration: InputDecoration(
                        labelText: stage == 'KE_PUSAT'
                            ? 'PIC pengiriman ke pusat'
                            : 'PIC',
                      ),
                      items: picList
                          .map(
                            (pic) => DropdownMenuItem<int>(
                              value: int.tryParse('${pic['id']}'),
                              child: Text('${pic['nama'] ?? '-'}'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => refreshDialog(() {
                        selectedPicId = value;
                        picError = null;
                      }),
                    ),
                  if (picError != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        picError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  if (!isPicRole && picList.isEmpty)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Belum ada akun PIC aktif di cabang ini.',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (isPicRole) ...[
                    OutlinedButton.icon(
                      onPressed: signatureName == null
                          ? () async {
                              try {
                                final bytes = await showSignaturePadDialog(
                                  context,
                                  title: 'Tanda tangan PIC',
                                );
                                if (bytes == null || bytes.isEmpty) return;
                                signature = MultipartFile.fromBytes(
                                  bytes,
                                  filename: 'ttd_pic.png',
                                );
                                refreshDialog(() {
                                  signatureName =
                                      'Tanda tangan tersimpan (PNG)';
                                  fileError = null;
                                });
                              } catch (error) {
                                refreshDialog(
                                  () => fileError = error.toString(),
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.draw_outlined),
                      label: Text(
                        signatureName ?? 'Tanda tangan PIC (wajib)',
                      ),
                    ),
                    if (signatureName == null)
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Gambar tanda tangan pada kanvas putih (wajib)',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: photoName == null
                          ? () async {
                              try {
                                final file = await captureProofPhoto();
                                if (file == null) return;
                                refreshDialog(() {
                                  photo = file;
                                  photoName = 'Foto bukti tersimpan';
                                  fileError = null;
                                });
                              } catch (error) {
                                refreshDialog(
                                  () => fileError = error
                                      .toString()
                                      .replaceFirst('Exception: ', ''),
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        photoName ?? 'Ambil foto dokumen di kantor (wajib)',
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      value: siapKirim,
                      onChanged: (value) =>
                          refreshDialog(() => siapKirim = value ?? false),
                      title: const Text(
                        'Dokumen pinjaman sudah diterima PIC di kantor dan '
                        'siap dikirim ke pusat',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                  if (stage == 'KE_PUSAT')
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'PIC akan dinotifikasi berisi alamat kantor pusat. '
                        'Setelah PIC menyimpan dengan tanda tangan & foto '
                        'bukti, status jaminan menjadi DIKIRIM_KE_PUSAT '
                        '(PENGIRIMAN KE PUSAT).',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (fileError != null)
                    Text(fileError!, style: const TextStyle(color: Colors.red)),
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
                if (!isPicRole && selectedPicId == null) {
                  refreshDialog(
                    () => picError = 'PIC pengiriman wajib dipilih.',
                  );
                  return;
                }
                if (isPicRole && !siapKirim) {
                  refreshDialog(
                    () => fileError =
                        'Centang konfirmasi bahwa dokumen sudah diterima PIC '
                        'di kantor dan siap dikirim ke pusat.',
                  );
                  return;
                }
                if (isPicRole && signature == null) {
                  refreshDialog(
                    () => fileError = 'Tanda tangan PIC wajib diisi.',
                  );
                  return;
                }
                if (isPicRole && photo == null) {
                  refreshDialog(
                    () => fileError =
                        'Foto bukti dokumen di kantor wajib diunggah.',
                  );
                  return;
                }
                Navigator.pop(context, {
                  'tahap_ekspedisi': stage,
                  'bentuk_dokumen': documentForm,
                  if (!isPicRole) 'pic_id': '$selectedPicId',
                  if (isPicRole) 'siap_kirim': siapKirim ? '1' : '0',
                });
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (values == null || !mounted) return;
    final isAssignment = values['tahap_ekspedisi'] == 'KE_PUSAT' && !isPicRole;
    await _runAction(item, () {
      final now = DateTime.now();
      final date =
          '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')} '
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}:00';
      return _ekspedisiService.create({
        'jaminan_id': item.id,
        ...values,
        'tgl_ekspedisi': date,
        'status_pengiriman': isAssignment ? 'MENUNGGU' : 'DIKIRIM',
      }, signature: isAssignment ? null : signature, photo: isAssignment ? null : photo);
    });
  }

  Widget _errorPanel() => _messagePanel(
    icon: Icons.cloud_off_outlined,
    title: 'Data belum dapat dimuat',
    message: _error!,
    action: TextButton.icon(
      onPressed: _load,
      icon: const Icon(Icons.refresh),
      label: const Text('Coba lagi'),
    ),
  );

  Widget _emptyPanel() => _messagePanel(
    icon: Icons.inbox_outlined,
    title: 'Belum ada data',
    message: 'Data untuk modul ini akan tampil setelah tersedia di API.',
  );

  Widget _messagePanel({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) => Card(
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          ?action,
        ],
      ),
    ),
  );
}
