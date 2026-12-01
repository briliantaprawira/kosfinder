# Catatan Rilis KosFinder v1.0.0

Rilis pertama **KosFinder** — aplikasi Android (Flutter + Supabase) untuk mencari dan mengelola informasi kos.

## Fitur Utama
- **Daftar Kos**: Menampilkan daftar kos (nama, area, harga/bulan, status "Penuh" bila kamar kosong 0) dengan penanganan status loading, kosong, dan error.
- **Pencarian Area**: Cari kos berdasarkan nama area tanpa membedakan huruf besar/kecil.
- **Filter Kos**: Filter berdasarkan rentang harga (min/maks) dan fasilitas (WiFi, AC, Kamar Mandi Dalam, Parkir) beserta tombol reset filter.
- **Detail Kos**: Menampilkan informasi lengkap kos termasuk jumlah kamar kosong, fasilitas, deskripsi, dan kontak pemilik tanpa perlu login.
- **Autentikasi Pemilik**: Daftar akun, login, dan logout menggunakan Supabase Auth.
- **Kelola Kos (Pemilik)**: Tambah, ubah, dan hapus kos milik sendiri (dengan konfirmasi hapus dan proteksi Row Level Security di Supabase).
- **Halaman About**: Menampilkan identitas pengembang.

## Instalasi (Android)
1. Unduh file `app-release.apk` dari aset rilis ini.
2. Buka file APK di perangkat Android (izinkan instalasi dari sumber tidak dikenal jika diminta).
3. Pasang dan jalankan aplikasi **KosFinder**.

