# Hak akses dan alur kerja

## Matriks role

`Lihat` berarti endpoint memerlukan token dan dapat membaca data. Hak tulis
diterapkan kembali di backend, bukan hanya dengan menyembunyikan tombol UI.

| Fitur | MARKETING | KARYAWAN (Teller) | ADMIN_CABANG | ADMIN_PUSAT | KOORDINATOR | PIC |
|---|---|---:|---:|---:|---:|---:|
| Dashboard | Lihat | Lihat | Lihat | Lihat | Lihat | Lihat |
| Registrasi jaminan (buat/ubah + ajukan) | Tulis | - | - | - | - | - |
| Validasi berkas teller | - | Tulis | Tulis | - | - | - |
| Penerimaan jaminan (buat admin) | - | - | Tulis | Lihat | - | - |
| Ekspedisi | - | - | Tulis | Lihat/tulis | Lihat | Tulis |
| Validasi koordinator | - | - | - | Tulis | Tulis | - |
| Monitoring pengikatan | - | - | Lihat | Lihat/tulis | Lihat/tulis | Lihat/tulis |
| Brankas | - | - | Tulis | Tulis | Lihat | - |
| Master cabang/notaris/pengguna | - | - | - | Tulis | - | - |
| Master jenis pengikatan | - | - | Lihat | Lihat | Lihat | Lihat |

## Alur registrasi Marketing & validasi Teller

```mermaid
flowchart LR
  A[Marketing: input data / tarik Apk Pby] --> B[DRAFT]
  B -->|Ajukan| C[DIAJUKAN]
  C -->|Teller validasi| D[DITERIMA_CABANG]
  C -->|Teller revisi + catatan| E[REVISI]
  E -->|Marketing perbaiki & ajukan| C
  D --> F[Lanjut alur koordinator/ekspedisi]
```

Marketing membuat data (status `DRAFT`) dan hanya melihat data miliknya
(`created_by`). Setelah "Ajukan", berkas masuk antrean Teller (`DIAJUKAN`).
Teller mencocokkan data dengan Apk Pby, memeriksa fisik, lalu **Validasi**
(`DITERIMA_CABANG`, mengisi `validated_by` dan `tgl_validasi`) atau
**Revisi** (status `REVISI` + `catatan_revisi`). Teller tidak membuat data.
Kolom audit ditambahkan lewat `database/migrate_teller_marketing.sql`.


## Alur non-pengikatan

```mermaid
flowchart LR
  A[Terima di cabang] --> B[Kirim ke pusat]
  B --> C[Cek koordinator]
  C --> D{Jalur proses}
  D -->|NON_PENGIKATAN| E[Verifikasi dokumen]
  E --> F[Siap masuk brankas]
  F --> G[Simpan di brankas]
```

## Alur pengikatan dan ekspedisi

```mermaid
flowchart LR
  A[Terima di cabang] --> B[Kirim ke pusat]
  B --> C[Penerimaan Admin Pusat]
  C -->|Setujui| D[Cek koordinator]
  C -->|Kembalikan| A
  D -->|PENGIKATAN| E[Daftar pengikatan]
  E --> F[Catat pembayaran]
  F --> G[Ekspedisi 1: pusat ke PIC]
  G --> H[Ekspedisi 2: PIC ke cabang]
  H --> I[Ekspedisi 3: cabang ke notaris]
  I --> J[Cek akta dan proses jadi]
  J --> K[Siap masuk brankas]
  K --> L[Simpan di brankas]
```

Status ekspedisi disimpan di `ekspedisi_logs`; tahapan dan status pengiriman
adalah dua nilai berbeda. Semua perubahan dilakukan oleh endpoint ber-token
dan transaksi dipakai saat satu operasi mengubah beberapa tabel.

