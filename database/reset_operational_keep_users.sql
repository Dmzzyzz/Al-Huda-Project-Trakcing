-- =============================================================================
-- Hapus seluruh data operasional tanpa menyentuh tabel users dan data master.
--
--   Dipertahankan : users, cabang, notaris, master_jenis_pengikatan.
--   Dihapus       : jaminan, jaminan_status_logs, ekspedisi_logs,
--                   pengikatan, pembayaran_pengikatan, notifications,
--                   apk_pby, api_tokens, login_akses_info (legacy).
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/reset_operational_keep_users.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

START TRANSACTION;

-- Hapus turunan lebih dulu agar FK tidak menghalangi ------------------------
DELETE FROM pembayaran_pengikatan;
DELETE FROM pengikatan;
DELETE FROM ekspedisi_logs;
DELETE FROM jaminan_status_logs;
DELETE FROM jaminan;
DELETE FROM notifications;
DELETE FROM apk_pby;

-- login_akses_info hanya ada pada sebagian instalasi (legacy) --------------
SET @has_login_akses := (SELECT COUNT(*) FROM information_schema.TABLES
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'login_akses_info');
SET @sql := IF(@has_login_akses > 0, 'DELETE FROM login_akses_info', 'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

DELETE FROM api_tokens;

COMMIT;

-- Ringkasan ----------------------------------------------------------------
SELECT 'reset_operational_keep_users selesai' AS status,
       (SELECT COUNT(*) FROM users) AS total_user,
       (SELECT COUNT(*) FROM cabang) AS total_cabang,
       (SELECT COUNT(*) FROM notaris) AS total_notaris,
       (SELECT COUNT(*) FROM jaminan) AS jaminan,
       (SELECT COUNT(*) FROM jaminan_status_logs) AS status_logs,
       (SELECT COUNT(*) FROM ekspedisi_logs) AS ekspedisi,
       (SELECT COUNT(*) FROM pengikatan) AS pengikatan,
       (SELECT COUNT(*) FROM pembayaran_pengikatan) AS pembayaran,
       (SELECT COUNT(*) FROM notifications) AS notifikasi,
       (SELECT COUNT(*) FROM apk_pby) AS apk_pby,
       (SELECT COUNT(*) FROM api_tokens) AS api_tokens;
