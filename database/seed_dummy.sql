USE jaminan_legal_db;
SET NAMES utf8mb4;

INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
VALUES ('DUMMY-01', 'Cabang Uji Coba', 'Data dummy - hapus sebelum penggunaan nyata')
ON DUPLICATE KEY UPDATE nama_cabang = VALUES(nama_cabang);

SET @cabang_id = (SELECT id FROM cabang WHERE kode_cabang = 'DUMMY-01');

INSERT INTO users (cabang_id, nama, username, email, password_hash, role)
VALUES
  (@cabang_id, 'Admin Dummy', 'dummy.admin', 'dummy.admin@example.invalid',
   '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'ADMIN_CABANG'),
  (@cabang_id, 'Koordinator Dummy', 'dummy.koor', 'dummy.koor@example.invalid',
   '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'KOORDINATOR'),
  (@cabang_id, 'PIC Dummy', 'dummy.pic', 'dummy.pic@example.invalid',
   '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'PIC')
ON DUPLICATE KEY UPDATE nama = VALUES(nama);

SET @admin_id = (SELECT id FROM users WHERE username = 'dummy.admin');
SET @koor_id = (SELECT id FROM users WHERE username = 'dummy.koor');
SET @pic_id = (SELECT id FROM users WHERE username = 'dummy.pic');

INSERT INTO notaris (nama, nama_kantor)
SELECT 'Notaris Dummy', 'Kantor Notaris Uji Coba'
WHERE NOT EXISTS (SELECT 1 FROM notaris WHERE nama = 'Notaris Dummy');
SET @notaris_id = (SELECT id FROM notaris WHERE nama = 'Notaris Dummy' LIMIT 1);
SET @jenis_id = (SELECT id FROM master_jenis_pengikatan WHERE kode = 'SKMHT');

INSERT INTO jaminan
  (no_akad, nama_anggota, nominal_pby, cabang_id, created_by, no_serah_terima,
   tgl_penyerahan, jalur_proses, status_dokumen, koor_id, tgl_cek_koor,
   tgl_verifikasi, tgl_masuk_brankas, brankas_by)
VALUES
  ('DUMMY-AKAD-001', 'Anggota Uji Coba Satu', 25000000, @cabang_id, @admin_id, 'DUMMY-STT-001',
   CURRENT_DATE, 'BELUM_DITENTUKAN', 'DITERIMA_CABANG', NULL, NULL, NULL, NULL, NULL),
  ('DUMMY-AKAD-002', 'Anggota Uji Coba Dua', 37500000, @cabang_id, @admin_id, 'DUMMY-STT-002',
   CURRENT_DATE, 'BELUM_DITENTUKAN', 'DIKIRIM_KE_PUSAT', NULL, NULL, NULL, NULL, NULL),
  ('DUMMY-AKAD-003', 'Anggota Uji Coba Tiga', 50000000, @cabang_id, @admin_id, 'DUMMY-STT-003',
   CURRENT_DATE, 'NON_PENGIKATAN', 'DI_BRANKAS', @koor_id, NOW(), NOW(), NOW(), @admin_id),
  ('DUMMY-AKAD-004', 'Anggota Uji Coba Empat', 65000000, @cabang_id, @admin_id, 'DUMMY-STT-004',
   CURRENT_DATE, 'PENGIKATAN', 'PENGIKATAN', @koor_id, NOW(), NULL, NULL, NULL),
  ('DUMMY-AKAD-005', 'Anggota Uji Coba Lima', 27500000, @cabang_id, @admin_id, 'DUMMY-STT-005',
   CURRENT_DATE, 'NON_PENGIKATAN', 'NON_PENGIKATAN', @koor_id, NOW(), NULL, NULL, NULL),
  ('DUMMY-AKAD-006', 'Anggota Uji Coba Enam', 32500000, @cabang_id, @admin_id, 'DUMMY-STT-006',
   CURRENT_DATE, 'NON_PENGIKATAN', 'SIAP_DI_BRANKAS', @koor_id, NOW(), NOW(), NULL, NULL),
  ('DUMMY-AKAD-007', 'Anggota Uji Coba Tujuh', 72500000, @cabang_id, @admin_id, 'DUMMY-STT-007',
   CURRENT_DATE, 'PENGIKATAN', 'PENGIKATAN', @koor_id, NOW(), NULL, NULL, NULL),
  ('DUMMY-AKAD-008', 'Anggota Uji Coba Delapan', 85000000, @cabang_id, @admin_id, 'DUMMY-STT-008',
   CURRENT_DATE, 'PENGIKATAN', 'PENGIKATAN', @koor_id, NOW(), NULL, NULL, NULL)
ON DUPLICATE KEY UPDATE no_akad = VALUES(no_akad);

INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi, status_pengiriman, created_by)
SELECT j.id, 'KE_PUSAT', 'FISIK', @pic_id, 'PIC Dummy', NOW(), 'DITERIMA', @admin_id
FROM jaminan j
WHERE j.no_akad = 'DUMMY-AKAD-002'
  AND NOT EXISTS (
    SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = 'KE_PUSAT'
  );

INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi, status_pengiriman, created_by)
SELECT j.id, 'KE_PUSAT', 'DIGITAL', @pic_id, 'PIC Dummy', NOW(), 'MENUNGGU', @admin_id
FROM jaminan j
WHERE j.no_akad = 'DUMMY-AKAD-001'
  AND NOT EXISTS (
    SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = 'KE_PUSAT'
  );

INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi, status_pengiriman, created_by)
SELECT j.id, 'EKS_1_PUSAT_KE_PIC', 'FISIK_DAN_DIGITAL', @pic_id, 'PIC Dummy', NOW(), 'TERKENDALA', @admin_id
FROM jaminan j
WHERE j.no_akad = 'DUMMY-AKAD-004'
  AND NOT EXISTS (
    SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = 'EKS_1_PUSAT_KE_PIC'
  );

INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi, status_pengiriman, created_by)
SELECT j.id, 'EKS_2_PIC_KE_CABANG', 'FISIK', @pic_id, 'PIC Dummy', NOW(), 'DIKIRIM', @admin_id
FROM jaminan j
WHERE j.no_akad = 'DUMMY-AKAD-004'
  AND NOT EXISTS (
    SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = 'EKS_2_PIC_KE_CABANG'
  );

INSERT INTO ekspedisi_logs
  (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, tgl_ekspedisi, status_pengiriman, created_by)
SELECT j.id, 'EKS_3_CABANG_KE_NOTARIS', 'DIGITAL', @pic_id, 'PIC Dummy', NOW(), 'DITERIMA', @admin_id
FROM jaminan j
WHERE j.no_akad = 'DUMMY-AKAD-004'
  AND NOT EXISTS (
    SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.tahap_ekspedisi = 'EKS_3_CABANG_KE_NOTARIS'
  );

INSERT INTO pengikatan
  (jaminan_id, jenis_pengikatan_id, notaris_id, biaya_pengikatan, tgl_daftar, created_by)
SELECT j.id, @jenis_id, @notaris_id, 1500000, CURRENT_DATE, @admin_id
FROM jaminan j
WHERE j.no_akad IN ('DUMMY-AKAD-004', 'DUMMY-AKAD-007', 'DUMMY-AKAD-008')
  AND NOT EXISTS (SELECT 1 FROM pengikatan p WHERE p.jaminan_id = j.id);

UPDATE pengikatan p
JOIN jaminan j ON j.id = p.jaminan_id
SET p.status_notaris = 'SELESAI',
    p.status_cek_akta = 'SESUAI',
    p.tgl_jadi = CURRENT_DATE,
    j.status_dokumen = 'SIAP_DI_BRANKAS'
WHERE j.no_akad = 'DUMMY-AKAD-008';

INSERT INTO pembayaran_pengikatan
  (pengikatan_id, nominal_bayar, status_pembayaran, tgl_bayar, updated_by)
SELECT p.id,
       CASE j.no_akad WHEN 'DUMMY-AKAD-007' THEN 500000 ELSE 1500000 END,
       CASE j.no_akad WHEN 'DUMMY-AKAD-007' THEN 'SEBAGIAN' WHEN 'DUMMY-AKAD-008' THEN 'LUNAS' ELSE 'BELUM_BAYAR' END,
       CASE WHEN j.no_akad = 'DUMMY-AKAD-004' THEN NULL ELSE CURRENT_DATE END,
       @admin_id
FROM pengikatan p
JOIN jaminan j ON j.id = p.jaminan_id
WHERE j.no_akad IN ('DUMMY-AKAD-004', 'DUMMY-AKAD-007', 'DUMMY-AKAD-008')
  AND NOT EXISTS (SELECT 1 FROM pembayaran_pengikatan b WHERE b.pengikatan_id = p.id);

-- -----------------------------------------------------------------------------
-- Foto barang & penerimaan di kantor pusat (dummy). Kolom ini ditambahkan oleh
-- migrate_ekspedisi_pic_notif.sql.
-- -----------------------------------------------------------------------------
UPDATE ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
SET e.foto_barang_url = 'uploads/barang/dummy-foto-001.jpg',
    e.received_by = @admin_id,
    e.received_at = NOW(),
    e.catatan_penerimaan = 'Dokumen diterima lengkap di kantor pusat.'
WHERE j.no_akad = 'DUMMY-AKAD-002' AND e.tahap_ekspedisi = 'KE_PUSAT';

-- -----------------------------------------------------------------------------
-- Notifikasi in-app (dummy): tugas pengiriman untuk PIC & info ke admin.
-- -----------------------------------------------------------------------------
INSERT INTO notifications (user_id, title, message, type, ref_table, ref_id)
SELECT @pic_id, 'Tugas pengiriman baru',
       'Jaminan DUMMY-AKAD-001 menunggu diambil di kantor cabang dan dikirim ke Kantor Pusat.',
       'EKSPEDISI', 'ekspedisi_logs', e.id
FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad = 'DUMMY-AKAD-001' AND e.tahap_ekspedisi = 'KE_PUSAT'
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = @pic_id AND n.ref_table = 'ekspedisi_logs'
      AND n.ref_id = e.id AND n.type = 'EKSPEDISI'
  );

INSERT INTO notifications (user_id, title, message, type, ref_table, ref_id)
SELECT @admin_id, 'Kiriman diterima di pusat',
       'Jaminan DUMMY-AKAD-002 sudah diterima di kantor pusat.',
       'EKSPEDISI', 'ekspedisi_logs', e.id
FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad = 'DUMMY-AKAD-002' AND e.tahap_ekspedisi = 'KE_PUSAT'
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = @admin_id AND n.ref_table = 'ekspedisi_logs'
      AND n.ref_id = e.id AND n.type = 'EKSPEDISI_INFO'
  );
