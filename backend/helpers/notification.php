<?php

function kantor_pusat(): array
{
    static $info = null;
    if ($info !== null) {
        return $info;
    }
    $info = array();
    try {
        $statement = db()->query(
            'SELECT nama, alamat, telepon FROM kantor_pusat WHERE id = 1 LIMIT 1'
        );
        $row = $statement ? $statement->fetch() : false;
        if ($row) {
            $info = array(
                'nama' => $row['nama'],
                'alamat' => $row['alamat'],
                'telepon' => $row['telepon'] ?? '',
            );
        }
    } catch (Throwable $error) {
        $info = array();
    }
    if ($info === array()) {
        $config = dirname(__DIR__) . '/config/kantor_pusat.php';
        $info = is_file($config) ? (array) (include $config) : array();
    }
    $info += array(
        'nama' => 'Kantor Pusat',
        'alamat' => 'Alamat kantor pusat belum diatur.',
        'telepon' => '',
    );
    return $info;
}

/**
 * Simpan satu notifikasi in-app. Aman dipanggil di dalam transaksi yang sama.
 */
function create_notification($userId, $title, $message, $type = 'INFO', $refTable = null, $refId = null): void
{
    $userId = (int) $userId;
    if ($userId <= 0) {
        return;
    }
    $statement = db()->prepare(
        'INSERT INTO notifications (user_id, title, message, type, ref_table, ref_id)
         VALUES (?, ?, ?, ?, ?, ?)'
    );
    $statement->execute(array(
        $userId,
        (string) $title,
        (string) $message,
        (string) $type,
        $refTable === null ? null : (string) $refTable,
        $refId === null ? null : (int) $refId,
    ));
}

function notify_users(array $userIds, $title, $message, $type = 'INFO', $refTable = null, $refId = null): void
{
    $ids = array_unique(array_map('intval', $userIds));
    foreach ($ids as $userId) {
        create_notification($userId, $title, $message, $type, $refTable, $refId);
    }
}

function user_ids_by_role($role, $cabangId = null): array
{
    $sql = 'SELECT id FROM users WHERE role = ? AND aktif = 1';
    $params = array($role);
    if ($cabangId !== null) {
        $sql .= ' AND cabang_id = ?';
        $params[] = (int) $cabangId;
    }
    $statement = db()->prepare($sql);
    $statement->execute($params);
    return array_map('intval', $statement->fetchAll(PDO::FETCH_COLUMN));
}
