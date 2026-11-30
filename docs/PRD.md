# PRD KosFinder v1

## 1. Masalah dan Tujuan
**Masalah:** Info kos tersebar di media sosial, grup WhatsApp, dan mulut ke mulut. Pencari sulit membandingkan harga dan fasilitas. Pemilik sulit memperbarui ketersediaan kamar.

**Tujuan terukur:**
- T1: Pencari menemukan kos (cari area + filter) dalam ≤ 3 menit dan ≤ 5 interaksi layar.
- T2: Pemilik dari daftar akun sampai kos terbit dalam ≤ 5 menit.
- T3: Pemilik memperbarui jumlah kamar kosong dalam ≤ 30 detik (≤ 3 ketukan dari beranda pemilik).
- T4: Minimal 20 kos terbit di area Singaraja dalam 1 bulan setelah rilis.

## 2. Pengguna
- **Pencari:** mahasiswa/masyarakat di sekitar kampus (Singaraja dan sekitarnya). Tanpa login.
- **Pemilik:** mempublikasikan dan mengelola kosnya. Login email + password. Boleh punya banyak kos.
- Tidak ada admin.

## 3. Scope Versi 1
**Masuk:** Android (Flutter) + Supabase. Daftar kos; cari area (teks bebas, case-insensitive); filter harga (min/maks, opsional) dan fasilitas (logika AND); detail kos; pemilik: daftar, login, logout, tambah/ubah/hapus permanen kos miliknya.
- **Data kos:** nama, area, harga/bulan (integer Rupiah, > 0), jumlah kamar kosong (integer ≥ 0), kontak WhatsApp/telepon (teks biasa, tanpa validasi format), deskripsi (opsional), fasilitas (opsional; pilihan tetap: WiFi, AC, Kamar Mandi Dalam, Parkir).
- Kamar kosong 0 → tetap tampil dengan label "Penuh" (juga saat memenuhi filter).
- Password minimal 6 karakter (standar Supabase Auth). Sesi login bertahan selama aplikasi dibuka sampai Logout.

**TIDAK masuk:** pembayaran online, chat, ulasan/rating, rekomendasi AI, verifikasi identitas, upload foto, peta, verifikasi email, reset password, hapus akun, admin/moderasi, favorit, pengurutan, pagination, filter putra/putri/campur, banyak tipe kamar per kos, harga selain per bulan.

## 4. NFR
| Kategori | Persyaratan (teruji) |
|---|---|
| Keamanan | Hak akses **ditegakkan di backend (RLS Supabase)**, bukan hanya menyembunyikan tombol di UI: ubah/hapus kos hanya oleh pemiliknya, diuji lewat permintaan API langsung dengan akun lain dan tanpa login (harus ditolak). Hanya baca publik untuk kos. HTTPS. Password tidak disimpan di klien. |
| Keandalan | Jaringan gagal → pesan error + tombol "Coba lagi", tanpa crash. Simpan/hapus tidak meninggalkan data setengah jadi. |
| Kemudahan pakai | Teks berbahasa Indonesia. Validasi per kolom. Hapus kos minta konfirmasi. |
| Performa | Daftar tampil ≤ 3 detik (4G, hingga 200 kos). Cari/filter ≤ 2 detik. |
| Privasi | Data pribadi hanya email akun dan kontak yang diisi pemilik. Email tidak ditampilkan publik; kontak publik (pemilik diberi tahu saat mengisi). |

## 5. User Story
- **US01** Sebagai pencari, saya ingin melihat daftar kos, agar dapat membandingkan harga dan ketersediaan.
- **US02** Sebagai pencari, saya ingin mencari kos berdasarkan area, agar menemukan kos dekat kampus.
- **US03** Sebagai pencari, saya ingin menyaring kos berdasarkan harga dan fasilitas, agar hasil sesuai anggaran dan kebutuhan.
- **US04** Sebagai pencari, saya ingin melihat detail kos, agar dapat menghubungi pemilik.
- **US05** Sebagai pemilik, saya ingin mendaftar dan login dengan email dan password, agar dapat mengelola kos saya.
- **US06** Sebagai pemilik, saya ingin menambah kos, agar kos saya ditemukan pencari.
- **US07** Sebagai pemilik, saya ingin mengubah kos saya (termasuk jumlah kamar kosong), agar informasi akurat.
- **US08** Sebagai pemilik, saya ingin menghapus kos saya, agar kos yang tidak disewakan hilang dari aplikasi.
- **US09** Sebagai pemilik, saya ingin logout, agar akun saya aman di perangkat yang dipakai bersama.

