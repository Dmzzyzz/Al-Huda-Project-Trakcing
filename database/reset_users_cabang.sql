-- =============================================================================
-- Reset data user & data operasional, lalu membuat akun per cabang.
--
-- Cabang A = CBG-02 (Bandung), Cabang B = CBG-03 (Surabaya), Pusat = CBG-01.
--
-- PERINGATAN: skrip ini MENGHAPUS seluruh data operasional (jaminan,
-- ekspedisi, pengikatan, pembayaran), token login, dan semua user. Data master
-- (cabang, notaris, master_jenis_pengikatan) TETAP dipertahankan.
--
-- Pemakaian (instalasi demo/pelatihan):
--   mysql -u root jaminan_legal_db < database/reset_users_cabang.sql
--
-- Password semua akun: "password"
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

-- Pastikan cabang dasar tersedia (idempotent) ------------------------------
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-01', 'Cabang Utama Pusat', 'Jl. Merdeka No. 10, Jakarta'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-01');
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-02', 'Cabang Bandung', 'Jl. Asia Afrika No. 45, Bandung'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-02');
INSERT INTO cabang (kode_cabang, nama_cabang, alamat)
SELECT 'CBG-03', 'Cabang Surabaya', 'Jl. Basuki Rahmat No. 88, Surabaya'
WHERE NOT EXISTS (SELECT 1 FROM cabang WHERE kode_cabang = 'CBG-03');

SET @hash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi'; -- "password"
SET @cbg1 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-01' LIMIT 1);
SET @cbg2 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-02' LIMIT 1);
SET @cbg3 = (SELECT id FROM cabang WHERE kode_cabang = 'CBG-03' LIMIT 1);
SET @not1 = COALESCE(
  (SELECT id FROM notaris WHERE nama = 'Notaris Demo Jakarta' LIMIT 1),
  (SELECT id FROM notaris ORDER BY id LIMIT 1)
);

START TRANSACTION;

-- Hapus data operasional lebih dulu agar FK ke users tidak menghalangi ------
DELETE FROM pembayaran_pengikatan;
DELETE FROM pengikatan;
DELETE FROM ekspedisi_logs;
DELETE FROM jaminan;

-- login_akses_info hanya ada pada sebagian instalasi (legacy) --------------
SET @has_login_akses := (SELECT COUNT(*) FROM information_schema.TABLES
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'login_akses_info');
SET @sql := IF(@has_login_akses > 0, 'DELETE FROM login_akses_info', 'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

DELETE FROM api_tokens;
DELETE FROM users;

-- Akun baru ----------------------------------------------------------------
INSERT INTO users (cabang_id, notaris_id, nama, username, email, password_hash, role, aktif)
VALUES
  (@cbg1, NULL, 'Admin Pusat',        'admin.pusat',  'admin.pusat@example.invalid',  @hash, 'ADMIN_PUSAT',  1),
  (NULL,  NULL, 'Koordinator',        'koor',         'koor@example.invalid',         @hash, 'KOORDINATOR',  1),
  (@cbg2, NULL, 'Admin Cabang A',     'admin.a',      'admin.a@example.invalid',      @hash, 'ADMIN_CABANG', 1),
  (@cbg3, NULL, 'Admin Cabang B',     'admin.b',      'admin.b@example.invalid',      @hash, 'ADMIN_CABANG', 1),
  (@cbg2, NULL, 'Marketing Cabang A', 'marketing.a',  'marketing.a@example.invalid',  @hash, 'MARKETING',    1),
  (@cbg3, NULL, 'Marketing Cabang B', 'marketing.b',  'marketing.b@example.invalid',  @hash, 'MARKETING',    1),
  (@cbg2, NULL, 'Teller Cabang A',    'teller.a',     'teller.a@example.invalid',     @hash, 'KARYAWAN',     1),
  (@cbg3, NULL, 'Teller Cabang B',    'teller.b',     'teller.b@example.invalid',     @hash, 'KARYAWAN',     1),
  (@cbg2, NULL, 'PIC Cabang A',       'pic.a',        'pic.a@example.invalid',        @hash, 'PIC',          1),
  (@cbg3, NULL, 'PIC Cabang B',       'pic.b',        'pic.b@example.invalid',        @hash, 'PIC',          1),
  (@cbg1, @not1, 'Notaris',           'notaris',      'notaris@example.invalid',      @hash, 'NOTARIS',      1);

COMMIT;

-- Ringkasan ----------------------------------------------------------------
SELECT u.username, u.role, u.cabang_id, c.kode_cabang, u.notaris_id
FROM users u
LEFT JOIN cabang c ON c.id = u.cabang_id
ORDER BY u.id;

SELECT 'reset_users_cabang selesai' AS status,
       (SELECT COUNT(*) FROM users) AS total_user,
       (SELECT COUNT(*) FROM jaminan) AS jaminan,
       (SELECT COUNT(*) FROM ekspedisi_logs) AS ekspedisi,
       (SELECT COUNT(*) FROM pengikatan) AS pengikatan,
       (SELECT COUNT(*) FROM pembayaran_pengikatan) AS pembayaran;
