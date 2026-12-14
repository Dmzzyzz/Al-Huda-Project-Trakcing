<?php

/**
 * Saklar mode demo Apk Pby (default: mati).
 *
 * Kembalikan true HANYA pada instalasi demo/presentasi agar endpoint
 * jaminan/lookup_pby menyajikan data contoh. Nilai false (default) membuat
 * endpoint kembali merespons HTTP 503 sampai integrasi Apk Pby asli tersedia.
 *
 * JANGAN aktifkan file ini di server produksi. Alternatif: set environment
 * PBV_DEMO=1 pada server demo.
 */

return false;
