# ARCHITECTURE KosFinder v1

Android (Flutter) + Supabase. Pola: **Screen → Provider → Repository → Supabase**. Hanya ada 1 tabel (`kos`); autentikasi memakai Supabase Auth bawaan.

## 1. Komponen
| Komponen | Tugas | Story |
|---|---|---|
| Screen (`lib/screens/`) | Tampilan, input, validasi per kolom; hanya memanggil Provider | US01–US09 |
| `KosProvider` | State daftar/detail kos (loading, error, kosong), query pencarian+filter; "Coba lagi" | US01–US04 |
| `OwnerKosProvider` | State daftar kos milik pemilik; tambah/ubah/hapus | US06, US07, US08 |
| `AuthProvider` | State sesi (login/daftar/logout), pesan error auth | US05, US09 |
| `KosRepository` | Satu-satunya pemanggil tabel `kos` (select/insert/update/delete); menerjemahkan error jaringan | US01–US04, US06–US08 |
| `AuthRepository` | Pembungkus `signUp`, `signInWithPassword`, `signOut`, sesi saat ini | US05, US09 |
| Model `Kos` | Data kos (harga & kamar `int`, fasilitas `List<String>`) | US01–US08 |
| `Config` | Membaca URL & anon key dari `--dart-define` | semua |
| Supabase | DB Postgres + RLS + Auth (HTTPS) | semua |

Aturan: Screen tidak memanggil Supabase langsung. Pencarian/filter dijalankan di query Supabase (`ilike` area, `gte/lte` harga, `contains` fasilitas = AND) — cukup untuk ≤200 kos (US02, US03).

## 2. Layar & Navigasi
| Layar | Akses | Story |
|---|---|---|
| Daftar Kos (beranda; kolom cari + tombol filter) | publik | US01, US02, US03 |
| Filter (bottom sheet: harga min/maks, fasilitas, reset) | publik | US03 |
| Detail Kos | publik | US04 |
| Login / Daftar (satu layar, 2 mode) | publik | US05 |
| Beranda Pemilik (daftar kos saya, tombol Logout) | login | US08, US09 |
| Form Kos (tambah/ubah) | login | US06, US07 |
| About (NIM - Nama pengembang, sesuai AGENTS.md) | publik | — |

```
Daftar Kos ─► Detail Kos
    │ └─► Filter (sheet)
    ├─► Login/Daftar ─► Beranda Pemilik ─► Form Kos (tambah/ubah, hapus dg konfirmasi)
    │                        └─ Logout ─► Daftar Kos
    └─► About
```
Tombol "Pemilik" di Daftar Kos membuka Login bila belum login, atau Beranda Pemilik bila sudah. Tambah/ubah ≤3 ketukan dari Beranda Pemilik (T3).

## 3. Database (`supabase/migrations/001_init.sql`)
**Tabel `kos`**
| Kolom | Tipe | Aturan |
|---|---|---|
| `id` | uuid PK | default `gen_random_uuid()` |
| `owner_id` | uuid FK → `auth.users(id)` ON DELETE CASCADE | default `auth.uid()`, wajib |
| `nama` | text | wajib, tidak kosong |
| `area` | text | wajib, tidak kosong |
| `harga` | integer | wajib, > 0 (Rupiah/bulan) |
| `kamar_kosong` | integer | wajib, ≥ 0 |
| `kontak` | text | wajib, tidak kosong |
| `deskripsi` | text | opsional |
| `fasilitas` | text[] | default `{}`; hanya WiFi, AC, Kamar Mandi Dalam, Parkir |
| `created_at` | timestamptz | default `now()` |

Relasi: 1 pemilik (`auth.users`) : N kos. Simpan/hapus = 1 baris, atomik (tidak ada data setengah jadi). Email hanya di `auth.users`, tidak terbaca publik.

**Aturan akses (RLS aktif)**
| Aksi | Pencari (anon) | Pemilik login |
|---|---|---|
| Lihat (SELECT) | Boleh semua | Boleh semua |
| Tambah (INSERT) | Ditolak | Hanya dengan `owner_id = auth.uid()` |
| Ubah (UPDATE) | Ditolak | Hanya baris miliknya |
| Hapus (DELETE) | Ditolak | Hanya baris miliknya |

## 4. Konfigurasi
URL & anon key **tidak ditulis di kode/repo**; dibaca lewat `String.fromEnvironment`:
```
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=<anon key>
```
Hanya anon key; `service_role` tidak pernah dipakai. Nilai disimpan di luar repo (mis. `env.json` yang di-`.gitignore`, dipakai via `--dart-define-from-file=env.json`).

## 5. Rilis
1. `flutter build apk --release --dart-define-from-file=env.json` → `build/app/outputs/flutter-apk/app-release.apk`.
2. Beri tag versi (mis. `v1.0.0`), push tag.
3. GitHub Release: buat release dari tag, unggah APK sebagai aset, tulis catatan rilis.

Keystore & `key.properties` tidak di-commit.

## 6. Package
| Package | Alasan | Story |
|---|---|---|
| `supabase_flutter` | Klien DB + Auth + penyimpanan sesi otomatis | US01–US09 |
| `provider` | State management (sesuai AGENTS.md) | US01–US09 |

Tidak ada package lain (navigasi pakai `Navigator` bawaan, validasi pakai `Form` bawaan). Package tambahan perlu persetujuan pemilik proyek.

