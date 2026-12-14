-- =============================================================================
-- Reset password akun demo/dev menjadi "password".
--
-- Gunakan HANYA pada instalasi demo, pelatihan, atau pengembangan.
-- JANGAN jalankan skrip ini di server produksi karena akan mengubah password
-- akun yang sudah ada.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/reset_demo_passwords.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

-- Hash bcrypt untuk password: "password"
SET @hash = '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi';

-- Akun standar hasil database/reset_users_cabang.sql (admin pusat, koor,
-- admin/marketing/teller/pic cabang A & B, dan notaris).
UPDATE users
SET password_hash = @hash,
    aktif = 1
WHERE username IN (
  'admin.pusat',
  'koor',
  'admin.a',
  'admin.b',
  'marketing.a',
  'marketing.b',
  'teller.a',
  'teller.b',
  'pic.a',
  'pic.b',
  'notaris'
);

SELECT id, username, role, cabang_id, aktif
FROM users
WHERE username IN (
  'admin.pusat',
  'koor',
  'admin.a',
  'admin.b',
  'marketing.a',
  'marketing.b',
  'teller.a',
  'teller.b',
  'pic.a',
  'pic.b',
  'notaris'
)
ORDER BY id;
