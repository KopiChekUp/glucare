<p align="center">
  <img src="assets/logo.png" alt="GluCare" width="200">
</p>

<h1 align="center">GluCare</h1>
<p align="center"><b>Smart Monitoring for Better Living</b></p>

GluCare adalah aplikasi mobile (Flutter + Supabase) untuk membantu penderita diabetes memantau kadar gula darah, mencatat makanan, berkonsultasi dengan tenaga kesehatan, dan tetap terhubung dengan keluarga.

## Fitur

### Pasien
- **Catat gula darah mandiri**: input kadar gula, jenis pengukuran (puasa, sebelum/sesudah makan, sewaktu, sebelum tidur), dan status otomatis (rendah < 70, normal, tinggi > 140 mg/dL).
- **Grafik riwayat gula darah** 7/30 hari, dengan rentang target 70–140 dan penanda waktu makan.
- **Log makanan & estimasi karbohidrat**: pilih dari ±50 makanan Indonesia, atau tulis bebas lalu diperkirakan oleh AiGlo.
- **Laporan PDF** riwayat gula darah dan makanan, siap dibagikan ke dokter.
- **AiGlo**: asisten chat AI seputar diabetes (Groq, model Llama 3.3 70B).
- **GlucoNet**: forum komunitas dan grup diskusi (posting, komentar, like).
- Janji temu dengan nakes, pembayaran, chat, resep, pengingat obat, dan artikel edukasi.
- **Keluarga**: hubungkan akun keluarga; mereka otomatis dapat notifikasi saat gula darah tinggi/rendah.

### Tenaga kesehatan (nakes)
- Kelola janji temu, chat dengan pasien, input gula darah pasien, dan tulis resep.

### Admin
- Verifikasi akun nakes dan pembayaran, kelola pengguna, dan kelola artikel.

## Teknologi

| Bagian | Yang dipakai |
|---|---|
| Aplikasi | Flutter (Dart ≥ 3.0) |
| Backend | Supabase (Auth, Postgres + RLS, Storage, Realtime) |
| AI | Groq API (`llama-3.3-70b-versatile`) lewat Supabase Edge Function |
| Grafik | fl_chart |
| PDF | pdf + printing |
| Tes | bdd_widget_test (Gherkin) |

## Setup

### 1. Kebutuhan
- Flutter SDK (stable terbaru)
- Android Studio + emulator, atau HP Android dengan USB debugging
- Akun [Supabase](https://supabase.com) dan [Groq](https://console.groq.com)

### 2. Ambil dependency
```bash
flutter pub get
```

### 3. Siapkan database Supabase
1. Buat project baru di Supabase.
2. Buka **SQL Editor**, lalu jalankan isi file berikut secara berurutan:
   - `supabase/schema_lengkap.sql` (tabel inti, RLS, trigger, storage bucket, realtime)
   - `supabase/fitur_baru.sql` (log makanan dan GlucoNet)
3. Di **Authentication → Sign In / Providers**, matikan **Confirm email** supaya pengguna bisa langsung login setelah daftar.
4. Salin **Project URL** dan **publishable key** (Project Settings → API Keys), lalu isi di `lib/services/supabase_config.dart`.

> Jangan pernah menaruh **secret key** Supabase di aplikasi. Cukup publishable key.

### 4. Aktifkan AiGlo (Edge Function Groq)
API key Groq **tidak** disimpan di aplikasi. Aplikasi memanggil Supabase Edge Function `groq-chat`, lalu function itu yang memanggil Groq dengan key yang disimpan sebagai secret di server. Function hanya melayani user yang sudah login.

1. Di Supabase, buka **Edge Functions → Deploy a new function → Via Editor**, beri nama `groq-chat`, lalu tempel isi `supabase/functions/groq-chat/index.ts` dan deploy.
   (Atau pakai CLI: `npx supabase functions deploy groq-chat --project-ref <ref>`.)
2. Di pengaturan function, matikan **Verify JWT with legacy secret** (login sudah dicek di kode function).
3. Buka **Edge Functions → Secrets**, tambahkan `GROQ_API_KEY` dengan API key dari [console.groq.com](https://console.groq.com/keys).

### 5. Jalankan aplikasi
```bash
flutter emulators --launch <nama_emulator>
flutter run
```
Saat aplikasi berjalan: `r` untuk hot reload, `R` untuk restart, `q` untuk berhenti.

### 6. Membuat akun admin
Daftar akun biasa lewat aplikasi, lalu jalankan di SQL Editor Supabase:
```sql
update public.profiles set role = 'admin' where email = 'email@contoh.com';
```

## Testing (BDD)

Skenario ditulis dalam Gherkin (bahasa Indonesia) di `test/features/*.feature`, dengan step di `test/features/step/`.

```bash
# generate ulang file *_test.dart setelah mengubah .feature
dart run build_runner build

# jalankan semua skenario
flutter test test/features
```

Cakupan skenario: status gula darah, input gula mandiri, log makanan & estimasi karbo, laporan PDF, dan format waktu GlucoNet.

## Struktur folder

```
lib/
├── main.dart
├── models/
├── screens/
│   ├── admin/      # halaman admin
│   ├── auth/       # splash, sign in, sign up
│   ├── medic/      # halaman nakes
│   └── patient/    # halaman pasien
├── services/       # akses Supabase, AI, PDF, notifikasi
├── theme/
└── widgets/
supabase/           # skrip SQL database
test/features/      # tes BDD
```
