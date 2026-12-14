-- =============================================================================
-- Migrasi fitur Teller (KARYAWAN) & Marketing.
--
-- Menambahkan kolom audit validasi pada tabel jaminan dan akun demo MARKETING.
-- Skrip ini idempoten (aman dijalankan berulang kali).
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_teller_marketing.sql
--
-- Alur status dokumen:
--   DRAFT -> (Marketing ajukan) -> DIAJUKAN
--   DIAJUKAN -> (Teller validasi) -> DITERIMA_CABANG
--   DIAJUKAN -> (Teller revisi)   -> REVISI -> (Marketing ajukan) -> DIAJUKAN
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

SET @db := DATABASE();

-- validated_by -----------------------------------------------------------------
SET @has := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'validated_by');
SET @sql := IF(@has = 0,
  'ALTER TABLE jaminan ADD COLUMN validated_by BIGINT UNSIGNED NULL AFTER brankas_by',
  'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- tgl_validasi -----------------------------------------------------------------
SET @has := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'tgl_validasi');
SET @sql := IF(@has = 0,
  'ALTER TABLE jaminan ADD COLUMN tgl_validasi DATETIME NULL AFTER validated_by',
  'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- catatan_revisi ---------------------------------------------------------------
SET @has := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'jaminan' AND COLUMN_NAME = 'catatan_revisi');
SET @sql := IF(@has = 0,
  'ALTER TABLE jaminan ADD COLUMN catatan_revisi TEXT NULL AFTER catatan',
  'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- index antrean validasi -------------------------------------------------------
SET @has := (SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'jaminan' AND INDEX_NAME = 'ix_jaminan_validasi');
SET @sql := IF(@has = 0,
  'ALTER TABLE jaminan ADD KEY ix_jaminan_validasi (status_dokumen, cabang_id)',
  'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- foreign key validated_by -----------------------------------------------------
-- Catatan: constraint FK tidak dibuat karena pada instalasi lama tipe
-- users.id bisa berbeda (INT vs BIGINT). Integritas divalidasi di backend.
-- (blok FK sengaja dilewati agar migrasi idempoten di semua instalasi)

-- Akun demo MARKETING ----------------------------------------------------------
SET @hash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi'; -- "password"
SET @cbg2 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-02' LIMIT 1);
INSERT INTO users (cabang_id, notaris_id, nama, username, email, password_hash, role, aktif)
SELECT @cbg2, NULL, 'Marketing Bandung Demo', 'demo.marketing',
       'demo.marketing@example.invalid', @hash, 'MARKETING', 1
WHERE NOT EXISTS (SELECT 1 FROM users WHERE username = 'demo.marketing');

UPDATE users
SET role = 'MARKETING', cabang_id = COALESCE(@cbg2, cabang_id),
    password_hash = @hash, aktif = 1
WHERE username = 'demo.marketing';

SELECT 'migrate_teller_marketing selesai' AS status,
       (SELECT COUNT(*) FROM information_schema.COLUMNS
         WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'jaminan'
           AND COLUMN_NAME IN ('validated_by', 'tgl_validasi', 'catatan_revisi')) AS kolom_baru,
       (SELECT COUNT(*) FROM users WHERE role = 'MARKETING') AS akun_marketing;
