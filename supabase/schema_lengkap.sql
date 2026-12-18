-- =====================================================================
-- GluCare: skema database LENGKAP untuk project Supabase baru (kosong)
--
-- Urutan pakai di Supabase Dashboard -> SQL Editor:
--   1. Jalankan file ini (schema_lengkap.sql)
--   2. Jalankan fitur_baru.sql (log makanan, GlucoNet, input gula mandiri)
--
-- Skema ini disusun ulang dari kode Flutter (lib/). Kebijakan RLS sengaja
-- dibuat longgar: semua pengguna yang SUDAH LOGIN boleh baca/tulis tabel
-- inti, karena aplikasi menulis ke baris milik pengguna lain (pasien ->
-- notifikasi admin, nakes -> gula darah pasien, admin -> pembayaran, dll.).
-- Pengguna yang belum login (anon) tidak bisa mengakses apa pun.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Profil pengguna
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  role       text not null default 'patient'
             check (role in ('patient', 'medic', 'admin', 'family')),
  name       text not null default '',
  email      text unique,
  phone      text,
  address    text,
  photo_url  text,
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

create table if not exists public.patient_profiles (
  user_id       uuid primary key references public.profiles(id) on delete cascade,
  diabetes_type text,
  gender        text,
  birth_date    date
);

create table if not exists public.medic_profiles (
  user_id       uuid primary key references public.profiles(id) on delete cascade,
  profession    text,
  no_str        text,
  medic_status  text not null default 'pending'
                check (medic_status in ('pending', 'verified', 'rejected')),
  rating        numeric(3,1) not null default 0,
  patient_count integer not null default 0,
  join_date     timestamptz not null default now(),
  gender        text,
  birth_date    date
);

-- Saat user mendaftar (auth.signUp), buat baris profil otomatis dari metadata.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  meta  jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_role text := coalesce(nullif(meta->>'role', ''), 'patient');
begin
  if v_role not in ('patient', 'medic', 'admin', 'family') then
    v_role := 'patient';
  end if;
  -- pendaftaran dari aplikasi tidak boleh langsung jadi admin
  if v_role = 'admin' then
    v_role := 'patient';
  end if;

  insert into public.profiles (id, role, name, email, phone, address)
  values (
    new.id,
    v_role,
    coalesce(meta->>'name', ''),
    new.email,
    meta->>'phone',
    meta->>'address'
  )
  on conflict (id) do nothing;

  if v_role = 'medic' then
    insert into public.medic_profiles (user_id, profession, no_str)
    values (new.id, meta->>'profession', meta->>'no_str')
    on conflict (user_id) do nothing;
  elsif v_role = 'patient' then
    insert into public.patient_profiles (user_id, diabetes_type)
    values (new.id, meta->>'diabetes_type')
    on conflict (user_id) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Jadwal & konsultasi
-- ---------------------------------------------------------------------
create table if not exists public.medic_unavailable_dates (
  id               uuid primary key default gen_random_uuid(),
  medic_id         uuid not null references public.profiles(id) on delete cascade,
  unavailable_date date not null,
  unique (medic_id, unavailable_date)
);

create table if not exists public.appointments (
  id                uuid primary key default gen_random_uuid(),
  patient_id        uuid not null references public.profiles(id) on delete cascade,
  medic_id          uuid not null references public.profiles(id) on delete cascade,
  appointment_date  date,
  time_range        text,
  time_start        text,
  status            text not null default 'pending'
                    check (status in ('pending', 'approved', 'declined')),
  payment_status    text default 'unpaid',
  payment_method    text,
  bpjs_number       text,
  payment_proof_url text,
  chat_expires_at   timestamptz,
  created_at        timestamptz not null default now()
);
create index if not exists appointments_patient_idx on public.appointments (patient_id);
create index if not exists appointments_medic_idx on public.appointments (medic_id);

create table if not exists public.payment_verifications (
  id             uuid primary key default gen_random_uuid(),
  appointment_id uuid not null unique references public.appointments(id) on delete cascade,
  patient_id     uuid references public.profiles(id) on delete cascade,
  payment_method text,
  bpjs_number    text,
  proof_url      text,
  amount         numeric not null default 0,
  status         text not null default 'pending'
                 check (status in ('pending', 'approved', 'rejected')),
  admin_note     text,
  created_at     timestamptz not null default now()
);

create table if not exists public.ratings (
  id             uuid primary key default gen_random_uuid(),
  appointment_id uuid unique references public.appointments(id) on delete cascade,
  patient_id     uuid references public.profiles(id) on delete cascade,
  medic_id       uuid references public.profiles(id) on delete cascade,
  rating         integer not null check (rating between 1 and 5),
  review         text not null default '',
  created_at     timestamptz not null default now()
);

