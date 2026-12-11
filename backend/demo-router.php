<?php

$path = rawurldecode(parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/');
if ($path === '/') {
    $path = '/index.html';
}

$publicRoot = realpath(__DIR__ . '/public');
$requestedFile = realpath($publicRoot . DIRECTORY_SEPARATOR . ltrim($path, '/\\'));

if (
    $requestedFile !== false
    && str_starts_with($requestedFile, $publicRoot . DIRECTORY_SEPARATOR)
    && is_file($requestedFile)
) {
    return false;
}

require $publicRoot . DIRECTORY_SEPARATOR . 'index.php';
