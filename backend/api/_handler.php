<?php

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/auth_middleware.php';
require_once __DIR__ . '/../helpers/pic_scope.php';
require_once __DIR__ . '/../helpers/notification.php';
require_once __DIR__ . '/_pby_demo.php';

function upload_file($field, $folder)
{
    if (!isset($_FILES[$field]) || $_FILES[$field]['error'] === UPLOAD_ERR_NO_FILE) {
        return null;
    }
    $file = $_FILES[$field];
    if ($file['error'] !== UPLOAD_ERR_OK || $file['size'] > 5 * 1024 * 1024) {
        json_response(false, 'Upload gagal atau ukuran file melebihi 5 MB.', null, 422);
    }
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']);
    $allowed = array('image/jpeg' => 'jpg', 'image/png' => 'png', 'application/pdf' => 'pdf');
    if (!isset($allowed[$mime])) {
        json_response(false, 'Format file harus JPG, PNG, atau PDF.', null, 422);
    }
    $directory = dirname(__DIR__) . '/uploads/' . $folder;
    if (!is_dir($directory) && !mkdir($directory, 0750, true) && !is_dir($directory)) {
        json_response(false, 'Folder upload tidak dapat disiapkan.', null, 500);
    }
    $filename = bin2hex(random_bytes(16)) . '.' . $allowed[$mime];
    if (!move_uploaded_file($file['tmp_name'], $directory . '/' . $filename)) {
        json_response(false, 'File gagal disimpan.', null, 500);
    }
    return 'uploads/' . $folder . '/' . $filename;
}

