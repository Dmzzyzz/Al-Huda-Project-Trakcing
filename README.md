# Al-Huda Project Tracking

Aplikasi manajemen jaminan (legal & pengikatan notaris) berbasis **Flutter** (multi-platform: Web, Windows, Android) dengan backend **PHP + MySQL** di XAMPP (`jaminan_legal_api`).

## Struktur Proyek

```
aplication_jaminan/
├── lib/                  # Aplikasi Flutter (UI, services, models)
├── backend/              # API PHP (jaminan_legal_api)
│   ├── api/              # Endpoint (auth, jaminan, pengikatan, ekspedisi, brankas, dll)
│   ├── config/           # Koneksi database & CORS
│   ├── helpers/          # Auth middleware, response, notifikasi
│   └── uploads/          # Folder upload (TTD, bukti bayar, foto barang)
├── database/             # SQL: schema, dump live, migrasi, seed
└── docs/                 # Dokumentasi
```

## Role & Alur Utama

| Role | Tugas |
|---|---|
| MARKETING | Input jaminan baru, ajukan validasi |
| KARYAWAN (Teller) | Validasi berkas masukan |
| ADMIN_CABANG | Penerimaan & pengiriman jaminan cabang |
| KOORDINATOR | Validasi jalur proses, daftar pengikatan + pilih notaris, masukkan brankas |
| PIC | Ekspedisi & chain of custody dokumen |
| NOTARIS | Progres akta, biaya pengikatan, cek akta |
| ADMIN_PUSAT | Monitoring, pembayaran, validasi non-pengikatan |

Alur: Input Marketing → Validasi Teller → Kirim ke Pusat → Validasi Koordinator (tentukan jalur Pengikatan/Non-Pengikatan) → (Pengikatan: daftar ke Notaris → ekspedisi PIC → Notaris proses akta → cek akta) → Masuk Brankas.

## Setup

### 1. Backend (XAMPP)

1. Install [XAMPP](https://www.apachefriends.org/) (Apache + MySQL).
2. Copy folder `backend/` ke `C:\xampp\htdocs\jaminan_legal_api` (atau buat alias).
3. Start **Apache** dan **MySQL** dari XAMPP Control Panel.
4. Import database (pilih salah satu):
   - **Bersih (struktur + seed)**: import `database/schema.sql` via phpMyAdmin / command line.
   - **Data lengkap (live)**: import `database/jaminan_legal_db_live.sql`.
   ```bash
   D:\xampp\mysql\bin\mysql.exe -u root < database/jaminan_legal_db_live.sql
   ```
5. Install dependensi PHP:
   ```bash
   cd backend
   composer install
   ```
6. Pastikan folder `backend/uploads/` writable (default XAMPP Windows sudah OK).

### 2. Aplikasi Flutter

```bash
flutter pub get
flutter run -d windows   # atau chrome / android
```

Base URL API default:
- **Windows/Web**: `http://127.0.0.1/jaminan_legal_api/api`
- **Android Emulator**: `http://10.0.2.2/jaminan_legal_api/api`
- **HP fisik**: `http://<IP-LAN-PC>/jaminan_legal_api/api` (PC & HP satu Wi-Fi)

Base URL bisa diubah kapan saja dari aplikasi: **Pengaturan Server** → ubah → **Tes koneksi** → **Simpan** (tersimpan di perangkat, tanpa build ulang).

### 3. Akun Demo

Password untuk semua akun demo: `password`, kecuali dua akun berikut:

| Username | Password | Role | Cabang |
|---|---|---|---|
| admin.pusat | `pusat2026` | ADMIN_PUSAT | Kantor Pusat |
| admin.a | `cabanga2026` | ADMIN_CABANG | Cabang A |

Akun lain (password `password`):

| Username | Role |
|---|---|
| koor | KOORDINATOR |
| admin.b | ADMIN_CABANG |
| marketing.a / marketing.b | MARKETING |
| teller.a / teller.b | KARYAWAN |
| pic.a / pic.b | PIC |
| notaris | NOTARIS |

## Catatan Teknis

- Autentikasi token Bearer (12 jam), tersimpan di `SharedPreferences`.
- CORS aktif untuk origin `localhost`/`127.0.0.1` (Flutter Web).
- Upload maksimal 5 MB (JPG/PNG/PDF).
- Endpoint ping untuk tes koneksi: `GET /api/ping.php`.
