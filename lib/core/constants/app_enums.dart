enum UserRole {
  marketing('MARKETING'),
  karyawan('KARYAWAN'),
  adminCabang('ADMIN_CABANG'),
  adminPusat('ADMIN_PUSAT'),
  koordinator('KOORDINATOR'),
  pic('PIC'),
  notaris('NOTARIS');

  const UserRole(this.value);
  final String value;
}

enum JalurProses {
  belumDitentukan('BELUM_DITENTUKAN'),
  nonPengikatan('NON_PENGIKATAN'),
  pengikatan('PENGIKATAN');

  const JalurProses(this.value);
  final String value;
}

enum StatusDokumen {
  draft('DRAFT'),
  diajukan('DIAJUKAN'),
  revisi('REVISI'),
  diterimaCabang('DITERIMA_CABANG'),
  dikirimKePusat('DIKIRIM_KE_PUSAT'),
  diterimaPusat('DITERIMA_PUSAT'),
  nonPengikatan('NON_PENGIKATAN'),
  pengikatan('PENGIKATAN'),
  diBrankas('DI_BRANKAS');

  const StatusDokumen(this.value);
  final String value;
}

enum TahapEkspedisi {
  kePusat('KE_PUSAT'),
  ekspedisi1('EKS_1_PUSAT_KE_PIC'),
  ekspedisi2('EKS_2_PIC_KE_CABANG'),
  ekspedisi3('EKS_3_CABANG_KE_NOTARIS');

  const TahapEkspedisi(this.value);
  final String value;
}

enum BentukDokumen {
  fisik('FISIK'),
  digital('DIGITAL'),
  fisikDanDigital('FISIK_DAN_DIGITAL');

  const BentukDokumen(this.value);
  final String value;
}

enum StatusPengiriman {
  menunggu('MENUNGGU'),
  dikirim('DIKIRIM'),
  diterima('DITERIMA'),
  terkendala('TERKENDALA');

  const StatusPengiriman(this.value);
  final String value;
}

enum StatusNotaris {
  terdaftar('TERDAFTAR'),
  prosesNotaris('PROSES_NOTARIS'),
  selesaiNotaris('SELESAI_NOTARIS'),
  menunggu('MENUNGGU'),
  proses('PROSES'),
  selesai('SELESAI');

  const StatusNotaris(this.value);
  final String value;
}

enum StatusCekAkta {
  belumCek('BELUM_CEK'),
  menunggu('MENUNGGU'),
  sesuai('SESUAI'),
  revisi('REVISI');

  const StatusCekAkta(this.value);
  final String value;
}

enum StatusPembayaran {
  belumBayar('BELUM_BAYAR'),
  menungguKonfirmasi('MENUNGGU_KONFIRMASI'),
  sebagian('SEBAGIAN'),
  lunas('LUNAS');

  const StatusPembayaran(this.value);
  final String value;
}

enum JenisPengikatan {
  skmht('SKMHT'),
  apht('APHT'),
  roya('ROYA'),
  ploting('PLOTING'),
  sertifikatFidusia('SERTIFIKAT_FIDUSIA');

  const JenisPengikatan(this.value);
  final String value;
}

/// Jenis jaminan / agunan yang diserahkan.
enum JenisJaminan {
  shm('SHM', 'SHM (Sertifikat Hak Milik)'),
  shgb('SHGB', 'SHGB (Sertifikat Hak Guna Bangunan)'),
  bpkb('BPKB', 'BPKB Kendaraan'),
  deposito('DEPOSITO', 'Deposito'),
  lainnya('LAINNYA', 'Jaminan Lainnya');

  const JenisJaminan(this.value, this.label);
  final String value;
  final String label;

  static JenisJaminan? fromValue(String? value) {
    if (value == null) return null;
    final clean = value.trim().toUpperCase();
    for (final item in values) {
      if (item.value == clean) return item;
    }
    return null;
  }
}

/// Status akad / pembiayaan pada Apk Pby.
enum StatusAkad {
  aktif('AKTIF', 'Aktif'),
  realisasi('REALISASI', 'Realisasi'),
  pencairan('PENCAIRAN', 'Pencairan'),
  lunas('LUNAS', 'Lunas');

  const StatusAkad(this.value, this.label);
  final String value;
  final String label;

  static StatusAkad? fromValue(String? value) {
    if (value == null) return null;
    final clean = value.trim().toUpperCase();
    for (final item in values) {
      if (item.value == clean) return item;
    }
    return null;
  }
}
