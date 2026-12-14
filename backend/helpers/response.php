<?php

function json_response($success, $message, $data = null, $status = 200): void
{
    http_response_code($status);
    echo json_encode(array(
        'success' => (bool) $success,
        'message' => (string) $message,
        'data' => $data,
    ), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function request_data(): array
{
    if (!empty($_POST)) {
        return $_POST;
    }
    $raw = file_get_contents('php://input');
    if (!$raw) {
        return array();
    }
    $data = json_decode($raw, true);
    return is_array($data) ? $data : array();
}

function require_method($methods): void
{
    $method = isset($_SERVER['REQUEST_METHOD']) ? $_SERVER['REQUEST_METHOD'] : 'GET';
    if (!in_array($method, (array) $methods, true)) {
        header('Allow: ' . implode(', ', (array) $methods));
        json_response(false, 'Metode HTTP tidak didukung.', null, 405);
    }
}

function required_value(array $data, $key)
{
    if (!isset($data[$key]) || trim((string) $data[$key]) === '') {
        json_response(false, 'Field ' . $key . ' wajib diisi.', null, 422);
    }
    return $data[$key];
}

/**
 * Base URL aplikasi (folder API tanpa segmen /api/...), misalnya
 * http://host/jaminan_legal_api/. Dipakai untuk membentuk URL file upload
 * agar dapat langsung ditampilkan sebagai gambar di aplikasi.
 */
function api_public_base_url(): string
{
    $scheme = (!empty($_SERVER['HTTPS']) && strtolower((string) $_SERVER['HTTPS']) !== 'off')
        ? 'https'
        : 'http';
    $host = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : 'localhost';
    $script = isset($_SERVER['SCRIPT_NAME']) ? $_SERVER['SCRIPT_NAME'] : '';
    $basePath = preg_replace('#/api(/.*)?$#', '', $script);
    return $scheme . '://' . $host . rtrim((string) $basePath, '/') . '/';
}

/**
 * Ubah path relatif hasil upload (mis. "uploads/ttd/x.jpg") menjadi URL absolut.
 * Nilai yang sudah berupa URL http/https dibiarkan apa adanya.
 */
function public_file_url($path)
{
    if ($path === null) {
        return null;
    }
    $path = trim((string) $path);
    if ($path === '') {
        return null;
    }
    if (preg_match('#^https?://#i', $path)) {
        return $path;
    }
    return api_public_base_url() . ltrim($path, '/');
}
