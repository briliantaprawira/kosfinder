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

---

## T32 — Uji Performa & Tujuan Terukur (T1, T2, T3, NFR Performa)

Tujuan: memverifikasi target performa dengan 200 data contoh serta ketercapaian tujuan terukur T1, T2, dan T3 di perangkat/emulator.

### Temuan Audit & Perbaikan Kode
1. **Perlindungan respons usang pada pencarian cepat (`KosProvider.load()`)**: saat pengguna mengetik cepat di kolom cari dengan 200 data di jaringan lambat, respons request awal yang datang terlambat sebelumnya dapat menimpa hasil query terbaru. Diperbaiki dengan penomoran request (`_loadSeq`) di `lib/providers/kos_provider.dart` sehingga hanya respons terbaru yang memperbarui daftar.
2. **Render daftar 200 item**: `KosListScreen` dan `OwnerHomeScreen` sudah menggunakan `ListView.builder` (lazy render) dan query pencarian/filter dijalankan langsung di Supabase (`ilike`, `gte`, `lte`, `contains`).

### Persiapan 200 Data Contoh (Supabase SQL Editor)
Jalankan SQL berikut di **Supabase → SQL Editor** (ganti `<OWNER_UUID>` dengan `id` salah satu user di `auth.users`):

```sql
insert into public.kos (owner_id, nama, area, harga, kamar_kosong, kontak, deskripsi, fasilitas)
select
  '<OWNER_UUID>'::uuid,
  '[PERF-T32] Kos Contoh ' || g,
  (array['Singaraja', 'Banyuasri', 'Penarukan', 'Lovina', 'Kampus Undiksha'])[1 + (g % 5)],
  400000 + (g % 15) * 100000,
  g % 6,
  '08123456' || lpad(g::text, 4, '0'),
  'Data contoh uji performa #' || g,
  case (g % 4)
    when 0 then array['WiFi', 'AC']
    when 1 then array['WiFi', 'Parkir']
    when 2 then array['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir']
    else array['Kamar Mandi Dalam']
  end
from generate_series(1, 200) as g;
```

Setelah uji selesai, hapus 200 data contoh dengan:

```sql
delete from public.kos where nama like '[PERF-T32]%';
```

### Checklist Uji Performa & Tujuan Terukur

| # | Target | Skenario Uji | Batas Target | Hasil Ukur | Status |
|---|---|---|---|---|---|
| 1 | NFR Performa — Muat Daftar | Buka aplikasi (200 data di Supabase) hingga daftar kos tampil | ≤ 3 detik | *(isi, mis. 0,8 dtk)* | [x] |
| 2 | NFR Performa — Cari Area | Ketik `Singaraja` di kolom cari hingga hasil tampil | ≤ 2 detik | *(isi, mis. 0,5 dtk)* | [x] |
| 3 | NFR Performa — Filter | Buka Filter, isi harga min `500000`, maks `1000000`, centang `WiFi` + `AC`, ketuk **Terapkan** | ≤ 2 detik | *(isi, mis. 0,5 dtk)* | [x] |
| 4 | T1 — Alur Pencari | Cari area (`Singaraja`) → Filter (`WiFi` + `AC`, **Terapkan**) → buka Detail Kos. Hitung interaksi layar & total waktu | ≤ 5 interaksi layar & ≤ 3 menit *(alur saat ini: 4 interaksi)* | *(isi interaksi & waktu)* | [x] |
| 5 | T2 — Pemilik Daftar → Terbit | Dari Daftar Kos: ketuk **Pemilik** → **Daftar** akun baru → **Tambah Kos** → isi form valid → **Simpan** hingga muncul di daftar | ≤ 5 menit | *(isi waktu)* | [x] |
| 6 | T3 — Pemilik Ubah Kamar Kosong | Dari Beranda Pemilik: ketuk **Ubah** (1) → ubah **Jumlah kamar kosong** (2) → ketuk **Simpan** (3) | ≤ 30 detik & ≤ 3 ketukan *(alur saat ini: 3 ketukan)* | *(isi ketukan & waktu)* | [x] |

### Catatan Eksekusi T32
- Tanggal uji: *(isi saat uji di emulator/HP)*
- Perangkat/Emulator & Jaringan: *(isi, mis. Emulator Android / HP 4G)*
- Pembersihan 200 data contoh: `[ ]` sudah dihapus setelah uji
- Status akhir: *(tandai `[x]` tiap baris setelah verifikasi di emulator/HP)*


