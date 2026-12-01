# TASKS KosFinder v1

Aturan: satu task = satu commit (`Txx: ...`), 15–30 menit. Tiap slice berakhir dengan fitur yang bisa dicoba di emulator/HP.
Definition of Done tiap task: `flutter analyze` bersih, `flutter test` lulus, dijalankan di emulator (bila ada UI). Package baru hanya `supabase_flutter` dan `provider` (T02, perlu persetujuan pemilik).
Notasi: [U] unit test, [W] widget test.

## Slice 0 — Fondasi (aplikasi kosong terhubung ke Supabase)
- **T01** (semua) Buat proyek Flutter Android di repo, `MaterialApp` dengan layar placeholder "KosFinder" (teks Indonesia).
  Selesai: aplikasi jalan di emulator; `flutter analyze` bersih.
- **T02** (semua) Tambah `supabase_flutter` + `provider` (setelah disetujui); `Config` baca `SUPABASE_URL`/`SUPABASE_ANON_KEY` via `String.fromEnvironment`; `env.json` masuk `.gitignore`; `Supabase.initialize` di `main`.
  Selesai: jalan dengan `--dart-define-from-file=env.json`; `git grep` tidak menemukan key di repo.
- **T03** (NFR Keamanan) Terapkan `supabase/migrations/001_init.sql` ke proyek Supabase; isi 3 data contoh (1 `Penuh`) via dashboard.
  Selesai: tabel `kos` + RLS aktif; SELECT anon via REST mengembalikan data contoh.
- **T04** (US06-AC3, US07-AC3, US08-AC3, US09-AC2) Uji RLS lewat REST langsung (dicatat di `docs/RLS_TEST.md`): INSERT/UPDATE/DELETE tanpa login ditolak; UPDATE/DELETE dengan akun lain ditolak.
  Selesai: 6 skenario tercatat, semuanya ditolak/data tidak berubah.

## Slice 1 — Daftar Kos (US01)
- **T05** (US01) Model `Kos` (`fromJson`, `toJson`, getter `penuh`). [U] parsing JSON, `penuh` true saat kamar 0.
  Selesai: unit test lulus.
- **T06** (US01) `KosRepository.fetchAll()` + terjemahan error jaringan ke `AppException` berpesan Indonesia. [U] dengan fake client: sukses, error jaringan.
  Selesai: unit test lulus.
- **T07** (US01-AC1..3) `KosProvider` (status loading/data/kosong/error, `load()` = coba lagi). [U] 4 status.
  Selesai: unit test lulus.
- **T08** (US01-AC1..3) Layar Daftar Kos (kartu: nama, area, harga/bulan, label "Penuh"; "Belum ada kos"; error + "Coba lagi"). [W] 4 tampilan dengan provider palsu.
  Selesai: widget test lulus; emulator menampilkan 3 data contoh, label Penuh tampil.

## Slice 2 — Cari Area (US02)
- **T09** (US02) `fetchAll(area:)` dengan `ilike '%x%'`; `KosProvider.setArea()`. [U] query dibentuk benar, area kosong = semua.
  Selesai: unit test lulus.
- **T10** (US02-AC1..3) Kolom cari di Daftar Kos; "Kos tidak ditemukan"; error + coba lagi. [W] ketik → hasil, hasil kosong, error.
  Selesai: widget test lulus; emulator: "singaraja" dan "SINGARAJA" menghasilkan kos yang sama.

## Slice 3 — Filter (US03)
- **T11** (US03) Model `KosFilter` (min, maks, fasilitas, `valid`, `reset`); repo menerapkan `gte/lte/contains`. [U] validasi min>maks, query AND, filter kosong.
  Selesai: unit test lulus.
- **T12** (US03-AC1,2,4) Bottom sheet Filter (harga min/maks, 4 checkbox fasilitas, tombol Terapkan/Reset), validasi min>maks. [W] validasi tampil & filter tidak dijalankan; Terapkan memanggil provider.
  Selesai: widget test lulus; emulator: filter WiFi+AC hanya menampilkan kos berkedua fasilitas.
