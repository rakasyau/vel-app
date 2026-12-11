# PRD: VEL (Virtual Ethnomathematics Laboratory), MVP

Versi 2.0 · 10 Desember 2026
Sumber konsep: KTI Alifia Aqila Putri (UIN Sunan Kalijaga, 2026)
Mockup: https://claude.ai/artifact/ECAhgyCFXwn4ynqRLsH4rG (privat sampai dibagikan; AI agent memakai spesifikasi di bagian 8)

## 1. Ringkasan
Aplikasi belajar geometri yang menampilkan atap rumah adat Kampung Naga dalam AR dan membimbing siswa dengan tutor AI Sokratik. Guru memantau lewat dashboard web.

**Masalah:** geometri ruang sulit dibayangkan dari gambar 2D, dan AI umum cenderung langsung memberi jawaban.

**Tujuan MVP:** satu alur utuh berjalan, yaitu scan → eksplorasi → tutor → ringkasan → terlihat guru.

## 2. Pengguna
| Peran | Platform | Kebutuhan |
|---|---|---|
| Siswa SMP/SMA | Android (ARCore) | Melihat bangun ruang dan dibimbing saat buntu |
| Guru matematika | Web | Tahu siapa yang tersendat dan di langkah mana |

**User story**
- Sebagai siswa, saya ingin membuka jaring-jaring atap agar tahu bidang yang dihitung.
- Sebagai siswa, saya ingin meminta petunjuk tanpa langsung diberi jawaban.
- Sebagai guru, saya ingin membaca transkrip siswa yang tersendat.

## 3. Ruang Lingkup
**Masuk:** 1 objek, 1 soal, AR marker, cadangan tanpa AR, putar/zoom, jaring-jaring, tutor 4 langkah Polya, petunjuk luring, dashboard.

**Di luar:** iOS, AI luring (SLM), pengenalan bangunan asli, penempatan objek tanpa marker di meja, objek lain, slicing, kubus satuan, mode kelompok, mini games.

## 4. Soal dan Kunci
Atap prisma segitiga sama kaki: alas 6 m, tinggi 4 m, panjang 10 m. Hitung luas atap tanpa bidang alas (plafon).

Kunci (hanya di server): sisi miring √(3² + 4²) = 5 m; dua segitiga 24 m²; dua persegi panjang 100 m²; total **124 m²**.

## 5. AR dan Marker
- Objek 3D hanya muncul saat kamera mengenali gambar marker yang terdaftar (dicetak di LKPD).
- Marker: detail, kontras, tidak berpola berulang, terbaca saat dicetak hitam-putih, lebar cetak sekitar 12 cm.
- Jika 15 detik tidak terbaca atau izin kamera ditolak, tampilkan tombol **Lihat tanpa AR** (model 3D di layar biasa).
- Jika marker hilang dari kamera, tampilkan pesan "Arahkan lagi ke gambar".

## 6. Kebutuhan Fungsional
| ID | Fitur | Kriteria diterima |
|---|---|---|
| F1 | Masuk kelas | Kode valid membuat sesi anonim; kode salah memunculkan pesan jelas |
| F2 | AR marker | Objek stabil di atas marker, berjalan tanpa internet |
| F3 | Tanpa AR | Semua interaksi 3D tetap tersedia |
| F4 | Manipulasi | Putar, cubit untuk zoom, buka/tutup jaring-jaring |
| F5 | Tutor Polya | Naik tahap hanya jika syarat terpenuhi |
| F6 | Beri petunjuk | Petunjuk bertingkat; jumlahnya tercatat |
| F7 | Anti jawaban instan | Permintaan jawaban dibalas pertanyaan pemandu |
| F8 | Mode luring | Petunjuk siap pakai; data disinkronkan saat daring |
| F9 | Ringkasan | Hasil, rincian, jumlah petunjuk, pertanyaan refleksi |
| F10 | Dashboard | Statistik kelas, tahap, petunjuk, transkrip |

## 7. Tutor AI
| Tahap | Syarat lanjut (diperiksa kode) | Contoh petunjuk |
|---|---|---|
| 1 Pahami | Menyebut bentuk prisma segitiga | "Perhatikan sisi depannya. Bangun apa itu?" |
| 2 Rencana | Menyebut 2 segitiga dan 2 persegi panjang | "Bidang mana yang kena ijuk?" |
| 3 Hitung | Sisi miring 5, lalu total 124 | "Garis tinggi membagi segitiga menjadi apa?" |
| 4 Periksa | Menjelaskan mengapa alas tidak dihitung | "Apakah plafon perlu ijuk?" |

- Kunci jawaban tidak dikirim ke LLM.
- Balasan yang memuat angka kunci yang belum disebut siswa diganti petunjuk cadangan.
- Maksimal 3 kalimat dan 1 pertanyaan per balasan, 30 pesan per sesi.

```
Kamu tutor matematika SMP/SMA berbahasa Indonesia yang ramah.
Tahap: {tahap}. Tujuan: {tujuan}.
Jangan memberi hasil hitungan atau jawaban akhir.
Beri maksimal 1 petunjuk dan 1 pertanyaan, paling banyak 3 kalimat.
Jika topik melenceng, arahkan kembali ke atap.
```

## 8. Desain UI/UX

### 8.1 Prinsip
Objek 3D jadi pusat perhatian, satu aksi utama per layar, bahasa menyemangati, nuansa Kampung Naga.

