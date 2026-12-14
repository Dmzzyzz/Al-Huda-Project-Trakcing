<?php

require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/response.php';

function bearer_token()
{
    // Ambil header Authorization dari berbagai variasi server (Apache mod_php,
    // FastCGI/CGI, proxy). Sebagian server menyembunyikan header asli dan
    // menaruhnya di REDIRECT_HTTP_AUTHORIZATION atau hanya via getallheaders().
    $header = '';
    foreach (array('HTTP_AUTHORIZATION', 'REDIRECT_HTTP_AUTHORIZATION') as $key) {
        if (!empty($_SERVER[$key])) {
            $header = (string) $_SERVER[$key];
            break;
        }
    }
    if (!$header && function_exists('apache_request_headers')) {
        foreach ((array) apache_request_headers() as $name => $value) {
            if (strcasecmp($name, 'Authorization') === 0) {
                $header = (string) $value;
                break;
            }
        }
    }
    if (!$header && function_exists('getallheaders')) {
        foreach ((array) getallheaders() as $name => $value) {
            if (strcasecmp($name, 'Authorization') === 0) {
                $header = (string) $value;
                break;
            }
        }
    }
    if (preg_match('/^Bearer\s+([A-Za-z0-9]+)$/i', trim($header), $matches)) {
        return $matches[1];
    }

    // Fallback: header kustom untuk lingkungan yang membuang Authorization.
    foreach (array('HTTP_X_AUTH_TOKEN', 'HTTP_X_ACCESS_TOKEN') as $key) {
        if (!empty($_SERVER[$key]) && preg_match('/^[A-Za-z0-9]+$/', (string) $_SERVER[$key])) {
            return (string) $_SERVER[$key];
        }
    }
    return null;
}

function auth_user($roles = null): array
{
    // Autentikasi token: setiap request wajib membawa Bearer token hasil login.
    // Token dipakai untuk mengenali user & role, sehingga alur status
    // (DRAFT -> DIAJUKAN -> validasi Teller -> dst.) berjalan per pengguna.
    $pdo = db();
    $token = bearer_token();
    if ($token !== null && $token !== '') {
        $statement = $pdo->prepare(
            'SELECT u.id, u.nama, u.username, u.email, u.role, u.cabang_id, u.notaris_id
             FROM api_tokens t JOIN users u ON u.id = t.user_id
             WHERE t.token_hash = ? AND t.revoked_at IS NULL
               AND t.expires_at > NOW() AND u.aktif = 1
             LIMIT 1'
        );
        $statement->execute(array(hash('sha256', $token)));
        $user = $statement->fetch();
        if (!$user) {
            json_response(false, 'Sesi berakhir atau tidak valid. Silakan login kembali.', null, 401);
        }
    } else {
        json_response(false, 'Belum login atau token tidak ditemukan. Silakan login kembali.', null, 401);
    }

    if ($roles !== null && !in_array($user['role'], (array) $roles, true)) {
        json_response(false, 'Anda tidak memiliki hak akses untuk aksi ini.', null, 403);
    }
    return $user;
}
