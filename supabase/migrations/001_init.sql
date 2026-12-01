-- 001_init.sql — tabel kos + RLS (KosFinder v1)

create table public.kos (
  id           uuid primary key default gen_random_uuid(),
  owner_id     uuid not null default auth.uid()
                 references auth.users (id) on delete cascade,
  nama         text not null check (length(btrim(nama)) > 0),
  area         text not null check (length(btrim(area)) > 0),
  harga        integer not null check (harga > 0),
  kamar_kosong integer not null check (kamar_kosong >= 0),
  kontak       text not null check (length(btrim(kontak)) > 0),
  deskripsi    text,
  fasilitas    text[] not null default '{}'
                 check (fasilitas <@ array['WiFi','AC','Kamar Mandi Dalam','Parkir']),
  created_at   timestamptz not null default now()
);

create index kos_owner_id_idx on public.kos (owner_id);

alter table public.kos enable row level security;

-- Semua orang (tanpa login maupun login) boleh melihat.
create policy "kos_select_publik" on public.kos
  for select to anon, authenticated
  using (true);

-- Hanya pemilik login yang boleh menambah atas namanya sendiri.
create policy "kos_insert_pemilik" on public.kos
  for insert to authenticated
  with check (owner_id = auth.uid());

-- Hanya pemilik baris yang boleh mengubah (dan tidak boleh memindahkan kepemilikan).
create policy "kos_update_pemilik" on public.kos
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

-- Hanya pemilik baris yang boleh menghapus.
create policy "kos_delete_pemilik" on public.kos
  for delete to authenticated
  using (owner_id = auth.uid());