### 8.2 Token
| Token | Nilai | Pemakaian |
|---|---|---|
| hutan | #0F3D2E | Latar utama, teks |
| daun | #1F6B4F | Gelembung siswa, tautan |
| bambu | #FFC247 | Tombol utama, langkah aktif |
| ijuk | #4A3B2F | Atap pada ilustrasi |
| kabut | #F3F8F4 | Latar terang, kartu |
| mint | #7FE3B5 | Bidang hologram |
| garis | #7C9486 | Tepi input |
| kamera | #14231D | Latar layar scan |

- Font: Plus Jakarta Sans (400, 600, 800). Judul 22–30, isi 15, label kecil 12.
- Tombol utama: tinggi 56, radius 28, bayangan bawah 5.
- Panel bawah: radius atas 32, padding 24. Kartu: radius 16–24.
- Target sentuh minimal 44.

### 8.3 Layar
| Layar | Isi | Aksi utama |
|---|---|---|
| Masuk | Ilustrasi rumah, kode kelas, nama samaran | Masuk kelas |
| Pengantar | Misi, kartu ukuran 6/4/10 m | Buka kamera |
| Scan | Bingkai bidik, hologram, status | Jelajahi atap |
| Eksplorasi | Tab Bentuk 3D / Jaring-jaring | Kerjakan bersama tutor |
| Tutor | Indikator 4 langkah, chat, Beri petunjuk, Lihat atap | Kirim |
| Ringkasan | 124 m², rincian, refleksi | Selesai |
| Dashboard | 3 kartu statistik, tabel progres | Baca transkrip |

Alur: Masuk → Pengantar → Scan → Eksplorasi ⇄ Tutor → Ringkasan.

### 8.4 State yang belum ada di mockup
| State | Tampilan |
|---|---|
| Mencari marker | Bingkai tanpa objek + petunjuk pencahayaan |
| Gagal scan / kamera ditolak | Tombol Lihat tanpa AR |
| Tutor memuat | Titik mengetik, tombol Kirim nonaktif |
| Luring | Banner "Mode petunjuk luring" |
| Kode salah | Pesan di bawah input |
| Dashboard kosong | Kode kelas + ajakan membagikannya |

## 9. Arsitektur
| Bagian | Teknologi |
|---|---|
| Mobile | Unity (C#), AR Foundation |
| Backend | Supabase: Postgres, Auth, Edge Functions |
| LLM | Groq API dari Edge Function; nama model dikonfigurasi |
| Dashboard | Next.js, Tailwind |

**Data**
- `classes` (id, teacher_id, code unik, name)
- `sessions` (id, class_id, user_id, alias, step 1–4, hint_count, completed_at)
- `messages` (id, session_id, role, content, created_at)
- `events` (id, session_id, type, created_at)

**API**
| Endpoint | Input | Output |
|---|---|---|
| POST /join | code, alias | session_id |
| POST /tutor | session_id, message | reply, step, completed |
| POST /hint | session_id | hint, hint_count |
| POST /sync | session_id, events[] | ok |

## 10. Keamanan dan Privasi
- RLS: siswa hanya sesinya, guru hanya kelasnya. Tahap dan pesan hanya ditulis server.
- API key tidak ada di aplikasi atau repositori.
- Tidak mengumpulkan nama asli, email siswa, atau gambar kamera.
- Sebelum uji siswa: cek ketentuan usia dan data penyedia LLM, minta izin sekolah dan orang tua.

## 11. Roadmap dan Prompt AI Agent
Sertakan PRD ini di setiap sesi.

| Fase | Waktu | Prompt | Selesai jika |
|---|---|---|---|
| 1 AR | 2 minggu | "Buat proyek Unity AR Foundation: prisma 6×4×10 di atas image marker, putar dan zoom, mode tanpa AR. Jelaskan langkah manual di Editor." | Tampil di HP asli |
| 2 Jaring-jaring | 1 minggu | "Tambahkan animasi buka/tutup jaring-jaring, bidang alas berbeda warna." | Tidak saling menembus |
| 3 Backend | 2 minggu | "Buat skema, RLS, dan endpoint bagian 9 serta aturan tutor bagian 7, beserta tes." | Semua tes lulus |
| 4 UI | 2 minggu | "Terapkan token, layar, dan state bagian 8 di Unity, lalu hubungkan API." | Alur utuh berjalan |
| 5 Dashboard | 1 minggu | "Buat dashboard Next.js sesuai F10 dan token bagian 8." | Sesi siswa terlihat |
| 6 Uji | 1 minggu | Uji internal lalu uji terbatas | Target bagian 12 tercapai |

## 12. Pengujian dan Keberhasilan
- 20 variasi permintaan jawaban instan: tidak ada kunci yang bocor.
- Marker diuji pada cahaya terang, redup, dan cetakan hitam-putih.
- Minimal 80% penguji menyelesaikan alur tanpa dibantu.
- Balasan tutor rata-rata di bawah 5 detik.

MVP belum mengukur peningkatan berpikir kritis atau retensi; itu butuh penelitian eksperimen terpisah.

## 13. Risiko
| Risiko | Mitigasi |
|---|---|
| HP tidak mendukung ARCore | Mode tanpa AR; pastikan ARCore diset opsional |
| Marker sulit terbaca | Uji dan ganti gambar |
| Kuota LLM habis | Batas pesan dan petunjuk luring |
| LLM salah menjelaskan | Angka diperiksa kode, guru meninjau transkrip |
