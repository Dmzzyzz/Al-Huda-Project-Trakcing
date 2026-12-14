USE jaminan_legal_db;

-- ----------------------------------------------------------------------------
-- Migrasi role NOTARIS untuk database lama.
--
-- Database legacy memakai kolom `users.role` bertipe
-- ENUM('KARYAWAN','ADMIN_CABANG','ADMIN_PUSAT','KOORDINATOR','PIC').
-- Menyisipkan nilai 'NOTARIS' pada ENUM tersebut akan tersimpan sebagai string
-- kosong sehingga akun Notaris tidak dikenali aplikasi. schema.sql terbaru
-- memakai VARCHAR(30); migrasi ini menyamakan database lama.
-- ----------------------------------------------------------------------------

-- 1. Pastikan kolom notaris_id tersedia.
SET @col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'users'
    AND COLUMN_NAME = 'notaris_id'
);
SET @sql = IF(
  @col_exists = 0,
  'ALTER TABLE users ADD COLUMN notaris_id BIGINT UNSIGNED NULL AFTER aktif',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2. Ubah role menjadi VARCHAR agar role NOTARIS diterima.
ALTER TABLE users MODIFY COLUMN role VARCHAR(30) NOT NULL;

-- 3. Samakan tipe notaris_id dengan notaris.id (legacy memakai INT UNSIGNED,
--    schema baru memakai BIGINT UNSIGNED) agar foreign key dapat dibuat.
SET @notaris_id_type = (
  SELECT COLUMN_TYPE FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'notaris'
    AND COLUMN_NAME = 'id'
);
SET @sql = CONCAT('ALTER TABLE users MODIFY COLUMN notaris_id ', @notaris_id_type, ' NULL');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 4. Pastikan foreign key notaris_id -> notaris(id) tersedia.
SET @fk_exists = (
  SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
  WHERE CONSTRAINT_SCHEMA = DATABASE()
    AND TABLE_NAME = 'users'
    AND CONSTRAINT_NAME = 'fk_users_notaris'
);
SET @sql = IF(
  @fk_exists = 0,
  'ALTER TABLE users ADD CONSTRAINT fk_users_notaris FOREIGN KEY (notaris_id) REFERENCES notaris (id)',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
