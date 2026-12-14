CREATE DATABASE IF NOT EXISTS jaminan_legal_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE jaminan_legal_db;

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS cabang (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  kode_cabang VARCHAR(30) NOT NULL,
  nama_cabang VARCHAR(150) NOT NULL,
  alamat TEXT NULL,
  telepon VARCHAR(30) NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cabang_kode (kode_cabang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  cabang_id BIGINT UNSIGNED NULL,
  notaris_id BIGINT UNSIGNED NULL,
  nama VARCHAR(150) NOT NULL,
  username VARCHAR(80) NOT NULL,
  email VARCHAR(190) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  role VARCHAR(30) NOT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_username (username),
  UNIQUE KEY uq_users_email (email),
  KEY ix_users_cabang_role (cabang_id, role),
  CONSTRAINT fk_users_cabang FOREIGN KEY (cabang_id) REFERENCES cabang (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_users_notaris FOREIGN KEY (notaris_id) REFERENCES notaris (id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS kantor_pusat (
  id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  nama VARCHAR(150) NOT NULL,
  alamat TEXT NOT NULL,
  telepon VARCHAR(30) NULL,
  updated_by BIGINT UNSIGNED NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS api_tokens (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL,
  expires_at DATETIME NOT NULL,
  revoked_at DATETIME NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_api_tokens_hash (token_hash),
  KEY ix_api_tokens_user_expiry (user_id, expires_at),
  CONSTRAINT fk_api_tokens_user FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS master_jenis_pengikatan (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  kode VARCHAR(40) NOT NULL,
  nama VARCHAR(100) NOT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY uq_jenis_pengikatan_kode (kode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notaris (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(150) NOT NULL,
  nama_kantor VARCHAR(150) NULL,
  alamat TEXT NULL,
  telepon VARCHAR(30) NULL,
  email VARCHAR(190) NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_notaris_nama (nama)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Sumber data pembiayaan (simulasi Apk Pby). Dipakai form registrasi Marketing
-- saat menarik data pembiayaan berdasarkan no. akad atau pencarian.
CREATE TABLE IF NOT EXISTS apk_pby (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  no_akad VARCHAR(100) NOT NULL,
  nama_anggota VARCHAR(150) NOT NULL,
  nominal_pby DECIMAL(18,2) NOT NULL DEFAULT 0,
  tgl_penyerahan DATE NOT NULL,
  tgl_akad DATE NULL,
  jenis_jaminan VARCHAR(50) NULL,
  identitas_jaminan VARCHAR(150) NULL,
  dokumen_agunan_pdf VARCHAR(500) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_apk_pby_no_akad (no_akad),
  KEY ix_apk_pby_nama (nama_anggota)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS jaminan (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  no_akad VARCHAR(100) NOT NULL,
  nama_anggota VARCHAR(150) NOT NULL,
  nominal_pby DECIMAL(18,2) NOT NULL DEFAULT 0,
  cabang_id BIGINT UNSIGNED NOT NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  no_serah_terima VARCHAR(100) NULL,
  tgl_penyerahan DATE NOT NULL,
  tgl_akad DATE NULL,
  jenis_jaminan VARCHAR(50) NULL,
  identitas_jaminan VARCHAR(150) NULL,
  dokumen_agunan_pdf VARCHAR(500) NULL,
  jalur_proses VARCHAR(30) NOT NULL DEFAULT 'BELUM_DITENTUKAN',
  status_dokumen VARCHAR(40) NOT NULL DEFAULT 'DITERIMA_CABANG',
  koor_id BIGINT UNSIGNED NULL,
  tgl_cek_koor DATETIME NULL,
  tgl_verifikasi DATETIME NULL,
  tgl_masuk_brankas DATETIME NULL,
  brankas_by BIGINT UNSIGNED NULL,
  validated_by BIGINT UNSIGNED NULL,
  tgl_validasi DATETIME NULL,
  checklist_fisik JSON NULL,
  catatan TEXT NULL,
  catatan_revisi TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_jaminan_no_akad (no_akad),
  UNIQUE KEY uq_jaminan_serah_terima (no_serah_terima),
  KEY ix_jaminan_status_jalur (status_dokumen, jalur_proses),
  KEY ix_jaminan_cabang_tanggal (cabang_id, tgl_penyerahan),
  CONSTRAINT fk_jaminan_cabang FOREIGN KEY (cabang_id) REFERENCES cabang (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_jaminan_creator FOREIGN KEY (created_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_jaminan_koor FOREIGN KEY (koor_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_jaminan_brankas_by FOREIGN KEY (brankas_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_jaminan_validated_by FOREIGN KEY (validated_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS jaminan_status_logs (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  jaminan_id BIGINT UNSIGNED NOT NULL,
  status_lama VARCHAR(30) NULL,
  status_baru VARCHAR(30) NOT NULL,
  changed_by BIGINT UNSIGNED NOT NULL,
  catatan TEXT NULL,
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_status_logs_jaminan_tgl (jaminan_id, changed_at),
  KEY ix_status_logs_changer (changed_by)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS ekspedisi_logs (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  jaminan_id BIGINT UNSIGNED NOT NULL,
  tahap_ekspedisi VARCHAR(40) NOT NULL,
  bentuk_dokumen VARCHAR(30) NOT NULL,
  pic_id BIGINT UNSIGNED NULL,
  nama_pic VARCHAR(150) NULL,
  tgl_ekspedisi DATETIME NOT NULL,
  received_pic_at DATETIME NULL,
  picked_up_at DATETIME NULL,
  status_pengiriman VARCHAR(30) NOT NULL DEFAULT 'MENUNGGU',
  ttd_pic_url VARCHAR(500) NULL,
  foto_barang_url VARCHAR(500) NULL,
  siap_kirim TINYINT(1) NOT NULL DEFAULT 0,
  received_by BIGINT UNSIGNED NULL,
  received_at DATETIME NULL,
  catatan_penerimaan TEXT NULL,
  catatan TEXT NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_ekspedisi_jaminan_tanggal (jaminan_id, tgl_ekspedisi),
  CONSTRAINT fk_ekspedisi_jaminan FOREIGN KEY (jaminan_id) REFERENCES jaminan (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ekspedisi_pic FOREIGN KEY (pic_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_ekspedisi_receiver FOREIGN KEY (received_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_ekspedisi_creator FOREIGN KEY (created_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notifications (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(150) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(40) NOT NULL DEFAULT 'INFO',
  ref_table VARCHAR(60) NULL,
  ref_id BIGINT UNSIGNED NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  read_at DATETIME NULL,
  PRIMARY KEY (id),
  KEY ix_notif_user_read (user_id, is_read, created_at),
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS pengikatan (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  jaminan_id BIGINT UNSIGNED NOT NULL,
  jenis_pengikatan_id BIGINT UNSIGNED NOT NULL,
  notaris_id BIGINT UNSIGNED NOT NULL,
  biaya_pengikatan DECIMAL(18,2) NOT NULL DEFAULT 0,
  tgl_daftar DATE NOT NULL,
  status_notaris VARCHAR(30) NOT NULL DEFAULT 'MENUNGGU',
  tgl_kirim_alhuda DATE NULL,
  status_cek_akta VARCHAR(30) NOT NULL DEFAULT 'MENUNGGU',
  catatan_cek_akta TEXT NULL,
  pic_selesai_id BIGINT UNSIGNED NULL,
  nama_pic_selesai VARCHAR(150) NULL,
  tgl_jadi DATE NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pengikatan_jaminan (jaminan_id),
  KEY ix_pengikatan_status (status_notaris, status_cek_akta),
  CONSTRAINT fk_pengikatan_jaminan FOREIGN KEY (jaminan_id) REFERENCES jaminan (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pengikatan_jenis FOREIGN KEY (jenis_pengikatan_id) REFERENCES master_jenis_pengikatan (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pengikatan_notaris FOREIGN KEY (notaris_id) REFERENCES notaris (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pengikatan_pic_selesai FOREIGN KEY (pic_selesai_id) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_pengikatan_creator FOREIGN KEY (created_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS pembayaran_pengikatan (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengikatan_id BIGINT UNSIGNED NOT NULL,
  nominal_bayar DECIMAL(18,2) NOT NULL DEFAULT 0,
  status_pembayaran VARCHAR(30) NOT NULL DEFAULT 'BELUM_BAYAR',
  tgl_bayar DATE NULL,
  bukti_bayar_url VARCHAR(500) NULL,
  updated_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pembayaran_pengikatan (pengikatan_id),
  CONSTRAINT fk_pembayaran_pengikatan FOREIGN KEY (pengikatan_id) REFERENCES pengikatan (id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pembayaran_updated_by FOREIGN KEY (updated_by) REFERENCES users (id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO kantor_pusat (id, nama, alamat, telepon)
VALUES (1, 'Kantor Pusat', 'Jl. Merdeka No. 10, Jakarta Pusat', '(021) 555-0100')
ON DUPLICATE KEY UPDATE id = id;

INSERT INTO master_jenis_pengikatan (kode, nama) VALUES
  ('SKMHT', 'SKMHT'),
  ('APHT', 'APHT'),
  ('ROYA', 'ROYA'),
  ('PLOTING', 'PLOTING'),
  ('SERTIFIKAT_FIDUSIA', 'Sertifikat Fidusia')
ON DUPLICATE KEY UPDATE nama = VALUES(nama);

-- -----------------------------------------------------------------------------
-- Data dummy Apk Pby untuk registrasi jaminan (idempotent). Dibuat semirip
-- mungkin dengan data operasional nyata: nomor akad berformat
-- PBY-<cabang>/<tahun>/<urut>, nominal tidak bulat, dan alamat sesuai wilayah.
-- -----------------------------------------------------------------------------
INSERT INTO apk_pby
  (no_akad, nama_anggota, nominal_pby, tgl_penyerahan, tgl_akad,
   jenis_jaminan, identitas_jaminan, dokumen_agunan_pdf)
VALUES
  ('PBY-JKT/2026/0001', 'Ahmad Fauzan Hidayat', 185000000, DATE_SUB(CURRENT_DATE, INTERVAL 2 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 33 DAY), 'SHM', 'SHM No. 4021/Desa Cibinong, Kec. Cibinong a.n. Ahmad Fauzan Hidayat', NULL),
  ('PBY-BDG/2026/0001', 'Siti Aminah', 92500000, DATE_SUB(CURRENT_DATE, INTERVAL 4 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 36 DAY), 'SHGB', 'SHGB No. 1187/Kel. Cibaduyut, Kec. Bojongloa Kidul a.n. Siti Aminah', NULL),
  ('PBY-SBY/2026/0001', 'Budi Santoso', 240000000, DATE_SUB(CURRENT_DATE, INTERVAL 6 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 39 DAY), 'BPKB', 'BPKB L 1234 ABC a.n. Budi Santoso', NULL),
  ('PBY-JKT/2026/0002', 'Nur Aisyah', 67000000, DATE_SUB(CURRENT_DATE, INTERVAL 3 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 35 DAY), 'DEPOSITO', 'Deposito No. DEP-2026-0098 a.n. Nur Aisyah', NULL),
  ('PBY-BDG/2026/0002', 'Rizky Ramadhan', 155000000, DATE_SUB(CURRENT_DATE, INTERVAL 8 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 42 DAY), 'SHM', 'SHM No. 7789/Desa Cileunyi, Kec. Cileunyi a.n. Rizky Ramadhan', NULL),
  ('PBY-SBY/2026/0002', 'Dewi Lestari', 88000000, DATE_SUB(CURRENT_DATE, INTERVAL 5 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 40 DAY), 'BPKB', 'BPKB L 5678 DEF a.n. Dewi Lestari', NULL),
  ('PBY-JKT/2026/0003', 'Agus Salim', 320000000, DATE_SUB(CURRENT_DATE, INTERVAL 10 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 45 DAY), 'SHGB', 'SHGB No. 2201/Kel. Jaticempaka, Kec. Pondokgede a.n. Agus Salim', NULL),
  ('PBY-BDG/2026/0003', 'Fitri Handayani', 47500000, DATE_SUB(CURRENT_DATE, INTERVAL 7 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 38 DAY), 'BPKB', 'BPKB D 4455 GHI a.n. Fitri Handayani', NULL),
  ('PBY-SBY/2026/0003', 'Hendra Gunawan', 132000000, DATE_SUB(CURRENT_DATE, INTERVAL 12 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 50 DAY), 'SHM', 'SHM No. 5566/Desa Buduran, Kec. Buduran a.n. Hendra Gunawan', NULL),
  ('PBY-JKT/2026/0004', 'Maya Puspita Sari', 210000000, DATE_SUB(CURRENT_DATE, INTERVAL 9 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 44 DAY), 'DEPOSITO', 'Deposito No. DEP-2026-0125 a.n. Maya Puspita Sari', NULL),
  ('PBY-BDG/2026/0004', 'Dedi Mulyadi', 175000000, DATE_SUB(CURRENT_DATE, INTERVAL 14 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 52 DAY), 'SHGB', 'SHGB No. 3120/Kel. Cibeunying, Kec. Cimenyan a.n. Dedi Mulyadi', NULL),
  ('PBY-SBY/2026/0004', 'Rina Wulandari', 59000000, DATE_SUB(CURRENT_DATE, INTERVAL 6 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 41 DAY), 'BPKB', 'BPKB L 7788 JKL a.n. Rina Wulandari', NULL),
  ('PBY-JKT/2026/0005', 'Eko Prasetyo', 285000000, DATE_SUB(CURRENT_DATE, INTERVAL 16 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 55 DAY), 'SHM', 'SHM No. 4455/Desa Mekarsari, Kec. Tambun Selatan a.n. Eko Prasetyo', NULL),
  ('PBY-BDG/2026/0005', 'Sri Rahayu', 73000000, DATE_SUB(CURRENT_DATE, INTERVAL 11 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 47 DAY), 'LAINNYA', 'Girik No. 77/Desa Lembang, Kec. Lembang a.n. Sri Rahayu', NULL),
  ('PBY-SBY/2026/0005', 'Taufik Hidayat', 198000000, DATE_SUB(CURRENT_DATE, INTERVAL 13 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 50 DAY), 'SHGB', 'SHGB No. 9090/Kel. Rungkut, Kec. Rungkut a.n. Taufik Hidayat', NULL),
  ('PBY-JKT/2026/0006', 'Intan Permatasari', 125000000, DATE_SUB(CURRENT_DATE, INTERVAL 15 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 54 DAY), 'BPKB', 'BPKB B 1357 MNO a.n. Intan Permatasari', NULL),
  ('PBY-BDG/2026/0006', 'Rudi Hartono', 340000000, DATE_SUB(CURRENT_DATE, INTERVAL 18 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 58 DAY), 'SHM', 'SHM No. 6677/Kel. Antapani, Kec. Antapani a.n. Rudi Hartono', NULL),
  ('PBY-SBY/2026/0006', 'Yusuf Maulana', 82500000, DATE_SUB(CURRENT_DATE, INTERVAL 10 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 48 DAY), 'DEPOSITO', 'Deposito No. DEP-2026-0143 a.n. Yusuf Maulana', NULL),
  ('PBY-JKT/2026/0007', 'Wulan Sari', 165000000, DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 60 DAY), 'SHGB', 'SHGB No. 1234/Kel. Cilangkap, Kec. Cipayung a.n. Wulan Sari', NULL),
  ('PBY-BDG/2026/0007', 'Iwan Setiawan', 96000000, DATE_SUB(CURRENT_DATE, INTERVAL 12 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 49 DAY), 'BPKB', 'BPKB D 2468 PQR a.n. Iwan Setiawan', NULL),
  ('PBY-SBY/2026/0007', 'Putri Ayu Lestari', 145000000, DATE_SUB(CURRENT_DATE, INTERVAL 17 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 56 DAY), 'SHM', 'SHM No. 8899/Desa Gedangan, Kec. Gedangan a.n. Putri Ayu Lestari', NULL),
  ('PBY-JKT/2026/0008', 'Joko Susilo', 260000000, DATE_SUB(CURRENT_DATE, INTERVAL 22 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 63 DAY), 'SHGB', 'SHGB No. 3456/Kel. Bintaro, Kec. Pesanggrahan a.n. Joko Susilo', NULL),
  ('PBY-BDG/2026/0008', 'Nia Kurniasih', 54000000, DATE_SUB(CURRENT_DATE, INTERVAL 9 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 46 DAY), 'BPKB', 'BPKB D 3579 STU a.n. Nia Kurniasih', NULL),
  ('PBY-SBY/2026/0008', 'Bambang Suryadi', 410000000, DATE_SUB(CURRENT_DATE, INTERVAL 25 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 66 DAY), 'SHM', 'SHM No. 1122/Desa Karangpilang, Kec. Karangpilang a.n. Bambang Suryadi', NULL),
  ('PBY-JKT/2026/0009', 'Leni Marlina', 118000000, DATE_SUB(CURRENT_DATE, INTERVAL 19 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 58 DAY), 'DEPOSITO', 'Deposito No. DEP-2026-0168 a.n. Leni Marlina', NULL),
  ('PBY-BDG/2026/0009', 'Fajar Sidik', 230000000, DATE_SUB(CURRENT_DATE, INTERVAL 21 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 62 DAY), 'SHGB', 'SHGB No. 7788/Kel. Buah Batu, Kec. Lengkong a.n. Fajar Sidik', NULL),
  ('PBY-SBY/2026/0009', 'Yuni Astuti', 87500000, DATE_SUB(CURRENT_DATE, INTERVAL 14 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 52 DAY), 'BPKB', 'BPKB L 8642 VWX a.n. Yuni Astuti', NULL),
  ('PBY-JKT/2026/0010', 'Arif Rahman', 305000000, DATE_SUB(CURRENT_DATE, INTERVAL 24 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 65 DAY), 'SHM', 'SHM No. 2233/Desa Cikarang, Kec. Cikarang Barat a.n. Arif Rahman', NULL),
  ('PBY-BDG/2026/0010', 'Desi Ratnasari', 62000000, DATE_SUB(CURRENT_DATE, INTERVAL 16 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 53 DAY), 'LAINNYA', 'Girik No. 145/Desa Cimaung, Kec. Cimaung a.n. Desi Ratnasari', NULL),
  ('PBY-SBY/2026/0010', 'Anton Wijaya', 275000000, DATE_SUB(CURRENT_DATE, INTERVAL 27 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 68 DAY), 'SHGB', 'SHGB No. 5566/Kel. Sukolilo, Kec. Sukolilo a.n. Anton Wijaya', NULL),
  ('PBY-JKT/2026/0011', 'Sari Nurlia', 138000000, DATE_SUB(CURRENT_DATE, INTERVAL 23 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 64 DAY), 'BPKB', 'BPKB B 9753 YZA a.n. Sari Nurlia', NULL),
  ('PBY-BDG/2026/0011', 'Hendro Wibowo', 190000000, DATE_SUB(CURRENT_DATE, INTERVAL 26 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 67 DAY), 'SHM', 'SHM No. 3344/Desa Rancaekek, Kec. Rancaekek a.n. Hendro Wibowo', NULL),
  ('PBY-SBY/2026/0011', 'Mega Sari', 71000000, DATE_SUB(CURRENT_DATE, INTERVAL 15 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 54 DAY), 'DEPOSITO', 'Deposito No. DEP-2026-0187 a.n. Mega Sari', NULL),
  ('PBY-JKT/2026/0012', 'Roni Saputra', 360000000, DATE_SUB(CURRENT_DATE, INTERVAL 30 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 72 DAY), 'SHGB', 'SHGB No. 6677/Kel. Duren Sawit, Kec. Duren Sawit a.n. Roni Saputra', NULL),
  ('PBY-BDG/2026/0012', 'Annisa Fitriani', 103000000, DATE_SUB(CURRENT_DATE, INTERVAL 18 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 57 DAY), 'BPKB', 'BPKB D 1122 BCD a.n. Annisa Fitriani', NULL),
  ('PBY-SBY/2026/0012', 'Kurniawan Adi', 225000000, DATE_SUB(CURRENT_DATE, INTERVAL 28 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 70 DAY), 'SHM', 'SHM No. 4455/Desa Waru, Kec. Waru a.n. Kurniawan Adi', NULL),
  ('PBY-JKT/2026/0013', 'Ratna Sari', 48000000, DATE_SUB(CURRENT_DATE, INTERVAL 11 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 50 DAY), 'BPKB', 'BPKB B 3344 EFG a.n. Ratna Sari', NULL),
  ('PBY-BDG/2026/0013', 'Danu Pratama', 158000000, DATE_SUB(CURRENT_DATE, INTERVAL 29 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 71 DAY), 'SHGB', 'SHGB No. 8899/Kel. Sukajadi, Kec. Sukajadi a.n. Danu Pratama', NULL),
  ('PBY-SBY/2026/0013', 'Endang Suryani', 94000000, DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 59 DAY), 'LAINNYA', 'SKMHT No. 210/Desa Trosobo, Kec. Taman a.n. Endang Suryani', NULL),
  ('PBY-JKT/2026/0014', 'Gilang Ramadhan', 420000000, DATE_SUB(CURRENT_DATE, INTERVAL 31 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 75 DAY), 'SHM', 'SHM No. 9911/Kel. Cibubur, Kec. Ciracas a.n. Gilang Ramadhan', NULL),
ON DUPLICATE KEY UPDATE
  nama_anggota = VALUES(nama_anggota),
  nominal_pby = VALUES(nominal_pby),
  tgl_penyerahan = VALUES(tgl_penyerahan),
  tgl_akad = VALUES(tgl_akad),
  jenis_jaminan = VALUES(jenis_jaminan),
  identitas_jaminan = VALUES(identitas_jaminan),
  dokumen_agunan_pdf = VALUES(dokumen_agunan_pdf);