Dashboard menyesuaikan KPI, filter, tabel, dan aksi terhadap role. Role
MARKETING memakai dashboard registrasi (DRAFT/DIAJUKAN/REVISI + aksi Ajukan)
dan KARYAWAN memakai dashboard Teller (antrean validasi + Edit/Validasi/Revisi).
Daftar jaminan untuk `MARKETING` dibatasi ke data miliknya (`created_by`),
sedangkan `KARYAWAN` dan `ADMIN_CABANG` dibatasi server ke `cabang_id` akun.
Koordinator melihat antrean lintas cabang.
PIC melihat log ekspedisi lintas cabang beserta asal/tujuan; daftar log dapat
difilter dengan `status_pengiriman` dan `tahap_ekspedisi`. ACC PIC menerima
tanda tangan digital (PNG) dan foto barang dari kamera. Pengiriman tahap
`KE_PUSAT` hanya dapat dicatat dari status `DITERIMA_CABANG`. Setelah dikirim,
status jaminan tetap `DIKIRIM_KE_PUSAT` sampai Admin Pusat menyetujui penerimaan.
Persetujuan mengubah ekspedisi menjadi `DITERIMA` dan jaminan menjadi
`DITERIMA_PUSAT`; pengembalian wajib disertai catatan, mengubah ekspedisi
menjadi `TERKENDALA` dan jaminan kembali `DITERIMA_CABANG`. Koordinator hanya
dapat memproses jaminan berstatus `DITERIMA_PUSAT`.

Dashboard Admin Pusat menyediakan KPI dan filter `Penerimaan Pusat` berisi
kiriman `KE_PUSAT` terbaru yang masih `DIKIRIM`, dengan aksi Setujui atau
Kembalikan ke cabang. Aksi tersebut juga tersedia dari dialog detail ekspedisi.

Detail dashboard memuat riwayat ekspedisi dan data pengikatan dari endpoint
detail jaminan. Admin Pusat dapat mencatat pembayaran, mengunggah bukti bayar,
memperbarui cek akta/proses jadi, memverifikasi non-pengikatan, dan menyimpan
dokumen ke brankas langsung dari dashboard; Monitoring Pengikatan dan Master
Data tetap tersedia sebagai modul tersendiri. Form penerimaan menyediakan aksi
tarik data Apk Pby berdasarkan no. akad dan akan menampilkan pesan 503 selama
integrasi server belum dikonfigurasi. Semua aksi tetap diperiksa role di
backend.

## Menjalankan demo presentasi

Untuk memulai dari nol (menghapus seluruh data operasional dan user, lalu
membuat akun per cabang), jalankan `database/reset_users_cabang.sql`.
Cabang A = `CBG-02` Bandung, Cabang B = `CBG-03` Surabaya, Pusat = `CBG-01`.
Semua akun memakai password `password`:

| Username | Role | Cabang |
|---|---|---|
| `admin.pusat` | ADMIN_PUSAT | Pusat (lihat semua cabang) |
| `koor` | KOORDINATOR | Tanpa cabang (lihat semua, tentukan pengikatan/non) |
| `admin.a` | ADMIN_CABANG | CBG-02 Bandung (A) |
| `admin.b` | ADMIN_CABANG | CBG-03 Surabaya (B) |
| `marketing.a` | MARKETING | CBG-02 Bandung (A) |
| `marketing.b` | MARKETING | CBG-03 Surabaya (B) |
| `teller.a` | KARYAWAN | CBG-02 Bandung (A) |
| `teller.b` | KARYAWAN | CBG-03 Surabaya (B) |
| `pic.a` | PIC | CBG-02 Bandung (A) |
| `pic.b` | PIC | CBG-03 Surabaya (B) |
| `notaris` | NOTARIS | Pusat |

`database/seed_presentation.sql` (data `DEMO-`) masih membuat akun lama
`demo.*`; jangan dijalankan setelah reset bila ingin keadaan bersih.

Aktifkan mode demo Apk Pby di server dengan environment `PBV_DEMO=1` (atau
file `backend/config/pby_demo.php` yang mengembalikan `true`). Nomor akad
`PBV-DEMO-001` sampai `PBV-DEMO-010` mengembalikan data contoh yang stabil;
nomor akad lain tetap menghasilkan data deterministik. Saat presentasi selesai,
hapus file/env demo agar `lookup_pby.php` kembali merespons HTTP 503.

## Konfigurasi integrasi

`lookup_pby.php` sengaja mengembalikan HTTP 503 sampai URL, autentikasi, dan
kontrak data Apk Pby tersedia. Jangan memasukkan kredensial Pby ke Flutter;
integrasi harus dilakukan server-ke-server melalui environment server.
