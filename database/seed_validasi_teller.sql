-- =============================================================================
-- Data demo untuk dashboard Validasi Berkas (Teller).
--
-- Menambah antrean DIAJUKAN & REVISI pada Cabang Bandung dan Surabaya, serta
-- mengisi tgl_validasi untuk berkas lama yang sudah melewati tahap validasi
-- agar ikut tampil di bagian Riwayat validasi.
--
-- Additive & idempotent (prefiks DEMO-VAL-), aman dijalankan berulang:
--   mysql -u root jaminan_legal_db < database/seed_validasi_teller.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

SET @cbg2 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-02' LIMIT 1);
SET @cbg3 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-03' LIMIT 1);
SET @mkt2 = (SELECT id FROM users WHERE username = 'marketing.a' LIMIT 1);
SET @mkt3 = (SELECT id FROM users WHERE username = 'marketing.b' LIMIT 1);

INSERT INTO jaminan
  (no_akad, nama_anggota, nominal_pby, cabang_id, created_by, no_serah_terima,
   tgl_penyerahan, tgl_akad, jenis_jaminan, identitas_jaminan, status_akad,
   status_dokumen, checklist_fisik, catatan, catatan_revisi)
VALUES
  ('DEMO-VAL-201', 'Andi Wijaya', 135000000, @cbg2, @mkt2, 'STT-VAL-201',
   DATE_SUB(CURRENT_DATE, INTERVAL 1 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 20 DAY),
   'SHM', 'SHM No. 1234 a.n. Andi Wijaya', 'AKTIF', 'DIAJUKAN',
   '["KTP","KK","Sertifikat"]', NULL, NULL),
  ('DEMO-VAL-202', 'Bella Safira', 98000000, @cbg2, @mkt2, 'STT-VAL-202',
   DATE_SUB(CURRENT_DATE, INTERVAL 2 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 25 DAY),
   'BPKB', 'BPKB B 5678 KL a.n. Bella Safira', 'AKTIF', 'DIAJUKAN',
   '["KTP","BPKB"]', NULL, NULL),
  ('DEMO-VAL-203', 'Candra Kurnia', 172000000, @cbg2, @mkt2, 'STT-VAL-203',
   DATE_SUB(CURRENT_DATE, INTERVAL 5 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 30 DAY),
   'SHGB', 'SHGB No. 987 a.n. Candra Kurnia', 'AKTIF', 'REVISI',
   '["KTP","KK","Sertifikat"]', NULL,
   'Scan KTP kurang jelas, mohon unggah ulang.'),
  ('DEMO-VAL-301', 'Dewi Puspita', 145000000, @cbg3, @mkt3, 'STT-VAL-301',
   DATE_SUB(CURRENT_DATE, INTERVAL 1 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 18 DAY),
   'SHM', 'SHM No. 4567 a.n. Dewi Puspita', 'AKTIF', 'DIAJUKAN',
   '["KTP","KK","Sertifikat"]', NULL, NULL),
  ('DEMO-VAL-302', 'Eko Saputro', 88000000, @cbg3, @mkt3, 'STT-VAL-302',
   DATE_SUB(CURRENT_DATE, INTERVAL 3 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 22 DAY),
   'BPKB', 'BPKB L 9012 MN a.n. Eko Saputro', 'AKTIF', 'DIAJUKAN',
   '["KTP","BPKB"]', NULL, NULL),
  ('DEMO-VAL-303', 'Fitri Handayani', 210000000, @cbg3, @mkt3, 'STT-VAL-303',
   DATE_SUB(CURRENT_DATE, INTERVAL 4 DAY), DATE_SUB(CURRENT_DATE, INTERVAL 28 DAY),
   'SHGB', 'SHGB No. 654 a.n. Fitri Handayani', 'AKTIF', 'REVISI',
   '["KTP","KK","Sertifikat"]', NULL,
   'Nomor sertifikat belum sesuai dengan data Apk Pby.')
ON DUPLICATE KEY UPDATE no_akad = VALUES(no_akad);

-- Lengkapi tanggal validasi berkas yang sudah melewati tahap Teller agar
-- masuk ke riwayat dengan tanggal yang wajar (fallback: tgl_verifikasi atau
-- tgl_penyerahan).
UPDATE jaminan
SET tgl_validasi = COALESCE(tgl_validasi, tgl_verifikasi, TIMESTAMP(tgl_penyerahan))
WHERE status_dokumen NOT IN ('DRAFT', 'DIAJUKAN', 'REVISI')
  AND tgl_validasi IS NULL;

SELECT 'seed_validasi_teller selesai' AS status,
       SUM(status_dokumen = 'DIAJUKAN') AS antrean_diajukan,
       SUM(status_dokumen = 'REVISI') AS berkas_revisi,
       SUM(tgl_validasi IS NOT NULL
           AND status_dokumen NOT IN ('DRAFT', 'DIAJUKAN', 'REVISI')) AS riwayat_validasi
FROM jaminan;
