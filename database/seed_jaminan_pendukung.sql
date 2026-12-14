-- =============================================================================
-- Data dummy untuk kolom data pendukung jaminan (jenis/identitas/status/tgl akad)
-- sekaligus agar berkas muncul di dashboard Marketing & Teller.
--
-- Kolom yang diisi:
--   jenis_jaminan, identitas_jaminan, status_akad, tgl_akad
--
-- Berkas dibuat oleh akun MARKETING (pby.marketing) pada cabang CBG-PBY sehingga
-- tampil di dashboard Marketing (menu "Berkas saya"). Beberapa berkas berstatus
-- DIAJUKAN sehingga muncul pada antrean dashboard Teller/Karyawan pada cabang
-- yang sama (pby.karyawan).
--
-- Idempotent: aman dijalankan berulang (memakai ON DUPLICATE KEY pada no_akad).
--
-- Jalankan SETELAH database/migrate_jaminan_pendukung.sql:
--   mysql -u root jaminan_legal_db < database/seed_jaminan_pendukung.sql
--
-- Hapus dengan: database/reset_jaminan_pendukung.sql
-- Akun demo (password: password):
--   pby.marketing  MARKETING  (Cabang Demo Jaminan)
--   pby.karyawan   KARYAWAN   (Cabang Demo Jaminan)
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

-- Cabang khusus data uji
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-PBY', 'Cabang Demo Jaminan', 'Cabang data dummy data pendukung jaminan'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-PBY');

SET @cbg = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-PBY' LIMIT 1);
SET @hash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi'; -- "password"

-- Akun Marketing & Karyawan untuk cabang uji
INSERT INTO users (cabang_id, notaris_id, nama, username, email, password_hash, role, aktif)
SELECT @cbg, NULL, 'Marketing Demo Jaminan', 'pby.marketing',
       'pby.marketing@example.invalid', @hash, 'MARKETING', 1
WHERE NOT EXISTS (SELECT 1 FROM users WHERE username = 'pby.marketing');

INSERT INTO users (cabang_id, notaris_id, nama, username, email, password_hash, role, aktif)
SELECT @cbg, NULL, 'Karyawan Demo Jaminan', 'pby.karyawan',
       'pby.karyawan@example.invalid', @hash, 'KARYAWAN', 1
WHERE NOT EXISTS (SELECT 1 FROM users WHERE username = 'pby.karyawan');

SET @mkt = (SELECT id FROM users WHERE username = 'pby.marketing' LIMIT 1);

-- Berkas dummy dengan data pendukung lengkap
INSERT INTO jaminan
  (no_akad, nama_anggota, nominal_pby, cabang_id, created_by, no_serah_terima,
   tgl_penyerahan, tgl_akad, jenis_jaminan, identitas_jaminan, status_akad,
   jalur_proses, status_dokumen, checklist_fisik, catatan, catatan_revisi)
VALUES
  ('DUMMY-PBY-001', 'Rizky Pratama', 120000000, @cbg, @mkt, 'STT-PBY-001',
   DATE_SUB(CURRENT_DATE, INTERVAL 2 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 40 DAY),
   'SHM', 'SHM No. 4021/Desa Sukamaju a.n. Rizky Pratama', 'AKTIF',
   'BELUM_DITENTUKAN', 'DRAFT', '["KTP","KK","Sertifikat asli"]',
   'Pengajuan pembiayaan modal usaha', NULL),

  ('DUMMY-PBY-002', 'Siti Nurhaliza', 85000000, @cbg, @mkt, 'STT-PBY-002',
   DATE_SUB(CURRENT_DATE, INTERVAL 4 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 30 DAY),
   'BPKB', 'BPKB No. F-2233-AB a.n. Siti Nurhaliza (Motor Honda Vario)', 'REALISASI',
   'BELUM_DITENTUKAN', 'REVISI', '["KTP","KK","BPKB"]',
   'Pembiayaan kendaraan bermotor', 'Nomor rangka pada BPKB belum sesuai, mohon dicek ulang.'),

  ('DUMMY-PBY-003', 'Agus Setiawan', 200000000, @cbg, @mkt, 'STT-PBY-003',
   DATE_SUB(CURRENT_DATE, INTERVAL 5 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY),
   'SHGB', 'SHGB No. 1187/Kel. Cibiru a.n. Agus Setiawan', 'PENCAIRAN',
   'BELUM_DITENTUKAN', 'DIAJUKAN', '["KTP","KK","Sertifikat asli","IMB"]',
   'Pembiayaan renovasi rumah', NULL),

  ('DUMMY-PBY-004', 'Dewi Anggraini', 150000000, @cbg, @mkt, 'STT-PBY-004',
   DATE_SUB(CURRENT_DATE, INTERVAL 6 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 12 DAY),
   'BPKB', 'BPKB No. B-9988-XY a.n. Dewi Anggraini (Mobil Toyota Avanza)', 'AKTIF',
   'BELUM_DITENTUKAN', 'DIAJUKAN', '["KTP","KK","BPKB"]',
   'Pembiayaan multiguna', NULL),

  ('DUMMY-PBY-005', 'Fajar Nugroho', 175000000, @cbg, @mkt, 'STT-PBY-005',
   DATE_SUB(CURRENT_DATE, INTERVAL 7 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 6 DAY),
   'DEPOSITO', 'Deposito No. DEP-77120 a.n. Fajar Nugroho', 'REALISASI',
   'BELUM_DITENTUKAN', 'DIAJUKAN', '["KTP","Bilyet deposito"]',
   'Jaminan deposito berjangka', NULL),

  ('DUMMY-PBY-006', 'Lina Marlina', 95000000, @cbg, @mkt, 'STT-PBY-006',
   DATE_SUB(CURRENT_DATE, INTERVAL 1 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 3 DAY),
   'LAINNYA', 'Girik No. 0071/Desa Makmur a.n. Lina Marlina', 'LUNAS',
   'BELUM_DITENTUKAN', 'DRAFT', '["KTP","Girik"]',
   'Pembiayaan jangka pendek', NULL)
ON DUPLICATE KEY UPDATE
  nama_anggota = VALUES(nama_anggota),
  nominal_pby = VALUES(nominal_pby),
  cabang_id = VALUES(cabang_id),
  created_by = VALUES(created_by),
  no_serah_terima = VALUES(no_serah_terima),
  tgl_penyerahan = VALUES(tgl_penyerahan),
  tgl_akad = VALUES(tgl_akad),
  jenis_jaminan = VALUES(jenis_jaminan),
  identitas_jaminan = VALUES(identitas_jaminan),
  status_akad = VALUES(status_akad),
  jalur_proses = VALUES(jalur_proses),
  status_dokumen = VALUES(status_dokumen),
  checklist_fisik = VALUES(checklist_fisik),
  catatan = VALUES(catatan),
  catatan_revisi = VALUES(catatan_revisi);

SELECT 'seed_jaminan_pendukung selesai' AS status,
       (SELECT COUNT(*) FROM jaminan WHERE no_akad LIKE 'DUMMY-PBY-%') AS jumlah_berkas;
