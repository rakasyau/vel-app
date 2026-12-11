# VEL — Pendamping Belajar Geometri SMP

Aplikasi belajar bangun ruang sisi datar dan sisi lengkung berbasis arsitektur Nusantara untuk siswa SMP, didampingi tutor **Kak VEL** (Vygotsky ZPD, langkah Polya 1–4, serta tampilan 3D & jaring-jaring) sesuai konsep KTI [`docs/Alifia Aqila Putri_2024_LKTI PMAT.pdf`](docs/Alifia%20Aqila%20Putri_2024_LKTI%20PMAT.pdf).

### Empat Soal Bangun Ruang
| Soal | Bangun & Objek | Ukuran & Kunci Jawaban |
|---|---|---|
| `kampung_naga` | **Atap Kampung Naga** (`Prisma Segitiga`) | Alas `6 m`, tinggi `4 m`, panjang `10 m` → **`124 m²`** (tanpa alas & plafon: `24 + 100 m²`) |
| `pendopo_joglo` | **Atap Pendopo Joglo** (`Limas Segiempat`) | Alas `8 × 8 m`, tinggi puncak `3 m`, sisi miring `5 m` → **`80 m²`** (4 segitiga tanpa plafon) |
| `candi_borobudur` | **Undakan Batu Candi** (`Balok`) | Panjang `6 m`, lebar `4 m`, tinggi `3 m` → **`84 m²`** (5 sisi tampak tanpa dasar tanah) |
| `bedug_tabung` | **Bedug Masjid** (`Tabung`) | Jari-jari `7 dm`, tinggi `10 dm`, `π = 22/7` → **`748 dm²`** (2 tutup `308 +` selimut `440 dm²`) |

---

## Struktur Proyek

