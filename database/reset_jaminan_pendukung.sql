-- =============================================================================
-- Hapus data dummy data pendukung jaminan (lihat seed_jaminan_pendukung.sql).
--
-- Menghapus:
--   - berkas jaminan berawalan DUMMY-PBY-
--   - akun demo pby.marketing & pby.karyawan
--   - cabang CBG-PBY (Cabang Demo Jaminan)
--
-- Aman dijalankan berulang.
--
-- Pemakaian:
--   mysql -u root jaminan_legal_db < database/reset_jaminan_pendukung.sql
-- =============================================================================

USE jaminan_legal_db;
SET NAMES utf8mb4;

DELETE FROM jaminan WHERE no_akad LIKE 'DUMMY-PBY-%';
DELETE FROM users WHERE username IN ('pby.marketing', 'pby.karyawan');
DELETE FROM cabang WHERE kode_cabang = 'CBG-PBY';

SELECT 'reset_jaminan_pendukung selesai' AS status,
       (SELECT COUNT(*) FROM jaminan WHERE no_akad LIKE 'DUMMY-PBY-%') AS sisa_berkas;
