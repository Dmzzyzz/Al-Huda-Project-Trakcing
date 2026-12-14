-- =============================================================================
-- Tabel audit perubahan status pembiayaan (status_akad).
--
--   status_lama : nilai sebelum diubah (NULL bila belum pernah diisi)
--   status_baru : nilai sesudah diubah
--   changed_by  : user yang mengubah (khusus ADMIN_PUSAT via API)
--
-- Idempotent: aman dijalankan berulang.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_status_akad_audit.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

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

SELECT 'migrate_status_akad_audit selesai' AS status,
       (SELECT COUNT(*) FROM information_schema.TABLES
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jaminan_status_logs') AS tabel_audit;
