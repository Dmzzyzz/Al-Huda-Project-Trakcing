-- =============================================================================
-- Tabel sumber data pembiayaan (simulasi Apk Pby) + data dummy registrasi.
--
-- Dipakai form Registrasi Jaminan Marketing: tombol "Tarik data Apk Pby"
-- membuka popup pencarian yang membaca tabel apk_pby.
--
-- Data di bawah dibuat semirip mungkin dengan data operasional nyata:
-- nomor akad berformat PBY-<cabang>/<tahun>/<urut>, nominal tidak bulat,
-- alamat/desa sesuai wilayah cabang, dan status akad bervariasi.
--
-- Idempotent: aman dijalankan berulang pada instalasi yang sudah ada.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_apk_pby.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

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

SELECT 'migrate_apk_pby selesai' AS status,
       (SELECT COUNT(*) FROM apk_pby) AS total_apk_pby;
