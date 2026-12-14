<?php

// Aturan pembatasan akses untuk role PIC.
//
// PIC hanya boleh melihat/mengubah pengiriman yang ditugaskan kepadanya.
// Penugasan ditandai oleh kolom ekspedisi_logs.pic_id. Saat PIC mencatat
// pengiriman baru, baris tersebut otomatis menjadi miliknya.

function pic_has_jaminan_assignment($jaminanId, array $user): bool
{
    if (($user['role'] ?? '') !== 'PIC') {
        return true;
    }
    $statement = db()->prepare(
        'SELECT 1 FROM ekspedisi_logs WHERE jaminan_id = ? AND pic_id = ? LIMIT 1'
    );
    $statement->execute(array($jaminanId, $user['id']));
    return (bool) $statement->fetchColumn();
}

function assert_pic_assignment($jaminanId, array $user): void
{
    if (!pic_has_jaminan_assignment($jaminanId, $user)) {
        json_response(false, 'Jaminan ini bukan tugas PIC Anda.', null, 403);
    }
}

function pic_can_access_ekspedisi($shipmentPicId, array $user): bool
{
    if (($user['role'] ?? '') !== 'PIC') {
        return true;
    }
    return (int) $shipmentPicId === (int) $user['id'];
}

/**
 * Pastikan PIC yang dipilih benar-benar role PIC dan berada di cabang yang sama
 * dengan jaminan. Dipakai saat Admin Cabang menugaskan PIC.
 */
function assert_pic_in_cabang($picId, $jaminanId): array
{
    $picId = (int) $picId;
    if ($picId <= 0) {
        json_response(false, 'PIC pengiriman wajib dipilih.', null, 422);
    }
    $statement = db()->prepare(
        'SELECT u.id, u.nama, u.role, u.cabang_id, j.cabang_id AS jaminan_cabang
         FROM users u JOIN jaminan j ON j.id = ?
         WHERE u.id = ? AND u.aktif = 1 LIMIT 1'
    );
    $statement->execute(array((int) $jaminanId, $picId));
    $row = $statement->fetch();
    if (!$row || $row['role'] !== 'PIC') {
        json_response(false, 'PIC yang dipilih tidak valid.', null, 422);
    }
    if ((int) $row['cabang_id'] !== (int) $row['jaminan_cabang']) {
        json_response(false, 'PIC yang dipilih berada di cabang berbeda dengan jaminan.', null, 422);
    }
    return array($picId, $row['nama']);
}

function resolve_ekspedisi_pic(array $data, array $user): array
{
    if (($user['role'] ?? '') === 'PIC') {
        return array((int) $user['id'], $user['nama'] ?? null);
    }

    $picId = isset($data['pic_id']) && $data['pic_id'] !== ''
        ? (int) $data['pic_id']
        : null;
    if ($picId === null) {
        $namaPic = isset($data['nama_pic']) && trim((string) $data['nama_pic']) !== ''
            ? trim((string) $data['nama_pic'])
            : null;
        return array(null, $namaPic);
    }

    $statement = db()->prepare('SELECT id, nama, role, aktif FROM users WHERE id = ? LIMIT 1');
    $statement->execute(array($picId));
    $row = $statement->fetch();
    if (!$row || $row['role'] !== 'PIC' || (int) $row['aktif'] !== 1) {
        json_response(false, 'PIC yang dipilih tidak valid.', null, 422);
    }
    return array((int) $row['id'], $row['nama']);
}