- **T13** (US03-AC3) Hasil kosong saat filter → "Kos tidak ditemukan" + tombol reset filter; kombinasi cari+filter. [W] tombol reset memuat ulang semua.
  Selesai: widget test lulus; emulator: reset mengembalikan daftar penuh.

## Slice 4 — Detail Kos (US04)
- **T14** (US04) `KosRepository.fetchById()` (null bila tidak ada); `KosProvider.loadDetail()`. [U] ada, tidak ada (null), error jaringan.
  Selesai: unit test lulus.
- **T15** (US04-AC1..3) Layar Detail (semua data + kontak teks, deskripsi/fasilitas opsional, label Penuh); navigasi dari kartu; "Kos tidak tersedia" lalu kembali ke daftar; error + coba lagi. [W] data lengkap, data opsional kosong, tidak tersedia, error.
  Selesai: widget test lulus; emulator: ketuk kos membuka detail tanpa login.

## Slice 5 — Daftar, Login, Beranda Pemilik, Logout (US05, US09)
- **T16** (US05, US09) `AuthRepository` (signUp, signIn, signOut, sesi saat ini) + pemetaan error ("Email sudah terdaftar", "Email atau password salah", jaringan). [U] pemetaan error dengan fake.
  Selesai: unit test lulus.
- **T17** (US05, US09-AC3,4) `AuthProvider` (status sesi, `login/daftar/logout`; logout selalu menghapus sesi lokal walau jaringan gagal). [U] sukses, tiap error, logout gagal jaringan tetap keluar.
  Selesai: unit test lulus.
- **T18** (US05-AC1..5) Layar Login/Daftar (2 mode, validasi email & password ≥ 6, input tetap saat error, indikator loading). [W] validasi password pendek, pesan error, input tetap terisi.
  Selesai: widget test lulus; emulator: daftar akun baru berhasil, email duplikat ditolak, salah password menampilkan pesan umum.
- **T19** (US05, US09-AC1,3) Tombol "Pemilik" di Daftar Kos (ke Login bila belum login, ke Beranda Pemilik bila sudah); Beranda Pemilik awal (email akun + tombol Logout); Logout kembali ke Daftar Kos. [W] routing tombol per status sesi; logout kembali ke daftar.
  Selesai: widget test lulus; emulator: sesi bertahan saat pindah layar, hilang setelah Logout.

## Slice 6 — Daftar Kos Saya + Tambah Kos (US06, US08-AC4)
- **T20** (US08-AC4) `KosRepository.fetchByOwner()` + `OwnerKosProvider.load()`. [U] hanya milik pemilik, kosong, error.
  Selesai: unit test lulus.
- **T21** (US08-AC4) Beranda Pemilik menampilkan daftar kos saya, "Anda belum menambah kos", error + coba lagi, tombol "Tambah Kos". [W] 3 tampilan.
  Selesai: widget test lulus; emulator menampilkan daftar milik akun.
- **T22** (US06) Validator form kos (nama/area/kontak wajib; harga integer > 0; kamar integer ≥ 0) dan `KosRepository.insert()` (tanpa `owner_id` dari klien). [U] semua validator (valid & tidak), insert dengan fake.
  Selesai: unit test lulus.
- **T23** (US06-AC1,2,4) Layar Form Kos mode tambah: validasi per kolom, 4 checkbox fasilitas, catatan "kontak bersifat publik", error + input tetap, tombol simpan nonaktif saat proses (cegah ganda). `OwnerKosProvider.add()`. [W] validasi per kolom, simpan sukses kembali ke daftar, error input tetap.
  Selesai: widget test lulus; emulator: kos baru muncul di daftar pemilik dan daftar publik; tambah ≤ 3 ketukan dari Beranda Pemilik.
