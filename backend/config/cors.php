<?php

$origin = isset($_SERVER['HTTP_ORIGIN']) ? $_SERVER['HTTP_ORIGIN'] : '';
$configuredOrigins = getenv('CORS_ALLOWED_ORIGINS');
$allowedOrigins = $configuredOrigins
    ? array_map('trim', explode(',', $configuredOrigins))
    : array();
$isLocalDevelopmentOrigin = !$configuredOrigins &&
    preg_match('/\Ahttp:\/\/(?:localhost|127\.0\.0\.1)(?::[0-9]{1,5})?\z/', $origin) === 1;

if ($origin !== '' && ($isLocalDevelopmentOrigin || in_array($origin, $allowedOrigins, true))) {
    header('Access-Control-Allow-Origin: ' . $origin);
    header('Vary: Origin');
}

header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Accept, Content-Type, Authorization, X-Auth-Token');
header('Access-Control-Max-Age: 86400');
header('Content-Type: application/json; charset=utf-8');

if (isset($_SERVER['REQUEST_METHOD']) && $_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}