create table if not exists public.prescriptions (
  id                uuid primary key default gen_random_uuid(),
  medic_id          uuid references public.profiles(id) on delete cascade,
  patient_id        uuid references public.profiles(id) on delete set null,
  patient_name      text not null default '',
  patient_id_number text not null default '',
  usia              text not null default '',
  berat_badan       text not null default '',
  jenis_kelamin     text not null default '',
  diagnosis         text not null default '',
  alergi            text not null default '',
  nama_obat         text not null default '',
  dosis             text not null default '',
  frekuensi         text not null default '',
  aturan_pakai      text not null default '',
  catatan           text not null default '',
  created_at        timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Chat
-- ---------------------------------------------------------------------
create table if not exists public.chat_rooms (
  id         uuid primary key default gen_random_uuid(),
  user_a     uuid not null references public.profiles(id) on delete cascade,
  user_b     uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
create unique index if not exists chat_rooms_pair_idx
  on public.chat_rooms (least(user_a, user_b), greatest(user_a, user_b));

create table if not exists public.messages (
  id           uuid primary key default gen_random_uuid(),
  room_id      uuid not null references public.chat_rooms(id) on delete cascade,
  sender_id    uuid references public.profiles(id) on delete cascade,
  message_text text not null default '',
  read_status  boolean not null default false,
  sent_at      timestamptz not null default now()
);
create index if not exists messages_room_idx on public.messages (room_id, sent_at);

-- ---------------------------------------------------------------------
-- Kesehatan pasien
-- ---------------------------------------------------------------------
create table if not exists public.family_connections (
  id           uuid primary key default gen_random_uuid(),
  patient_id   uuid not null references public.profiles(id) on delete cascade,
  family_id    uuid not null references public.profiles(id) on delete cascade,
  relationship text,
  status       text not null default 'pending'
               check (status in ('pending', 'accepted', 'rejected')),
  created_at   timestamptz not null default now(),
  unique (patient_id, family_id)
);

create table if not exists public.glucose_records (
  id               uuid primary key default gen_random_uuid(),
  patient_id       uuid not null references public.profiles(id) on delete cascade,
  glucose_level    numeric not null,
  condition_status text,
  notes            text,
  recorded_by      uuid references public.profiles(id) on delete set null,
  check_time       timestamptz not null default now(),
  created_at       timestamptz not null default now()
);
create index if not exists glucose_records_patient_idx
  on public.glucose_records (patient_id, check_time desc);

create table if not exists public.medication_reminders (
  id              uuid primary key default gen_random_uuid(),
  patient_id      uuid not null references public.profiles(id) on delete cascade,
  medication_name text,
  dosage          text,
  frequency       text,
  times           text[] not null default '{}',
  is_active       boolean not null default true,
  created_at      timestamptz not null default now()
);

-- kolom "time" sengaja text "HH:mm" (bukan tipe time), sesuai kode aplikasi
create table if not exists public.medicine_reminders (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles(id) on delete cascade,
  medicine_name text,
  dose          text,
  time          text,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Notifikasi, artikel, preferensi
-- ---------------------------------------------------------------------
create table if not exists public.notifications (
  id          uuid primary key default gen_random_uuid(),
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  sender_id   uuid references public.profiles(id) on delete set null,
  title       text,
  message     text,
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);
create index if not exists notifications_receiver_idx
  on public.notifications (receiver_id, created_at desc);

create table if not exists public.articles (
  id           uuid primary key default gen_random_uuid(),
  title        text not null,
  description  text,
  content      text,
  category     text,
  is_published boolean not null default false,
  created_by   uuid references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now()
);

create table if not exists public.user_preferences (
  user_id           uuid primary key references public.profiles(id) on delete cascade,
  notifications_on  boolean not null default true
);

-- ---------------------------------------------------------------------
-- RLS: hanya pengguna yang sudah login
-- ---------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles', 'patient_profiles', 'medic_profiles', 'medic_unavailable_dates',
    'appointments', 'payment_verifications', 'ratings', 'prescriptions',
    'chat_rooms', 'messages', 'family_connections', 'glucose_records',
    'medication_reminders', 'medicine_reminders', 'notifications',
    'articles', 'user_preferences'
  ]
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "login_akses_penuh" on public.%I', t);
    execute format(
      'create policy "login_akses_penuh" on public.%I for all to authenticated using (true) with check (true)',
      t
    );
  end loop;
end $$;

-- Pastikan tabel bisa diakses lewat Data API (RLS tetap membatasi aksesnya).
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated;

-- Pengguna tidak boleh mengubah role-nya sendiri jadi admin dari aplikasi.
create or replace function public.cegah_ubah_role()
returns trigger
language plpgsql
as $$
begin
  if new.role is distinct from old.role
     and auth.uid() is not null
     and not exists (select 1 from public.profiles where id = auth.uid() and role = 'admin') then
    raise exception 'Hanya admin yang boleh mengubah role pengguna';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_cegah_ubah_role on public.profiles;
create trigger profiles_cegah_ubah_role
  before update on public.profiles
  for each row execute function public.cegah_ubah_role();

-- ---------------------------------------------------------------------
-- Hapus akun (dipanggil dari Pengaturan Akun)
-- ---------------------------------------------------------------------
create or replace function public.delete_user_account(user_id uuid)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if delete_user_account.user_id is distinct from auth.uid() then
    raise exception 'Tidak boleh menghapus akun orang lain';
  end if;
  delete from auth.users where id = delete_user_account.user_id;
end;
$$;

revoke all on function public.delete_user_account(uuid) from public, anon;
grant execute on function public.delete_user_account(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Realtime untuk chat & notifikasi
-- ---------------------------------------------------------------------
do $$
begin
  begin
    alter publication supabase_realtime add table public.messages;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.notifications;
  exception when duplicate_object then null;
  end;
end $$;

-- ---------------------------------------------------------------------
-- Storage: foto profil & bukti pembayaran (public URL)
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('payment_proofs', 'payment_proofs', true)
on conflict (id) do update set public = true;

drop policy if exists "glucosee_storage_baca" on storage.objects;
create policy "glucosee_storage_baca" on storage.objects
  for select using (bucket_id in ('avatars', 'payment_proofs'));

drop policy if exists "glucosee_storage_upload" on storage.objects;
create policy "glucosee_storage_upload" on storage.objects
  for insert to authenticated with check (bucket_id in ('avatars', 'payment_proofs'));

drop policy if exists "glucosee_storage_ubah" on storage.objects;
create policy "glucosee_storage_ubah" on storage.objects
  for update to authenticated using (bucket_id in ('avatars', 'payment_proofs'));