- **T24** (US06-AC3) Pengamanan akses: Form Kos tanpa sesi dialihkan ke Login. [W] tanpa sesi → Login.
  Selesai: widget test lulus.

## Slice 7 — Ubah Kos (US07)
- **T25** (US07) `KosRepository.update()` + `OwnerKosProvider.update()`; data lama utuh saat gagal. [U] sukses, gagal jaringan tidak mengubah state.
  Selesai: unit test lulus.
- **T26** (US07-AC1,2,4) Form Kos mode ubah (terisi data lama) dari kartu di Beranda Pemilik; error + data lama utuh. [W] terisi data lama, simpan memanggil update, error.
  Selesai: widget test lulus; emulator: ubah harga tampil di daftar & detail; kamar 0 → label "Penuh".
- **T27** (US07-AC3, T3) Tombol ubah/hapus hanya tampil untuk kos milik sendiri (daftar milik pemilik saja); ubah kamar kosong ≤ 3 ketukan dari Beranda Pemilik. [W] tombol hanya di kos miliknya.
  Selesai: widget test lulus; ketukan dihitung manual di emulator.

## Slice 8 — Hapus Kos (US08)
- **T28** (US08) `KosRepository.delete()` + `OwnerKosProvider.delete()`; gagal → kos tetap. [U] sukses, gagal jaringan.
  Selesai: unit test lulus.
- **T29** (US08-AC1,2,5) Dialog konfirmasi hapus (Batal/Hapus), error tampil dan kos tetap. [W] batal tidak menghapus, konfirmasi menghapus, error.
  Selesai: widget test lulus; emulator: kos hilang dari daftar pemilik & publik; detail kos terhapus → "Kos tidak tersedia".

## Slice 9 — About, Ketahanan, Rilis
- **T30** (AGENTS.md) Tanyakan NIM ke pemilik proyek; layar About `<NIM> - Kadek Brilianta Prawira Arta` + akses dari Daftar Kos. [W] teks identitas tampil.
  Selesai: widget test lulus; NIM asli (bukan placeholder) tampil di emulator.
- **T31** (NFR Keandalan/Kemudahan) Uji manual mode pesawat di semua layar (daftar, cari, detail, login, simpan, hapus, logout) → pesan Indonesia, tanpa crash; perbaiki temuan. Catat di `docs/MANUAL_TEST.md`.
  Selesai: checklist semua layar lulus.
- **T32** (T1, T2, T3, NFR Performa) Uji performa & tujuan terukur: 200 data contoh, daftar ≤ 3 dtk, cari/filter ≤ 2 dtk; alur pencari ≤ 5 interaksi; pemilik daftar→terbit ≤ 5 mnt. Catat di `docs/MANUAL_TEST.md`.
  Selesai: hasil tercatat, semua memenuhi target (atau temuan diperbaiki).
- **T33** (rilis) Buat keystore (di luar repo, `key.properties` di `.gitignore`), konfigurasi signing release, `flutter build apk --release --dart-define-from-file=env.json`.
  Selesai: APK terpasang dan jalan di HP; tidak ada secret di `git status`.
- **T34** (rilis) Tag `v1.0.0`, push tag, GitHub Release dengan APK + catatan rilis.
  Selesai: halaman Release memuat APK yang bisa diunduh.

## Ringkasan
| Slice | Task | Story |
|---|---|---|
| 0 Fondasi | T01–T04 | NFR |
| 1 Daftar | T05–T08 | US01 |
| 2 Cari | T09–T10 | US02 |
| 3 Filter | T11–T13 | US03 |
| 4 Detail | T14–T15 | US04 |
| 5 Auth | T16–T19 | US05, US09 |
| 6 Tambah | T20–T24 | US06, US08-AC4 |
| 7 Ubah | T25–T27 | US07 |
| 8 Hapus | T28–T29 | US08 |
| 9 Rilis | T30–T34 | NFR, About |

