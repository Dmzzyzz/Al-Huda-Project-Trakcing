<?php

// Regression test: pembatasan akses role PIC.
//
// Memastikan PIC hanya dapat mengakses jaminan/pengiriman yang ditugaskan
// kepadanya (ekspedisi_logs.pic_id = user.id), dan bahwa PIC yang mencatat
// pengiriman baru selalu memiliki baris tersebut.
//
// Jalankan dari root proyek:
//   php backend/tests/pic_scope_test.php

require_once __DIR__ . '/../helpers/auth_middleware.php';
require_once __DIR__ . '/../helpers/pic_scope.php';

function fail_test($message)
{
    fwrite(STDERR, 'FAIL: ' . $message . PHP_EOL);
    exit(1);
}

$pdo = db();

$pic = $pdo->query("SELECT id, nama, role FROM users WHERE role = 'PIC' ORDER BY id LIMIT 1")->fetch();
if (!$pic) {
    fail_test('tidak ada user role PIC untuk diuji.');
}

$admin = $pdo->query("SELECT id, nama, role FROM users WHERE role = 'ADMIN_PUSAT' ORDER BY id LIMIT 1")->fetch();
if (!$admin) {
    fail_test('tidak ada user ADMIN_PUSAT untuk diuji.');
}

$hasAssignments = (int) $pdo->query('SELECT COUNT(*) FROM ekspedisi_logs')->fetchColumn();
$hasJaminan = (int) $pdo->query('SELECT COUNT(*) FROM jaminan')->fetchColumn();
if (!$hasAssignments || !$hasJaminan) {
    list($adminPicId, $adminPicName) = resolve_ekspedisi_pic(
        array('pic_id' => $pic['id']),
        $admin
    );
    if ((int) $adminPicId !== (int) $pic['id'] || $adminPicName !== $pic['nama']) {
        fail_test('role non-PIC harus memakai nama PIC dari database.');
    }
    echo 'SKIP: tidak ada data penugasan; validasi resolve PIC dari database lulus.' . PHP_EOL;
    exit(0);
}

$assigned = $pdo->prepare(
    'SELECT jaminan_id FROM ekspedisi_logs WHERE pic_id = ? ORDER BY id LIMIT 1'
);
$assigned->execute(array($pic['id']));
$assignedJaminan = $assigned->fetchColumn();
if (!$assignedJaminan) {
    fail_test('PIC tidak memiliki penugasan ekspedisi untuk diuji.');
}

$other = $pdo->prepare(
    'SELECT id FROM jaminan WHERE id NOT IN
       (SELECT jaminan_id FROM ekspedisi_logs WHERE pic_id = ?)
     ORDER BY id LIMIT 1'
);
$other->execute(array($pic['id']));
$otherJaminan = $other->fetchColumn();
if (!$otherJaminan) {
    fail_test('tidak ada jaminan di luar penugasan PIC untuk diuji.');
}

if (pic_has_jaminan_assignment($assignedJaminan, $pic) !== true) {
    fail_test('PIC seharusnya boleh mengakses jaminan yang ditugaskan.');
}
if (pic_has_jaminan_assignment($otherJaminan, $pic) !== false) {
    fail_test('PIC seharusnya tidak boleh mengakses jaminan di luar tugasnya.');
}
if (pic_has_jaminan_assignment($otherJaminan, $admin) !== true) {
    fail_test('role non-PIC tidak boleh dibatasi oleh penugasan PIC.');
}

if (pic_can_access_ekspedisi($pic['id'], $pic) !== true) {
    fail_test('PIC seharusnya boleh mengubah pengiriman miliknya.');
}
if (pic_can_access_ekspedisi((int) $pic['id'] + 999, $pic) !== false) {
    fail_test('PIC seharusnya tidak boleh mengubah pengiriman PIC lain.');
}
if (pic_can_access_ekspedisi((int) $pic['id'] + 999, $admin) !== true) {
    fail_test('role non-PIC tidak boleh dibatasi kepemilikan pengiriman.');
}

list($forcedPicId, $forcedName) = resolve_ekspedisi_pic(
    array('pic_id' => 999, 'nama_pic' => ''),
    $pic
);
if ((int) $forcedPicId !== (int) $pic['id']) {
    fail_test('PIC yang membuat pengiriman harus otomatis memiliki baris tersebut.');
}
if ($forcedName !== $pic['nama']) {
    fail_test('nama PIC kosong seharusnya memakai nama akun PIC.');
}

list($adminPicId, $adminPicName) = resolve_ekspedisi_pic(
    array('pic_id' => $pic['id']),
    $admin
);
if ((int) $adminPicId !== (int) $pic['id'] || $adminPicName !== $pic['nama']) {
    fail_test('role non-PIC harus memakai nama PIC dari database.');
}

$total = (int) $pdo->query('SELECT COUNT(*) FROM jaminan')->fetchColumn();
$scoped = $pdo->prepare(
    'SELECT COUNT(DISTINCT j.id) FROM jaminan j
     WHERE EXISTS (SELECT 1 FROM ekspedisi_logs e WHERE e.jaminan_id = j.id AND e.pic_id = ?)'
);
$scoped->execute(array($pic['id']));
$scopedTotal = (int) $scoped->fetchColumn();
if ($scopedTotal <= 0) {
    fail_test('hasil scoping PIC kosong; periksa data penugasan.');
}
if ($scopedTotal >= $total) {
    fail_test('scoping PIC tidak mempersempit data jaminan.');
}

echo 'PASS: pembatasan akses PIC berfungsi ('
    . $scopedTotal . ' dari ' . $total . ' jaminan).' . PHP_EOL;
