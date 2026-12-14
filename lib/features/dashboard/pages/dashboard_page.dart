import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/proof_photo_capture.dart';
import '../../../core/widgets/signature_pad_dialog.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../features/brankas/services/brankas_service.dart';
import '../../../features/ekspedisi/services/ekspedisi_service.dart';
import '../../../features/pengikatan/services/pengikatan_service.dart';
import '../../../features/pengikatan/widgets/pengikatan_dialogs.dart';
import '../../../features/validasi_koor/services/validasi_service.dart';
import '../../../models/ekspedisi_log_model.dart';
import '../../../models/jaminan_model.dart';
import '../../../models/user_model.dart';
import '../../penerimaan_jaminan/services/jaminan_service.dart';
import '../../penerimaan_jaminan/widgets/jaminan_edit_dialog.dart';
import '../views/dashboard_view_data.dart';
import '../views/desktop/dashboard_desktop_view.dart';
import '../views/mobile/dashboard_mobile_view.dart';

class DashboardPage extends StatefulWidget {
  final VoidCallback onTapTambahJaminan;
  final ValueChanged<String> onNavigateMenu;
  final bool canCreateJaminan;
  final UserModel user;

  const DashboardPage({
    super.key,
    required this.onTapTambahJaminan,
    required this.onNavigateMenu,
    required this.canCreateJaminan,
    required this.user,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final JaminanService _jaminanService = JaminanService();
  final BrankasService _brankasService = BrankasService();
  final EkspedisiService _ekspedisiService = EkspedisiService();
  final ValidasiService _validasiService = ValidasiService();
  final PengikatanService _pengikatanService = PengikatanService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'SEMUA';
  String _selectedStage = 'SEMUA';
  String _selectedAkadFilter = 'SEMUA';
  List<JaminanModel> _allJaminan = [];
  List<Map<String, dynamic>> _pengikatan = [];
  List<EkspedisiLogModel> _ekspedisi = [];

  String get _role => widget.user.role.toUpperCase();
  bool get _isPusat => _role == 'ADMIN_PUSAT';
  bool get _isKoordinator => _role == 'KOORDINATOR';
  bool get _isPic => _role == 'PIC';
  bool get _isCabang => _role == 'ADMIN_CABANG';
  bool get _isNotaris => _role == 'NOTARIS';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final jaminanFuture = _isNotaris
          ? Future<List<JaminanModel>>.value(const [])
          : _jaminanService.getAllJaminan();
      final pengikatanFuture = _role == 'KARYAWAN'
          ? Future<List<Map<String, dynamic>>>.value(const [])
          : _pengikatanService.monitoring();
      final ekspedisiFuture = (_isPic || _isPusat || _isCabang)
          ? _ekspedisiService.getTasks()
          : Future<List<EkspedisiLogModel>>.value(const []);

      final result = await Future.wait<dynamic>([
        jaminanFuture,
        pengikatanFuture,
        ekspedisiFuture,
      ]);
      if (!mounted) return;
      setState(() {
        _allJaminan = result[0] as List<JaminanModel>;
        _pengikatan = result[1] as List<Map<String, dynamic>>;
        _ekspedisi = result[2] as List<EkspedisiLogModel>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<JaminanModel> get _filteredJaminan {
    final keyword = _searchController.text.trim().toLowerCase();
    return _allJaminan.where((item) {
      final matchesKeyword =
          keyword.isEmpty ||
          item.noAkad.toLowerCase().contains(keyword) ||
          item.namaAnggota.toLowerCase().contains(keyword) ||
          (item.namaCabang ?? '').toLowerCase().contains(keyword);
      if (!matchesKeyword) return false;
      if (!_matchesAkadFilter(item)) return false;

      if (_isKoordinator) {
        return switch (_selectedFilter) {
          'PERLU_DICEK' =>
            item.jalurProses == 'BELUM_DITENTUKAN' &&
                item.statusDokumen == 'DIKIRIM_KE_PUSAT',
          'NON_PENGIKATAN' => item.jalurProses == 'NON_PENGIKATAN',
          'PENGIKATAN' => item.jalurProses == 'PENGIKATAN',
          _ => true,
        };
      }

      if (_isPusat) {
        return switch (_selectedFilter) {
          'NON_PENGIKATAN' =>
            item.jalurProses == 'NON_PENGIKATAN' ||
                item.statusDokumen == 'SIAP_DI_BRANKAS' ||
                item.statusDokumen == 'DI_BRANKAS',
          _ => true,
        };
      }

      return switch (_selectedFilter) {
        'DITERIMA_CABANG' => item.statusDokumen == 'DITERIMA_CABANG',
        'DIKIRIM_KE_PUSAT' =>
          item.statusDokumen == 'DIKIRIM_KE_PUSAT' ||
              item.statusDokumen == 'DITERIMA_PUSAT',
        'NON_PENGIKATAN' => item.jalurProses == 'NON_PENGIKATAN',
        'PENGIKATAN' => item.jalurProses == 'PENGIKATAN',
        'DI_BRANKAS' => item.statusDokumen == 'DI_BRANKAS',
        _ => true,
      };
    }).toList();
  }

  bool _matchesAkadFilter(JaminanModel item) {
    final status = item.statusAkad.toUpperCase();
    return switch (_selectedAkadFilter) {
      'BELUM_LUNAS' => status != 'LUNAS',
      'LUNAS' => status == 'LUNAS',
      'SEMUA' => true,
      _ => status == _selectedAkadFilter,
    };
  }

  List<Map<String, dynamic>> get _filteredPengikatan {
    final keyword = _searchController.text.trim().toLowerCase();
    return _pengikatan.where((item) {
      final matchesKeyword =
          keyword.isEmpty ||
          '${item['no_akad'] ?? ''}'.toLowerCase().contains(keyword) ||
          '${item['nama_anggota'] ?? ''}'.toLowerCase().contains(keyword);
      if (!matchesKeyword) return false;
      if (_isNotaris && _selectedFilter != 'SEMUA') {
        final status = _notaryStatusLabel(
          '${item['status_notaris'] ?? 'TERDAFTAR'}',
        );
        return status == _selectedFilter;
      }
      return true;
    }).toList();
  }

  bool _isAwaitingReceipt(EkspedisiLogModel item) {
    final status = item.statusDokumen;
    if (status != null && status.isNotEmpty) {
      return status == 'DIKIRIM_KE_PUSAT';
    }
    return _allJaminan.any(
      (jaminan) =>
          jaminan.id == item.jaminanId &&
          jaminan.statusDokumen == 'DIKIRIM_KE_PUSAT',
    );
  }

  bool _isLatestKePusat(EkspedisiLogModel item) {
    var latestId = 0;
    for (final log in _ekspedisi) {
      if (log.jaminanId == item.jaminanId &&
          log.tahap == 'KE_PUSAT' &&
          log.id > latestId) {
        latestId = log.id;
      }
    }
    return latestId == item.id;
  }

  List<EkspedisiLogModel> get _incomingShipments => _ekspedisi
      .where(
        (item) =>
            item.tahap == 'KE_PUSAT' &&
            item.status == 'DIKIRIM' &&
            _isAwaitingReceipt(item) &&
            _isLatestKePusat(item),
      )
      .toList();

  List<EkspedisiLogModel> get _filteredEkspedisi {
    final keyword = _searchController.text.trim().toLowerCase();
    final source = _ekspedisi;
    return source.where((item) {
      final matchesKeyword =
          keyword.isEmpty ||
          (item.noAkad ?? '').toLowerCase().contains(keyword) ||
          (item.namaAnggota ?? '').toLowerCase().contains(keyword);
      final matchesStatus =
          _selectedFilter == 'SEMUA' ||
          _selectedFilter == 'EKSPEDISI' ||
          item.status == _selectedFilter;
      final matchesStage =
          _selectedStage == 'SEMUA' ||
          item.tahap == _selectedStage;
      return matchesKeyword && matchesStatus && matchesStage;
    }).toList();
  }

  List<({String title, String value, IconData icon, Color color})>
  get _metrics {
    final received = _allJaminan
        .where((item) => item.statusDokumen == 'DITERIMA_CABANG')
        .length;
    final sent = _allJaminan
        .where(
          (item) =>
              item.statusDokumen == 'DIKIRIM_KE_PUSAT' ||
              item.statusDokumen == 'DITERIMA_PUSAT',
        )
        .length;
    final nonBinding = _allJaminan
        .where((item) => item.jalurProses == 'NON_PENGIKATAN')
        .length;
    final binding = _allJaminan
        .where((item) => item.jalurProses == 'PENGIKATAN')
        .length;
    final inVault = _allJaminan
        .where((item) => item.statusDokumen == 'DI_BRANKAS')
        .length;

    if (_isCabang) {
      return [
        _metric(
          'Diterima di cabang',
          '$received',
          Icons.move_to_inbox,
          const Color(0xFF1D4ED8),
        ),
        _metric(
          'Dikirim ke pusat',
          '$sent',
          Icons.local_shipping,
          const Color(0xFF0369A1),
        ),
        _metric(
          'Jalur Pengikatan / Non',
          '$binding / $nonBinding',
          Icons.alt_route,
          const Color(0xFFD97706),
        ),
        _metric(
          'Tersimpan di brankas',
          '$inVault',
          Icons.lock,
          const Color(0xFF15803D),
        ),
      ];
    }

    if (_role == 'KARYAWAN') {
      final legal = _allJaminan
          .where(
            (item) =>
                item.jalurProses == 'PENGIKATAN' &&
                item.statusDokumen != 'DI_BRANKAS',
          )
          .length;
      return [
        _metric(
          'Total jaminan cabang',
          '${_allJaminan.length}',
          Icons.folder_copy_outlined,
          const Color(0xFF1D4ED8),
        ),
        _metric(
          'Diterima / dikirim',
          '$received / $sent',
          Icons.local_shipping_outlined,
          const Color(0xFF0369A1),
        ),
        _metric(
          'Dalam proses legalitas',
          '$legal',
          Icons.gavel,
          const Color(0xFFD97706),
        ),
        _metric(
          'Tersimpan di brankas',
          '$inVault',
          Icons.lock_outline,
          const Color(0xFF15803D),
        ),
      ];
    }

    if (_isKoordinator) {
      final queue = _allJaminan
          .where(
            (item) =>
                item.jalurProses == 'BELUM_DITENTUKAN' &&
                item.statusDokumen == 'DITERIMA_PUSAT',
          )
          .length;
      final checked = _allJaminan
          .where((item) => item.tglCekKoor != null)
          .length;
      return [
        _metric(
          'Antrean perlu dicek',
          '$queue',
          Icons.pending_actions,
          const Color(0xFFD97706),
        ),
        _metric(
          'Jalur Non Pengikatan',
          '$nonBinding',
          Icons.verified_outlined,
          const Color(0xFF0D9488),
        ),
        _metric(
          'Jalur Pengikatan',
          '$binding',
          Icons.gavel,
          const Color(0xFF1D4ED8),
        ),
        _metric(
          'Selesai divalidasi',
          '$checked',
          Icons.fact_check_outlined,
          const Color(0xFF15803D),
        ),
      ];
    }

    if (_isPic) {
      return [];
    }

    if (_isNotaris) {
      int countNotary(String status) => _pengikatan.where((item) {
        final normalized = _notaryStatusLabel(
          '${item['status_notaris'] ?? 'TERDAFTAR'}',
        );
        return normalized == status;
      }).length;
      final deedChecked = _pengikatan
          .where((item) => item['status_cek_akta'] == 'SESUAI')
          .length;
      final deedRevision = _pengikatan
          .where((item) => item['status_cek_akta'] == 'REVISI')
          .length;
      return [
        _metric(
          'Penugasan notaris',
          '${_pengikatan.length}',
          Icons.assignment_outlined,
          const Color(0xFF1D4ED8),
        ),
        _metric(
          'Proses notaris',
          '${countNotary('PROSES_NOTARIS')}',
          Icons.gavel,
          const Color(0xFF7C3AED),
        ),
        _metric(
          'Selesai notaris',
          '${countNotary('SELESAI_NOTARIS')}',
          Icons.task_alt,
          const Color(0xFF15803D),
        ),
        _metric(
          'Cek akta sesuai / revisi',
          '$deedChecked / $deedRevision',
          Icons.fact_check_outlined,
          const Color(0xFF0D9488),
        ),
      ];
    }

    final nominal = _allJaminan.fold<double>(
      0,
      (total, item) => total + item.nominalPby,
    );
    int paymentCount(String status) =>
        _pengikatan.where((item) => item['status_pembayaran'] == status).length;
    final ready = _allJaminan
        .where((item) => item.statusDokumen == 'SIAP_DI_BRANKAS')
        .length;
    final notaryInProgress = _pengikatan
        .where(
          (item) =>
              item['status_notaris'] == 'PROSES' ||
              item['status_notaris'] == 'PROSES_NOTARIS',
        )
        .length;
    final notaryComplete = _pengikatan
        .where(
          (item) =>
              item['status_notaris'] == 'SELESAI' ||
              item['status_notaris'] == 'SELESAI_NOTARIS',
        )
        .length;
    final deedWaiting = _pengikatan
        .where(
          (item) =>
              item['status_cek_akta'] == 'MENUNGGU' ||
              item['status_cek_akta'] == 'BELUM_CEK',
        )
        .length;
    final deedChecked = _pengikatan
        .where((item) => item['status_cek_akta'] == 'SESUAI')
        .length;
    final deedRevision = _pengikatan
        .where((item) => item['status_cek_akta'] == 'REVISI')
        .length;
    return [
      _metric(
        'Menunggu diterima',
        '${_incomingShipments.length}',
        Icons.move_to_inbox_outlined,
        const Color(0xFF0369A1),
      ),
      _metric(
        'Total jaminan',
        '${_allJaminan.length}',
        Icons.folder_copy_outlined,
        const Color(0xFF1D4ED8),
      ),
      _metric(
        'Total nominal Pby',
        formatRupiah(nominal),
        Icons.payments_outlined,
        const Color(0xFF0369A1),
      ),
      _metric(
        'Pembayaran belum bayar',
        '${paymentCount('BELUM_BAYAR')}',
        Icons.pending_actions,
        const Color(0xFFD97706),
      ),
      _metric(
        'Menunggu konfirmasi',
        '${paymentCount('MENUNGGU_KONFIRMASI')}',
        Icons.hourglass_bottom,
        const Color(0xFFB45309),
      ),
      _metric(
        'Pembayaran sebagian',
        '${paymentCount('SEBAGIAN')}',
        Icons.hourglass_bottom,
        const Color(0xFFB45309),
      ),
      _metric(
        'Terdaftar untuk pengikatan',
        '${_pengikatan.length}',
        Icons.assignment_turned_in_outlined,
        const Color(0xFF1D4ED8),
      ),
      _metric(
        'Pembayaran lunas',
        '${paymentCount('LUNAS')}',
        Icons.paid_outlined,
        const Color(0xFF15803D),
      ),
      _metric(
        'Proses di notaris',
        '$notaryInProgress',
        Icons.gavel,
        const Color(0xFF7C3AED),
      ),
      _metric(
        'Selesai notaris',
        '$notaryComplete',
        Icons.task_alt,
        const Color(0xFF15803D),
      ),
      _metric(
        'Cek akta belum / sesuai / revisi',
        '$deedWaiting / $deedChecked / $deedRevision',
        Icons.fact_check_outlined,
        const Color(0xFF0D9488),
      ),
      _metric(
        'Siap masuk brankas',
        '$ready',
        Icons.inventory_2_outlined,
        const Color(0xFF0369A1),
      ),
      _metric(
        'Sudah di brankas',
        '$inVault',
        Icons.lock,
        const Color(0xFF15803D),
      ),
    ];
  }

  ({String title, String value, IconData icon, Color color}) _metric(
    String title,
    String value,
    IconData icon,
    Color color,
  ) => (title: title, value: value, icon: icon, color: color);

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppBreakpoints.isDesktop(context);
    final isBindingTab =
        (_isPusat && _selectedFilter == 'PENGIKATAN') || _isNotaris;
    final isShipmentList =
        (_isPusat && _selectedFilter == 'EKSPEDISI') ||
        (_isCabang && _selectedFilter == 'EKSPEDISI');

    late final Widget? table;
    late final List<Widget> cards;
    if (isShipmentList) {
      table = _buildShipmentTable(_filteredEkspedisi);
      cards = _filteredEkspedisi.map(_shipmentCard).toList();
    } else if (isBindingTab) {
      table = _buildPengikatanTable(_filteredPengikatan);
      cards = _filteredPengikatan.map(_pengikatanCard).toList();
    } else if (_isPusat && _selectedFilter == 'NON_PENGIKATAN') {
      table = _buildVaultTable(_filteredJaminan);
      cards = _filteredJaminan.map(_vaultCard).toList();
    } else {
      table = _buildJaminanTable(_filteredJaminan);
      cards = _filteredJaminan.map(_jaminanCard).toList();
    }

    final rowsAreEmpty = _isPic
        ? _filteredEkspedisi.isEmpty
        : isShipmentList
        ? _filteredEkspedisi.isEmpty
        : isBindingTab
        ? _filteredPengikatan.isEmpty
        : _filteredJaminan.isEmpty;

    Widget? emptyWidget = rowsAreEmpty ? _buildEmptyState() : null;
    if (_isPic) {
      if (rowsAreEmpty) {
        emptyWidget = Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Riwayat Tugas PIC',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Belum ada tugas ekspedisi yang pernah ditugaskan '
                  'atau dikerjakan oleh Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        );
      }
  }

    final data = DashboardViewData(
      header: _buildHeader(isDesktop),
      metrics: _buildMetrics(isDesktop),
      quickActions: _buildQuickActions(),
      filterBar: _buildFilterBar(isDesktop),
      loading: _isLoading,
      loadingWidget: const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      ),
      errorWidget: _errorMessage != null ? _buildErrorState() : null,
      emptyWidget: emptyWidget,
      table: table,
      cards: cards,
      onRefresh: _loadDashboardData,
    );

    return isDesktop
        ? DashboardDesktopView(data: data)
        : DashboardMobileView(data: data);
  }

  Widget _buildHeader(bool isDesktop) {
    final heading = switch (_role) {
      'ADMIN_CABANG' => 'Penerimaan & Pengiriman Jaminan Cabang',
      'KARYAWAN' => 'Monitoring Progres Jaminan Anggota',
      'KOORDINATOR' => 'Antrean Pemeriksaan Koordinator',
      'PIC' => 'Tugas Ekspedisi & Chain of Custody',
      'NOTARIS' => 'Penugasan & Progres Akta Notaris',
      _ => 'Monitoring Jaminan Kantor Pusat',
    };
    final description = switch (_role) {
      'ADMIN_CABANG' =>
        'Pantau penerimaan, serah terima awal ke pusat, jalur proses, dan arsip cabang.',
      'KARYAWAN' =>
        'Cari akad dan pantau kesesuaian data serta posisi dokumen sampai status akhir.',
      'KOORDINATOR' =>
        'Periksa dokumen yang tiba dari cabang dan tetapkan jalur prosesnya.',
      'PIC' =>
        'Pantau tahap, lokasi, bentuk dokumen, dan status setiap pengiriman.',
      'NOTARIS' =>
        'Pantau penugasan akta Anda, perbarui status notaris, biaya pengurusan, dan cek akta.',
      _ =>
        'Kelola jalur non-pengikatan, pengikatan notaris, pembayaran, cek akta, dan brankas.',
    };
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          heading,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        if (_isCabang || _role == 'KARYAWAN') ...[
          const SizedBox(height: 6),
          Text(
            'Cabang ID: ${widget.user.cabangId ?? 'Belum ditentukan'}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ],
    );

    final actionButton = widget.canCreateJaminan
        ? ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0F2942),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: widget.onTapTambahJaminan,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
            label: const Text(
              'Terima Jaminan Baru',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          )
        : null;

    final children = isDesktop
        ? <Widget>[Expanded(child: content), ?actionButton]
        : <Widget>[
            content,
            if (actionButton != null) ...[
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: actionButton),
            ],
          ];

    return Container(
      padding: EdgeInsets.all(isDesktop ? 22 : 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F2942), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: children,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
    );
  }

  Widget _buildMetrics(bool isDesktop) {
    final metrics = _metrics;
    if (isDesktop) {
      return GridView.count(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.0,
        children: metrics.map((metric) => _metricCard(metric)).toList(),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 118,
      ),
      itemCount: metrics.length,
      itemBuilder: (context, index) => _metricCard(metrics[index]),
    );
  }

  Widget _metricCard(
    ({String title, String value, IconData icon, Color color}) metric,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(metric.icon, color: metric.color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metric.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metric.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    // Navigasi antar modul sudah ditangani navigation bar; quick action
    // hanya untuk aksi create (bukan navigasi).
    if (!widget.canCreateJaminan) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        ActionChip(
          avatar: const Icon(
            Icons.add_circle_outline_rounded,
            size: 18,
            color: Color(0xFF1D4ED8),
          ),
          label: const Text('Terima Jaminan Baru'),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFCBD5E1)),
          onPressed: widget.onTapTambahJaminan,
        ),
      ],
    );
  }

  Widget _buildFilterBar(bool isDesktop) {
    final filters = _isKoordinator
        ? const [
            ('SEMUA', 'Semua'),
            ('PERLU_DICEK', 'Perlu Dicek'),
            ('NON_PENGIKATAN', 'Non Pengikatan'),
            ('PENGIKATAN', 'Pengikatan'),
          ]
        : _isNotaris
        ? const [
            ('SEMUA', 'Semua Penugasan'),
            ('TERDAFTAR', 'Terdaftar'),
            ('PROSES_NOTARIS', 'Proses Notaris'),
            ('SELESAI_NOTARIS', 'Selesai Notaris'),
          ]
        : _isPusat
        ? const [
            ('SEMUA', 'Semua Jaminan'),
            ('PENGIKATAN', 'Monitoring Pengikatan'),
            ('NON_PENGIKATAN', 'Non Pengikatan & Brankas'),
            ('EKSPEDISI', 'Ekspedisi & Tracking'),
          ]
        : _isPic
        ? const [
            ('SEMUA', 'Semua'),
            ('MENUNGGU', 'Menunggu'),
            ('DIKIRIM', 'Dikirim'),
            ('TERKENDALA', 'Terkendala'),
            ('DITERIMA', 'Diterima'),
          ]
        : const [
            ('SEMUA', 'Semua'),
            ('DITERIMA_CABANG', 'Diterima Cabang'),
            ('DIKIRIM_KE_PUSAT', 'Dikirim ke Pusat'),
            ('DITERIMA_PUSAT', 'Diterima Pusat'),
            ('NON_PENGIKATAN', 'Non Pengikatan'),
            ('PENGIKATAN', 'Pengikatan'),
            ('DI_BRANKAS', 'Di Brankas'),
            ('EKSPEDISI', 'Ekspedisi & Tracking'),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: filters.map((filter) {
            return ChoiceChip(
              label: Text(filter.$2),
              selected: _selectedFilter == filter.$1,
              onSelected: (_) => setState(() => _selectedFilter = filter.$1),
            );
          }).toList(),
        ),
        if (!_isPic && !_isNotaris) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: isDesktop ? 280 : double.infinity,
            child: DropdownButtonFormField<String>(
              initialValue: _selectedAkadFilter,
              decoration: const InputDecoration(
                labelText: 'Status pembiayaan',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items:
                  const [
                        ('SEMUA', 'Semua status pembiayaan'),
                        ('BELUM_LUNAS', 'Belum lunas'),
                        ('LUNAS', 'Lunas (riwayat)'),
                        ('AKTIF', 'Aktif'),
                        ('REALISASI', 'Realisasi'),
                        ('PENCAIRAN', 'Pencairan'),
                      ]
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.$1,
                          child: Text(entry.$2),
                        ),
                      )
                      .toList(),
              onChanged: (value) =>
                  setState(() => _selectedAkadFilter = value ?? 'SEMUA'),
            ),
          ),
        ],
        if (_isPic) ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedStage,
            decoration: const InputDecoration(
              labelText: 'Tahap ekspedisi',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items:
                const [
                      ('SEMUA', 'Semua tahap'),
                      ('KE_PUSAT', 'Ke Pusat'),
                      ('EKS_1_PUSAT_KE_PIC', 'Pusat ke PIC'),
                      ('EKS_2_PIC_KE_CABANG', 'PIC ke Cabang'),
                      ('EKS_3_CABANG_KE_NOTARIS', 'Cabang ke Notaris'),
                    ]
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.$1,
                        child: Text(entry.$2),
                      ),
                    )
                    .toList(),
            onChanged: (value) =>
                setState(() => _selectedStage = value ?? 'SEMUA'),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: isDesktop ? 380 : double.infinity,
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari berdasarkan No Akad atau nama anggota...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJaminanTable(List<JaminanModel> items) {
    final columns = _isCabang
        ? const [
            'No Akad',
            'Nama Anggota',
            'Nominal Pby',
            'No Serah Terima',
            'Tgl Penyerahan',
            'Jenis Jaminan',
            'Status Akad',
            'Jalur Proses',
            'Status Dokumen',
            'Aksi',
          ]
        : _isKoordinator
        ? const [
            'No Akad',
            'Nama Anggota',
            'Nominal Pby',
            'Asal Cabang',
            'Tgl Penyerahan',
            'Jenis Jaminan',
            'Status Akad',
            'Jalur Proses',
            'Status Dokumen',
            'Aksi',
          ]
        : const [
            'No Akad',
            'Nama Anggota',
            'Nominal Pby',
            'Jenis Jaminan',
            'Status Akad',
            'Jalur Proses',
            'Status Dokumen',
            'Posisi Terkini',
            'Aksi',
          ];

    return _tableContainer(
      DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
        columns: columns
            .map((title) => DataColumn(label: Text(title)))
            .toList(),
        rows: items.map((item) {
          final cells = <DataCell>[
            DataCell(
              Text(
                item.noAkad,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            DataCell(Text(item.namaAnggota)),
            DataCell(Text(formatRupiah(item.nominalPby))),
          ];
          final akadCell = DataCell(StatusBadge(label: item.statusAkad));
          final jenisCell = DataCell(Text(_jenisLabel(item.jenisJaminan)));
          if (_isCabang) {
            cells.addAll([
              DataCell(Text(item.noSerahTerima ?? '-')),
              DataCell(Text(formatDate(item.tglPenyerahan))),
              jenisCell,
              akadCell,
              DataCell(StatusBadge(label: item.jalurProses)),
              DataCell(StatusBadge(label: item.statusDokumen)),
            ]);
          } else if (_isKoordinator) {
            cells.addAll([
              DataCell(Text(item.namaCabang ?? 'Cabang ${item.cabangId}')),
              DataCell(Text(formatDate(item.tglPenyerahan))),
              jenisCell,
              akadCell,
              DataCell(StatusBadge(label: item.jalurProses)),
              DataCell(StatusBadge(label: item.statusDokumen)),
            ]);
          } else {
            cells.addAll([
              jenisCell,
              akadCell,
              DataCell(StatusBadge(label: item.jalurProses)),
              DataCell(StatusBadge(label: item.statusDokumen)),
              DataCell(
                Text(item.statusPengirimanTerakhir ?? item.statusDokumen),
              ),
            ]);
          }
          cells.add(DataCell(_jaminanActions(item)));
          return DataRow(cells: cells);
        }).toList(),
      ),
    );
  }

  Widget _buildPengikatanTable(
    List<Map<String, dynamic>> items,
  ) => _tableContainer(
    DataTable(
      headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
      columns: const [
        DataColumn(label: Text('No Akad')),
        DataColumn(label: Text('Nama Anggota')),
        DataColumn(label: Text('Nominal Pby')),
        DataColumn(label: Text('Jenis Pengikatan')),
        DataColumn(label: Text('Notaris')),
        DataColumn(label: Text('Biaya Pengikatan')),
        DataColumn(label: Text('Status Pembayaran')),
        DataColumn(label: Text('Bukti Bayar')),
        DataColumn(label: Text('Status Notaris')),
        DataColumn(label: Text('Status Cek Akta')),
        DataColumn(label: Text('Tgl Jadi')),
        DataColumn(label: Text('Aksi')),
      ],
      rows: items.map((item) {
        return DataRow(
          cells: [
            DataCell(Text('${item['no_akad'] ?? '-'}')),
            DataCell(Text('${item['nama_anggota'] ?? '-'}')),
            DataCell(
              Text(
                formatRupiah(double.tryParse('${item['nominal_pby']}') ?? 0),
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
                label: '${item['status_pembayaran'] ?? 'BELUM_BAYAR'}',
              ),
            ),
            DataCell(Text(item['bukti_bayar_url'] == null ? '-' : 'Tersedia')),
            DataCell(
              StatusBadge(
                label: _notaryStatusLabel(
                  '${item['status_notaris'] ?? 'TERDAFTAR'}',
                ),
              ),
            ),
            DataCell(
              StatusBadge(
                label: _deedStatusLabel(
                  '${item['status_cek_akta'] ?? 'BELUM_CEK'}',
                ),
              ),
            ),
            DataCell(Text(formatDate('${item['tgl_jadi'] ?? '-'}'))),
            DataCell(
              Wrap(
                spacing: 4,
                children: [
                  if (_isPusat)
                    TextButton(
                      onPressed: () => _recordPayment(item),
                      child: const Text('Bayar'),
                    ),
                  if (_isPusat || _isNotaris)
                    TextButton(
                      onPressed: () => _recordAkta(item),
                      child: const Text('Cek Akta'),
                    ),
                  if (_isKoordinator && _isReadyForVault(item))
                    TextButton(
                      onPressed: () => _storeBindingInBrankas(item),
                      child: const Text('Brankas'),
                    ),
                  TextButton(
                    onPressed: () => widget.onNavigateMenu('pengikatan'),
                    child: const Text('Monitoring'),
                  ),
                ],
              ),
            ),
          ],
        );
      }).toList(),
    ),
  );

  Widget _buildVaultTable(List<JaminanModel> items) => _tableContainer(
    DataTable(
      headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
      columns: const [
        DataColumn(label: Text('No Akad')),
        DataColumn(label: Text('Nama Anggota')),
        DataColumn(label: Text('Nominal Pby')),
        DataColumn(label: Text('Status Akad')),
        DataColumn(label: Text('Jalur Proses')),
        DataColumn(label: Text('Status Dokumen')),
        DataColumn(label: Text('Tgl Verifikasi')),
        DataColumn(label: Text('Tgl Masuk Brankas')),
        DataColumn(label: Text('Brankas By')),
        DataColumn(label: Text('Aksi')),
      ],
      rows: items
          .map(
            (item) => DataRow(
              cells: [
                DataCell(Text(item.noAkad)),
                DataCell(Text(item.namaAnggota)),
                DataCell(Text(formatRupiah(item.nominalPby))),
                DataCell(StatusBadge(label: item.statusAkad)),
                DataCell(StatusBadge(label: item.jalurProses)),
                DataCell(StatusBadge(label: item.statusDokumen)),
                DataCell(Text(formatDate(item.tglVerifikasi ?? '-'))),
                DataCell(Text(formatDate(item.tglMasukBrankas ?? '-'))),
                DataCell(Text('${item.brankasBy ?? '-'}')),
                DataCell(_jaminanActions(item)),
              ],
            ),
          )
          .toList(),
    ),
  );

  Widget _buildShipmentTable(List<EkspedisiLogModel> items) => _tableContainer(
    DataTable(
      headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
      columns: const [
        DataColumn(label: Text('No Akad')),
        DataColumn(label: Text('Nama Anggota')),
        DataColumn(label: Text('Tahap Ekspedisi')),
        DataColumn(label: Text('Asal â†’ Tujuan')),
        DataColumn(label: Text('Bentuk Dokumen')),
        DataColumn(label: Text('Tgl Ekspedisi')),
        DataColumn(label: Text('Status Pengiriman')),
        DataColumn(label: Text('Aksi')),
      ],
      rows: items
          .map(
            (item) => DataRow(
              cells: [
                DataCell(Text(item.noAkad ?? '-')),
                DataCell(Text(item.namaAnggota ?? '-')),
                DataCell(StatusBadge(label: item.tahap)),
                DataCell(
                  Text(
                    '${item.asalLokasi ?? '-'} â†’ ${item.tujuanLokasi ?? '-'}',
                  ),
                ),
                DataCell(Text(item.bentukDokumen.replaceAll('_', ' '))),
                DataCell(Text(formatDate(item.tanggal))),
                DataCell(_shipmentStatusChip(item)),
                DataCell(_shipmentActions(item)),
              ],
            ),
          )
          .toList(),
    ),
  );

  Widget _tableContainer(Widget child) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: child,
    ),
  );

  Widget _jaminanCard(JaminanModel item) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xFFE2E8F0)),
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
          const SizedBox(height: 4),
          Text(
            '${formatRupiah(item.nominalPby)} Â· ${item.namaCabang ?? 'Cabang ${item.cabangId}'}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(label: item.statusAkad),
              StatusBadge(label: item.jalurProses),
              Text(
                'Jenis: ${_jenisLabel(item.jenisJaminan)}',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
              Text(
                'Serah: ${formatDate(item.tglPenyerahan)}',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: _jaminanActions(item)),
        ],
      ),
    ),
  );

  Widget _pengikatanCard(Map<String, dynamic> item) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item['no_akad'] ?? '-'} Â· ${item['nama_anggota'] ?? '-'}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            '${item['jenis_pengikatan'] ?? '-'} Â· ${formatRupiah(double.tryParse('${item['nominal_pby']}') ?? 0)}',
          ),
          Text(
            'Biaya pengikatan: ${formatRupiah(double.tryParse('${item['biaya_pengikatan']}') ?? 0)}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: '${item['status_pembayaran'] ?? 'BELUM_BAYAR'}',
              ),
              StatusBadge(
                label: _notaryStatusLabel(
                  '${item['status_notaris'] ?? 'TERDAFTAR'}',
                ),
              ),
              StatusBadge(
                label: _deedStatusLabel(
                  '${item['status_cek_akta'] ?? 'BELUM_CEK'}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            alignment: WrapAlignment.end,
            children: [
              if (_isPusat)
                TextButton(
                  onPressed: () => _recordPayment(item),
                  child: const Text('Pembayaran'),
                ),
              if (_isPusat || _isNotaris)
                TextButton(
                  onPressed: () => _recordAkta(item),
                  child: const Text('Cek akta'),
                ),
              if (_isKoordinator && _isReadyForVault(item))
                TextButton(
                  onPressed: () => _storeBindingInBrankas(item),
                  child: const Text('Simpan brankas'),
                ),
              TextButton(
                onPressed: () => widget.onNavigateMenu('pengikatan'),
                child: const Text('Buka monitoring'),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _vaultCard(JaminanModel item) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.noAkad} Â· ${item.namaAnggota}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(formatRupiah(item.nominalPby)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusBadge(label: item.statusAkad),
              StatusBadge(label: item.jalurProses),
              StatusBadge(label: item.statusDokumen),
              Text(
                _jenisLabel(item.jenisJaminan),
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Verifikasi: ${formatDate(item.tglVerifikasi ?? '-')} Â· '
            'Masuk brankas: ${formatDate(item.tglMasukBrankas ?? '-')} Â· '
            'Petugas: ${item.brankasBy ?? '-'}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          Align(alignment: Alignment.centerRight, child: _jaminanActions(item)),
        ],
      ),
    ),
  );

  Widget _shipmentCard(EkspedisiLogModel item) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xFFE2E8F0)),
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
                  item.noAkad ?? '-',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              _shipmentStatusChip(item),
            ],
          ),
          const SizedBox(height: 5),
          Text(item.namaAnggota ?? '-'),
          const SizedBox(height: 5),
          Text(
            item.tahap.replaceAll('_', ' '),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (item.namaPic != null && item.namaPic!.isNotEmpty)
            Text(
              'PIC: ${item.namaPic}',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          if (item.namaPenerima != null && item.namaPenerima!.isNotEmpty)
            Text(
              'Diterima oleh: ${item.namaPenerima}',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          Text(
            '${item.asalLokasi ?? '-'} â†’ ${item.tujuanLokasi ?? '-'}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            '${item.bentukDokumen.replaceAll('_', ' ')} Â· ${formatDate(item.tanggal)}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          if (item.receivedPicAt != null && item.receivedPicAt!.isNotEmpty)
            Text(
              'Diterima PIC: ${_displayDateTime(item.receivedPicAt)}',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          if (item.pickedUpAt != null && item.pickedUpAt!.isNotEmpty)
            Text(
              'Diambil: ${_displayDateTime(item.pickedUpAt)}',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: _shipmentActions(item),
          ),
        ],
      ),
    ),
  );

  Widget _jaminanActions(JaminanModel item) {
    return Wrap(
      spacing: 4,
      children: [
        IconButton(
          tooltip: 'Lihat detail progres',
          onPressed: () => _showDetail(item),
          icon: const Icon(Icons.visibility_outlined),
        ),
        if (_isPusat || _isCabang)
          IconButton(
            tooltip: 'Edit data jaminan',
            onPressed: () => _editJaminan(item),
            icon: const Icon(Icons.edit_outlined),
          ),
        if (_isPusat)
          IconButton(
            tooltip: 'Ubah status pengiriman dokumen',
            onPressed: () => _changeStatusDokumen(item),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
        if (_isPusat &&
            item.jalurProses == 'NON_PENGIKATAN' &&
            item.statusDokumen == 'NON_PENGIKATAN')
          TextButton(
            onPressed: () => _verifyNonBinding(item),
            child: const Text('Verifikasi'),
          ),
        if (_isKoordinator &&
            item.statusDokumen == 'SIAP_DI_BRANKAS')
          TextButton.icon(
            onPressed: () => _storeInBrankas(item),
            icon: const Icon(Icons.lock_outline, size: 18),
            label: const Text('Masukkan Brankas'),
          ),
        if (_isKoordinator &&
            (item.statusDokumen == 'DIKIRIM_KE_PUSAT' ||
                item.statusDokumen == 'DITERIMA_PUSAT') &&
            item.jalurProses == 'BELUM_DITENTUKAN')
          TextButton(
            onPressed: () => _validateRoute(item),
            child: const Text('Validasi & Tentukan Jalur'),
          ),
      ],
    );
  }

  Future<void> _editJaminan(JaminanModel item) async {
    final updated = await showJaminanEditDialog(
      context,
      jaminan: item,
      showPbyCompare: true,
    );
    if (updated == true && mounted) {
      await _loadDashboardData();
    }
  }

  Future<void> _changeStatusDokumen(JaminanModel item) async {
    var selected = item.statusDokumen;
    final statuses = [
      ('DITERIMA_PUSAT', 'Sudah Diterima Pusat'),
      ('DIKIRIM_KE_PUSAT', 'Dikirim ke Pusat'),
      ('SIAP_DI_BRANKAS', 'Siap di Brankas'),
      ('DI_BRANKAS', 'Di Brankas'),
      ('DITERIMA_CABANG', 'Diterima Cabang'),
    ];
    final catatanController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Ubah Status Pengiriman / Dokumen'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.noAkad} Â· ${item.namaAnggota}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ubah status pengiriman dokumen jaminan (misal: Sudah Diterima Pusat).',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: statuses.any((s) => s.$1 == selected) ? selected : 'DITERIMA_PUSAT',
                  decoration: const InputDecoration(
                    labelText: 'Status pengiriman baru',
                    border: OutlineInputBorder(),
                  ),
                  items: statuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.$1,
                          child: Text(s.$2),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => selected = value ?? selected),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: catatanController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      catatanController.dispose();
      return;
    }

    try {
      await _jaminanService.updateStatusDokumen(
        item.id,
        selected,
        catatan: catatanController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status pengiriman jaminan berhasil diperbarui.'),
        ),
      );
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      catatanController.dispose();
    }
  }

  Future<void> _verifyNonBinding(JaminanModel item) async {
    try {
      await _validasiService.verifyNonBinding(item.id);
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _storeInBrankas(JaminanModel item) async {
    try {
      await _brankasService.store(item.id);
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }


  Future<void> _validateRoute(JaminanModel item) async {
    final route = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tentukan jalur Â· ${item.noAkad}'),
        content: const Text('Pilih jalur proses setelah pemeriksaan dokumen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'NON_PENGIKATAN'),
            child: const Text('Non Pengikatan'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'PENGIKATAN'),
            child: const Text('Pengikatan'),
          ),
        ],
      ),
    );
    if (route == null || !mounted) return;
    try {
      await _validasiService.validate(jaminanId: item.id, jalurProses: route);
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _recordPayment(Map<String, dynamic> item) async {
    final changed = await showPengikatanPaymentDialog(context, item);
    if (changed) await _loadDashboardData();
  }

  Future<void> _recordAkta(Map<String, dynamic> item) async {
    final changed = await showPengikatanAktaDialog(
      context,
      item,
      showBiaya: _isNotaris,
    );
    if (changed) await _loadDashboardData();
  }

  bool _isReadyForVault(Map<String, dynamic> item) {
    final documents = '${item['status_dokumen'] ?? ''}';
    if (documents == 'DI_BRANKAS') return false;
    final deed = '${item['status_cek_akta'] ?? ''}';
    final completion = '${item['tgl_jadi'] ?? ''}'.trim();
    return documents == 'SIAP_DI_BRANKAS' ||
        (deed == 'SESUAI' && completion.isNotEmpty);
  }

  Future<void> _storeBindingInBrankas(Map<String, dynamic> item) async {
    final jaminanId = int.tryParse('${item['jaminan_id'] ?? item['id']}');
    if (jaminanId == null) return;
    try {
      await _brankasService.store(jaminanId);
      await _loadDashboardData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dokumen berhasil disimpan ke brankas.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  String _dateTimeValue(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}:00';

  bool _canAcceptShipment(EkspedisiLogModel item) =>
      _isPic &&
      (item.tahap == 'KE_PUSAT' || item.tahap == 'EKS_3_CABANG_KE_NOTARIS') &&
      item.status == 'MENUNGGU' &&
      item.picId == widget.user.id;

  bool _canReceiveShipment(EkspedisiLogModel item) =>
      _isPusat &&
      item.tahap == 'KE_PUSAT' &&
      item.status == 'DIKIRIM' &&
      _isAwaitingReceipt(item) &&
      _isLatestKePusat(item);

  String _shipmentStatusLabel(EkspedisiLogModel item) {
    if (item.tahap == 'KE_PUSAT') {
      switch (item.status) {
        case 'MENUNGGU':
          return 'Menunggu PIC';
        case 'DIKIRIM':
          return 'Dikirim ke Pusat';
        case 'DITERIMA':
          return 'Diterima Pusat';
        case 'TERKENDALA':
          return 'Dikembalikan ke Cabang';
      }
    }
    return item.status;
  }

  Widget _shipmentStatusChip(EkspedisiLogModel item) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: () => _showShipmentDetail(item),
    child: StatusBadge(label: _shipmentStatusLabel(item)),
  );

  Widget _shipmentActions(EkspedisiLogModel item) => Wrap(
    spacing: 6,
    runSpacing: 4,
    alignment: WrapAlignment.end,
    children: [
      OutlinedButton(
        onPressed: () => _showShipmentDetail(item),
        child: const Text('Detail'),
      ),
      if (_canAcceptShipment(item))
        FilledButton(
          onPressed: () => _acceptShipment(item),
          child: const Text('ACC & Kirim'),
        ),
      if (_canReceiveShipment(item))
        FilledButton(
          onPressed: () => _receiveShipment(item),
          child: const Text('Terima'),
        ),
    ],
  );

  String _displayDateTime(String? value) {
    if (value == null || value.trim().isEmpty || value == '-') return '-';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year} '
        '${two(parsed.hour)}:${two(parsed.minute)}';
  }

  Future<void> _showShipmentDetail(EkspedisiLogModel item) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Detail pengiriman Â· ${item.noAkad ?? '-'}'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Nama anggota', item.namaAnggota ?? '-'),
                _detailRow('Tahap', item.tahap.replaceAll('_', ' ')),
                _detailRow('Status pengiriman', _shipmentStatusLabel(item)),
                _detailRow('PIC', item.namaPic ?? '-'),
                _detailRow(
                  'Jam diterima PIC',
                  _displayDateTime(item.receivedPicAt),
                ),
                _detailRow(
                  'Jam barang diambil',
                  _displayDateTime(item.pickedUpAt),
                ),
                _detailRow('Tujuan', item.tujuanLokasi ?? '-'),
                _detailRow('Alamat tujuan', item.tujuanAlamat ?? '-'),
                _detailRow('Diproses di pusat oleh', item.namaPenerima ?? '-'),
                _detailRow(
                  'Waktu diproses pusat',
                  _displayDateTime(item.receivedAt),
                ),
                _detailRow('Catatan PIC', item.catatan ?? '-'),
                _detailRow('Catatan penerimaan', item.catatanPenerimaan ?? '-'),
                const Divider(height: 24),
                const Text(
                  'Bukti pengiriman',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _evidencePreview('Foto barang', item.fotoBarangUrl),
                const SizedBox(height: 12),
                _evidencePreview('Tanda tangan PIC', item.ttdPicUrl),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          if (_canAcceptShipment(item))
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _acceptShipment(item);
              },
              child: const Text('ACC & Kirim'),
            ),
          if (_canReceiveShipment(item))
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _receiveShipment(item);
              },
              child: const Text('Terima'),
            ),
        ],
      ),
    );
  }

  Widget _evidencePreview(String label, String? url) {
    final hasUrl = url != null && url.trim().isNotEmpty;
    final isImage = hasUrl && !url.toLowerCase().endsWith('.pdf');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        if (!hasUrl)
          const Text('Belum ada')
        else if (isImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              height: 160,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => SelectableText(url),
            ),
          )
        else
          SelectableText(url),
      ],
    );
  }

  Future<DateTime?> _pickDateTime(
    BuildContext dialogContext,
    DateTime initial,
  ) async {
    final date = await showDatePicker(
      context: dialogContext,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !dialogContext.mounted) return null;
    final time = await showTimePicker(
      context: dialogContext,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _acceptShipment(EkspedisiLogModel item) async {
    MultipartFile? signature;
    MultipartFile? photo;
    String? signatureName;
    String? photoName;
    String? fileError;
    var receivedPicAt = DateTime.now();
    var pickedUpAt = DateTime.now();
    final catatanController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          title: Text('ACC pengiriman Â· ${item.noAkad ?? ''}'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nama PIC: ${item.namaPic ?? widget.user.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Jam diterima PIC'),
                    subtitle: Text(
                      _displayDateTime(_dateTimeValue(receivedPicAt)),
                    ),
                    trailing: const Icon(Icons.schedule_outlined),
                    onTap: () async {
                      final picked = await _pickDateTime(
                        dialogContext,
                        receivedPicAt,
                      );
                      if (picked != null) {
                        refresh(() => receivedPicAt = picked);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Jam barang diambil'),
                    subtitle: Text(
                      _displayDateTime(_dateTimeValue(pickedUpAt)),
                    ),
                    trailing: const Icon(Icons.schedule_outlined),
                    onTap: () async {
                      final picked = await _pickDateTime(
                        dialogContext,
                        pickedUpAt,
                      );
                      if (picked != null) refresh(() => pickedUpAt = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final bytes = await showSignaturePadDialog(
                        dialogContext,
                        title: 'Tanda tangan PIC',
                      );
                      if (bytes == null || bytes.isEmpty) return;
                      refresh(() {
                        signature = MultipartFile.fromBytes(
                          bytes,
                          filename: 'ttd_pic.png',
                        );
                        signatureName = 'Tanda tangan tersimpan (PNG)';
                        fileError = null;
                      });
                    },
                    icon: const Icon(Icons.draw_outlined),
                    label: Text(signatureName ?? 'Tanda tangan PIC (wajib)'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final file = await captureProofPhoto();
                        if (file == null) return;
                        refresh(() {
                          photo = file;
                          photoName = 'Foto barang tersimpan';
                          fileError = null;
                        });
                      } catch (error) {
                        refresh(
                          () => fileError = error
                              .toString()
                              .replaceFirst('Exception: ', ''),
                        );
                      }
                    },
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(photoName ?? 'Ambil foto barang (wajib)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: catatanController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                    ),
                  ),
                  if (fileError != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        fileError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (signature == null) {
                  refresh(() => fileError = 'Tanda tangan PIC wajib diisi.');
                  return;
                }
                if (photo == null) {
                  refresh(() => fileError = 'Foto barang jaminan wajib diambil.');
                  return;
                }
                Navigator.pop(dialogContext, {
                  'received_pic_at': _dateTimeValue(receivedPicAt),
                  'picked_up_at': _dateTimeValue(pickedUpAt),
                  'catatan': catatanController.text.trim(),
                });
              },
              child: const Text('Konfirmasi & Kirim'),
            ),
          ],
        ),
      ),
    );
    catatanController.dispose();
    if (result == null || !mounted) return;
    final finalSignature = signature;
    final finalPhoto = photo;
    if (finalSignature == null || finalPhoto == null) return;
    try {
      await _ekspedisiService.accept(
        item.id,
        signature: finalSignature,
        photo: finalPhoto,
        receivedPicAt: result['received_pic_at']!,
        pickedUpAt: result['picked_up_at']!,
        catatan: result['catatan'],
      );
      await _loadDashboardData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengiriman dikonfirmasi ke kantor pusat.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _receiveShipment(EkspedisiLogModel item) async {
    final catatanController = TextEditingController();
    String? validationError;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Penerimaan dokumen Â· ${item.noAkad ?? ''}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Setujui jika dokumen sudah diterima dan sesuai. '
                  'Kembalikan ke cabang jika ada ketidaksesuaian.',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catatanController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Catatan',
                    helperText: 'Wajib diisi saat mengembalikan dokumen',
                    errorText: validationError,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (catatanController.text.trim().isEmpty) {
                  setDialogState(() {
                    validationError =
                        'Catatan wajib diisi saat mengembalikan dokumen.';
                  });
                  return;
                }
                Navigator.pop(dialogContext, 'reject');
              },
              child: const Text('Kembalikan'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'approve'),
              child: const Text('Setujui'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
    final catatan = catatanController.text.trim();
    catatanController.dispose();
    if (action == null || !mounted) return;
    try {
      if (action == 'reject') {
        await _ekspedisiService.reject(item.id, catatan: catatan);
      } else {
        await _ekspedisiService.updateStatus(
          item.id,
          'DITERIMA',
          catatanPenerimaan: catatan.isEmpty ? null : catatan,
        );
      }
      await _loadDashboardData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'reject'
                ? 'Dokumen dikembalikan ke cabang.'
                : 'Penerimaan dokumen disetujui.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _showDetail(JaminanModel item) async {
    try {
      final detail = await _jaminanService.getDetail(item.id);
      if (!mounted) return;
      final expeditions = detail['ekspedisi'] is List
          ? (detail['ekspedisi'] as List)
          : const [];
      final binding = detail['pengikatan'] is Map
          ? Map<String, dynamic>.from(detail['pengikatan'] as Map)
          : null;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Detail jaminan Â· ${item.noAkad}'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _detailRow(
                    'Nama anggota',
                    '${detail['nama_anggota'] ?? item.namaAnggota}',
                  ),
                  _detailRow(
                    'Nominal Pby',
                    formatRupiah(
                      double.tryParse(
                            '${detail['nominal_pby'] ?? item.nominalPby}',
                          ) ??
                          0,
                    ),
                  ),
                  _detailRow(
                    'Cabang',
                    '${detail['nama_cabang'] ?? item.namaCabang ?? '-'}',
                  ),
                  _detailRow(
                    'No. serah terima',
                    '${detail['no_serah_terima'] ?? '-'}',
                  ),
                  _detailRow(
                    'Tanggal penyerahan',
                    formatDate(
                      '${detail['tgl_penyerahan'] ?? item.tglPenyerahan}',
                    ),
                  ),
                  _detailRow(
                    'Jalur proses',
                    '${detail['jalur_proses'] ?? item.jalurProses}',
                  ),
                  _detailRow(
                    'Status dokumen',
                    '${detail['status_dokumen'] ?? item.statusDokumen}',
                  ),
                  _detailRow(
                    'Jenis jaminan',
                    _jenisLabel(
                      '${detail['jenis_jaminan'] ?? item.jenisJaminan ?? ''}',
                    ),
                  ),
                  _detailRow(
                    'Identitas jaminan',
                    '${detail['identitas_jaminan'] ?? item.identitasJaminan ?? '-'}',
                  ),
                  _detailRow(
                    'Status pembiayaan',
                    '${detail['status_akad'] ?? item.statusAkad}',
                  ),
                  _detailRow(
                    'Tanggal akad',
                    formatDate('${detail['tgl_akad'] ?? item.tglAkad ?? '-'}'),
                  ),
                  _detailRow(
                    'Checklist fisik',
                    _formatChecklist(detail['checklist_fisik']),
                  ),
                  const Divider(height: 24),
                  const Text(
                    'Riwayat ekspedisi',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (expeditions.isEmpty)
                    const Text('Belum ada riwayat ekspedisi.')
                  else
                    ...expeditions.map((raw) {
                      final log = Map<String, dynamic>.from(raw as Map);
                      final date = formatDate('${log['tgl_ekspedisi'] ?? '-'}');
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${log['tahap_ekspedisi'] ?? '-'} Â· ${log['status_pengiriman'] ?? '-'}',
                        ),
                        subtitle: Text(
                          '$date Â· ${log['nama_pic'] ?? 'PIC tidak dicatat'}'
                          '${log['nama_penerima'] != null ? '\nDiterima oleh: ${log['nama_penerima']}' : ''}',
                        ),
                      );
                    }),
                  const Divider(height: 24),
                  const Text(
                    'Riwayat perubahan status pembiayaan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if ((detail['status_logs'] is List) &&
                      (detail['status_logs'] as List).isEmpty)
                    const Text('Belum ada perubahan status tercatat.')
                  else
                    ...((detail['status_logs'] is List
                            ? detail['status_logs'] as List
                            : const [])
                        .map((raw) {
                          final log = Map<String, dynamic>.from(raw as Map);
                          final date = formatDate(
                            '${log['changed_at'] ?? '-'}',
                          );
                          final oleh = '${log['changed_by_nama'] ?? '-'}';
                          final catatan = '${log['catatan'] ?? ''}'.trim();
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.history_rounded,
                              size: 20,
                            ),
                            title: Text(
                              '${log['status_lama'] ?? '-'} â†’ ${log['status_baru'] ?? '-'}',
                            ),
                            subtitle: Text(
                              catatan.isEmpty
                                  ? '$date Â· $oleh'
                                  : '$date Â· $oleh Â· $catatan',
                            ),
                          );
                        })),
                  if (binding != null) ...[
                    const Divider(height: 24),
                    const Text(
                      'Pengikatan & pembayaran',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    _detailRow(
                      'Jenis',
                      '${binding['jenis_pengikatan'] ?? '-'}',
                    ),
                    _detailRow('Notaris', '${binding['nama_notaris'] ?? '-'}'),
                    _detailRow(
                      'Pembayaran',
                      '${binding['status_pembayaran'] ?? 'BELUM_BAYAR'}',
                    ),
                    _detailRow(
                      'Status notaris',
                      _notaryStatusLabel(
                        '${binding['status_notaris'] ?? 'TERDAFTAR'}',
                      ),
                    ),
                    _detailRow(
                      'Cek akta',
                      _deedStatusLabel(
                        '${binding['status_cek_akta'] ?? 'BELUM_CEK'}',
                      ),
                    ),
                    _detailRow(
                      'Tanggal jadi',
                      formatDate('${binding['tgl_jadi'] ?? '-'}'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Text(label, style: const TextStyle(color: Color(0xFF64748B))),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );

  String _formatChecklist(dynamic value) {
    if (value is List && value.isNotEmpty) return value.join(', ');
    return '-';
  }

  String _jenisLabel(String? value) {
    final jenis = JenisJaminan.fromValue(value);
    return jenis?.label ?? (value == null || value.isEmpty ? '-' : value);
  }

  String _notaryStatusLabel(String value) => switch (value) {
    'MENUNGGU' => 'TERDAFTAR',
    'PROSES' => 'PROSES_NOTARIS',
    'SELESAI' => 'SELESAI_NOTARIS',
    _ => value,
  };

  String _deedStatusLabel(String value) =>
      value == 'MENUNGGU' ? 'BELUM_CEK' : value;

  Widget _buildErrorState() => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: const Color(0xFFFEF2F2),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFFECACA)),
    ),
    child: Column(
      children: [
        const Icon(Icons.error_outline_rounded, color: Colors.red, size: 36),
        const SizedBox(height: 8),
        Text(
          _errorMessage ?? 'Gagal memuat data.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _loadDashboardData,
          child: const Text('Coba Lagi'),
        ),
      ],
    ),
  );

  Widget _buildEmptyState() => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: const Column(
      children: [
        Icon(Icons.inbox_rounded, size: 40, color: Color(0xFF94A3B8)),
        SizedBox(height: 8),
        Text(
          'Belum ada data sesuai pencarian atau filter.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
      ],
    ),
  );
}
