-- =============================================================================
-- Tambah kolom konfirmasi "siap kirim" pada tabel ekspedisi_logs.
--
-- Dipakai modal 'Catat ekspedisi' (PIC): checkbox
-- 'Dokumen pinjaman sudah diterima PIC di kantor dan siap dikirim ke pusat'.
-- Foto bukti penerimaan di kantor disimpan pada kolom foto_barang_url.
--
-- Idempotent: aman dijalankan berulang.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_ekspedisi_siap_kirim.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

SET @has_column := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'ekspedisi_logs'
    AND COLUMN_NAME = 'siap_kirim'
);
SET @sql := IF(
  @has_column = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN siap_kirim TINYINT(1) NOT NULL DEFAULT 0 AFTER foto_barang_url',
  'SELECT ''kolom siap_kirim sudah ada'' AS info'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT 'migrate_ekspedisi_siap_kirim selesai' AS status;
