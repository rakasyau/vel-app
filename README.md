<div align="center">

  <img src="app/assets/images/vel_logo.png" alt="VEL Logo" width="120" style="border-radius: 24px; margin-bottom: 12px;"/>

  # VEL

  **Pendamping Belajar Geometri 3D & AR Kontekstual Berbasis Arsitektur Nusantara**  
  *Augmented Reality 12 cm · Eksplorasi 3D & Jaring-Jaring · Tutor AI Kak VEL (Polya 1–4) · Pembaruan Dalam Aplikasi*

  <br/>

  [![Platform](https://img.shields.io/badge/Platform-Android_7.0%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/rakasyau/vel-app/releases/latest)
  [![Flutter](https://img.shields.io/badge/Flutter-Android_App-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
  [![ARCore](https://img.shields.io/badge/Google_ARCore-Image_Tracking-4285F4?style=for-the-badge&logo=google&logoColor=white)](#%EF%B8%8F-empat-soal-bangun-ruang--marker-ar)
  [![Pedagogy](https://img.shields.io/badge/Tutor_AI-Polya_1--4_%26_ZPD-FFC247?style=for-the-badge)](#fitur-utama)
  [![Release](https://img.shields.io/badge/Release-v1.1.1-0F3D2E?style=for-the-badge&logo=github&logoColor=white)](https://github.com/rakasyau/vel-app/releases/latest)

</div>

---

## 📸 Showcase Aplikasi

![VEL — Masuk Kelas, Pemilih Bangun Nusantara & Eksplorasi 3D Interaktif](.github/assets/showcase-1.png)

![VEL — Tutor Socratic Kak VEL (Polya 1–4), Apresiasi & Ringkasan Hasil](.github/assets/showcase-2.png)

---

## 📖 Tentang VEL

**VEL** adalah aplikasi pembelajaran matematika Android untuk siswa SMP yang mengajak peserta didik memahami konsep **luas permukaan bangun ruang sisi datar dan sisi lengkung** secara kontekstual melalui arsitektur budaya Nusantara (*etnomatematika*).

Alih-alih langsung menghafalkan rumus atau meminta jawaban jadi, siswa mengamati bangunan adat dalam visual 3D studio dan **Augmented Reality (AR)**, membongkar sisi-sisinya menjadi **jaring-jaring interaktif**, lalu dibimbing bertahap oleh **Kak VEL** menggunakan kerangka penyelesaian masalah **Polya (Pahami → Rencana → Hitung → Periksa)** hingga tuntas ke **Halaman Apresiasi**.

---

## ✨ Fitur Utama

<a id="fitur-utama"></a>
<table>
  <tr>
    <td width="50%">
      <h3>📷 Kamera AR & Model 3D Interaktif</h3>
      Arahkan kamera ke <b>marker cetak 12×12 cm</b> untuk memunculkan bangun ruang tepat di atas meja belajar dengan ARCore native, atau langsung buka <b>Mode 3D tanpa AR</b> dengan kontrol putar sentuh intuitif, cubit untuk zoom, ketuk 2× reset, animasi bongkar-pasang, dan tab <b>Jaring-jaring</b>.
    </td>
    <td width="50%">
      <h3>💬 Tutor Kak VEL (Anti-Jawaban Instan)</h3>
      Tutor AI ramah siswa yang membimbing langkah <b>Polya 1–4</b> secara runtut. Kak VEL tidak akan membocorkan angka kunci sebelum siswa memahami konsepnya, menyediakan 3 tingkat petunjuk per tahap, serta otomatis memberi apresiasi hangat saat tahap ke-4 selesai.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <h3>🦉 Karakter VEL, Musik & Efek Suara</h3>
      Ditemani maskot animasi <b>VEL</b> yang merespons suasana belajar (membimbing, berpikir, menyemangati, dan merayakan) lengkap dengan musik latar pentatonik lembut serta efek suara (SFX) responsif saat menjawab tepat, salah, atau menuntaskan soal.
    </td>
    <td width="50%">
      <h3>🏆 Halaman Apresiasi & Update Otomatis</h3>
      Begitu seluruh langkah selesai, siswa dapat langsung masuk ke <b>Halaman Apresiasi</b> perayaan (konfeti, trofi, dan statistik) lalu lanjut ke soal berikutnya. Aplikasi juga mengecek rilis baru di GitHub dan mengunduh pembaruan APK langsung dari dalam aplikasi.
    </td>
  </tr>
</table>

---

## 🏛️ Empat Soal Bangun Ruang & Marker AR

Setiap bangun ruang dilengkapi objek arsitektur Nusantara nyata dan **marker AR 12 × 12 cm** siap cetak (`docs/marker/`):

| # | Bangun Ruang | Objek Budaya Nusantara | Fokus Soal Kontekstual | Marker AR (12 cm) |
|---|---|---|---|---|
| **1** | **Prisma Segitiga** | Atap Kampung Naga *(Tasikmalaya)* | Menghitung luas penutup ijuk luar atap tanpa bidang alas/plafon | [PDF](docs/marker/VEL_Marker_1_Prisma_Kampung_Naga_12cm.pdf) · [PNG](docs/marker/VEL_Marker_1_Prisma_Kampung_Naga_12cm.png) |
| **2** | **Limas Segiempat** | Atap Pendopo Joglo | Menghitung luas genteng keempat sisi segitiga miring atap tanpa plafon bawah | [PDF](docs/marker/VEL_Marker_2_Limas_Pendopo_Joglo_12cm.pdf) · [PNG](docs/marker/VEL_Marker_2_Limas_Pendopo_Joglo_12cm.png) |
| **3** | **Balok** | Undakan Batu Candi Borobudur | Menghitung luas 5 sisi permukaan luar batu untuk pelapisan anti-lumut (tanpa sisi tanah) | [PDF](docs/marker/VEL_Marker_3_Balok_Candi_Borobudur_12cm.pdf) · [PNG](docs/marker/VEL_Marker_3_Balok_Candi_Borobudur_12cm.png) |
| **4** | **Tabung** | Bedug Masjid Nusantara | Menghitung luas seluruh permukaan kulit tutup lingkaran dan selimut lengkung bedug | [PDF](docs/marker/VEL_Marker_4_Tabung_Bedug_Masjid_12cm.pdf) · [PNG](docs/marker/VEL_Marker_4_Tabung_Bedug_Masjid_12cm.png) |

---

## 📲 Cara Unduh & Pasang di Android

1. Unduh berkas **`app-release.apk`** dari halaman [**GitHub Releases Terbaru**](https://github.com/rakasyau/vel-app/releases/latest) dan pasang di perangkat Android (`Android 7.0+`).
2. *(Opsional untuk mode AR)* Cetak berkas marker PDF dari tabel di atas pada skala **100% (Actual Size)** sehingga ukurannya tepat `12 × 12 cm`. Tanpa marker pun, semua soal tetap bisa dieksplorasi penuh lewat tombol **Lihat model 3D langsung**.
3. **Pembaruan Berikutnya Otomatis:** Saat rilis baru tersedia, aplikasi akan memunculkan notifikasi pembaruan (atau ketuk ikon nada 🎵 di pojok kanan atas → **Cek pembaruan aplikasi**) untuk mengunduh dan memasang versi terbaru langsung dari dalam aplikasi.

---

## 📁 Struktur Repositori

```text
VEL/
├─ .github/assets/            # Banner showcase aplikasi untuk README
├─ app/                       # Kode sumber aplikasi mobile Flutter + Android native ARCore
├─ docs/
│  └─ marker/                 # Marker AR 12 cm siap cetak (PDF & PNG) untuk Bangun 1–4
└─ scripts/                   # Utilitas generator marker, aset audio, 3D Blender & uji guardrail
```

<div align="center">
  <sub>Dikembangkan untuk mendukung pembelajaran matematika aktif, kontekstual, dan ramah siswa SMP.</sub>
</div>
