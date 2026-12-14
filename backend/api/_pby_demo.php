<?php

/**
 * Data demo Apk Pby untuk presentasi.
 *
 * Fungsi ini HANYA dipakai saat mode demo aktif, yaitu ketika:
 *   - environment variable PBV_DEMO bernilai "1", atau
 *   - file backend/config/pby_demo.php ada dan mengembalikan true.
 *
 * Kontrak respons mengikuti field yang dipakai aplikasi Flutter:
 * no_akad, nama_anggota, nominal_pby, tgl_penyerahan, tgl_akad,
 * jenis_jaminan, identitas_jaminan, status_akad.
 */

function pby_demo_lookup($noAkad): array
{
    $noAkad = trim((string) $noAkad);
    $today = new DateTimeImmutable('today');

    $catalog = array(
        'PBV-DEMO-001' => array('nama_anggota' => 'Rizky Pratama', 'nominal_pby' => 120000000, 'hari_lalu' => 3, 'jenis_jaminan' => 'SHM', 'identitas_jaminan' => 'SHM No. 4021/Desa Sukamaju a.n. Rizky Pratama', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-002' => array('nama_anggota' => 'Siti Nurhaliza', 'nominal_pby' => 85000000, 'hari_lalu' => 5, 'jenis_jaminan' => 'SHGB', 'identitas_jaminan' => 'SHGB No. 1187/Kel. Cibaduyut a.n. Siti Nurhaliza', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-003' => array('nama_anggota' => 'Agus Setiawan', 'nominal_pby' => 200000000, 'hari_lalu' => 2, 'jenis_jaminan' => 'BPKB', 'identitas_jaminan' => 'BPKB No. B-1234-XYZ a.n. Agus Setiawan', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-004' => array('nama_anggota' => 'Dewi Anggraini', 'nominal_pby' => 150000000, 'hari_lalu' => 7, 'jenis_jaminan' => 'SHM', 'identitas_jaminan' => 'SHM No. 7789/Kec. Cilandak a.n. Dewi Anggraini', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-005' => array('nama_anggota' => 'Fajar Nugroho', 'nominal_pby' => 175000000, 'hari_lalu' => 4, 'jenis_jaminan' => 'BPKB', 'identitas_jaminan' => 'BPKB No. D-5678-ABC a.n. Fajar Nugroho', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-006' => array('nama_anggota' => 'Lina Marlina', 'nominal_pby' => 95000000, 'hari_lalu' => 6, 'jenis_jaminan' => 'SHGB', 'identitas_jaminan' => 'SHGB No. 2201/Kel. Antapani a.n. Lina Marlina', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-007' => array('nama_anggota' => 'Bayu Saputra', 'nominal_pby' => 110000000, 'hari_lalu' => 1, 'jenis_jaminan' => 'DEPOSITO', 'identitas_jaminan' => 'Deposito No. DEP-0098 a.n. Bayu Saputra', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-008' => array('nama_anggota' => 'Nanda Kusuma', 'nominal_pby' => 65000000, 'hari_lalu' => 8, 'jenis_jaminan' => 'BPKB', 'identitas_jaminan' => 'BPKB No. F-4455-QRS a.n. Nanda Kusuma', 'status_akad' => 'LUNAS'),
        'PBV-DEMO-009' => array('nama_anggota' => 'Rina Kartika', 'nominal_pby' => 70000000, 'hari_lalu' => 9, 'jenis_jaminan' => 'SHM', 'identitas_jaminan' => 'SHM No. 5566/Desa Mekarsari a.n. Rina Kartika', 'status_akad' => 'AKTIF'),
        'PBV-DEMO-010' => array('nama_anggota' => 'Hendra Wijaya', 'nominal_pby' => 250000000, 'hari_lalu' => 10, 'jenis_jaminan' => 'SHGB', 'identitas_jaminan' => 'SHGB No. 9090/Kec. Kebayoran a.n. Hendra Wijaya', 'status_akad' => 'AKTIF'),
    );

    if (isset($catalog[$noAkad])) {
        $row = $catalog[$noAkad];
        return array(
            'no_akad' => $noAkad,
            'nama_anggota' => $row['nama_anggota'],
            'nominal_pby' => $row['nominal_pby'],
            'tgl_penyerahan' => $today
                ->sub(new DateInterval('P' . $row['hari_lalu'] . 'D'))
                ->format('Y-m-d'),
            'tgl_akad' => $today
                ->sub(new DateInterval('P' . ($row['hari_lalu'] + 30) . 'D'))
                ->format('Y-m-d'),
            'jenis_jaminan' => $row['jenis_jaminan'],
            'identitas_jaminan' => $row['identitas_jaminan'],
            'status_akad' => $row['status_akad'],
        );
    }

    // Fallback deterministik: akad apa pun tetap menghasilkan data yang stabil,
    // sehingga demo tidak pernah gagal karena salah ketik nomor akad.
    $names = array(
        'Ahmad Rizky', 'Nadia Putri', 'Dedi Kurniawan', 'Maya Sari',
        'Reza Rahadian', 'Putri Ayu', 'Eko Prasetyo', 'Sri Wahyuni',
        'Taufik Hidayat', 'Intan Permata', 'Rudi Hartono', 'Yusuf Maulana',
    );
    $jenisList = array('SHM', 'SHGB', 'BPKB', 'DEPOSITO', 'LAINNYA');
    $seed = abs((int) crc32($noAkad));
    $nominal = (($seed % 400) + 50) * 1000000;
    $days = ($seed % 20) + 1;
    $nama = $names[$seed % count($names)];
    $jenis = $jenisList[$seed % count($jenisList)];
    $status = (($seed % 6) === 0) ? 'LUNAS' : 'AKTIF';

    $identitas = match ($jenis) {
        'BPKB' => 'BPKB No. B-' . (1000 + ($seed % 9000)) . '-XYZ a.n. ' . $nama,
        'SHM' => 'SHM No. ' . (4000 + ($seed % 6000)) . '/Desa Sukamaju a.n. ' . $nama,
        'SHGB' => 'SHGB No. ' . (1000 + ($seed % 9000)) . '/Kel. Cibaduyut a.n. ' . $nama,
        'DEPOSITO' => 'Deposito No. DEP-' . (1000 + ($seed % 9000)) . ' a.n. ' . $nama,
        default => 'Sertifikat No. ' . (1000 + ($seed % 9000)) . ' a.n. ' . $nama,
    };

    return array(
        'no_akad' => $noAkad,
        'nama_anggota' => $nama,
        'nominal_pby' => $nominal,
        'tgl_penyerahan' => $today
            ->sub(new DateInterval('P' . $days . 'D'))
            ->format('Y-m-d'),
        'tgl_akad' => $today
            ->sub(new DateInterval('P' . ($days + 30) . 'D'))
            ->format('Y-m-d'),
        'jenis_jaminan' => $jenis,
        'identitas_jaminan' => $identitas,
        'status_akad' => $status,
    );
}
