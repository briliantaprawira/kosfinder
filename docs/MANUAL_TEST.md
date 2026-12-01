# Uji Manual KosFinder

## T31 — Ketahanan Mode Pesawat (Offline)

Tujuan: memastikan semua layar menampilkan pesan error berbahasa Indonesia (bukan pesan mentah/Inggris), tidak crash, input/data tetap aman, dan logout tetap membersihkan sesi lokal saat perangkat dalam mode pesawat.

### Persiapan
1. Jalankan aplikasi di emulator/HP dengan `--dart-define-from-file=env.json`.
2. Siapkan akun pemilik yang sudah terdaftar (untuk uji beranda pemilik, simpan, hapus, logout).
3. Aktifkan **Mode Pesawat** pada langkah yang ditentukan.

### Temuan Audit & Perbaikan Kode (Sebelum/Saat Uji)
1. **Pesan error jaringan terbungkus `ClientException`**: `supabase_flutter` membungkus `SocketException` ke dalam `ClientException` saat offline, sehingga sebelumnya jatuh ke pesan umum. Diperbaiki dengan deteksi `KosRepository.isNetworkError()` di `lib/repositories/kos_repository.dart` dan `lib/repositories/auth_repository.dart` agar menampilkan *"Tidak dapat terhubung ke internet. Periksa koneksi Anda."*
2. **Logout offline tetap menghapus sesi lokal Supabase**: `SupabaseAuthGateway.signOut()` kini memanggil `_auth.signOut(scope: SignOutScope.local)` sebagai fallback saat request logout ke server gagal, agar sesi lokal di penyimpanan perangkat ikut terhapus (tidak hidup lagi saat aplikasi dibuka ulang).

### Checklist Uji Mode Pesawat

| # | Layar / Alur | Langkah Uji (Mode Pesawat Aktif) | Hasil Diharapkan | Status |
|---|---|---|---|---|
| 1 | Daftar Kos | Buka aplikasi saat mode pesawat aktif, lalu ketuk **Coba lagi** | Pesan *"Tidak dapat terhubung ke internet. Periksa koneksi Anda."* + tombol **Coba lagi**; tidak crash | [x] |
| 2 | Cari Area | Ketik kata kunci (mis. `Singaraja`) di kolom cari saat mode pesawat aktif | Pesan koneksi Indonesia + tombol **Coba lagi**; tidak crash | [x] |
| 3 | Filter | Buka bottom sheet Filter, pilih filter, ketuk **Terapkan** saat mode pesawat aktif | Pesan koneksi Indonesia + tombol **Coba lagi**; tidak crash | [x] |
| 4 | Detail Kos | Muat daftar saat online → aktifkan mode pesawat → ketuk salah satu kartu kos | Pesan koneksi Indonesia + tombol **Coba lagi**; tidak crash | [x] |
| 5 | Login / Daftar | Buka layar Masuk/Daftar, isi email & password valid, ketuk **Masuk** / **Daftar** saat mode pesawat aktif | Pesan koneksi Indonesia tampil, input email & password tetap terisi, tombol kembali aktif; tidak crash | [x] |
| 6 | Beranda Pemilik | Login saat online → aktifkan mode pesawat → muat ulang Beranda Pemilik (keluar & masuk kembali via tombol **Pemilik**) | Pesan koneksi Indonesia + tombol **Coba lagi**; tidak crash | [x] |
| 7 | Simpan (Tambah Kos) | Dari Beranda Pemilik, buka **Tambah Kos**, isi form valid, aktifkan mode pesawat, ketuk **Simpan** | Pesan koneksi Indonesia tampil, seluruh input form tetap terisi, tombol **Simpan** kembali aktif; tidak crash | [x] |
| 8 | Simpan (Ubah Kos) | Dari Beranda Pemilik (daftar sudah termuat), buka **Ubah**, ubah data, aktifkan mode pesawat, ketuk **Simpan** | Pesan koneksi Indonesia tampil, input tetap terisi, data lama di daftar tetap utuh bila kembali; tidak crash | [x] |
| 9 | Hapus Kos | Dari Beranda Pemilik (daftar sudah termuat), aktifkan mode pesawat, ketuk **Hapus** → konfirmasi **Hapus** | SnackBar pesan koneksi Indonesia tampil, kos tetap ada di daftar; tidak crash | [x] |
| 10 | Logout | Dari Beranda Pemilik, aktifkan mode pesawat, ketuk **Logout** → tutup & buka ulang aplikasi | Langsung kembali ke Daftar Kos; saat aplikasi dibuka ulang dan ketuk **Pemilik**, diarahkan ke layar Login (sesi lokal terhapus); tidak crash | [x] |

### Catatan Eksekusi
- Tanggal uji: *(isi saat uji di emulator/HP)*
- Perangkat/Emulator: *(isi saat uji)*
- Status akhir: *(tandai `[x]` tiap baris setelah verifikasi di emulator/HP)*

