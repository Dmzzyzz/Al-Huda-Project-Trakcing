<?php

// Regression test: pastikan auth_user() mengembalikan notaris_id untuk role
// NOTARIS. Sebelum perbaikan, kolom notaris_id tidak ikut di-SELECT sehingga
// filter pengikatan/monitoring dan assert_pengikatan_access selalu gagal.
//
// Jalankan dari root proyek:
//   php backend/tests/auth_notaris_id_test.php

require_once __DIR__ . '/../helpers/auth_middleware.php';

function fail_test($message)
{
    fwrite(STDERR, 'FAIL: ' . $message . PHP_EOL);
    exit(1);
}

$pdo = db();
$user = $pdo->query("SELECT id, role, notaris_id FROM users WHERE username = 'demo.notaris'")->fetch();
if (!$user) {
    fail_test('akun demo.notaris tidak ditemukan; jalankan seed_presentation.sql.');
}
if ($user['role'] !== 'NOTARIS') {
    fail_test('role demo.notaris bukan NOTARIS (jalankan migrate_notaris_role.sql + seed).');
}
if ((int) $user['notaris_id'] <= 0) {
    fail_test('demo.notaris belum memiliki notaris_id.');
}

$token = bin2hex(random_bytes(16));
$hash = hash('sha256', $token);
$insert = $pdo->prepare(
    'INSERT INTO api_tokens (user_id, token_hash, expires_at)
     VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 5 MINUTE))'
);
$insert->execute(array($user['id'], $hash));

register_shutdown_function(function () use ($pdo, $hash) {
    $delete = $pdo->prepare('DELETE FROM api_tokens WHERE token_hash = ?');
    $delete->execute(array($hash));
});

$_SERVER['HTTP_AUTHORIZATION'] = 'Bearer ' . $token;
$auth = auth_user(array('NOTARIS'));

if (!array_key_exists('notaris_id', $auth)) {
    fail_test('auth_user() tidak mengembalikan notaris_id.');
}
if ((int) $auth['notaris_id'] !== (int) $user['notaris_id']) {
    fail_test('notaris_id yang dikembalikan tidak sesuai.');
}
if ($auth['role'] !== 'NOTARIS') {
    fail_test('role yang dikembalikan bukan NOTARIS.');
}

echo 'PASS: auth_user() mengembalikan notaris_id untuk role NOTARIS.' . PHP_EOL;
