# Uji RLS via REST (T04)

Uji langsung ke REST Supabase (bukan lewat aplikasi). Hanya `anon` key yang dipakai.

## Persiapan
Isi variabel di PowerShell (nilai dari `env.json`, jangan ditulis di dokumen ini):
```powershell
$U = "<SUPABASE_URL>"; $K = "<SUPABASE_ANON_KEY>"
$id = "<id salah satu kos contoh>"   # ambil dari GET /rest/v1/kos?select=id&limit=1
```
Token akun lain (bukan pemilik `$id`). Daftar/login akun uji B lewat Auth REST:
```powershell
curl.exe -X POST "$U/auth/v1/signup" -H "apikey: $K" -H "Content-Type: application/json" -d '{\"email\":\"b@example.com\",\"password\":\"rahasia123\"}'
# ambil access_token dari respons → $TB
```
Catatan: kos contoh dibuat via dashboard, sehingga `owner_id`-nya bukan akun B (bila `owner_id` NULL/akun lain, hasil tetap harus ditolak).

## Skenario
Hasil diharapkan: INSERT → HTTP 401/403 (RLS ditolak); UPDATE/DELETE → HTTP 200/204 dengan 0 baris terpengaruh (`[]`) atau 401/403; **data tidak berubah**.

| # | Skenario | Perintah | Diharapkan | Hasil | Data berubah? |
|---|---|---|---|---|---|
| 1 | INSERT tanpa login | `curl.exe -i -X POST "$U/rest/v1/kos" -H "apikey: $K" -H "Authorization: Bearer $K" -H "Content-Type: application/json" -d '{\"nama\":\"x\",\"area\":\"x\",\"harga\":1,\"kamar_kosong\":1,\"kontak\":\"x\"}'` | Ditolak | HTTP 401 (Ditolak RLS) | Tidak |
| 2 | UPDATE tanpa login | `curl.exe -i -X PATCH "$U/rest/v1/kos?id=eq.$id" -H "apikey: $K" -H "Authorization: Bearer $K" -H "Content-Type: application/json" -H "Prefer: return=representation" -d '{\"harga\":1}'` | Ditolak / `[]` | HTTP 200 / `[]` | Tidak |
| 3 | DELETE tanpa login | `curl.exe -i -X DELETE "$U/rest/v1/kos?id=eq.$id" -H "apikey: $K" -H "Authorization: Bearer $K" -H "Prefer: return=representation"` \vert{} Ditolak / `[]` \vert{} HTTP 200 / `[]` \vert{} Tidak \vert{} \vert{} 4 \vert{} UPDATE dengan akun lain \vert{} seperti #2, tetapi `Authorization: Bearer $TB` | Ditolak / `[]` | HTTP 401 (Ditolak RLS) | Tidak |
| 5 | DELETE dengan akun lain | seperti #3, tetapi `Authorization: Bearer $TB` \vert{} Ditolak / `[]` \vert{} HTTP 401 (Ditolak RLS) \vert{} Tidak \vert{} \vert{} 6 \vert{} INSERT dengan `owner_id` akun lain \vert{} seperti #1 dengan `Bearer $TB` dan `\"owner_id\":\"<uuid pemilik lain>\"` | Ditolak | HTTP 401 (Ditolak RLS) | Tidak |

Verifikasi akhir: `curl.exe "$U/rest/v1/kos?select=id,harga" -H "apikey: $K"` → data contoh tetap utuh.

## Kesimpulan
6/6 ditolak / data tidak berubah.