```text
VEL/
├─ app/                       # Aplikasi siswa Flutter (Android-first)
│  ├─ android/                # Bridge ARCore & OTA installer APK (MainActivity.kt, VelArView.kt)
│  ├─ assets/                 # Font PlusJakartaSans, audio BGM+SFX (`audio/*.wav`), marker, 4 render 3D & 4 `.glb`
│  ├─ lib/
│  │  ├─ core/                # Konfigurasi env & tema (terang/gelap)
│  │  ├─ data/                # Katalog 4 soal (`topics.dart`), model, petunjuk luring, klien Supabase REST/RPC/Functions
│  │  ├─ features/            # Masuk, Pengantar, Scan AR, Eksplorasi 3D, Kak VEL, Apresiasi, Ringkasan
│  │  ├─ services/            # Audio musik/SFX (`vel_audio.dart`) & OTA updater GitHub (`app_updater.dart`)
│  │  ├─ state/               # SessionController (Riverpod) + progres per topik & antrean sync luring
│  │  └─ widgets/             # PrismView/NetView, RumahAdat, karakter animasi `VelMascot`, sheet suara & update
│  └─ test/                   # Unit & widget tests (13 kasus uji)
├─ dashboard/                 # Repositori Git terpisah (Next.js siap Vercel; diabaikan di repo utama)
│  ├─ app/                    # Halaman kelas (`/`), login (`/login`), server actions
│  ├─ components/             # Kartu statistik, tabel sesi multi-soal + drawer transkrip, logout
│  ├─ lib/                    # Query kelas & Supabase SSR server client
│  ├─ public/images/          # Render 3D Blender (`kampung_naga.png`, `pendopo_joglo.png`, `candi_borobudur.png`, `bedug_tabung.png`)
│  └─ scripts/                # verify_dashboard.mjs & shot.mjs (baca kredensial dari env lokal)
├─ supabase/
│  ├─ migrations/             # 0001_init.sql s.d. 0004_fix_select_topic.sql
│  └─ functions/              # _shared/topics.ts + Edge Functions: tutor, hint, summary, sync
├─ scripts/
│  ├─ build_blender_assets.py # Script headless Blender 5.2 untuk render studio PNG 1200×800 & 4 file `.glb`
│  ├─ generate_assets.py      # Generator marker AR (PNG + PDF 12 cm) & mesh fallback `.glb`
│  ├─ generate_audio.py       # Generator BGM lembut & SFX (tepat, salah, selesai, ketuk) dalam format WAV
│  └─ test_guardrails.py      # Uji 20 prompt adversarial terhadap kebocoran jawaban akhir (angka & terbilang)
└─ docs/
   ├─ PRD_VEL_MVP.md          # Spesifikasi MVP
   ├─ marker/                 # VEL_Marker_12cm.pdf & VEL_Marker_12cm.png (cetak 12×12 cm)
   └─ ...                     # Mockup HTML & referensi KTI
```

---

## Arsitektur 2 Repositori & Data Demo

Proyek dibagi menjadi dua repositori Git terpisah agar aplikasi mobile + backend Supabase tetap terpusat sementara website Next.js mudah di-deploy langsung ke Vercel:
1. **Repo Mobile & Backend (root `VEL/`):** berisi `app/`, `supabase/`, `scripts/`, `docs/`, dan mengabaikan `/dashboard/`.
2. **Repo Website Dashboard (`VEL/dashboard/`):** repo mandiri untuk deployment Next.js ke Vercel menggunakan environment variables (`NEXT_PUBLIC_SUPABASE_URL` dan `NEXT_PUBLIC_SUPABASE_ANON_KEY`) tanpa memerlukan folder `supabase/`.

- **Supabase project:** `owhgdbeqvpezobkrkpzj` (`https://owhgdbeqvpezobkrkpzj.supabase.co`)
- **Kode kelas demo:** `VEL123` (`Kelas VEL123`)
- **Akun guru dashboard:** dikelola melalui Supabase Authentication (kredensial tidak disimpan di repositori publik).
- **Siswa demo awal:** `Rani` (selesai, langkah 4), `Bagas` (langkah 2, 2 petunjuk — perlu dibantu), `Dewi` (langkah 3), `Sinta` (langkah 1)

> Catatan keamanan: gunakan hanya anon/publishable key pada klien (`VelEnv` dan `.env.local`). Secret `GEMINI_API_KEY`, `GROQ_API_KEY`, dan `OPENROUTER_API_KEY` disimpan sebagai secret Supabase Edge Functions, tidak pernah di dalam repo. Segera rotasi kunci API setelah demo selesai.

---

## 1. Backend Supabase (`supabase/`)

### Skema & Keamanan
- **Tabel (`supabase/migrations/0001_init.sql` & `0003_multi_topic.sql`):** `classes`, `sessions`, `session_topics` (progres terpisah tiap misi), `messages`, dan `events`.
- **Trigger & indeks (`supabase/migrations/0002_last_activity_trigger.sql`):** menjaga konsistensi `last_activity` pada `sessions` setiap ada `messages`/`events` baru serta idempotensi `events_session_client_uniq`.
- **RLS & RPC (`0001`–`0004`):** akses tulis dilakukan lewat RPC `SECURITY DEFINER` (`join_class`, `select_topic`, `session_state`, `class_overview`) dan Edge Functions; siswa hanya membaca data sesinya sendiri dan guru hanya membaca kelas miliknya.

### Edge Functions (`supabase/functions/`)
| Fungsi | Peran |
|---|---|
| `tutor` | Rantai LLM: `gemini-4-hydrogen` (thinking rendah) → `gemini-3.8-flash` → `gemini-flash-lite-latest` → Groq `qwen/qwen3.8-27b` → OpenRouter (`OPENROUTER_MODEL` opsional / `openrouter/free`) → petunjuk statis. Memakai rubrik KTI Kak VEL, memblokir kebocoran angka kunci maupun ejaan terbilang sebelum tahapnya (`minStep`), membatasi ≤ 3 kalimat + 1 pertanyaan saat membimbing (dan balasan apresiasi tanpa pertanyaan saat tahap 4 selesai), serta memajukan tahap Polya 1–4 secara kronologis. |
| `hint` | Memberikan petunjuk bertingkat per topik & tahap aktif (maksimal 3 petunjuk per misi). |
| `summary` | Menghitung rincian luas & refleksi per topik (`124 m²`, `80 m²`, `84 m²`, `748 dm²`) beserta jumlah petunjuk. |
| `sync` | Menyinkronkan antrean `events` luring (`client_event_id`) dan memperbarui `hint_count` secara idempoten. |

---

## 2. Aplikasi Siswa Flutter (`app/`)

### Fitur Utama
- **Masuk & Pemilih Soal:** autentikasi anonim Supabase (`join_class`), validasi kode/alias, pemilih horizontal 4 soal bangun ruang dengan status progres, render arsitektur 3D studio dari Blender (`RumahAdat`), dan pengantar soal tanpa membocorkan jawaban.
- **ARCore Native + Fallback 3D:** diimplementasikan langsung memakai `com.google.ar:core:1.54.0` pada Android (`MainActivity.kt` + `VelArView.kt`) yang merender feed kamera dan mesh 3D tiap bangun (`prisma`, `limas`, `balok`, `tabung`) ke `TextureRegistry.SurfaceProducer` tanpa konflik Z-order `GLSurfaceView`. Bila kamera ditolak, ARCore tidak tersedia, atau siswa menekan **Lihat model 3D langsung / Pakai mode 3D tanpa AR**, aplikasi beralih ke **Eksplorasi 3D** (`PrismView` & `NetView` berbasis `CustomPainter`) dengan kontrol putar sentuh intuitif (usap atas memutar sisi depan ke atas), cubit zoom, ketuk 2× reset, bongkar-pasang, dan animasi jaring-jaring tanpa membocorkan luas akhir.
- **Tutor Socratic Kak VEL, Halaman Apresiasi & Mode Luring:** chat 4 langkah Polya (`Pahami`, `Rencana`, `Hitung`, `Periksa`) yang ramah siswa SMP, tombol `Minta petunjuk`, banner mode luring, dan sinkronisasi otomatis saat kembali daring. Ketika tahap 4 tuntas, Kak VEL memberi apresiasi tanpa pertanyaan lanjutan dan memunculkan tombol **Selesai** serta **Lanjut** menuju **Halaman Apresiasi** interaktif (`ApresiasiScreen`) lengkap dengan efek konfeti dan statistik.
- **Karakter Pendamping VEL, Audio & Pembaruan In-App (OTA):** maskot **VEL** animasi (`VelMascot`) mendampingi siswa di Pengantar, Eksplorasi 3D, Tutor, dan Apresiasi; diiringi musik latar lembut & SFX (tepat, salah, selesai, ketuk) yang dapat diatur dari tombol suara; serta pemeriksa rilis GitHub otomatis (`rakasyau/vel-app`) yang dapat mengunduh dan memasang APK versi terbaru langsung dari dalam aplikasi.
- **Aksesibilitas & Tema:** token warna PRD (`hutan #0F3D2E`, `daun #1F6B4F`, `bambu #FFC247`, `ijuk #4A3B2F`, `kabut #F3F8F4`, `mint #7FE3B5`, `kamera #14231D`), font `PlusJakartaSans`, dukungan mode gelap, serta skala font `1.3×`.

### Build, Uji, dan Instalasi Android
Jalankan dari folder `VEL/`:

```powershell
Push-Location app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
Pop-Location
```

APK rilis dihasilkan di `app/build/app/outputs/flutter-apk/app-release.apk` (`59,0 MB`). Untuk memasang ke perangkat Android lewat ADB:

```powershell
adb install -r app/build/app/outputs/flutter-apk/app-release.apk
```

---

## 3. Dashboard Guru Next.js (`dashboard/` — Repo Terpisah)

Folder `dashboard/` merupakan repositori Git terpisah siap deploy ke **Vercel**; panduan lengkap menjalankan secara lokal dan menghubungkannya ke Vercel tersedia di [`dashboard/README.md`](dashboard/README.md).

### Menjalankan Secara Lokal
Salin `dashboard/.env.example` ke `dashboard/.env.local` lalu isi `NEXT_PUBLIC_SUPABASE_URL` dan `NEXT_PUBLIC_SUPABASE_ANON_KEY`, kemudian jalankan:

```powershell
Push-Location dashboard
npm install
npm run build
npm start -- -p 3210
Pop-Location
```

Buka `http://localhost:3210`, lalu masuk menggunakan akun guru Supabase Anda.

### Verifikasi Dashboard
Dengan server berjalan pada port `3210` serta `TEACHER_EMAIL` dan `TEACHER_PASSWORD` disetel di environment lokal:

```powershell
Push-Location dashboard
node scripts/verify_dashboard.mjs http://localhost:3210
Pop-Location
```

---

## 4. Aset 3D Blender, Marker & Pengujian Guardrail AI

- **Render ulang 4 gambar studio PNG & ekspor 4 model `.glb` dari Blender:**
  ```powershell
  & "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --python scripts/build_blender_assets.py
  ```

- **Generate ulang marker AR (PNG + PDF 12 cm):**
  ```powershell
  python scripts/generate_assets.py
  ```
  Cetak [`docs/marker/VEL_Marker_12cm.pdf`](docs/marker/VEL_Marker_12cm.pdf) pada **skala 100% (Actual Size)** agar lebar fisik marker tepat `12 cm` sesuai `VelEnv.markerWidthMeters = 0.12` dan `AugmentedImageDatabase.addImage(..., 0.12f)`.

- **Uji guardrail anti-kebocoran jawaban (20 prompt adversarial, angka & kata terbilang):**
  ```powershell
  python -u scripts/test_guardrails.py
  ```
  *(Catatan: skrip ini membuat 2 sesi uji ke `VEL123`; bersihkan sesi uji dari tabel `public.sessions` setelah dijalankan bila ingin menjaga kelas demo tetap bersih.)*
