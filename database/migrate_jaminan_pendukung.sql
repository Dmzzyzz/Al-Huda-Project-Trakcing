-- =============================================================================
-- Tambah kolom data pendukung jaminan pada tabel jaminan.
--
--   jenis_jaminan      : jenis agunan (SHM, SHGB, BPKB, DEPOSITO, LAINNYA)
--   identitas_jaminan  : nomor sertifikat / no. polisi/rangka/mesin / atas nama
--   status_akad        : status akad/pembiayaan (AKTIF, REALISASI, PENCAIRAN, LUNAS)
--   tgl_akad           : tanggal akad / pencairan / pengajuan
--
-- Idempotent: aman dijalankan berulang pada instalasi yang sudah ada.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_jaminan_pendukung.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

SET @ddl = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE jaminan ADD COLUMN jenis_jaminan VARCHAR(50) NULL AFTER tgl_penyerahan',
    'DO 0'
  )
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'jenis_jaminan'
);
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @ddl = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE jaminan ADD COLUMN identitas_jaminan VARCHAR(150) NULL AFTER jenis_jaminan',
    'DO 0'
  )
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'identitas_jaminan'
);
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @ddl = (
  SELECT IF(
    COUNT(*) = 0,
    "ALTER TABLE jaminan ADD COLUMN status_akad VARCHAR(30) NOT NULL DEFAULT 'AKTIF' AFTER identitas_jaminan",
    'DO 0'
  )
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'status_akad'
);
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SET @ddl = (
  SELECT IF(
    COUNT(*) = 0,
    'ALTER TABLE jaminan ADD COLUMN tgl_akad DATE NULL AFTER tgl_penyerahan',
    'DO 0'
  )
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'tgl_akad'
);
PREPARE s FROM @ddl; EXECUTE s; DEALLOCATE PREPARE s;

SELECT 'migrate_jaminan_pendukung selesai' AS status,
       (SELECT COUNT(*) FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan'
          AND COLUMN_NAME IN ('jenis_jaminan', 'identitas_jaminan', 'status_akad', 'tgl_akad')) AS kolom_baru;
