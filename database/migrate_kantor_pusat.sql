-- =============================================================================
-- Lokasi kantor pusat sebagai data master di database.
--
-- Sebelumnya lokasi kantor pusat hanya tersimpan di config/kantor_pusat.php.
-- Tabel ini membuat alamat tujuan pengiriman dapat diubah lewat Master Data
-- (Admin Pusat) tanpa mengubah kode.
--
-- Idempotent: aman dijalankan berulang pada instalasi yang sudah ada.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/migrate_kantor_pusat.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS kantor_pusat (
  id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  nama VARCHAR(150) NOT NULL,
  alamat TEXT NOT NULL,
  telepon VARCHAR(30) NULL,
  updated_by BIGINT UNSIGNED NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO kantor_pusat (id, nama, alamat, telepon)
VALUES (1, 'Kantor Pusat', 'Jl. Merdeka No. 10, Jakarta Pusat', '(021) 555-0100')
ON DUPLICATE KEY UPDATE id = id;
