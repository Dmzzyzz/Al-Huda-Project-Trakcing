-- =============================================================================
-- Dataset presentasi (additive, aman untuk data yang sudah ada).
--
-- Semua data baru memakai prefiks DEMO- sehingga bisa dihapus terpisah dengan
-- database/reset_presentation.sql. Skrip ini TIDAK menghapus data lama.
--
-- Jalankan setelah database/schema.sql:
--   mysql -u root jaminan_legal_db < database/seed_presentation.sql
--
-- Akun demo (password: password):
--   demo.pusat     ADMIN_PUSAT
--   demo.cabang2   ADMIN_CABANG  (Cabang Bandung)
--   demo.cabang3   ADMIN_CABANG  (Cabang Surabaya)
--   demo.karyawan  KARYAWAN      (Cabang Bandung)
--   demo.marketing MARKETING     (Cabang Bandung)
--   demo.koor      KOORDINATOR
--   demo.pic       PIC           (Cabang Utama/Pusat)
--   demo.pic2      PIC           (Cabang Bandung)
--   demo.pic3      PIC           (Cabang Surabaya)
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

-- Cabang dasar (dibuat hanya bila belum ada, agar seed tetap jalan pada
-- instalasi baru yang belum punya data cabang).
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-01', 'Cabang Utama Pusat', 'Jl. Merdeka No. 10, Jakarta'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-01');
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-02', 'Cabang Bandung', 'Jl. Asia Afrika No. 45, Bandung'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-02');
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-03', 'Cabang Surabaya', 'Jl. Basuki Rahmat No. 88, Surabaya'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-03');

SET @hash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi'; -- "password"
SET @cbg1 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-01' LIMIT 1);
SET @cbg2 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-02' LIMIT 1);
SET @cbg3 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-03' LIMIT 1);

-- ----------------------------------------------------------------------------
-- Notaris demo (dipakai bila belum ada)
-- ----------------------------------------------------------------------------
INSERT INTO notaris (nama, nama_kantor)
SELECT 'Notaris Demo Jakarta', 'Kantor Notaris Demo Jakarta'
WHERE NOT EXISTS (SELECT 1 FROM notaris WHERE nama = 'Notaris Demo Jakarta');
INSERT INTO notaris (nama, nama_kantor)
SELECT 'Notaris Demo Bandung', 'Kantor Notaris Demo Bandung'
WHERE NOT EXISTS (SELECT 1 FROM notaris WHERE nama = 'Notaris Demo Bandung');
INSERT INTO notaris (nama, nama_kantor)
SELECT 'Notaris Demo Surabaya', 'Kantor Notaris Demo Surabaya'
WHERE NOT EXISTS (SELECT 1 FROM notaris WHERE nama = 'Notaris Demo Surabaya');

SET @not1 = (SELECT id FROM notaris WHERE nama = 'Notaris Demo Jakarta' LIMIT 1);
SET @not2 = (SELECT id FROM notaris WHERE nama = 'Notaris Demo Bandung' LIMIT 1);
SET @not3 = (SELECT id FROM notaris WHERE nama = 'Notaris Demo Surabaya' LIMIT 1);

SET @jenis_skmht = (SELECT id FROM master_jenis_pengikatan WHERE kode = 'SKMHT' LIMIT 1);
SET @jenis_apht = (SELECT id FROM master_jenis_pengikatan WHERE kode = 'APHT' LIMIT 1);
SET @jenis_roya = (SELECT id FROM master_jenis_pengikatan WHERE kode = 'ROYA' LIMIT 1);
SET @jenis_fidusia = (SELECT id FROM master_jenis_pengikatan WHERE kode = 'SERTIFIKAT_FIDUSIA' LIMIT 1);

