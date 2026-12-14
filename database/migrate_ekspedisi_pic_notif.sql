-- =============================================================================
-- Migrasi fitur penugasan PIC per cabang + notifikasi in-app.
--
-- Perubahan:
--   * ekspedisi_logs.foto_barang_url   : foto barang jaminan (path file upload)
--   * ekspedisi_logs.received_pic_at   : jam barang diterima PIC
--   * ekspedisi_logs.picked_up_at      : jam barang diambil PIC
--   * ekspedisi_logs.received_by       : admin pusat yang menerima kiriman
--   * ekspedisi_logs.received_at       : waktu diterima di kantor pusat
--   * ekspedisi_logs.catatan_penerimaan: catatan saat serah terima
--   * tabel notifications              : kotak notifikasi in-app per user
--
-- Idempotent: aman dijalankan berulang.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_ekspedisi_pic_notif.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

-- foto_barang_url -------------------------------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'foto_barang_url') = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN foto_barang_url VARCHAR(500) NULL AFTER ttd_pic_url',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- tipe id users (INT vs BIGINT) agar FK cocok dengan skema live --------------
SET @user_id_type = (SELECT COLUMN_TYPE FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'id');

-- received_by ----------------------------------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'received_by') = 0,
  CONCAT('ALTER TABLE ekspedisi_logs ADD COLUMN received_by ', @user_id_type, ' NULL AFTER foto_barang_url'),
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- Samakan tipe received_by bila sudah dibuat oleh percobaan migrasi sebelumnya
SET @sql = (SELECT IF(
  (SELECT COLUMN_TYPE FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'received_by') <> @user_id_type,
  CONCAT('ALTER TABLE ekspedisi_logs MODIFY received_by ', @user_id_type, ' NULL'),
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- received_at ----------------------------------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'received_at') = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN received_at DATETIME NULL AFTER received_by',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- received_pic_at (jam barang diterima PIC) -----------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'received_pic_at') = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN received_pic_at DATETIME NULL AFTER tgl_ekspedisi',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- picked_up_at (jam barang diambil PIC) --------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'picked_up_at') = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN picked_up_at DATETIME NULL AFTER received_pic_at',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- catatan_penerimaan ---------------------------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.COLUMNS
   WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND COLUMN_NAME = 'catatan_penerimaan') = 0,
  'ALTER TABLE ekspedisi_logs ADD COLUMN catatan_penerimaan TEXT NULL AFTER received_at',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- foreign key received_by ----------------------------------------------------
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
   WHERE CONSTRAINT_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
     AND CONSTRAINT_NAME = 'fk_ekspedisi_receiver') = 0,
  'ALTER TABLE ekspedisi_logs ADD CONSTRAINT fk_ekspedisi_receiver
     FOREIGN KEY (received_by) REFERENCES users (id)
     ON UPDATE CASCADE ON DELETE SET NULL',
  'DO 0'));
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- tabel notifications --------------------------------------------------------
SET @sql = CONCAT(
  'CREATE TABLE IF NOT EXISTS notifications (',
  'id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,',
  'user_id ', @user_id_type, ' NOT NULL,',
  'title VARCHAR(150) NOT NULL,',
  'message TEXT NOT NULL,',
  'type VARCHAR(40) NOT NULL DEFAULT ''INFO'',',
  'ref_table VARCHAR(60) NULL,',
  'ref_id BIGINT UNSIGNED NULL,',
  'is_read TINYINT(1) NOT NULL DEFAULT 0,',
  'created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,',
  'read_at DATETIME NULL,',
  'PRIMARY KEY (id),',
  'KEY ix_notif_user_read (user_id, is_read, created_at),',
  'CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users (id) ',
  'ON UPDATE CASCADE ON DELETE CASCADE',
  ') ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
);
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SELECT 'migrate_ekspedisi_pic_notif selesai' AS status,
       (SELECT COUNT(*) FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'ekspedisi_logs'
          AND COLUMN_NAME IN ('foto_barang_url', 'received_pic_at', 'picked_up_at', 'received_by', 'received_at', 'catatan_penerimaan')) AS kolom_baru,
       (SELECT COUNT(*) FROM information_schema.TABLES
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'notifications') AS tabel_notifikasi;