## 6. Acceptance Criteria
**US01**
- US01-AC1: Given ada kos, When pencari membuka aplikasi tanpa login, Then daftar tampil dengan nama, area, harga/bulan, dan label "Penuh" bila kamar kosong 0.
- US01-AC2: Given belum ada kos, When daftar dibuka, Then tampil "Belum ada kos".
- US01-AC3: Given koneksi gagal, When daftar dimuat, Then tampil error dan "Coba lagi"; ketukan memuat ulang.

**US02**
- US02-AC1: Given kos berarea "Singaraja", When pencari mengetik "singaraja" atau "SINGARAJA", Then kos itu muncul.
- US02-AC2: Given tidak ada kos cocok, When mencari, Then tampil "Kos tidak ditemukan".
- US02-AC3: Given koneksi gagal, When mencari, Then tampil error dengan opsi coba lagi.

**US03**
- US03-AC1: Given beberapa kos, When harga min dan/atau maks diisi, Then hanya kos dengan harga dalam rentang (inklusif) tampil.
- US03-AC2: Given fasilitas WiFi dan AC dipilih, When filter diterapkan, Then hanya kos yang memiliki keduanya tampil.
- US03-AC3: Given tidak ada kos memenuhi filter, When diterapkan, Then tampil "Kos tidak ditemukan" dan tombol reset filter.
- US03-AC4: Given harga min > maks, When diterapkan, Then tampil validasi dan filter tidak dijalankan.

**US04**
- US04-AC1: Given pencari mengetuk kos, When detail dibuka tanpa login, Then tampil semua data kos dan kontak sebagai teks.
- US04-AC2: Given kos sudah dihapus pemiliknya, When detail dibuka, Then tampil "Kos tidak tersedia" dan kembali ke daftar.
- US04-AC3: Given koneksi gagal, When detail dimuat, Then tampil error dan coba lagi.

**US05**
- US05-AC1: Given email belum terdaftar dan password ≥ 6 karakter, When mendaftar, Then akun dibuat dan pemilik masuk.
- US05-AC2: Given email sudah terdaftar, When mendaftar, Then tampil "Email sudah terdaftar".
- US05-AC3: Given email atau password salah, When login, Then tampil pesan gagal tanpa menyebut mana yang salah.
- US05-AC4: Given password < 6 karakter, When mendaftar, Then tampil validasi dan akun tidak dibuat.
- US05-AC5: Given koneksi gagal, When daftar/login, Then tampil error dan input tetap terisi.

**US06**
- US06-AC1: Given pemilik login, When semua kolom wajib valid dan disimpan, Then kos tersimpan atas nama pemilik dan muncul di daftar publik.
- US06-AC2: Given kolom wajib kosong, harga ≤ 0, atau kamar kosong < 0/bukan angka, When menyimpan, Then tampil validasi per kolom dan data tidak tersimpan.
- US06-AC3: Given pemilik belum login, When menambah kos (UI atau API langsung), Then diarahkan ke login / ditolak backend.
- US06-AC4: Given koneksi gagal, When menyimpan, Then tampil error, input tetap, tidak ada kos ganda.

**US07**
- US07-AC1: Given kos milik pemilik, When diubah dan disimpan, Then perubahan tampil di daftar dan detail.
- US07-AC2: Given kamar kosong diubah ke 0, When disimpan, Then kos berlabel "Penuh".
- US07-AC3: Given kos milik pemilik lain, When pemilik mencoba mengubahnya (UI atau API langsung), Then ditolak oleh RLS, data tidak berubah, dan tombol ubah tidak tampil.
- US07-AC4: Given koneksi gagal, When menyimpan, Then tampil error dan data lama utuh.

**US08**
- US08-AC1: Given kos milik pemilik, When hapus dikonfirmasi, Then kos terhapus permanen dan hilang dari daftar.
- US08-AC2: Given dialog konfirmasi tampil, When dibatalkan, Then kos tidak terhapus.
- US08-AC3: Given kos milik pemilik lain, When pemilik mencoba menghapusnya (UI atau API langsung), Then ditolak oleh RLS dan data tetap ada.
- US08-AC4: Given pemilik belum punya kos, When membuka daftar kosnya, Then tampil "Anda belum menambah kos".
- US08-AC5: Given koneksi gagal, When menghapus, Then tampil error dan kos tetap ada.

**US09**
- US09-AC1: Given pemilik login, When menekan Logout, Then sesi berakhir dan aplikasi kembali ke status tanpa login (tampilan pencari).
- US09-AC2: Given pemilik sudah logout, When mencoba tambah/ubah/hapus kos (UI atau API langsung), Then ditolak dan tidak ada data berubah; daftar dan detail publik tetap bisa dilihat.
- US09-AC3: Given pemilik login dan aplikasi tetap terbuka, When berpindah layar, Then sesi tetap aktif sampai Logout.
- US09-AC4: Given koneksi gagal saat Logout, When menekan Logout, Then sesi lokal tetap dihapus dan pemilik kembali tanpa login.