-- ----------------------------------------------------------------------------
-- Akun demo
-- ----------------------------------------------------------------------------
INSERT INTO users (cabang_id, notaris_id, nama, username, email, password_hash, role, aktif)
VALUES
  (@cbg1, NULL, 'Admin Pusat Demo', 'demo.pusat', 'demo.pusat@example.invalid', @hash, 'ADMIN_PUSAT', 1),
  (@cbg2, NULL, 'Admin Cabang Bandung Demo', 'demo.cabang2', 'demo.cabang2@example.invalid', @hash, 'ADMIN_CABANG', 1),
  (@cbg3, NULL, 'Admin Cabang Surabaya Demo', 'demo.cabang3', 'demo.cabang3@example.invalid', @hash, 'ADMIN_CABANG', 1),
  (@cbg2, NULL, 'Karyawan Bandung Demo', 'demo.karyawan', 'demo.karyawan@example.invalid', @hash, 'KARYAWAN', 1),
  (@cbg2, NULL, 'Marketing Bandung Demo', 'demo.marketing', 'demo.marketing@example.invalid', @hash, 'MARKETING', 1),
  (@cbg1, NULL, 'Koordinator Demo', 'demo.koor', 'demo.koor@example.invalid', @hash, 'KOORDINATOR', 1),
  (@cbg1, NULL, 'PIC Lapangan Demo', 'demo.pic', 'demo.pic@example.invalid', @hash, 'PIC', 1),
  (@cbg2, NULL, 'PIC Bandung Demo', 'demo.pic2', 'demo.pic2@example.invalid', @hash, 'PIC', 1),
  (@cbg3, NULL, 'PIC Surabaya Demo', 'demo.pic3', 'demo.pic3@example.invalid', @hash, 'PIC', 1),
  (@cbg1, @not1, 'Notaris Demo Jakarta', 'demo.notaris', 'demo.notaris@example.invalid', @hash, 'NOTARIS', 1)
ON DUPLICATE KEY UPDATE
  nama = VALUES(nama),
  cabang_id = VALUES(cabang_id),
  notaris_id = VALUES(notaris_id),
  role = VALUES(role),
  password_hash = VALUES(password_hash),
  aktif = 1;

SET @demo_pusat = (SELECT id FROM users WHERE username = 'demo.pusat');
SET @demo_cbg2 = (SELECT id FROM users WHERE username = 'demo.cabang2');
SET @demo_cbg3 = (SELECT id FROM users WHERE username = 'demo.cabang3');
SET @demo_karyawan = (SELECT id FROM users WHERE username = 'demo.karyawan');
SET @demo_marketing = (SELECT id FROM users WHERE username = 'demo.marketing');
SET @demo_koor = (SELECT id FROM users WHERE username = 'demo.koor');
SET @demo_pic = (SELECT id FROM users WHERE username = 'demo.pic');

-- Rapikan status lama yang tidak dikenal aplikasi.
UPDATE jaminan
SET status_dokumen = 'PENGIKATAN'
WHERE status_dokumen = 'PROSES_PENGIKATAN';

-- ----------------------------------------------------------------------------
-- Jaminan presentasi (29 baris, tersebar di 3 cabang dan semua status)
-- ----------------------------------------------------------------------------
INSERT INTO jaminan
  (no_akad, nama_anggota, nominal_pby, cabang_id, created_by, no_serah_terima,
   tgl_penyerahan, jalur_proses, status_dokumen, koor_id, tgl_cek_koor,
   tgl_verifikasi, tgl_masuk_brankas, brankas_by, checklist_fisik, catatan)
