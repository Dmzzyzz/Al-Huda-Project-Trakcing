USE jaminan_legal_db;

DELETE e FROM ekspedisi_logs e
JOIN jaminan j ON j.id = e.jaminan_id
WHERE j.no_akad LIKE 'DUMMY-%';

DELETE b FROM pembayaran_pengikatan b
JOIN pengikatan p ON p.id = b.pengikatan_id
JOIN jaminan j ON j.id = p.jaminan_id
WHERE j.no_akad LIKE 'DUMMY-%';

DELETE p FROM pengikatan p
JOIN jaminan j ON j.id = p.jaminan_id
WHERE j.no_akad LIKE 'DUMMY-%';

DELETE FROM jaminan WHERE no_akad LIKE 'DUMMY-%';
DELETE FROM notaris WHERE nama = 'Notaris Dummy';
DELETE FROM users WHERE username IN ('dummy.admin', 'dummy.koor', 'dummy.pic');
DELETE FROM cabang WHERE kode_cabang = 'DUMMY-01';
