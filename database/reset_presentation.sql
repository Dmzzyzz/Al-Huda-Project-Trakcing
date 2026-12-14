-- =============================================================================
-- Hapus seluruh data presentasi (prefiks DEMO-) tanpa menyentuh data lain.
--
--   mysql -u root jaminan_legal_db < database/reset_presentation.sql
-- =============================================================================

USE jaminan_legal_db;

DELETE e FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad LIKE 'DEMO-AKD-%';

DELETE b FROM pembayaran_pengikatan b
JOIN pengikatan p ON p.id = b.pengikatan_id
JOIN jaminan j ON j.id = p.jaminan_id
WHERE j.no_akad LIKE 'DEMO-AKD-%';

DELETE p FROM pengikatan p
JOIN jaminan j ON j.id = p.jaminan_id
WHERE j.no_akad LIKE 'DEMO-AKD-%';

DELETE FROM jaminan WHERE no_akad LIKE 'DEMO-AKD-%';

-- login_akses_info hanya ada pada sebagian instalasi; abaikan bila tidak ada.
DELETE FROM login_akses_info
WHERE user_id IN (SELECT id FROM users WHERE username LIKE 'demo.%');

DELETE t FROM api_tokens t
JOIN users u ON u.id = t.user_id
WHERE u.username LIKE 'demo.%';

DELETE FROM users WHERE username LIKE 'demo.%';

DELETE FROM notaris
WHERE nama IN ('Notaris Demo Jakarta', 'Notaris Demo Bandung', 'Notaris Demo Surabaya')
  AND NOT EXISTS (
    SELECT 1 FROM pengikatan p WHERE p.notaris_id = notaris.id
  );

SELECT 'reset_presentation selesai' AS status,
       (SELECT COUNT(*) FROM jaminan WHERE no_akad LIKE 'DEMO-AKD-%') AS jaminan_demo,
       (SELECT COUNT(*) FROM users WHERE username LIKE 'demo.%') AS akun_demo;