VALUES
  ('DEMO-AKD-101', 'Rizky Pratama', 120000000, @cbg2, @demo_cbg2, 'STT-DEMO-101',
   DATE_SUB(CURRENT_DATE, INTERVAL 3 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-102', 'Siti Nurhaliza', 85000000, @cbg2, @demo_cbg2, 'STT-DEMO-102',
   DATE_SUB(CURRENT_DATE, INTERVAL 2 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-103', 'Agus Setiawan', 200000000, @cbg2, @demo_cbg2, 'STT-DEMO-103',
   DATE_SUB(CURRENT_DATE, INTERVAL 1 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP","Sertifikat"]', NULL),
  ('DEMO-AKD-104', 'Dewi Anggraini', 150000000, @cbg2, @demo_cbg2, 'STT-DEMO-104',
   DATE_SUB(CURRENT_DATE, INTERVAL 8 DAY), 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-105', 'Fajar Nugroho', 175000000, @cbg2, @demo_cbg2, 'STT-DEMO-105',
   DATE_SUB(CURRENT_DATE, INTERVAL 7 DAY), 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT',
   NULL, NULL, NULL, NULL, NULL, '["KTP","Sertifikat"]', NULL),
  ('DEMO-AKD-106', 'Lina Marlina', 95000000, @cbg2, @demo_cbg2, 'STT-DEMO-106',
   DATE_SUB(CURRENT_DATE, INTERVAL 12 DAY), 'NON_PENGIKATAN', 'NON_PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 10 DAY), NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-107', 'Bayu Saputra', 110000000, @cbg2, @demo_cbg2, 'STT-DEMO-107',
   DATE_SUB(CURRENT_DATE, INTERVAL 11 DAY), 'NON_PENGIKATAN', 'NON_PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 9 DAY), NULL, NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-108', 'Nanda Kusuma', 65000000, @cbg2, @demo_cbg2, 'STT-DEMO-108',
   DATE_SUB(CURRENT_DATE, INTERVAL 15 DAY), 'NON_PENGIKATAN', 'SIAP_DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 13 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY), NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-109', 'Rina Kartika', 70000000, @cbg2, @demo_cbg2, 'STT-DEMO-109',
   DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY), 'NON_PENGIKATAN', 'DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 18 DAY), DATE_SUB(NOW(), INTERVAL 10 DAY),
   DATE_SUB(NOW(), INTERVAL 8 DAY), @demo_cbg2, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-110', 'Hendra Wijaya', 250000000, @cbg2, @demo_pusat, 'STT-DEMO-110',
   DATE_SUB(CURRENT_DATE, INTERVAL 18 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 16 DAY), NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-111', 'Maya Indah', 300000000, @cbg2, @demo_pusat, 'STT-DEMO-111',
   DATE_SUB(CURRENT_DATE, INTERVAL 16 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 14 DAY), NULL, NULL, NULL, '["KTP","Sertifikat"]', NULL),
  ('DEMO-AKD-112', 'Doni Setiawan', 180000000, @cbg2, @demo_pusat, 'STT-DEMO-112',
   DATE_SUB(CURRENT_DATE, INTERVAL 14 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 12 DAY), NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-113', 'Putri Ayu', 220000000, @cbg2, @demo_pusat, 'STT-DEMO-113',
   DATE_SUB(CURRENT_DATE, INTERVAL 13 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 11 DAY), NULL, NULL, NULL, '["KTP","Sertifikat"]', NULL),
  ('DEMO-AKD-114', 'Eko Prasetyo', 275000000, @cbg2, @demo_pusat, 'STT-DEMO-114',
   DATE_SUB(CURRENT_DATE, INTERVAL 22 DAY), 'PENGIKATAN', 'SIAP_DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 20 DAY), NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-115', 'Sri Wahyuni', 195000000, @cbg2, @demo_pusat, 'STT-DEMO-115',
   DATE_SUB(CURRENT_DATE, INTERVAL 28 DAY), 'PENGIKATAN', 'DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 26 DAY), NULL, DATE_SUB(NOW(), INTERVAL 20 DAY),
   @demo_pusat, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-116', 'Taufik Hidayat', 130000000, @cbg2, @demo_pusat, 'STT-DEMO-116',
   DATE_SUB(CURRENT_DATE, INTERVAL 9 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 8 DAY), NULL, NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-117', 'Intan Permata', 160000000, @cbg2, @demo_cbg2, 'STT-DEMO-117',
   DATE_SUB(CURRENT_DATE, INTERVAL 6 DAY), 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-118', 'Rudi Hartono', 90000000, @cbg2, @demo_cbg2, 'STT-DEMO-118',
   CURRENT_DATE, 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-201', 'Yusuf Maulana', 140000000, @cbg3, @demo_cbg3, 'STT-DEMO-201',
   DATE_SUB(CURRENT_DATE, INTERVAL 3 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-202', 'Ayu Lestari', 175000000, @cbg3, @demo_cbg3, 'STT-DEMO-202',
   DATE_SUB(CURRENT_DATE, INTERVAL 8 DAY), 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT',
   NULL, NULL, NULL, NULL, NULL, '["KTP","Sertifikat"]', NULL),
  ('DEMO-AKD-203', 'Bambang Suryo', 210000000, @cbg3, @demo_cbg3, 'STT-DEMO-203',
   DATE_SUB(CURRENT_DATE, INTERVAL 12 DAY), 'NON_PENGIKATAN', 'NON_PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 10 DAY), NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-204', 'Citra Kirana', 125000000, @cbg3, @demo_cbg3, 'STT-DEMO-204',
   DATE_SUB(CURRENT_DATE, INTERVAL 16 DAY), 'NON_PENGIKATAN', 'SIAP_DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 14 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY), NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-205', 'Dian Sastro', 280000000, @cbg3, @demo_pusat, 'STT-DEMO-205',
   DATE_SUB(CURRENT_DATE, INTERVAL 15 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 13 DAY), NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-206', 'Farhan Maulana', 320000000, @cbg3, @demo_pusat, 'STT-DEMO-206',
   DATE_SUB(CURRENT_DATE, INTERVAL 30 DAY), 'PENGIKATAN', 'DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 28 DAY), NULL, DATE_SUB(NOW(), INTERVAL 22 DAY),
   @demo_pusat, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-207', 'Gita Savitri', 155000000, @cbg3, @demo_cbg3, 'STT-DEMO-207',
   DATE_SUB(CURRENT_DATE, INTERVAL 1 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-208', 'Hana Aliya', 190000000, @cbg3, @demo_cbg3, 'STT-DEMO-208',
   DATE_SUB(CURRENT_DATE, INTERVAL 7 DAY), 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT',
   NULL, NULL, NULL, NULL, NULL, '["KTP","KK"]', NULL),
  ('DEMO-AKD-301', 'Indra Gunawan', 100000000, @cbg1, @demo_pusat, 'STT-DEMO-301',
   DATE_SUB(CURRENT_DATE, INTERVAL 2 DAY), 'BELUM_DITENTUKAN', 'DITERIMA_CABANG',
   NULL, NULL, NULL, NULL, NULL, '["KTP"]', NULL),
  ('DEMO-AKD-302', 'Joko Widodo', 260000000, @cbg1, @demo_pusat, 'STT-DEMO-302',
   DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY), 'PENGIKATAN', 'PENGIKATAN',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 18 DAY), NULL, NULL, NULL, '["KTP","KK","Sertifikat"]', NULL),
  ('DEMO-AKD-303', 'Kirana Maharani', 145000000, @cbg1, @demo_pusat, 'STT-DEMO-303',
   DATE_SUB(CURRENT_DATE, INTERVAL 25 DAY), 'NON_PENGIKATAN', 'DI_BRANKAS',
   @demo_koor, DATE_SUB(NOW(), INTERVAL 24 DAY), DATE_SUB(NOW(), INTERVAL 20 DAY),
   DATE_SUB(NOW(), INTERVAL 18 DAY), @demo_pusat, '["KTP","KK"]', NULL)
ON DUPLICATE KEY UPDATE no_akad = VALUES(no_akad);

-- ----------------------------------------------------------------------------
-- Riwayat ekspedisi (variasi tahap, bentuk dokumen, dan status)
-- ----------------------------------------------------------------------------
INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi,
   status_pengiriman, created_by)
SELECT j.id, d.tahap, d.bentuk, @demo_pic, 'Andi Saputra',
       DATE_SUB(NOW(), INTERVAL d.hari DAY), d.status, @demo_pusat
FROM jaminan j
INNER JOIN (
  SELECT 'DEMO-AKD-104' AS no_akad, 'KE_PUSAT' AS tahap, 'FISIK' AS bentuk, 'DITERIMA' AS status, 7 AS hari
  UNION ALL SELECT 'DEMO-AKD-105', 'KE_PUSAT', 'DIGITAL', 'DIKIRIM', 5
  UNION ALL SELECT 'DEMO-AKD-106', 'KE_PUSAT', 'FISIK_DAN_DIGITAL', 'DITERIMA', 10
  UNION ALL SELECT 'DEMO-AKD-107', 'KE_PUSAT', 'FISIK', 'DITERIMA', 9
  UNION ALL SELECT 'DEMO-AKD-108', 'KE_PUSAT', 'FISIK', 'DITERIMA', 13
  UNION ALL SELECT 'DEMO-AKD-109', 'KE_PUSAT', 'FISIK', 'DITERIMA', 18
  UNION ALL SELECT 'DEMO-AKD-110', 'KE_PUSAT', 'FISIK', 'DITERIMA', 16
  UNION ALL SELECT 'DEMO-AKD-111', 'KE_PUSAT', 'DIGITAL', 'DITERIMA', 14
  UNION ALL SELECT 'DEMO-AKD-112', 'KE_PUSAT', 'FISIK_DAN_DIGITAL', 'DITERIMA', 12
  UNION ALL SELECT 'DEMO-AKD-113', 'KE_PUSAT', 'FISIK', 'DITERIMA', 11
  UNION ALL SELECT 'DEMO-AKD-114', 'KE_PUSAT', 'FISIK', 'DITERIMA', 20
  UNION ALL SELECT 'DEMO-AKD-115', 'KE_PUSAT', 'FISIK', 'DITERIMA', 26
  UNION ALL SELECT 'DEMO-AKD-116', 'KE_PUSAT', 'DIGITAL', 'MENUNGGU', 6
  UNION ALL SELECT 'DEMO-AKD-117', 'KE_PUSAT', 'FISIK', 'TERKENDALA', 4
  UNION ALL SELECT 'DEMO-AKD-202', 'KE_PUSAT', 'FISIK', 'DITERIMA', 6
  UNION ALL SELECT 'DEMO-AKD-203', 'KE_PUSAT', 'DIGITAL', 'DITERIMA', 10
  UNION ALL SELECT 'DEMO-AKD-204', 'KE_PUSAT', 'FISIK_DAN_DIGITAL', 'DITERIMA', 14
  UNION ALL SELECT 'DEMO-AKD-205', 'KE_PUSAT', 'FISIK', 'DITERIMA', 13
  UNION ALL SELECT 'DEMO-AKD-206', 'KE_PUSAT', 'FISIK', 'DITERIMA', 28
  UNION ALL SELECT 'DEMO-AKD-208', 'KE_PUSAT', 'DIGITAL', 'DIKIRIM', 5
  UNION ALL SELECT 'DEMO-AKD-302', 'KE_PUSAT', 'FISIK', 'DITERIMA', 18
  UNION ALL SELECT 'DEMO-AKD-303', 'KE_PUSAT', 'DIGITAL', 'DITERIMA', 23
  UNION ALL SELECT 'DEMO-AKD-110', 'EKS_1_PUSAT_KE_PIC', 'FISIK', 'DITERIMA', 14
  UNION ALL SELECT 'DEMO-AKD-110', 'EKS_2_PIC_KE_CABANG', 'FISIK', 'DIKIRIM', 12
  UNION ALL SELECT 'DEMO-AKD-111', 'EKS_1_PUSAT_KE_PIC', 'DIGITAL', 'DITERIMA', 12
  UNION ALL SELECT 'DEMO-AKD-111', 'EKS_2_PIC_KE_CABANG', 'DIGITAL', 'DITERIMA', 10
  UNION ALL SELECT 'DEMO-AKD-112', 'EKS_1_PUSAT_KE_PIC', 'FISIK_DAN_DIGITAL', 'TERKENDALA', 10
  UNION ALL SELECT 'DEMO-AKD-114', 'EKS_1_PUSAT_KE_PIC', 'FISIK', 'DITERIMA', 18
  UNION ALL SELECT 'DEMO-AKD-114', 'EKS_2_PIC_KE_CABANG', 'FISIK', 'DITERIMA', 16
  UNION ALL SELECT 'DEMO-AKD-114', 'EKS_3_CABANG_KE_NOTARIS', 'FISIK', 'DITERIMA', 14
  UNION ALL SELECT 'DEMO-AKD-115', 'EKS_3_CABANG_KE_NOTARIS', 'FISIK', 'DITERIMA', 24
  UNION ALL SELECT 'DEMO-AKD-205', 'EKS_1_PUSAT_KE_PIC', 'FISIK', 'DITERIMA', 12
  UNION ALL SELECT 'DEMO-AKD-206', 'EKS_3_CABANG_KE_NOTARIS', 'FISIK', 'DITERIMA', 26
  UNION ALL SELECT 'DEMO-AKD-302', 'EKS_1_PUSAT_KE_PIC', 'DIGITAL', 'DITERIMA', 16
  UNION ALL SELECT 'DEMO-AKD-302', 'EKS_2_PIC_KE_CABANG', 'DIGITAL', 'DITERIMA', 14
) AS d ON d.no_akad = j.no_akad
WHERE NOT EXISTS (
  SELECT 1 FROM ekspedisi_logs e
  WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = d.tahap
);

-- ----------------------------------------------------------------------------
-- Pengikatan + pembayaran (variasi notaris, cek akta, dan status bayar)
-- ----------------------------------------------------------------------------
INSERT INTO pengikatan
  (jaminan_id, jenis_pengikatan_id, notaris_id, biaya_pengikatan, tgl_daftar,
   status_notaris, tgl_kirim_alhuda, status_cek_akta, catatan_cek_akta,
   pic_selesai_id, nama_pic_selesai, tgl_jadi, created_by)
SELECT j.id, d.jenis, d.notaris, d.biaya,
       DATE_SUB(CURRENT_DATE, INTERVAL d.daftar_hari DAY),
       d.status_notaris,
       CASE WHEN d.alhuda_hari IS NULL THEN NULL
            ELSE DATE_SUB(CURRENT_DATE, INTERVAL d.alhuda_hari DAY) END,
       d.cek,
       NULLIF(d.catatan, ''),
       CASE WHEN d.jadi_hari IS NULL THEN NULL ELSE @demo_pic END,
       CASE WHEN d.jadi_hari IS NULL THEN NULL ELSE 'Andi Saputra' END,
       CASE WHEN d.jadi_hari IS NULL THEN NULL
            ELSE DATE_SUB(CURRENT_DATE, INTERVAL d.jadi_hari DAY) END,
       @demo_pusat
FROM jaminan j
INNER JOIN (
  SELECT 'DEMO-AKD-114' AS no_akad, @jenis_apht AS jenis, @not2 AS notaris, 2200000 AS biaya,
         20 AS daftar_hari, 'SELESAI_NOTARIS' AS status_notaris, 18 AS alhuda_hari,
         'SESUAI' AS cek, 'Akta sudah sesuai dan siap diarsipkan.' AS catatan, 2 AS jadi_hari
  UNION ALL SELECT 'DEMO-AKD-115', @jenis_skmht, @not2, 1600000, 26, 'SELESAI_NOTARIS', 24, 'SESUAI', 'Dokumen lengkap.', 5
  UNION ALL SELECT 'DEMO-AKD-206', @jenis_fidusia, @not3, 2600000, 28, 'SELESAI_NOTARIS', 26, 'SESUAI', 'Sertifikat fidusia selesai.', 7
  UNION ALL SELECT 'DEMO-AKD-110', @jenis_skmht, @not2, 1500000, 16, 'TERDAFTAR', NULL, 'BELUM_CEK', '', NULL
  UNION ALL SELECT 'DEMO-AKD-111', @jenis_apht, @not2, 2000000, 14, 'PROSES_NOTARIS', 12, 'BELUM_CEK', '', NULL
  UNION ALL SELECT 'DEMO-AKD-112', @jenis_apht, @not2, 1800000, 12, 'PROSES_NOTARIS', 10, 'REVISI', 'Berkas KTP kurang jelas, mohon dilengkapi.', NULL
  UNION ALL SELECT 'DEMO-AKD-113', @jenis_fidusia, @not3, 2500000, 11, 'SELESAI_NOTARIS', 9, 'BELUM_CEK', '', NULL
  UNION ALL SELECT 'DEMO-AKD-116', @jenis_roya, @not1, 1400000, 8, 'TERDAFTAR', NULL, 'BELUM_CEK', '', NULL
  UNION ALL SELECT 'DEMO-AKD-205', @jenis_apht, @not3, 2100000, 13, 'PROSES_NOTARIS', 11, 'MENUNGGU', '', NULL
  UNION ALL SELECT 'DEMO-AKD-302', @jenis_apht, @not1, 2300000, 18, 'PROSES_NOTARIS', 16, 'BELUM_CEK', '', NULL
) AS d ON d.no_akad = j.no_akad
WHERE NOT EXISTS (
  SELECT 1 FROM pengikatan p WHERE p.jaminan_id = j.id
);

INSERT INTO pembayaran_pengikatan
  (pengikatan_id, nominal_bayar, status_pembayaran, tgl_bayar, bukti_bayar_url, updated_by)
SELECT p.id, d.nominal, d.status,
       CASE WHEN d.bayar_hari IS NULL THEN NULL
            ELSE DATE_SUB(CURRENT_DATE, INTERVAL d.bayar_hari DAY) END,
       NULL, @demo_pusat
FROM pengikatan p
INNER JOIN jaminan j ON j.id = p.jaminan_id
INNER JOIN (
  SELECT 'DEMO-AKD-113' AS no_akad, 2500000 AS nominal, 'LUNAS' AS status, 4 AS bayar_hari
  UNION ALL SELECT 'DEMO-AKD-110', 0, 'BELUM_BAYAR', NULL
  UNION ALL SELECT 'DEMO-AKD-111', 2000000, 'MENUNGGU_KONFIRMASI', 3
  UNION ALL SELECT 'DEMO-AKD-112', 900000, 'SEBAGIAN', 5
  UNION ALL SELECT 'DEMO-AKD-114', 2200000, 'LUNAS', 6
  UNION ALL SELECT 'DEMO-AKD-115', 1600000, 'LUNAS', 10
  UNION ALL SELECT 'DEMO-AKD-116', 0, 'BELUM_BAYAR', NULL
  UNION ALL SELECT 'DEMO-AKD-205', 2100000, 'MENUNGGU_KONFIRMASI', 2
  UNION ALL SELECT 'DEMO-AKD-206', 2600000, 'LUNAS', 12
  UNION ALL SELECT 'DEMO-AKD-302', 1000000, 'SEBAGIAN', 8
) AS d ON d.no_akad = j.no_akad
WHERE NOT EXISTS (
  SELECT 1 FROM pembayaran_pengikatan b WHERE b.pengikatan_id = p.id
);

-- ----------------------------------------------------------------------------
-- Notifikasi in-app demo (jika tabel notifications sudah dimigrasikan).
-- ----------------------------------------------------------------------------
SET @demo_pic2 = (SELECT id FROM users WHERE username = 'demo.pic2');
SET @demo_pic3 = (SELECT id FROM users WHERE username = 'demo.pic3');

INSERT INTO notifications (user_id, title, message, type, ref_table, ref_id)
SELECT @demo_pic, 'Tugas pengiriman menunggu',
       'Jaminan DEMO-AKD-116 menunggu diambil di kantor cabang dan dikirim ke Kantor Pusat.',
       'EKSPEDISI', 'ekspedisi_logs', e.id
FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad = 'DEMO-AKD-116' AND e.tahap_ekspedisi = 'KE_PUSAT'
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = @demo_pic AND n.ref_table = 'ekspedisi_logs'
      AND n.ref_id = e.id AND n.type = 'EKSPEDISI'
  );

INSERT INTO notifications (user_id, title, message, type, ref_table, ref_id)
SELECT @demo_pusat, 'Kiriman menuju kantor pusat',
       'Jaminan DEMO-AKD-105 sedang dalam perjalanan ke Kantor Pusat.',
       'EKSPEDISI', 'ekspedisi_logs', e.id
FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad = 'DEMO-AKD-105' AND e.tahap_ekspedisi = 'KE_PUSAT'
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = @demo_pusat AND n.ref_table = 'ekspedisi_logs'
      AND n.ref_id = e.id AND n.type = 'EKSPEDISI_INFO'
  );

SELECT 'seed_presentation selesai' AS status,
       (SELECT COUNT(*) FROM jaminan WHERE no_akad LIKE 'DEMO-AKD-%') AS jaminan_demo,
       (SELECT COUNT(*) FROM users WHERE username LIKE 'demo.%') AS akun_demo,
       (SELECT COUNT(*) FROM notifications) AS notifikasi_demo;