function assert_jaminan_access($jaminanId, array $user): void
{
    $statement = db()->prepare('SELECT cabang_id FROM jaminan WHERE id = ?');
    $statement->execute(array($jaminanId));
    $row = $statement->fetch();
    if (!$row) {
        json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
    }
    if (in_array($user['role'], array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG'), true) &&
        (!$user['cabang_id'] || (int) $row['cabang_id'] !== (int) $user['cabang_id'])) {
        json_response(false, 'Data jaminan berada di luar cabang Anda.', null, 403);
    }
}

function assert_pengikatan_access($pengikatanId, array $user): void
{
    $pdo = db();
    $statement = $pdo->prepare('SELECT jaminan_id, notaris_id FROM pengikatan WHERE id = ?');
    $statement->execute(array($pengikatanId));
    $row = $statement->fetch();
    if (!$row) {
        json_response(false, 'Data pengikatan tidak ditemukan.', null, 404);
    }
    if ($user['role'] === 'NOTARIS') {
        if ((int)$row['notaris_id'] !== (int)$user['notaris_id']) {
            json_response(false, 'Data pengikatan bukan penugasan Notaris Anda.', null, 403);
        }
    } else {
        assert_jaminan_access($row['jaminan_id'], $user);
        assert_pic_assignment($row['jaminan_id'], $user);
    }
}

function handle_crud($table, array $fields, array $user, $passwordField = null)
{
    $pdo = db();
    $method = $_SERVER['REQUEST_METHOD'];
    if ($method === 'GET') {
        if ($table === 'users') {
            return $pdo->query(
                'SELECT id, cabang_id, nama, username, email, role, aktif, created_at, updated_at
                 FROM users ORDER BY id DESC'
            )->fetchAll();
        }
        return $pdo->query('SELECT * FROM ' . $table . ' ORDER BY id DESC')->fetchAll();
    }
    if (!in_array($method, array('POST', 'PUT', 'PATCH', 'DELETE'), true)) {
        json_response(false, 'Metode HTTP tidak didukung.', null, 405);
    }
    if ($method === 'DELETE') {
        $id = (int) required_value($_GET, 'id');
        $statement = $pdo->prepare('DELETE FROM ' . $table . ' WHERE id = ?');
        $statement->execute(array($id));
        return array('id' => $id);
    }

    $data = request_data();
    $id = isset($data['id']) ? (int) $data['id'] : (isset($_GET['id']) ? (int) $_GET['id'] : 0);
    $values = array();
    foreach ($fields as $field) {
        if (array_key_exists($field, $data)) {
            $values[$field] = $data[$field];
        }
    }
    if ($passwordField && isset($data[$passwordField]) && $data[$passwordField] !== '') {
        $values['password_hash'] = password_hash($data[$passwordField], PASSWORD_DEFAULT);
    }
    if (!$values) {
        json_response(false, 'Tidak ada field yang dapat disimpan.', null, 422);
    }

    if ($id > 0) {
        $assignments = array();
        foreach (array_keys($values) as $field) {
            $assignments[] = $field . ' = ?';
        }
        $values[] = $id;
        $statement = $pdo->prepare('UPDATE ' . $table . ' SET ' . implode(', ', $assignments) . ' WHERE id = ?');
        $statement->execute(array_values($values));
    } else {
        $columns = array_keys($values);
        $statement = $pdo->prepare(
            'INSERT INTO ' . $table . ' (' . implode(', ', $columns) . ') VALUES (' .
            implode(', ', array_fill(0, count($columns), '?')) . ')'
        );
        $statement->execute(array_values($values));
        $id = (int) $pdo->lastInsertId();
    }
    $statement = $pdo->prepare('SELECT * FROM ' . $table . ' WHERE id = ?');
    $statement->execute(array($id));
    $result = $statement->fetch();
    if ($table === 'users' && $result) {
        unset($result['password_hash']);
    }
    return $result;
}

function api_handle($action): void
{
    try {
        $pdo = db();
        $data = request_data();
        $rolesAdmin = array('ADMIN_PUSAT');

        if ($action === 'auth/login') {
            require_method('POST');
            $identity = trim((string) required_value($data, 'username'));
            $password = (string) required_value($data, 'password');
            $statement = $pdo->prepare(
                'SELECT id, nama, username, email, role, cabang_id, notaris_id, password_hash
                 FROM users WHERE (username = ? OR email = ?) AND aktif = 1 LIMIT 1'
            );
            $statement->execute(array($identity, $identity));
            $user = $statement->fetch();
            if (!$user || !password_verify($password, $user['password_hash'])) {
                json_response(false, 'Username/email atau password tidak sesuai.', null, 401);
            }
            $token = bin2hex(random_bytes(32));
            $insert = $pdo->prepare(
                'INSERT INTO api_tokens (user_id, token_hash, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 12 HOUR))'
            );
            $insert->execute(array($user['id'], hash('sha256', $token)));
            unset($user['password_hash']);
            json_response(true, 'Login berhasil.', array('token' => $token, 'user' => $user));
        }

        if ($action === 'auth/logout') {
            require_method('POST');
            $user = auth_user();
            $token = bearer_token();
            $statement = $pdo->prepare('UPDATE api_tokens SET revoked_at = NOW() WHERE token_hash = ?');
            $statement->execute(array(hash('sha256', $token)));
            json_response(true, 'Logout berhasil.', array('user_id' => $user['id']));
        }

        $routeRoles = array(
            'master/cabang' => $rolesAdmin,
            'master/jenis_pengikatan' => array('ADMIN_PUSAT', 'ADMIN_CABANG', 'KARYAWAN', 'KOORDINATOR', 'PIC'),
            'master/notaris' => $rolesAdmin,
            'master/users' => $rolesAdmin,
            'master/kantor_pusat' => array('ADMIN_PUSAT', 'ADMIN_CABANG', 'KOORDINATOR', 'PIC'),
            'master/pic' => array('ADMIN_PUSAT', 'ADMIN_CABANG', 'KOORDINATOR', 'PIC'),
            'jaminan/lookup_pby' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT'),
            'jaminan/pby_list' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT'),
            'jaminan/index' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC'),
            'jaminan/show' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'),
            'jaminan/store' => array('MARKETING', 'ADMIN_CABANG'),
            'jaminan/ajukan' => array('MARKETING', 'ADMIN_CABANG'),
            'jaminan/update' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT'),
            'jaminan/update_status' => array('ADMIN_PUSAT'),
            'jaminan/validasi' => array('KARYAWAN', 'ADMIN_CABANG'),
            'jaminan/revisi' => array('KARYAWAN', 'ADMIN_CABANG'),
            'jaminan/koor_validasi' => array('KOORDINATOR', 'ADMIN_PUSAT'),
            'jaminan/verifikasi_non_pengikatan' => array('ADMIN_PUSAT', 'KOORDINATOR'),
            'ekspedisi/index' => array('ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC'),
            'ekspedisi/store' => array('ADMIN_CABANG', 'ADMIN_PUSAT', 'PIC'),
            'ekspedisi/accept' => array('PIC'),
            'ekspedisi/update_status' => array('ADMIN_CABANG', 'ADMIN_PUSAT', 'PIC'),
            'pengikatan/store' => array('ADMIN_PUSAT', 'KOORDINATOR'),
            'pengikatan/monitoring' => array('ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'),
            'pengikatan/pembayaran' => array('ADMIN_PUSAT', 'KOORDINATOR', 'NOTARIS'),
            'pengikatan/cek_akta' => array('ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'),
            'brankas/index' => array('ADMIN_PUSAT', 'ADMIN_CABANG', 'KOORDINATOR'),
            'brankas/simpan' => array('KOORDINATOR'),
            'notifikasi/index' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'),
            'notifikasi/read' => array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'),
        );
        $user = auth_user(isset($routeRoles[$action]) ? $routeRoles[$action] : null);

        switch ($action) {
            case 'master/cabang':
                $result = handle_crud('cabang', array('kode_cabang', 'nama_cabang', 'alamat', 'telepon', 'aktif'), $user);
                break;
            case 'master/jenis_pengikatan':
                require_method('GET');
                $result = $pdo->query('SELECT id, kode, nama FROM master_jenis_pengikatan WHERE aktif = 1 ORDER BY nama')->fetchAll();
                break;
            case 'master/notaris':
                $result = handle_crud('notaris', array('nama', 'nama_kantor', 'alamat', 'telepon', 'email', 'aktif'), $user);
                break;
            case 'master/users':
                if (in_array($_SERVER['REQUEST_METHOD'], array('POST', 'PUT', 'PATCH'), true)) {
                    if (empty($data['id']) && empty($data['password'])) {
                        json_response(false, 'Password wajib untuk pengguna baru.', null, 422);
                    }
                    if (empty($data['id'])) {
                        foreach (array('nama', 'username', 'email', 'role') as $requiredField) {
                            required_value($data, $requiredField);
                        }
                    }
                    if (!empty($data['role']) && !in_array($data['role'], array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT', 'KOORDINATOR', 'PIC', 'NOTARIS'), true)) {
                        json_response(false, 'Role pengguna tidak dikenal.', null, 422);
                    }
                }
                $result = handle_crud(
                    'users',
                    array('cabang_id', 'notaris_id', 'nama', 'username', 'email', 'role', 'aktif'),
                    $user,
                    'password'
                );
                break;
            case 'master/pic':
                require_method('GET');
                $picSql = 'SELECT u.id, u.nama, u.cabang_id, c.nama_cabang
                           FROM users u LEFT JOIN cabang c ON c.id = u.cabang_id
                           WHERE u.role = ? AND u.aktif = 1';
                $picParams = array('PIC');
                if ($user['role'] === 'ADMIN_CABANG') {
                    $picCabangId = (int) ($user['cabang_id'] ?: 0);
                    if ($picCabangId <= 0 && !empty($_GET['cabang_id'])) {
                        $picCabangId = (int) $_GET['cabang_id'];
                    }
                    if ($picCabangId > 0) {
                        $picSql .= ' AND u.cabang_id = ?';
                        $picParams[] = $picCabangId;
                    }
                } elseif (!empty($_GET['cabang_id'])) {
                    $picSql .= ' AND u.cabang_id = ?';
                    $picParams[] = (int) $_GET['cabang_id'];
                }
                $picSql .= ' ORDER BY u.nama';
                $statement = $pdo->prepare($picSql);
                $statement->execute($picParams);
                $result = $statement->fetchAll();
                break;
            case 'master/kantor_pusat':
                $method = $_SERVER['REQUEST_METHOD'];
                if ($method === 'GET') {
                    $row = $pdo->query(
                        'SELECT nama, alamat, telepon, updated_at FROM kantor_pusat WHERE id = 1 LIMIT 1'
                    )->fetch();
                    if ($row) {
                        $result = array(
                            'nama' => $row['nama'],
                            'alamat' => $row['alamat'],
                            'telepon' => $row['telepon'] ?? '',
                            'updated_at' => $row['updated_at'] ?? null,
                        );
                    } else {
                        $result = kantor_pusat();
                    }
                    break;
                }
                require_method(array('POST', 'PUT', 'PATCH'));
                if ($user['role'] !== 'ADMIN_PUSAT') {
                    json_response(false, 'Hanya Admin Pusat yang dapat mengubah kantor pusat.', null, 403);
                }
                $nama = required_value($data, 'nama');
                $alamat = required_value($data, 'alamat');
                $telepon = isset($data['telepon']) ? trim((string) $data['telepon']) : '';
                $statement = $pdo->prepare(
                    'INSERT INTO kantor_pusat (id, nama, alamat, telepon, updated_by)
                     VALUES (1, ?, ?, ?, ?)
                     ON DUPLICATE KEY UPDATE
                        nama = VALUES(nama), alamat = VALUES(alamat),
                        telepon = VALUES(telepon), updated_by = VALUES(updated_by)'
                );
                $statement->execute(array(
                    $nama,
                    $alamat,
                    $telepon !== '' ? $telepon : null,
                    $user['id'],
                ));
                $result = array('nama' => $nama, 'alamat' => $alamat, 'telepon' => $telepon);
                break;
            case 'notifikasi/index':
                require_method('GET');
                $notifSql = 'SELECT * FROM notifications WHERE user_id = ?';
                if (!empty($_GET['unread_only'])) {
                    $notifSql .= ' AND is_read = 0';
                }
                $notifSql .= ' ORDER BY created_at DESC, id DESC LIMIT 100';
                $statement = $pdo->prepare($notifSql);
                $statement->execute(array($user['id']));
                $items = $statement->fetchAll();
                $countStmt = $pdo->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0');
                $countStmt->execute(array($user['id']));
                $result = array(
                    'items' => $items,
                    'unread' => (int) $countStmt->fetchColumn(),
                );
                break;
            case 'notifikasi/read':
                require_method(array('POST', 'PATCH'));
                if (!empty($data['all'])) {
                    $statement = $pdo->prepare(
                        'UPDATE notifications SET is_read = 1, read_at = NOW() WHERE user_id = ? AND is_read = 0'
                    );
                    $statement->execute(array($user['id']));
                    $result = array('updated' => $statement->rowCount());
                    break;
                }
                $notifId = (int) required_value($data, 'id');
                $statement = $pdo->prepare(
                    'UPDATE notifications SET is_read = 1, read_at = NOW() WHERE id = ? AND user_id = ?'
                );
                $statement->execute(array($notifId, $user['id']));
                $result = array('id' => $notifId, 'updated' => $statement->rowCount());
                break;
            case 'jaminan/lookup_pby':
                $noAkad = isset($_GET['no_akad'])
                    ? trim((string) $_GET['no_akad'])
                    : (isset($data['no_akad']) ? trim((string) $data['no_akad']) : '');
                if ($noAkad === '') {
                    json_response(false, 'Field no_akad wajib diisi.', null, 422);
                }

                $row = null;
                try {
                    $statement = $pdo->prepare(
                        'SELECT no_akad, nama_anggota, nominal_pby, tgl_penyerahan,
                                tgl_akad, jenis_jaminan, identitas_jaminan, status_akad
                         FROM apk_pby WHERE no_akad = ? LIMIT 1'
                    );
                    $statement->execute(array($noAkad));
                    $row = $statement->fetch();
                } catch (Throwable $ignored) {
                    $row = null;
                }
                if ($row) {
                    json_response(true, 'Data Apk Pby berhasil ditarik.', $row);
                }

                $demoConfig = dirname(__DIR__) . '/config/pby_demo.php';
                $demoEnabled = getenv('PBV_DEMO') === '1'
                    || (is_file($demoConfig) && (include $demoConfig) === true);
                if (!$demoEnabled) {
                    json_response(false, 'Nomor akad tidak ditemukan di Apk Pby.', null, 404);
                }
                json_response(true, 'Data demo Apk Pby berhasil ditarik.', pby_demo_lookup($noAkad));
                break;
            case 'jaminan/pby_list':
                require_method('GET');
                $search = isset($_GET['search']) ? trim((string) $_GET['search']) : '';
                $sql = 'SELECT no_akad, nama_anggota, nominal_pby, tgl_penyerahan,
                               tgl_akad, jenis_jaminan, identitas_jaminan, status_akad
                        FROM apk_pby';
                $params = array();
                if ($search !== '') {
                    $sql .= ' WHERE no_akad LIKE ? OR nama_anggota LIKE ? OR identitas_jaminan LIKE ?';
                    $term = '%' . $search . '%';
                    $params = array($term, $term, $term);
                }
                $sql .= ' ORDER BY no_akad ASC LIMIT 100';
                $statement = $pdo->prepare($sql);
                $statement->execute($params);
                $result = $statement->fetchAll();
                break;
            case 'jaminan/index':
                $sql = 'SELECT j.*, c.nama_cabang,
                        (SELECT e.status_pengiriman FROM ekspedisi_logs e WHERE e.jaminan_id = j.id ORDER BY e.id DESC LIMIT 1) AS status_pengiriman_terakhir,
                        (SELECT e2.nama_pic FROM ekspedisi_logs e2 WHERE e2.jaminan_id = j.id AND e2.tahap_ekspedisi = \'KE_PUSAT\' ORDER BY e2.id DESC LIMIT 1) AS nama_pic_terakhir,
                        (SELECT p.id FROM pengikatan p WHERE p.jaminan_id = j.id LIMIT 1) AS pengikatan_id,
                        (SELECT b.nominal_bayar FROM pembayaran_pengikatan b JOIN pengikatan p ON p.id = b.pengikatan_id WHERE p.jaminan_id = j.id LIMIT 1) AS pembayaran_nominal
                        FROM jaminan j JOIN cabang c ON c.id = j.cabang_id WHERE 1 = 1';
                $params = array();
                foreach (array('status_dokumen', 'jalur_proses', 'status_akad') as $filter) {
                    if (!empty($_GET[$filter])) {
                        $sql .= ' AND j.' . $filter . ' = ?';
                        $params[] = $_GET[$filter];
                    }
                }
                if (in_array($user['role'], array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG'), true)) {
                    $sql .= ' AND j.cabang_id = ?';
                    $params[] = $user['cabang_id'];
                }
                if ($user['role'] === 'PIC') {
                    $sql .= ' AND EXISTS (SELECT 1 FROM ekspedisi_logs ep
                              WHERE ep.jaminan_id = j.id AND ep.pic_id = ?)';
                    $params[] = $user['id'];
                }
                if (!empty($_GET['search'])) {
                    $sql .= ' AND (j.no_akad LIKE ? OR j.nama_anggota LIKE ? OR c.nama_cabang LIKE ?)';
                    $term = '%' . $_GET['search'] . '%';
                    $params = array_merge($params, array($term, $term, $term));
                }
                $sql .= ' ORDER BY j.created_at DESC';
                $statement = $pdo->prepare($sql);
                $statement->execute($params);
                $result = $statement->fetchAll();
                break;
            case 'jaminan/show':
                $id = (int) required_value($_GET, 'id');
                $statement = $pdo->prepare('SELECT j.*, c.nama_cabang FROM jaminan j JOIN cabang c ON c.id = j.cabang_id WHERE j.id = ?');
                $statement->execute(array($id));
                $result = $statement->fetch();
                if (!$result) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                assert_jaminan_access($id, $user);
                assert_pic_assignment($id, $user);
                if ($user['role'] === 'NOTARIS') {
                    // Notaris hanya boleh melihat jaminan yang diikat olehnya.
                    $check = $pdo->prepare('SELECT 1 FROM pengikatan WHERE jaminan_id = ? AND notaris_id = ? LIMIT 1');
                    $check->execute(array($id, $user['notaris_id']));
                    if (!$check->fetchColumn()) {
                        json_response(false, 'Data jaminan bukan penugasan Notaris Anda.', null, 403);
                    }
                }
                $statement = $pdo->prepare(
                    'SELECT e.*, r.nama AS nama_penerima
                     FROM ekspedisi_logs e LEFT JOIN users r ON r.id = e.received_by
                     WHERE e.jaminan_id = ? ORDER BY e.tgl_ekspedisi DESC, e.id DESC'
                );
                $statement->execute(array($id));
                $expeditions = $statement->fetchAll();
                $pusatInfo = kantor_pusat();
                foreach ($expeditions as &$expedition) {
                    $expedition['ttd_pic_url'] = public_file_url(isset($expedition['ttd_pic_url']) ? $expedition['ttd_pic_url'] : null);
                    $expedition['foto_barang_url'] = public_file_url(isset($expedition['foto_barang_url']) ? $expedition['foto_barang_url'] : null);
                    $expedition['tujuan_alamat'] = $pusatInfo['alamat'];
                }
                unset($expedition);
                $result['ekspedisi'] = $expeditions;
                $statement = $pdo->prepare(
                    'SELECT l.*, u.nama AS changed_by_nama FROM jaminan_status_logs l
                     LEFT JOIN users u ON u.id = l.changed_by
                     WHERE l.jaminan_id = ? ORDER BY l.changed_at DESC, l.id DESC'
                );
                $statement->execute(array($id));
                $result['status_logs'] = $statement->fetchAll();
                $statement = $pdo->prepare(
                    'SELECT p.*, jp.kode AS jenis_pengikatan, n.nama AS nama_notaris,
                     b.nominal_bayar, b.status_pembayaran, b.tgl_bayar, b.bukti_bayar_url
                     FROM pengikatan p JOIN master_jenis_pengikatan jp ON jp.id = p.jenis_pengikatan_id
                     JOIN notaris n ON n.id = p.notaris_id LEFT JOIN pembayaran_pengikatan b ON b.pengikatan_id = p.id
                     WHERE p.jaminan_id = ? LIMIT 1'
                );
                $statement->execute(array($id));
                $result['pengikatan'] = $statement->fetch() ?: null;
                break;
            case 'jaminan/store':
                require_method('POST');
                $noAkad = trim((string) required_value($data, 'no_akad'));
                $nama = trim((string) required_value($data, 'nama_anggota'));
                $nominal = (float) required_value($data, 'nominal_pby');
                $cabang = (int) ($user['cabang_id'] ?: required_value($data, 'cabang_id'));
                if (in_array($user['role'], array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG'), true) &&
                    (int) $user['cabang_id'] !== $cabang) {
                    json_response(false, 'Penerimaan hanya dapat dibuat untuk cabang akun Anda.', null, 403);
                }
                $tgl = required_value($data, 'tgl_penyerahan');
                if ($nominal < 0) json_response(false, 'Nominal pembiayaan tidak boleh negatif.', null, 422);
                $noSerah = !empty($data['no_serah_terima']) ? trim($data['no_serah_terima']) : 'STT-' . date('Ymd') . '-' . strtoupper(bin2hex(random_bytes(3)));
                $checklist = isset($data['checklist_fisik']) ? $data['checklist_fisik'] : array();
                if (!is_array($checklist)) json_response(false, 'Checklist pemeriksaan fisik tidak valid.', null, 422);
                $catatan = isset($data['catatan']) && trim((string) $data['catatan']) !== ''
                    ? trim((string) $data['catatan']) : null;
                $tglAkad = !empty($data['tgl_akad']) ? $data['tgl_akad'] : $tgl;
                $jenisJaminan = isset($data['jenis_jaminan']) && trim((string) $data['jenis_jaminan']) !== ''
                    ? trim((string) $data['jenis_jaminan']) : null;
                $identitasJaminan = isset($data['identitas_jaminan']) && trim((string) $data['identitas_jaminan']) !== ''
                    ? trim((string) $data['identitas_jaminan']) : null;
                $statusAkad = isset($data['status_akad']) && trim((string) $data['status_akad']) !== ''
                    ? trim((string) $data['status_akad']) : 'AKTIF';
                $statusAwal = $user['role'] === 'MARKETING' ? 'DRAFT' : 'DITERIMA_CABANG';
                $statement = $pdo->prepare(
                    'INSERT INTO jaminan (no_akad, nama_anggota, nominal_pby, cabang_id, created_by, no_serah_terima, tgl_penyerahan, tgl_akad, jenis_jaminan, identitas_jaminan, status_akad, status_dokumen, checklist_fisik, catatan)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
                );
                $statement->execute(array(
                    $noAkad, $nama, $nominal, $cabang, $user['id'], $noSerah, $tgl,
                    $tglAkad, $jenisJaminan, $identitasJaminan, $statusAkad,
                    $statusAwal, json_encode($checklist, JSON_UNESCAPED_UNICODE), $catatan
                ));
                $newId = (int) $pdo->lastInsertId();
                $statement = $pdo->prepare(
                    'SELECT j.*, c.nama_cabang FROM jaminan j JOIN cabang c ON c.id = j.cabang_id WHERE j.id = ?'
                );
                $statement->execute(array($newId));
                $result = $statement->fetch();
                break;
            case 'jaminan/ajukan':
                require_method('POST');
                $id = (int) required_value($data, 'id');
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare('SELECT created_by, status_dokumen FROM jaminan WHERE id = ?');
                $statement->execute(array($id));
                $row = $statement->fetch();
                if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                if ($user['role'] === 'MARKETING' && (int) $row['created_by'] !== (int) $user['id']) {
                    json_response(false, 'Anda hanya dapat mengajukan data milik Anda.', null, 403);
                }
                if (!in_array($row['status_dokumen'], array('DRAFT', 'REVISI'), true)) {
                    json_response(false, 'Hanya data berstatus DRAFT/REVISI yang dapat diajukan.', null, 409);
                }
                $pdo->prepare('UPDATE jaminan SET status_dokumen = ?, catatan_revisi = NULL WHERE id = ?')
                    ->execute(array('DIAJUKAN', $id));
                $result = array('jaminan_id' => $id, 'status_dokumen' => 'DIAJUKAN');
                break;
            case 'jaminan/update':
                require_method(array('POST', 'PATCH'));
                $id = (int) required_value($data, 'id');
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare('SELECT created_by, status_dokumen FROM jaminan WHERE id = ?');
                $statement->execute(array($id));
                $row = $statement->fetch();
                if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                // Koreksi data (mis. kesalahan input dari Apk Pby) diizinkan untuk
                // role operasional selama masih dalam cabang yang sama. Perubahan
                // status pembiayaan tidak lewat sini (lihat jaminan/update_status,
                // khusus ADMIN_PUSAT).
                if (!in_array($user['role'], array('MARKETING', 'KARYAWAN', 'ADMIN_CABANG', 'ADMIN_PUSAT'), true)) {
                    json_response(false, 'Anda tidak berhak mengubah data ini.', null, 403);
                }
                $allowedFields = array('no_akad', 'nama_anggota', 'nominal_pby', 'no_serah_terima', 'tgl_penyerahan', 'tgl_akad', 'jenis_jaminan', 'identitas_jaminan', 'checklist_fisik', 'catatan');
                $sets = array();
                $values = array();
                foreach ($allowedFields as $field) {
                    if (!array_key_exists($field, $data)) {
                        continue;
                    }
                    if ($field === 'checklist_fisik') {
                        if (!is_array($data[$field])) {
                            json_response(false, 'Checklist pemeriksaan fisik tidak valid.', null, 422);
                        }
                        $values[$field] = json_encode($data[$field], JSON_UNESCAPED_UNICODE);
                    } elseif ($field === 'nominal_pby') {
                        $value = (float) $data[$field];
                        if ($value < 0) json_response(false, 'Nominal pembiayaan tidak boleh negatif.', null, 422);
                        $values[$field] = $value;
                    } elseif ($field === 'no_serah_terima' || $field === 'catatan' || $field === 'tgl_akad' || $field === 'jenis_jaminan' || $field === 'identitas_jaminan') {
                        $values[$field] = $data[$field] === '' ? null : $data[$field];
                    } else {
                        $values[$field] = $data[$field];
                    }
                }
                if (!$values) json_response(false, 'Tidak ada perubahan data.', null, 422);
                $params = array();
                foreach ($values as $field => $value) {
                    $sets[] = $field . ' = ?';
                    $params[] = $value;
                }
                $params[] = $id;
                $pdo->prepare('UPDATE jaminan SET ' . implode(', ', $sets) . ' WHERE id = ?')->execute($params);
                $statement = $pdo->prepare('SELECT j.*, c.nama_cabang FROM jaminan j JOIN cabang c ON c.id = j.cabang_id WHERE j.id = ?');
                $statement->execute(array($id));
                $result = $statement->fetch();
                break;
            case 'jaminan/update_status':
                require_method(array('POST', 'PATCH'));
                $id = (int) required_value($data, 'id');
                $catatan = isset($data['catatan']) ? trim((string) $data['catatan']) : '';
                $pdo->beginTransaction();
                try {
                    if (isset($data['status_dokumen'])) {
                        $statusBaru = strtoupper(trim((string) $data['status_dokumen']));
                        $statusValid = array('DITERIMA_PUSAT', 'DIKIRIM_KE_PUSAT', 'SIAP_DI_BRANKAS', 'DI_BRANKAS', 'DITERIMA_CABANG');
                        if (!in_array($statusBaru, $statusValid, true)) {
                            json_response(false, 'Status pengiriman/dokumen tidak dikenal.', null, 422);
                        }
                        $statement = $pdo->prepare('SELECT status_dokumen FROM jaminan WHERE id = ?');
                        $statement->execute(array($id));
                        $row = $statement->fetch();
                        if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                        $statusLama = $row['status_dokumen'];

                        $pdo->prepare('UPDATE jaminan SET status_dokumen = ? WHERE id = ?')
                            ->execute(array($statusBaru, $id));
                        $pdo->prepare(
                            'INSERT INTO jaminan_status_logs (jaminan_id, status_lama, status_baru, changed_by, catatan)
                             VALUES (?, ?, ?, ?, ?)'
                        )->execute(array($id, $statusLama, $statusBaru, $user['id'], $catatan === '' ? null : $catatan));
                    } else {
                        $statusBaru = strtoupper(trim((string) required_value($data, 'status_akad')));
                        $statusValid = array('AKTIF', 'REALISASI', 'PENCAIRAN', 'LUNAS');
                        if (!in_array($statusBaru, $statusValid, true)) {
                            json_response(false, 'Status pembiayaan tidak dikenal.', null, 422);
                        }
                        $statement = $pdo->prepare('SELECT status_akad FROM jaminan WHERE id = ?');
                        $statement->execute(array($id));
                        $row = $statement->fetch();
                        if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                        $statusLama = $row['status_akad'];
                        if ($statusLama === $statusBaru) {
                            json_response(false, 'Status pembiayaan belum berubah.', null, 422);
                        }
                        $pdo->prepare('UPDATE jaminan SET status_akad = ? WHERE id = ?')
                            ->execute(array($statusBaru, $id));
                        $pdo->prepare(
                            'INSERT INTO jaminan_status_logs (jaminan_id, status_lama, status_baru, changed_by, catatan)
                             VALUES (?, ?, ?, ?, ?)'
                        )->execute(array($id, $statusLama, $statusBaru, $user['id'], $catatan === '' ? null : $catatan));
                    }
                    $pdo->commit();
                } catch (Throwable $error) {
                    $pdo->rollBack();
                    json_response(false, 'Gagal menyimpan perubahan status.', null, 500);
                }
                $statement = $pdo->prepare('SELECT j.*, c.nama_cabang FROM jaminan j JOIN cabang c ON c.id = j.cabang_id WHERE j.id = ?');
                $statement->execute(array($id));
                $result = $statement->fetch();
                break;
            case 'jaminan/validasi':
                require_method('POST');
                $id = (int) required_value($data, 'id');
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare('SELECT status_dokumen FROM jaminan WHERE id = ?');
                $statement->execute(array($id));
                $row = $statement->fetch();
                if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                if ($row['status_dokumen'] !== 'DIAJUKAN') {
                    json_response(false, 'Hanya berkas berstatus DIAJUKAN yang dapat divalidasi.', null, 409);
                }
                $pdo->prepare("UPDATE jaminan SET status_dokumen = 'DITERIMA_CABANG', validated_by = ?, tgl_validasi = NOW(), catatan_revisi = NULL WHERE id = ?")
                    ->execute(array($user['id'], $id));
                $result = array('jaminan_id' => $id, 'status_dokumen' => 'DITERIMA_CABANG');
                break;
            case 'jaminan/revisi':
                require_method('POST');
                $id = (int) required_value($data, 'id');
                $catatanRevisi = trim((string) required_value($data, 'catatan_revisi'));
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare('SELECT status_dokumen FROM jaminan WHERE id = ?');
                $statement->execute(array($id));
                $row = $statement->fetch();
                if (!$row) json_response(false, 'Data jaminan tidak ditemukan.', null, 404);
                if ($row['status_dokumen'] !== 'DIAJUKAN') {
                    json_response(false, 'Hanya berkas berstatus DIAJUKAN yang dapat dikembalikan untuk revisi.', null, 409);
                }
                $pdo->prepare("UPDATE jaminan SET status_dokumen = 'REVISI', catatan_revisi = ? WHERE id = ?")
                    ->execute(array($catatanRevisi, $id));
                $result = array('jaminan_id' => $id, 'status_dokumen' => 'REVISI');
                break;
            case 'ekspedisi/index':
                if (!empty($_GET['jaminan_id'])) {
                    $id = (int) $_GET['jaminan_id'];
                    assert_jaminan_access($id, $user);
                    assert_pic_assignment($id, $user);
                    $statement = $pdo->prepare(
                        'SELECT e.*, r.nama AS nama_penerima
                         FROM ekspedisi_logs e LEFT JOIN users r ON r.id = e.received_by
                         WHERE e.jaminan_id = ? ORDER BY e.tgl_ekspedisi DESC, e.id DESC'
                    );
                    $statement->execute(array($id));
                    $rows = $statement->fetchAll();
                    $pusatInfo = kantor_pusat();
                    foreach ($rows as &$row) {
                        $row['ttd_pic_url'] = public_file_url(isset($row['ttd_pic_url']) ? $row['ttd_pic_url'] : null);
                        $row['foto_barang_url'] = public_file_url(isset($row['foto_barang_url']) ? $row['foto_barang_url'] : null);
                        $row['tujuan_alamat'] = $pusatInfo['alamat'];
                    }
                    unset($row);
                    $result = $rows;
                    break;
                }

                $sql = 'SELECT e.id, e.jaminan_id, e.pic_id, e.tahap_ekspedisi, e.bentuk_dokumen,
                               e.tgl_ekspedisi, e.received_pic_at, e.picked_up_at,
                               e.status_pengiriman, e.nama_pic, e.ttd_pic_url,
                               e.foto_barang_url, e.siap_kirim, e.received_by, e.received_at, e.catatan_penerimaan, e.catatan,
                               r.nama AS nama_penerima,
                               j.no_akad, j.nama_anggota, j.cabang_id, j.status_dokumen, c.nama_cabang,
                               CASE e.tahap_ekspedisi
                                 WHEN \'KE_PUSAT\' THEN c.nama_cabang
                                 WHEN \'EKS_1_PUSAT_KE_PIC\' THEN \'Kantor Pusat\'
                                 WHEN \'EKS_2_PIC_KE_CABANG\' THEN COALESCE(e.nama_pic, \'PIC\')
                                 WHEN \'EKS_3_CABANG_KE_NOTARIS\' THEN c.nama_cabang
                               END AS asal_lokasi,
                               CASE e.tahap_ekspedisi
                                 WHEN \'KE_PUSAT\' THEN \'Kantor Pusat\'
                                 WHEN \'EKS_1_PUSAT_KE_PIC\' THEN COALESCE(e.nama_pic, \'PIC\')
                                 WHEN \'EKS_2_PIC_KE_CABANG\' THEN c.nama_cabang
                                 WHEN \'EKS_3_CABANG_KE_NOTARIS\' THEN COALESCE(n.nama, \'Notaris\')
                               END AS tujuan_lokasi
                        FROM ekspedisi_logs e
                        JOIN jaminan j ON j.id = e.jaminan_id
                        JOIN cabang c ON c.id = j.cabang_id
                        LEFT JOIN pengikatan p ON p.jaminan_id = j.id
                        LEFT JOIN notaris n ON n.id = p.notaris_id
                        LEFT JOIN users r ON r.id = e.received_by
                        WHERE 1 = 1';
                $params = array();
                if ($user['role'] === 'ADMIN_CABANG') {
                    $sql .= ' AND j.cabang_id = ?';
                    $params[] = $user['cabang_id'];
                }
                if ($user['role'] === 'PIC') {
                    $sql .= ' AND e.pic_id = ?';
                    $params[] = $user['id'];
                }
                if (!empty($_GET['status_pengiriman'])) {
                    $sql .= ' AND e.status_pengiriman = ?';
                    $params[] = $_GET['status_pengiriman'];
                }
                if (!empty($_GET['tahap_ekspedisi'])) {
                    $sql .= ' AND e.tahap_ekspedisi = ?';
                    $params[] = $_GET['tahap_ekspedisi'];
                }
                $sql .= ' ORDER BY e.tgl_ekspedisi DESC, e.id DESC';
                $statement = $pdo->prepare($sql);
                $statement->execute($params);
                $rows = $statement->fetchAll();
                $pusatInfo = kantor_pusat();
                foreach ($rows as &$row) {
                    $row['ttd_pic_url'] = public_file_url(isset($row['ttd_pic_url']) ? $row['ttd_pic_url'] : null);
                    $row['foto_barang_url'] = public_file_url(isset($row['foto_barang_url']) ? $row['foto_barang_url'] : null);
                    $row['tujuan_alamat'] = $pusatInfo['alamat'];
                }
                unset($row);
                $result = $rows;
                break;
            case 'ekspedisi/store':
                require_method('POST');
                $stage = (string) required_value($data, 'tahap_ekspedisi');
                $allowedStages = array('KE_PUSAT', 'EKS_1_PUSAT_KE_PIC', 'EKS_2_PIC_KE_CABANG', 'EKS_3_CABANG_KE_NOTARIS');
                if (!in_array($stage, $allowedStages, true)) json_response(false, 'Tahap ekspedisi tidak dikenal.', null, 422);
                if ($user['role'] === 'ADMIN_CABANG' && $stage !== 'KE_PUSAT') {
                    json_response(false, 'Admin Cabang hanya dapat menugaskan PIC untuk pengiriman ke kantor pusat.', null, 403);
                }
                $documentForm = (string) required_value($data, 'bentuk_dokumen');
                if (!in_array($documentForm, array('FISIK', 'DIGITAL', 'FISIK_DAN_DIGITAL'), true)) {
                    json_response(false, 'Bentuk dokumen tidak dikenal.', null, 422);
                }
                $shippingStatus = isset($data['status_pengiriman']) ? $data['status_pengiriman'] : 'DIKIRIM';
                if (!in_array($shippingStatus, array('MENUNGGU', 'DIKIRIM', 'DITERIMA', 'TERKENDALA'), true)) {
                    json_response(false, 'Status pengiriman tidak dikenal.', null, 422);
                }
                $id = (int) required_value($data, 'jaminan_id');
                assert_jaminan_access($id, $user);

                if ($stage === 'KE_PUSAT' && $user['role'] !== 'PIC') {
                    // Penugasan PIC pengiriman ke kantor pusat dilakukan Admin
                    // Cabang/Pusat. Status jaminan tetap DITERIMA_CABANG sampai PIC
                    // benar-benar mengirim (lihat ekspedisi/update_status).
                    $current = $pdo->prepare(
                        'SELECT status_dokumen, cabang_id, no_akad, nama_anggota FROM jaminan WHERE id = ?'
                    );
                    $current->execute(array($id));
                    $jaminanRow = $current->fetch();
                    if (!$jaminanRow || $jaminanRow['status_dokumen'] !== 'DITERIMA_CABANG') {
                        json_response(false, 'Pengiriman KE_PUSAT hanya dapat ditugaskan untuk jaminan yang diterima di cabang.', null, 409);
                    }
                    list($picId, $namaPic) = assert_pic_in_cabang(required_value($data, 'pic_id'), $id);
                    $tglEkspedisi = required_value($data, 'tgl_ekspedisi');
                    $pdo->beginTransaction();
                    $existing = $pdo->prepare(
                        "SELECT id FROM ekspedisi_logs
                         WHERE jaminan_id = ? AND tahap_ekspedisi = 'KE_PUSAT' AND status_pengiriman = 'MENUNGGU'
                         ORDER BY id DESC LIMIT 1"
                    );
                    $existing->execute(array($id));
                    $pendingId = $existing->fetchColumn();
                    if ($pendingId) {
                        $pdo->prepare(
                            'UPDATE ekspedisi_logs SET bentuk_dokumen = ?, pic_id = ?, nama_pic = ?,
                                   tgl_ekspedisi = ?, created_by = ? WHERE id = ?'
                        )->execute(array($documentForm, $picId, $namaPic, $tglEkspedisi, $user['id'], (int) $pendingId));
                        $ekspedisiId = (int) $pendingId;
                    } else {
                        $pdo->prepare(
                            'INSERT INTO ekspedisi_logs (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic,
                                tgl_ekspedisi, status_pengiriman, created_by)
                             VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
                        )->execute(array($id, 'KE_PUSAT', $documentForm, $picId, $namaPic, $tglEkspedisi, 'MENUNGGU', $user['id']));
                        $ekspedisiId = (int) $pdo->lastInsertId();
                    }
                    $pusat = kantor_pusat();
                    create_notification(
                        $picId,
                        'Tugas pengiriman ke kantor pusat',
                        'Anda ditugaskan mengirim jaminan ' . $jaminanRow['no_akad'] . ' (' . $jaminanRow['nama_anggota']
                            . ') ke ' . $pusat['nama'] . ', ' . $pusat['alamat'] . '.',
                        'EKSPEDISI',
                        'ekspedisi_logs',
                        $ekspedisiId
                    );
                    $pdo->commit();
                    $result = array(
                        'id' => $ekspedisiId,
                        'status_pengiriman' => 'MENUNGGU',
                        'pic_id' => $picId,
                        'nama_pic' => $namaPic,
                    );
                    break;
                }

                // Tahap ekspedisi lain (Pusat<->PIC<->Cabang<->Notaris).
                // Tanda tangan (kanvas live) dan foto barang wajib berasal dari
                // PIC. PIC wajib mengirim konfirmasi siap_kirim saat mencatat
                // ekspedisi.
                $hasFile = isset($_FILES['ttd_pic']) || isset($_FILES['foto_barang']);
                if ($user['role'] !== 'PIC' && $hasFile) {
                    json_response(false, 'Tanda tangan dan foto barang hanya dapat diunggah oleh PIC.', null, 403);
                }
                $signature = $user['role'] === 'PIC' ? upload_file('ttd_pic', 'ttd') : null;
                $photo = $user['role'] === 'PIC' ? upload_file('foto_barang', 'barang') : null;
                $siapKirim = !empty($data['siap_kirim']) &&
                    in_array($data['siap_kirim'], array('1', 1, 'true', true), true);
                if ($user['role'] === 'PIC' && !$siapKirim) {
                    json_response(false, 'PIC wajib menyetujui bahwa dokumen sudah diterima di kantor dan siap dikirim ke pusat.', null, 422);
                }
                if ($user['role'] === 'PIC' && $signature === null) {
                    json_response(false, 'Tanda tangan PIC wajib diisi.', null, 422);
                }
                if ($user['role'] === 'PIC' && $photo === null) {
                    json_response(false, 'Foto bukti dokumen di kantor wajib diunggah.', null, 422);
                }
                list($picId, $namaPic) = resolve_ekspedisi_pic($data, $user);
                $pdo->beginTransaction();
                $statement = $pdo->prepare(
                    'INSERT INTO ekspedisi_logs (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic,
                        tgl_ekspedisi, status_pengiriman, ttd_pic_url, foto_barang_url, siap_kirim, catatan, created_by)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
                );
                $statement->execute(array(
                    $id, $stage, $documentForm, $picId, $namaPic,
                    required_value($data, 'tgl_ekspedisi'),
                    $shippingStatus, $signature, $photo,
                    $siapKirim ? 1 : 0,
                    isset($data['catatan']) ? $data['catatan'] : null, $user['id']
                ));
                $ekspedisiId = (int) $pdo->lastInsertId();
                if ($stage === 'KE_PUSAT' && $user['role'] === 'PIC') {
                    // PIC mencatat sendiri pengiriman ke pusat: dokumen resmi
                    // berstatus dikirim ke pusat.
                    $check = $pdo->prepare('SELECT status_dokumen FROM jaminan WHERE id = ?');
                    $check->execute(array($id));
                    if ($check->fetchColumn() !== 'DITERIMA_CABANG') {
                        $pdo->rollBack();
                        json_response(false, 'Pengiriman ke pusat hanya dapat dicatat untuk jaminan yang diterima di cabang.', null, 409);
                    }
                    $pdo->prepare(
                        "UPDATE jaminan SET status_dokumen = 'DIKIRIM_KE_PUSAT' WHERE id = ?"
                    )->execute(array($id));
                    $pusat = kantor_pusat();
                    $row = $pdo->prepare('SELECT no_akad, nama_anggota FROM jaminan WHERE id = ?');
                    $row->execute(array($id));
                    $j = $row->fetch();
                    $label = trim(($j['no_akad'] ?? '') . ' (' . ($j['nama_anggota'] ?? '') . ')');
                    notify_users(
                        user_ids_by_role('ADMIN_PUSAT'),
                        'Pengiriman menuju kantor pusat',
                        'Jaminan ' . $label . ' sedang dikirim ke ' . $pusat['nama'] . ' oleh ' . ($user['nama'] ?: 'PIC') . '.',
                        'EKSPEDISI',
                        'ekspedisi_logs',
                        $ekspedisiId
                    );
                }
                $pdo->commit();
                $result = array(
                    'id' => $ekspedisiId,
                    'ttd_pic_url' => public_file_url($signature),
                    'foto_barang_url' => public_file_url($photo),
                );
                break;
            case 'ekspedisi/accept':
                require_method('POST');
                $id = (int) required_value($data, 'id');
                $statement = $pdo->prepare(
                    'SELECT e.jaminan_id, e.pic_id, e.tahap_ekspedisi, e.status_pengiriman,
                            j.no_akad, j.nama_anggota, j.cabang_id, j.status_dokumen
                     FROM ekspedisi_logs e JOIN jaminan j ON j.id = e.jaminan_id
                     WHERE e.id = ?'
                );
                $statement->execute(array($id));
                $shipment = $statement->fetch();
                if (!$shipment) json_response(false, 'Data ekspedisi tidak ditemukan.', null, 404);
                if ((int) $shipment['pic_id'] !== (int) $user['id']) {
                    json_response(false, 'Pengiriman ini bukan tugas PIC Anda.', null, 403);
                }
                if (!in_array($shipment['tahap_ekspedisi'], array('KE_PUSAT', 'EKS_3_CABANG_KE_NOTARIS'), true)) {
                    json_response(false, 'ACC PIC hanya untuk pengiriman ke kantor pusat atau pengantaran ke notaris.', null, 422);
                }
                if ($shipment['status_pengiriman'] !== 'MENUNGGU') {
                    json_response(false, 'Pengiriman ini sudah diproses.', null, 409);
                }
                if ($shipment['tahap_ekspedisi'] === 'KE_PUSAT' && $shipment['status_dokumen'] !== 'DITERIMA_CABANG') {
                    json_response(false, 'Jaminan tidak dalam status diterima cabang.', null, 409);
                }
                $receivedPicAt = (string) required_value($data, 'received_pic_at');
                $pickedUpAt = (string) required_value($data, 'picked_up_at');
                $signature = upload_file('ttd_pic', 'ttd');
                $photo = upload_file('foto_barang', 'barang');
                if ($signature === null) json_response(false, 'Tanda tangan PIC wajib diunggah.', null, 422);
                if ($photo === null) json_response(false, 'Foto barang jaminan wajib diunggah.', null, 422);
                $catatan = isset($data['catatan']) && trim((string) $data['catatan']) !== ''
                    ? trim((string) $data['catatan'])
                    : null;
                $pdo->beginTransaction();
                $pdo->prepare(
                    'UPDATE ekspedisi_logs SET status_pengiriman = ?, nama_pic = ?,
                        received_pic_at = ?, picked_up_at = ?, tgl_ekspedisi = ?,
                        ttd_pic_url = ?, foto_barang_url = ?, catatan = ? WHERE id = ?'
                )->execute(array(
                    'DIKIRIM', $user['nama'], $receivedPicAt, $pickedUpAt, $pickedUpAt,
                    $signature, $photo, $catatan, $id,
                ));
                if ($shipment['tahap_ekspedisi'] === 'KE_PUSAT') {
                    $pdo->prepare(
                        "UPDATE jaminan SET status_dokumen = 'DIKIRIM_KE_PUSAT'
                         WHERE id = ? AND status_dokumen = 'DITERIMA_CABANG'"
                    )->execute(array($shipment['jaminan_id']));
                    $pusat = kantor_pusat();
                    $label = trim($shipment['no_akad'] . ' (' . $shipment['nama_anggota'] . ')');
                    $message = 'Jaminan ' . $label . ' sedang dikirim ke ' . $pusat['nama']
                        . ' oleh ' . ($user['nama'] ?: 'PIC') . '.';
                    notify_users(user_ids_by_role('ADMIN_PUSAT'), 'Pengiriman menuju kantor pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                    if (!empty($shipment['cabang_id'])) {
                        notify_users(user_ids_by_role('ADMIN_CABANG', $shipment['cabang_id']), 'Pengiriman ke kantor pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                    }
                } else {
                    // Pengantaran dokumen ke notaris: beri tahu koordinator.
                    $label = trim($shipment['no_akad'] . ' (' . $shipment['nama_anggota'] . ')');
                    $message = 'Dokumen ' . $label . ' sedang diantar ke notaris oleh '
                        . ($user['nama'] ?: 'PIC') . '.';
                    notify_users(user_ids_by_role('KOORDINATOR'), 'Pengantaran ke notaris', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                }
                $pdo->commit();
                $result = array(
                    'id' => $id,
                    'status_pengiriman' => 'DIKIRIM',
                    'nama_pic' => $user['nama'],
                    'received_pic_at' => $receivedPicAt,
                    'picked_up_at' => $pickedUpAt,
                    'ttd_pic_url' => public_file_url($signature),
                    'foto_barang_url' => public_file_url($photo),
                );
                break;
            case 'ekspedisi/update_status':
                require_method(array('POST', 'PATCH'));
                if ($user['role'] === 'ADMIN_CABANG') {
                    json_response(false, 'Admin Cabang hanya dapat menugaskan PIC. Perubahan status dilakukan oleh PIC.', null, 403);
                }
                $id = (int) required_value($data, 'id');
                $statement = $pdo->prepare(
                    'SELECT e.jaminan_id, e.pic_id, e.tahap_ekspedisi, e.status_pengiriman,
                            j.status_dokumen
                     FROM ekspedisi_logs e JOIN jaminan j ON j.id = e.jaminan_id
                     WHERE e.id = ?'
                );
                $statement->execute(array($id));
                $shipment = $statement->fetch();
                if (!$shipment) json_response(false, 'Data ekspedisi tidak ditemukan.', null, 404);
                if (!pic_can_access_ekspedisi($shipment['pic_id'], $user)) {
                    json_response(false, 'Pengiriman ini bukan tugas PIC Anda.', null, 403);
                }
                assert_jaminan_access($shipment['jaminan_id'], $user);
                $status = (string) required_value($data, 'status_pengiriman');
                if (!in_array($status, array('MENUNGGU', 'DIKIRIM', 'DITERIMA', 'TERKENDALA'), true)) {
                    json_response(false, 'Status pengiriman tidak dikenal.', null, 422);
                }

                $hasFile = isset($_FILES['ttd_pic']) || isset($_FILES['foto_barang']);
                if ($user['role'] !== 'PIC' && $hasFile) {
                    json_response(false, 'Tanda tangan dan foto barang hanya dapat diunggah oleh PIC.', null, 403);
                }
                $signature = $user['role'] === 'PIC' ? upload_file('ttd_pic', 'ttd') : null;
                $photo = $user['role'] === 'PIC' ? upload_file('foto_barang', 'barang') : null;
                $catatanPenerimaan = isset($data['catatan_penerimaan']) && trim((string) $data['catatan_penerimaan']) !== ''
                    ? trim((string) $data['catatan_penerimaan'])
                    : null;

                $infoStmt = $pdo->prepare('SELECT no_akad, nama_anggota, cabang_id FROM jaminan WHERE id = ?');
                $infoStmt->execute(array($shipment['jaminan_id']));
                $info = $infoStmt->fetch() ?: array('no_akad' => '', 'nama_anggota' => '', 'cabang_id' => null);
                $label = trim($info['no_akad'] . ' (' . $info['nama_anggota'] . ')');

                if ($user['role'] === 'PIC') {
                    if ((int) $shipment['pic_id'] !== (int) $user['id']) {
                        json_response(false, 'Pengiriman ini bukan tugas PIC Anda.', null, 403);
                    }
                    if ($shipment['tahap_ekspedisi'] === 'KE_PUSAT' && $status !== 'TERKENDALA') {
                        json_response(false, 'Pengiriman ke kantor pusat dikonfirmasi melalui ACC PIC.', null, 403);
                    }
                    if ($shipment['status_pengiriman'] === 'MENUNGGU' && $status === 'DIKIRIM') {
                        if ($signature === null) {
                            json_response(false, 'Tanda tangan surat pengiriman wajib diunggah.', null, 422);
                        }
                        if ($photo === null) {
                            json_response(false, 'Foto barang jaminan wajib diunggah.', null, 422);
                        }
                        $pdo->beginTransaction();
                        $pdo->prepare(
                            'UPDATE ekspedisi_logs SET status_pengiriman = ?, tgl_ekspedisi = NOW(),
                                ttd_pic_url = ?, foto_barang_url = ? WHERE id = ?'
                        )->execute(array('DIKIRIM', $signature, $photo, $id));
                        $pdo->prepare(
                            "UPDATE jaminan SET status_dokumen = 'DIKIRIM_KE_PUSAT'
                             WHERE id = ? AND status_dokumen = 'DITERIMA_CABANG'"
                        )->execute(array($shipment['jaminan_id']));
                        $pusat = kantor_pusat();
                        $message = 'Jaminan ' . $label . ' sedang dikirim ke ' . $pusat['nama']
                            . ' oleh ' . ($user['nama'] ?: 'PIC') . '.';
                        notify_users(user_ids_by_role('ADMIN_PUSAT'), 'Pengiriman menuju kantor pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                        if (!empty($info['cabang_id'])) {
                            notify_users(user_ids_by_role('ADMIN_CABANG', $info['cabang_id']), 'Pengiriman ke kantor pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                        }
                        $pdo->commit();
                        $result = array('id' => $id, 'status_pengiriman' => 'DIKIRIM');
                        break;
                    }
                    if ($status === 'TERKENDALA' || $status === 'DIKIRIM') {
                        $pdo->beginTransaction();
                        $pdo->prepare('UPDATE ekspedisi_logs SET status_pengiriman = ? WHERE id = ?')
                            ->execute(array($status, $id));
                        $pdo->commit();
                        $result = array('id' => $id, 'status_pengiriman' => $status);
                        break;
                    }
                    json_response(false, 'PIC hanya dapat mengubah status pengiriman yang ditugaskan.', null, 403);
                }

                if ($status === 'DITERIMA') {
                    if ($user['role'] !== 'ADMIN_PUSAT') {
                        json_response(false, 'Penerimaan di kantor pusat hanya dapat dikonfirmasi Admin Pusat.', null, 403);
                    }
                    if ($shipment['tahap_ekspedisi'] !== 'KE_PUSAT') {
                        json_response(false, 'Penerimaan pusat hanya untuk pengiriman ke kantor pusat.', null, 422);
                    }
                    if ($shipment['status_pengiriman'] !== 'DIKIRIM') {
                        json_response(false, 'Kiriman belum dikirim oleh PIC.', null, 409);
                    }
                    if ($shipment['status_dokumen'] !== 'DIKIRIM_KE_PUSAT') {
                        json_response(false, 'Jaminan tidak dalam status dikirim ke pusat.', null, 409);
                    }
                    $latestStmt = $pdo->prepare(
                        "SELECT MAX(id) FROM ekspedisi_logs WHERE jaminan_id = ? AND tahap_ekspedisi = 'KE_PUSAT'"
                    );
                    $latestStmt->execute(array($shipment['jaminan_id']));
                    if ((int) $latestStmt->fetchColumn() !== $id) {
                        json_response(false, 'Hanya pengiriman terbaru yang dapat diterima.', null, 409);
                    }
                    $pdo->beginTransaction();
                    $receiveStmt = $pdo->prepare(
                        'UPDATE ekspedisi_logs SET status_pengiriman = ?, received_by = ?, received_at = NOW(),
                            catatan_penerimaan = ? WHERE id = ? AND status_pengiriman = ?'
                    );
                    $receiveStmt->execute(array('DITERIMA', $user['id'], $catatanPenerimaan, $id, 'DIKIRIM'));
                    if (!$receiveStmt->rowCount()) {
                        $pdo->rollBack();
                        json_response(false, 'Pengiriman sudah diproses.', null, 409);
                    }
                    $jaminanStmt = $pdo->prepare(
                        "UPDATE jaminan SET status_dokumen = 'DITERIMA_PUSAT'
                         WHERE id = ? AND status_dokumen = 'DIKIRIM_KE_PUSAT'"
                    );
                    $jaminanStmt->execute(array($shipment['jaminan_id']));
                    if (!$jaminanStmt->rowCount()) {
                        $pdo->rollBack();
                        json_response(false, 'Jaminan tidak dalam status dikirim ke pusat.', null, 409);
                    }
                    $message = 'Jaminan ' . $label . ' telah diterima di ' . kantor_pusat()['nama']
                        . ' oleh ' . ($user['nama'] ?: 'Admin Pusat') . '.';
                    if (!empty($info['cabang_id'])) {
                        notify_users(user_ids_by_role('ADMIN_CABANG', $info['cabang_id']), 'Kiriman diterima di pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                    }
                    if (!empty($shipment['pic_id'])) {
                        create_notification((int) $shipment['pic_id'], 'Kiriman diterima di pusat', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                    }
                    notify_users(user_ids_by_role('KOORDINATOR'), 'Dokumen siap divalidasi', 'Jaminan ' . $label . ' sudah diterima di ' . kantor_pusat()['nama'] . ' dan siap divalidasi koordinator.', 'EKSPEDISI', 'ekspedisi_logs', $id);
                    $pdo->commit();
                    $result = array('id' => $id, 'status_pengiriman' => 'DITERIMA');
                    break;
                }

                if ($shipment['tahap_ekspedisi'] === 'KE_PUSAT' && in_array($status, array('MENUNGGU', 'DIKIRIM'), true)) {
                    json_response(false, 'Status pengiriman ke kantor pusat diatur oleh PIC.', null, 403);
                }

                $pdo->beginTransaction();
                $pdo->prepare(
                    'UPDATE ekspedisi_logs SET status_pengiriman = ?,
                        ttd_pic_url = COALESCE(?, ttd_pic_url),
                        foto_barang_url = COALESCE(?, foto_barang_url) WHERE id = ?'
                )->execute(array($status, $signature, $photo, $id));
                $pdo->commit();
                $result = array('id' => $id, 'status_pengiriman' => $status);
                break;
            case 'ekspedisi/reject':
                require_method('POST');
                if ($user['role'] !== 'ADMIN_PUSAT') {
                    json_response(false, 'Pengembalian dokumen hanya dapat dilakukan Admin Pusat.', null, 403);
                }
                $id = (int) required_value($data, 'id');
                $catatan = trim((string) required_value($data, 'catatan'));
                $statement = $pdo->prepare(
                    'SELECT e.jaminan_id, e.pic_id, e.tahap_ekspedisi, e.status_pengiriman,
                            j.no_akad, j.nama_anggota, j.cabang_id, j.status_dokumen
                     FROM ekspedisi_logs e JOIN jaminan j ON j.id = e.jaminan_id
                     WHERE e.id = ?'
                );
                $statement->execute(array($id));
                $shipment = $statement->fetch();
                if (!$shipment) json_response(false, 'Data ekspedisi tidak ditemukan.', null, 404);
                if ($shipment['tahap_ekspedisi'] !== 'KE_PUSAT') {
                    json_response(false, 'Pengembalian hanya untuk pengiriman ke kantor pusat.', null, 422);
                }
                if ($shipment['status_pengiriman'] !== 'DIKIRIM') {
                    json_response(false, 'Kiriman belum dikirim oleh PIC atau sudah diproses.', null, 409);
                }
                if ($shipment['status_dokumen'] !== 'DIKIRIM_KE_PUSAT') {
                    json_response(false, 'Jaminan tidak dalam status dikirim ke pusat.', null, 409);
                }
                $latestStmt = $pdo->prepare(
                    "SELECT MAX(id) FROM ekspedisi_logs WHERE jaminan_id = ? AND tahap_ekspedisi = 'KE_PUSAT'"
                );
                $latestStmt->execute(array($shipment['jaminan_id']));
                if ((int) $latestStmt->fetchColumn() !== $id) {
                    json_response(false, 'Hanya pengiriman terbaru yang dapat dikembalikan.', null, 409);
                }
                $pdo->beginTransaction();
                $rejectStmt = $pdo->prepare(
                    "UPDATE ekspedisi_logs SET status_pengiriman = 'TERKENDALA', catatan_penerimaan = ?,
                        received_by = ?, received_at = NOW()
                     WHERE id = ? AND status_pengiriman = 'DIKIRIM'"
                );
                $rejectStmt->execute(array($catatan, $user['id'], $id));
                if (!$rejectStmt->rowCount()) {
                    $pdo->rollBack();
                    json_response(false, 'Pengiriman sudah diproses.', null, 409);
                }
                $jaminanStmt = $pdo->prepare(
                    "UPDATE jaminan SET status_dokumen = 'DITERIMA_CABANG'
                     WHERE id = ? AND status_dokumen = 'DIKIRIM_KE_PUSAT'"
                );
                $jaminanStmt->execute(array($shipment['jaminan_id']));
                if (!$jaminanStmt->rowCount()) {
                    $pdo->rollBack();
                    json_response(false, 'Jaminan tidak dalam status dikirim ke pusat.', null, 409);
                }
                $label = trim($shipment['no_akad'] . ' (' . $shipment['nama_anggota'] . ')');
                $message = 'Dokumen jaminan ' . $label . ' dikembalikan ke cabang oleh '
                    . ($user['nama'] ?: 'Admin Pusat') . '. Alasan: ' . $catatan;
                if (!empty($shipment['cabang_id'])) {
                    notify_users(user_ids_by_role('ADMIN_CABANG', $shipment['cabang_id']), 'Dokumen dikembalikan ke cabang', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                }
                if (!empty($shipment['pic_id'])) {
                    create_notification((int) $shipment['pic_id'], 'Dokumen dikembalikan ke cabang', $message, 'EKSPEDISI', 'ekspedisi_logs', $id);
                }
                $pdo->commit();
                $result = array(
                    'id' => $id,
                    'status_pengiriman' => 'TERKENDALA',
                    'status_dokumen' => 'DITERIMA_CABANG',
                    'catatan_penerimaan' => $catatan,
                );
                break;
            case 'jaminan/koor_validasi':
                require_method('POST');
                $jalur = (string) required_value($data, 'jalur_proses');
                if (!in_array($jalur, array('NON_PENGIKATAN', 'PENGIKATAN'), true)) {
                    json_response(false, 'Jalur proses tidak dikenal.', null, 422);
                }
                $id = (int) required_value($data, 'jaminan_id');
                assert_jaminan_access($id, $user);
                $statusStmt = $pdo->prepare('SELECT status_dokumen FROM jaminan WHERE id = ?');
                $statusStmt->execute(array($id));
                $currentDokumen = $statusStmt->fetchColumn();
                if ($currentDokumen !== 'DITERIMA_PUSAT') {
                    json_response(
                        false,
                        'Validasi koordinator hanya dapat dilakukan setelah Admin Pusat menyetujui penerimaan dokumen.',
                        null,
                        409
                    );
                }
                $statement = $pdo->prepare('UPDATE jaminan SET koor_id = ?, tgl_cek_koor = NOW(), jalur_proses = ?, status_dokumen = ? WHERE id = ?');
                $status = $jalur === 'PENGIKATAN' ? 'PENGIKATAN' : 'SIAP_DI_BRANKAS';
                $statement->execute(array($user['id'], $jalur, $status, $id));
                $result = array('jaminan_id' => $id, 'jalur_proses' => $jalur, 'status_dokumen' => $status);
                break;
            case 'jaminan/verifikasi_non_pengikatan':
                require_method('POST');
                $id = (int) required_value($data, 'jaminan_id');
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare("UPDATE jaminan SET tgl_verifikasi = NOW(), status_dokumen = 'SIAP_DI_BRANKAS' WHERE id = ? AND jalur_proses = 'NON_PENGIKATAN'");
                $statement->execute(array($id));
                if (!$statement->rowCount()) json_response(false, 'Jaminan bukan jalur Non Pengikatan atau tidak ditemukan.', null, 409);
                $result = array('jaminan_id' => $id, 'status_dokumen' => 'SIAP_DI_BRANKAS');
                break;
            case 'pengikatan/store':
                require_method('POST');
                $pdo->beginTransaction();
                $id = (int) required_value($data, 'jaminan_id');
                assert_jaminan_access($id, $user);
                $picId = isset($data['pic_id']) && $data['pic_id'] !== '' ? (int) $data['pic_id'] : null;
                $namaPic = null;
                if ($picId) {
                    $picStmt = $pdo->prepare('SELECT nama FROM users WHERE id = ? LIMIT 1');
                    $picStmt->execute(array($picId));
                    $picRow = $picStmt->fetch();
                    if ($picRow) $namaPic = $picRow['nama'];
                }

                $statement = $pdo->prepare(
                    'INSERT INTO pengikatan (jaminan_id, jenis_pengikatan_id, notaris_id, biaya_pengikatan, tgl_daftar, created_by)
                     VALUES (?, ?, ?, ?, ?, ?)'
                );
                $statement->execute(array(
                    $id, required_value($data, 'jenis_pengikatan_id'), required_value($data, 'notaris_id'),
                    required_value($data, 'biaya_pengikatan'), required_value($data, 'tgl_daftar'), $user['id']
                ));
                $pengikatanId = (int) $pdo->lastInsertId();
                $pdo->prepare('INSERT INTO pembayaran_pengikatan (pengikatan_id, updated_by) VALUES (?, ?)')->execute(array($pengikatanId, $user['id']));
                $pdo->prepare("UPDATE jaminan SET jalur_proses = 'PENGIKATAN', status_dokumen = 'PENGIKATAN' WHERE id = ?")->execute(array($id));

                if ($picId) {
                    $pdo->prepare(
                        "INSERT INTO ekspedisi_logs (jaminan_id, tahap_ekspedisi, bentuk_dokumen, pic_id, nama_pic, status_pengiriman, tgl_ekspedisi, created_by)
                         VALUES (?, 'EKS_3_CABANG_KE_NOTARIS', 'FISIK', ?, ?, 'MENUNGGU', NOW(), ?)"
                    )->execute(array($id, $picId, $namaPic, $user['id']));
                }

                $pdo->commit();
                $result = array('id' => $pengikatanId, 'jaminan_id' => $id);
                break;
            case 'pengikatan/monitoring':
                $monitoringSql =
                    'SELECT p.id, p.jaminan_id, p.biaya_pengikatan, p.tgl_daftar, p.tgl_jadi,
                    p.tgl_kirim_alhuda, p.catatan_cek_akta, p.pic_selesai_id, p.nama_pic_selesai,
                     j.no_akad, j.nama_anggota, j.nominal_pby,
                     j.status_dokumen, j.jalur_proses,
                     jp.nama AS jenis_pengikatan, n.nama AS nama_notaris,
                     b.nominal_bayar, b.tgl_bayar,
                     b.status_pembayaran, b.bukti_bayar_url,
                     p.status_notaris, p.status_cek_akta, e.status_pengiriman AS status_pengiriman
                     FROM pengikatan p JOIN jaminan j ON j.id = p.jaminan_id
                     JOIN master_jenis_pengikatan jp ON jp.id = p.jenis_pengikatan_id
                     JOIN notaris n ON n.id = p.notaris_id
                     LEFT JOIN pembayaran_pengikatan b ON b.pengikatan_id = p.id
                     LEFT JOIN ekspedisi_logs e ON e.id = (SELECT MAX(e2.id) FROM ekspedisi_logs e2 WHERE e2.jaminan_id = j.id)
                     WHERE 1 = 1';
                $monitoringParams = array();
                if (in_array($user['role'], array('KARYAWAN', 'ADMIN_CABANG'), true)) {
                    $monitoringSql .= ' AND j.cabang_id = ?';
                    $monitoringParams[] = $user['cabang_id'];
                }
                if ($user['role'] === 'NOTARIS') {
                    $monitoringSql .= ' AND p.notaris_id = ?';
                    $monitoringParams[] = $user['notaris_id'];
                }
                if ($user['role'] === 'PIC') {
                    $monitoringSql .= ' AND EXISTS (SELECT 1 FROM ekspedisi_logs e3
                              WHERE e3.jaminan_id = j.id AND e3.pic_id = ?)';
                    $monitoringParams[] = $user['id'];
                }
                $monitoringSql .= ' ORDER BY p.updated_at DESC';
                $statement = $pdo->prepare($monitoringSql);
                $statement->execute($monitoringParams);
                $result = $statement->fetchAll();
                break;
            case 'pengikatan/pembayaran':
                require_method(array('POST', 'PATCH'));
                $paymentStatus = (string) required_value($data, 'status_pembayaran');
                if (!in_array($paymentStatus, array('BELUM_BAYAR', 'MENUNGGU_KONFIRMASI', 'SEBAGIAN', 'LUNAS'), true)) {
                    json_response(false, 'Status pembayaran tidak dikenal.', null, 422);
                }
                $amount = (float) required_value($data, 'nominal_bayar');
                if ($amount < 0) json_response(false, 'Nominal pembayaran tidak boleh negatif.', null, 422);
                $pengikatanId = (int) required_value($data, 'pengikatan_id');
                assert_pengikatan_access($pengikatanId, $user);
                $proof = upload_file('bukti_bayar', 'bukti_bayar');
                $statement = $pdo->prepare(
                    'UPDATE pembayaran_pengikatan SET nominal_bayar = ?, status_pembayaran = ?, tgl_bayar = ?, updated_by = ?,
                     bukti_bayar_url = COALESCE(?, bukti_bayar_url) WHERE pengikatan_id = ?'
                );
                $statement->execute(array(
                    $amount, $paymentStatus,
                    isset($data['tgl_bayar']) && $data['tgl_bayar'] !== '' ? $data['tgl_bayar'] : null,
                    $user['id'], $proof, $pengikatanId
                ));
                $result = array('pengikatan_id' => (int) $data['pengikatan_id'], 'bukti_bayar_url' => $proof);
                break;
            case 'pengikatan/cek_akta':
                require_method(array('POST', 'PATCH'));
                if (isset($data['status_notaris']) &&
                    !in_array($data['status_notaris'], array('TERDAFTAR', 'PROSES_NOTARIS', 'SELESAI_NOTARIS', 'MENUNGGU', 'PROSES', 'SELESAI'), true)) {
                    json_response(false, 'Status notaris tidak dikenal.', null, 422);
                }
                if (isset($data['status_cek_akta']) &&
                    !in_array($data['status_cek_akta'], array('BELUM_CEK', 'MENUNGGU', 'SESUAI', 'REVISI'), true)) {
                    json_response(false, 'Status cek akta tidak dikenal.', null, 422);
                }
                $allowed = array('status_notaris', 'biaya_pengikatan', 'tgl_kirim_alhuda', 'status_cek_akta', 'catatan_cek_akta', 'pic_selesai_id', 'nama_pic_selesai', 'tgl_jadi');
                $sets = array();
                $values = array();
                foreach ($allowed as $field) {
                    if (array_key_exists($field, $data)) {
                        $sets[] = $field . ' = ?';
                        $values[] = $data[$field] === '' ? null : $data[$field];
                    }
                }
                if (!$sets) json_response(false, 'Tidak ada perubahan cek akta.', null, 422);
                $pengikatanId = (int) required_value($data, 'pengikatan_id');
                assert_pengikatan_access($pengikatanId, $user);
                $pdo->beginTransaction();
                $values[] = $pengikatanId;
                $statement = $pdo->prepare('UPDATE pengikatan SET ' . implode(', ', $sets) . ' WHERE id = ?');
                $statement->execute($values);
                if (isset($data['status_cek_akta'], $data['tgl_jadi']) &&
                    $data['status_cek_akta'] === 'SESUAI' && $data['tgl_jadi'] !== '') {
                    $statement = $pdo->prepare('SELECT jaminan_id FROM pengikatan WHERE id = ?');
                    $statement->execute(array($pengikatanId));
                    $jaminanId = $statement->fetchColumn();
                    $pdo->prepare("UPDATE jaminan SET status_dokumen = 'SIAP_DI_BRANKAS' WHERE id = ?")
                        ->execute(array($jaminanId));
                }
                $pdo->commit();
                $result = array('pengikatan_id' => (int) $data['pengikatan_id'], 'updated' => true);
                break;
            case 'brankas/index':
                $brankasSql = "SELECT j.*, c.nama_cabang FROM jaminan j JOIN cabang c ON c.id = j.cabang_id
                     WHERE j.status_dokumen IN ('SIAP_DI_BRANKAS', 'DI_BRANKAS')";
                $brankasParams = array();
                if ($user['role'] === 'ADMIN_CABANG') {
                    $brankasSql .= ' AND j.cabang_id = ?';
                    $brankasParams[] = $user['cabang_id'];
                }
                $brankasSql .= ' ORDER BY j.updated_at DESC';
                $statement = $pdo->prepare($brankasSql);
                $statement->execute($brankasParams);
                $result = $statement->fetchAll();
                break;
            case 'brankas/simpan':
                require_method('POST');
                $id = (int) required_value($data, 'jaminan_id');
                assert_jaminan_access($id, $user);
                $statement = $pdo->prepare(
                    "UPDATE jaminan SET status_dokumen = 'DI_BRANKAS', tgl_masuk_brankas = NOW(), brankas_by = ?
                     WHERE id = ? AND (status_dokumen = 'SIAP_DI_BRANKAS' OR
                       (jalur_proses = 'PENGIKATAN' AND EXISTS (
                         SELECT 1 FROM pengikatan p WHERE p.jaminan_id = jaminan.id
                           AND p.status_cek_akta = 'SESUAI' AND p.tgl_jadi IS NOT NULL
                       )))"
                );
                $statement->execute(array($user['id'], $id));
                if (!$statement->rowCount()) json_response(false, 'Jaminan belum memenuhi syarat masuk brankas.', null, 409);
                $result = array('jaminan_id' => $id, 'status_dokumen' => 'DI_BRANKAS');
                break;
            default:
                json_response(false, 'Endpoint tidak dikenal.', null, 404);
        }

        json_response(true, 'Permintaan berhasil.', $result);
    } catch (Throwable $error) {
        if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
            $pdo->rollBack();
        }
        error_log('[jaminan_api] ' . $action . ': ' . $error->getMessage());
        json_response(false, 'Terjadi kesalahan pada server. Periksa log API untuk detail.', null, 500);
    }
}
