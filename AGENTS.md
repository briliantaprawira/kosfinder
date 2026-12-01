# AGENTS.md — Aturan Kerja Agen AI

## Konteks Proyek
KosFinder: aplikasi Flutter untuk mencari kos. Dokumen acuan (baca sebelum bekerja):
- [docs/PRD.md](docs/PRD.md) — kebutuhan produk
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — arsitektur
- [docs/TASKS.md](docs/TASKS.md) — daftar task & ID

## Cara Kerja
- Satu task per permintaan.
- Jangan mengubah file di luar cakupan task.
- Perubahan besar: buat rencana dulu dan minta persetujuan.
- Pilih solusi paling sederhana.
- Jangan menambah package tanpa persetujuan pemilik proyek.

## Teknologi
Flutter, Provider (state management), Supabase (backend).

## Keamanan
- Tidak ada key/password di kode (gunakan konfigurasi di luar repo; jangan commit secret).
- Key `service_role` tidak pernah dipakai di aplikasi (hanya `anon` key).
- Hak akses ditegakkan dengan Row Level Security (RLS) di Supabase, bukan hanya di sisi klien.

## Git
- Satu task satu commit.
- Pesan commit menyebut ID task, mis. `T-03: tambah halaman daftar kos`.

## Definition of Done
- `flutter analyze` bersih.
- `flutter test` lulus.
- Aplikasi dijalankan di device/emulator.
- Laporkan apa yang belum diuji.

## Halaman About
Tampilkan identitas pengembang di halaman About:
`<NIM> - Kadek Brilianta Prawira Arta`
(ganti `<NIM>` dengan NIM asli; tanyakan jika belum diketahui).

