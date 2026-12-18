-- =====================================================================
-- GluCare: skema untuk fitur baru
--   1. Input gula darah mandiri oleh pasien
--   2. Log makanan + estimasi karbohidrat
--   3. GlucoNet (forum & grup komunitas)
--
-- Cara pakai: buka Supabase Dashboard -> SQL Editor -> tempel seluruh
-- isi file ini -> Run. Aman dijalankan lebih dari sekali.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Pasien boleh mencatat gula darahnya sendiri
--    (sebelumnya hanya nakes yang bisa insert ke glucose_records)
--    Policy ini hanya berpengaruh kalau RLS di glucose_records aktif.
-- ---------------------------------------------------------------------
drop policy if exists "pasien_insert_glukosa_sendiri" on public.glucose_records;
create policy "pasien_insert_glukosa_sendiri"
  on public.glucose_records
  for insert
  to authenticated
  with check (patient_id = auth.uid() and recorded_by = auth.uid());


-- ---------------------------------------------------------------------
-- 2. Log makanan
-- ---------------------------------------------------------------------
create table if not exists public.food_logs (
  id          uuid primary key default gen_random_uuid(),
  patient_id  uuid not null references public.profiles(id) on delete cascade,
  food_name   text not null,
  portion     text,
  carbs_g     numeric(6,1) not null default 0 check (carbs_g >= 0),
  meal_type   text not null default 'lainnya'
              check (meal_type in ('sarapan', 'makan_siang', 'makan_malam', 'camilan', 'lainnya')),
  carb_source text not null default 'manual'
              check (carb_source in ('database', 'ai', 'manual')),
  notes       text,
  eaten_at    timestamptz not null default now(),
  created_at  timestamptz not null default now()
);

create index if not exists food_logs_patient_eaten_idx
  on public.food_logs (patient_id, eaten_at desc);

alter table public.food_logs enable row level security;

drop policy if exists "food_logs_pemilik_kelola" on public.food_logs;
create policy "food_logs_pemilik_kelola"
  on public.food_logs
  for all
  to authenticated
  using (patient_id = auth.uid())
  with check (patient_id = auth.uid());

-- keluarga yang sudah diterima boleh melihat log makanan pasien
drop policy if exists "food_logs_keluarga_lihat" on public.food_logs;
create policy "food_logs_keluarga_lihat"
  on public.food_logs
  for select
  to authenticated
  using (
    exists (
      select 1 from public.family_connections fc
      where fc.patient_id = food_logs.patient_id
        and fc.family_id = auth.uid()
        and fc.status = 'accepted'
    )
  );


-- ---------------------------------------------------------------------
-- 3. GlucoNet
-- ---------------------------------------------------------------------
create table if not exists public.gluconet_groups (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  description text,
  icon        text not null default 'group',
  created_by  uuid references public.profiles(id) on delete set null,
  created_at  timestamptz not null default now()
);

create table if not exists public.gluconet_group_members (
  group_id  uuid not null references public.gluconet_groups(id) on delete cascade,
  user_id   uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.gluconet_posts (
  id         uuid primary key default gen_random_uuid(),
  author_id  uuid not null references public.profiles(id) on delete cascade,
  group_id   uuid references public.gluconet_groups(id) on delete cascade,
  content    text not null check (char_length(content) between 1 and 2000),
  created_at timestamptz not null default now()
);

create index if not exists gluconet_posts_created_idx
  on public.gluconet_posts (created_at desc);
create index if not exists gluconet_posts_group_idx
  on public.gluconet_posts (group_id, created_at desc);

create table if not exists public.gluconet_comments (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references public.gluconet_posts(id) on delete cascade,
  author_id  uuid not null references public.profiles(id) on delete cascade,
  content    text not null check (char_length(content) between 1 and 1000),
  created_at timestamptz not null default now()
);

create index if not exists gluconet_comments_post_idx
  on public.gluconet_comments (post_id, created_at);

create table if not exists public.gluconet_likes (
  post_id    uuid not null references public.gluconet_posts(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

alter table public.gluconet_groups        enable row level security;
alter table public.gluconet_group_members enable row level security;
alter table public.gluconet_posts         enable row level security;
alter table public.gluconet_comments      enable row level security;
alter table public.gluconet_likes         enable row level security;

-- semua pengguna yang login boleh membaca isi komunitas
drop policy if exists "gluconet_groups_baca" on public.gluconet_groups;
create policy "gluconet_groups_baca" on public.gluconet_groups
  for select to authenticated using (true);

drop policy if exists "gluconet_members_baca" on public.gluconet_group_members;
create policy "gluconet_members_baca" on public.gluconet_group_members
  for select to authenticated using (true);

drop policy if exists "gluconet_posts_baca" on public.gluconet_posts;
create policy "gluconet_posts_baca" on public.gluconet_posts
  for select to authenticated using (true);

drop policy if exists "gluconet_comments_baca" on public.gluconet_comments;
create policy "gluconet_comments_baca" on public.gluconet_comments
  for select to authenticated using (true);

drop policy if exists "gluconet_likes_baca" on public.gluconet_likes;
create policy "gluconet_likes_baca" on public.gluconet_likes
  for select to authenticated using (true);

-- gabung / keluar grup: hanya untuk diri sendiri
drop policy if exists "gluconet_members_gabung" on public.gluconet_group_members;
create policy "gluconet_members_gabung" on public.gluconet_group_members
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "gluconet_members_keluar" on public.gluconet_group_members;
create policy "gluconet_members_keluar" on public.gluconet_group_members
  for delete to authenticated using (user_id = auth.uid());

-- posting: atas nama sendiri; posting di grup hanya kalau sudah jadi anggota
drop policy if exists "gluconet_posts_tulis" on public.gluconet_posts;
create policy "gluconet_posts_tulis" on public.gluconet_posts
  for insert to authenticated
  with check (
    author_id = auth.uid()
    and (
      group_id is null
      or exists (
        select 1 from public.gluconet_group_members m
        where m.group_id = gluconet_posts.group_id and m.user_id = auth.uid()
      )
    )
  );

drop policy if exists "gluconet_posts_hapus" on public.gluconet_posts;
create policy "gluconet_posts_hapus" on public.gluconet_posts
  for delete to authenticated using (author_id = auth.uid());

drop policy if exists "gluconet_comments_tulis" on public.gluconet_comments;
create policy "gluconet_comments_tulis" on public.gluconet_comments
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "gluconet_comments_hapus" on public.gluconet_comments;
create policy "gluconet_comments_hapus" on public.gluconet_comments
  for delete to authenticated using (author_id = auth.uid());

drop policy if exists "gluconet_likes_tulis" on public.gluconet_likes;
create policy "gluconet_likes_tulis" on public.gluconet_likes
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "gluconet_likes_hapus" on public.gluconet_likes;
create policy "gluconet_likes_hapus" on public.gluconet_likes
  for delete to authenticated using (user_id = auth.uid());

-- grup bawaan
insert into public.gluconet_groups (name, description, icon) values
  ('Diabetes Tipe 2 Support', 'Berbagi pengalaman dan saling menyemangati sesama penyandang diabetes tipe 2.', 'group'),
  ('Diet Sehat Diabetes', 'Resep, menu harian, dan tips mengatur porsi karbohidrat.', 'restaurant'),
  ('Olahraga untuk Diabetesi', 'Ide olahraga ringan dan cerita rutinitas aktif sehari-hari.', 'fitness')
on conflict (name) do nothing;
