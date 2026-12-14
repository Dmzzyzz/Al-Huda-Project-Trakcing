import 'package:flutter/foundation.dart';

class ApiEndpoints {
  ApiEndpoints._();

  /// Nama folder API PHP di htdocs / www (misal: jaminan_legal_api).
  static const String _apiFolder = 'jaminan_legal_api';

  /// IP LAN laptop server, dipakai saat aplikasi berjalan di perangkat lain
  /// (mis. HP Android fisik). Untuk web & desktop aplikasi berjalan di
  /// laptop yang sama sehingga memakai 127.0.0.1; emulator Android memakai
  /// alias 10.0.2.2 yang mengarah ke host laptop.
  static const String _lanHost = '192.168.1.5';
  static const String _androidEmulatorHost = '10.0.2.2';

  /// Override manual, mis.:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5/jaminan_legal_api/api
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Base URL bawaan sesuai platform sebelum pengguna mengubahnya.
  static String get defaultBaseUrl {
    if (_overrideBaseUrl.isNotEmpty) return _overrideBaseUrl;
    const folder = '$_apiFolder/api';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final isEmulator = const bool.fromEnvironment(
        'flutter.inspector.isEmulator',
        defaultValue: false,
      );
      // Deteksi emulator Android: default 10.0.2.2 (loopback host).
      // Pengguna tetap bisa override manual dari Pengaturan Server.
      return 'http://${isEmulator ? _androidEmulatorHost : _lanHost}/$folder';
    }
    return 'http://127.0.0.1/$folder';
  }

  static String _baseUrl = defaultBaseUrl;

  /// Base URL aktif. Dapat diubah saat runtime melalui [ServerSettings].
  static String get baseUrl => _baseUrl;
  static void setBaseUrl(String value) => _baseUrl = value;

  /// Endpoint ringan untuk tes koneksi (mengembalikan 200 + JSON).
  static String ping(String baseUrl) => '$baseUrl/ping.php';

  // =========================================================================
  // 1. Autentikasi & Master Data (Proses 1.1 & Data Pendukung)
  // =========================================================================
  static String get login => '$baseUrl/auth/login.php';
  static String get logout => '$baseUrl/auth/logout.php';

  static String get cabangList => '$baseUrl/master/cabang.php';
  static String get jenisPengikatanList =>
      '$baseUrl/master/jenis_pengikatan.php';
  static String get notarisList => '$baseUrl/master/notaris.php';
  static String get usersList => '$baseUrl/master/users.php';

  /// Daftar akun PIC (opsional terfilter cabang) untuk penugasan pengiriman.
  static String get picList => '$baseUrl/master/pic.php';

  /// Lokasi kantor pusat (tujuan pengiriman). Admin Pusat dapat mengubahnya.
  static String get kantorPusat => '$baseUrl/master/kantor_pusat.php';

  // =========================================================================
  // 2. Penerimaan Jaminan & Integrasi Apk Pby (Proses 1.2 - 1.3)
  // =========================================================================
  /// Tarik / cari data pembiayaan & jaminan dari Apk Pby (misal berdasar no_akad)
  static String get apkPbyLookup => '$baseUrl/jaminan/lookup_pby.php';

  /// Daftar/cari data Apk Pby untuk popup pencarian saat registrasi
  static String get apkPbyList => '$baseUrl/jaminan/pby_list.php';

  /// Daftar jaminan & detail jaminan
  static String get jaminanList => '$baseUrl/jaminan/index.php';
  static String get jaminanDetail => '$baseUrl/jaminan/show.php';

  /// Simpan penerimaan jaminan baru & generate data cetak serah terima
  static String get jaminanStore => '$baseUrl/jaminan/store.php';

  /// Ajukan data (DRAFT/REVISI -> DIAJUKAN) oleh Marketing
  static String get jaminanAjukan => '$baseUrl/jaminan/ajukan.php';

  /// Ubah data dokumen (Marketing / Teller / Admin)
  static String get jaminanUpdate => '$baseUrl/jaminan/update.php';

  /// Ubah status pembiayaan (khusus Admin Pusat, tercatat di audit log)
  static String get jaminanUpdateStatus => '$baseUrl/jaminan/update_status.php';

  /// Validasi berkas oleh Teller (DIAJUKAN -> DITERIMA_CABANG)
  static String get jaminanValidasi => '$baseUrl/jaminan/validasi.php';

  /// Kembalikan berkas ke Marketing untuk revisi
  static String get jaminanRevisi => '$baseUrl/jaminan/revisi.php';

  // =========================================================================
  // 3. Ekspedisi / Chain of Custody (Proses 2.0 & 5.2)
  // =========================================================================
  /// Riwayat ekspedisi per jaminan (Ke Pusat, Ekspedisi 1, Ekspedisi 2, Ekspedisi 3)
  static String get ekspedisiList => '$baseUrl/ekspedisi/index.php';

  /// Catat pengiriman baru (nama_pic, tgl_ekspedisi, ttd_pic, bentuk_dokumen)
  static String get ekspedisiStore => '$baseUrl/ekspedisi/store.php';

  /// Update status penerimaan / kendala ekspedisi
  static String get ekspedisiUpdateStatus =>
      '$baseUrl/ekspedisi/update_status.php';

  /// ACC PIC: terima barang + unggah TTD/foto + kirim ke pusat
  static String get ekspedisiAccept => '$baseUrl/ekspedisi/accept.php';

  /// Admin Pusat mengembalikan dokumen ke cabang saat penerimaan ditolak
  static String get ekspedisiReject => '$baseUrl/ekspedisi/reject.php';

  // =========================================================================
  // 3b. Notifikasi in-app
  // =========================================================================
  static String get notifikasiList => '$baseUrl/notifikasi/index.php';
  static String get notifikasiRead => '$baseUrl/notifikasi/read.php';

  // =========================================================================
  // 4. Validasi Koordinator & Jalur Non Pengikatan (Proses 3.0 & 4.0)
  // =========================================================================
  /// Cek dokumen oleh Koor & pilih jalur (NON_PENGIKATAN / PENGIKATAN)
  static String get koorValidasi => '$baseUrl/jaminan/koor_validasi.php';

  /// Verifikasi dokumen jalur Non Pengikatan sebelum masuk Brankas
  static String get verifikasiNonPengikatan =>
      '$baseUrl/jaminan/verifikasi_non_pengikatan.php';

  // =========================================================================
  // 5. Jalur Pengikatan, Pembayaran, Cek Akta & Proses Jadi (Proses 5.0)
  // =========================================================================
  /// Daftar / registrasi pengikatan (jenis_pengikatan, notaris, biaya, tanggal)
  static String get pengikatanStore => '$baseUrl/pengikatan/store.php';

  /// Data monitoring pengikatan (No Akad, Nama, Nominal Pby, Jenis, Bayar, Notaris, Kirim)
  static String get pengikatanMonitoring =>
      '$baseUrl/pengikatan/monitoring.php';

  /// Catat / update status pembayaran & upload bukti bayar biaya notaris
  static String get pembayaranStore => '$baseUrl/pengikatan/pembayaran.php';

  /// Update proses di Notaris, Cek Akta (Alhuda), & Input Proses Jadi (PIC, Tgl Jadi)
  static String get cekAktaDanProsesJadi => '$baseUrl/pengikatan/cek_akta.php';

  // =========================================================================
  // 6. Pengarsipan Brankas (Proses 6.0)
  // =========================================================================
  static String get brankasList => '$baseUrl/brankas/index.php';
  static String get brankasSimpan => '$baseUrl/brankas/simpan.php';
}
