/// Static hint ladder per topic & Polya step. Mirrors
/// `supabase/functions/_shared/topics.ts` so the exact same friendly hints
/// remain available when the student is offline.
library;

class VelHints {
  static const _byTopic = <String, Map<int, List<String>>>{
    'kampung_naga': {
      1: [
        'Coba putar model 3D di tab Bentuk 3D! Sisi depan & belakang atap bentuknya apa tuh?',
        'Nah, depan-belakangnya segitiga kembar yang sejajar terus memanjang ke belakang. Bangun ruang kayak gitu namanya apa ya?',
        'Petunjuk terakhir nih: bangun ruang dengan dua segitiga sejajar dan sisi tegak lurus disebut "p... s...". Coba ketik namanya!',
      ],
      2: [
        'Klik tab "Jaring-jaring" atau "Bongkar atapnya" biar kelihatan semua sisinya. Mana saja sih yang ketutup ijuk?',
        'Atap rumah punya bagian depan, belakang, sisi miring kiri, dan sisi miring kanan (plafon bawah nggak kena ijuk). Ada berapa segitiga dan persegi panjang?',
        'Yuk hitung bareng dari jaring-jaringnya: 2 segitiga di ujung + 2 persegi panjang miring. Coba tuliskan kombinasi itu!',
      ],
      3: [
        'Untuk lebar persegi panjang miring, bagi alas 6 m jadi dua bagian (masing-masing 3 m), lalu pasangkan dengan tinggi 4 m. Pakai Pythagoras ya!',
        'Mantap! Segitiga siku-sikunya punya sisi 3 m dan 4 m. Berapa akar dari 3 kuadrat ditambah 4 kuadrat? Itu lebar sisi miringnya!',
        'Setelah sisi miringnya ketemu: luas 2 segitiga = 2 × (1/2 × 6 × 4), lalu luas 2 persegi panjang = 2 × (sisi miring × 10). Berapa total semuanya?',
      ],
      4: [
        'Bayangin kamu berdiri di dalam rumah adat Kampung Naga dan lihat ke atas. Apakah plafon dalam rumah ditutupi ijuk atap?',
        'Betul banget, ijuk cuma dipasang di luar buat lindungi dari hujan. Jadi bidang alas/plafon itu perlu dihitung atau nggak?',
        'Terakhir nih: tuliskan alasanmu sendiri kenapa bidang alas/plafon tidak ikut dihitung ya!',
      ],
    },
    'pendopo_joglo': {
      1: [
        'Lihat model 3D pendopo dari samping dan atas! Alasnya persegi dan semua sisi miringnya ketemu di satu titik puncak—bangun apa tuh?',
        'Bangun ruang yang punya satu alas persegi dan sisi-sisi segitiga mengerucut ke satu puncak disebut l... s.... Coba sebut namanya!',
        'Kata kuncinya berawalan "limas" dengan alas segiempat. Coba tulis nama bangun ruangnya ya!',
      ],
      2: [
        'Coba ketuk "Buka jaring-jaring"! Bagian alas terbuka jadi plafon pendopo, jadi yang ditutup genteng cuma sisi miringnya saja. Ada berapa segitiga?',
        'Hitung kelopak segitiganya di jaring-jaring: alasnya persegi, jadi tiap rusuk alas punya satu segitiga tegak. Total ada berapa segitiga?',
        'Ada 4 sisi segitiga miring yang sama besar dan nggak pakai alas. Coba tuliskan jumlah bidang segitiganya!',
      ],
      3: [
        'Hati-hati! Tinggi 3 m itu tinggi tegak di dalam ruangan, bukan tinggi segitiga miringnya. Dari pusat alas ke tengah sisi jaraknya setengah dari 8 m (yaitu 4 m).',
        'Pasangkan jarak tengah 4 m dengan tinggi pendopo 3 m pakai Pythagoras: berapa akar dari 4 kuadrat ditambah 3 kuadrat?',
        'Kalau tinggi miring segitiga sudah ketemu, hitung 1 segitiga dulu = 1/2 × 8 × tinggi miring, lalu kalikan 4 segitiga ya!',
      ],
      4: [
        'Coba bayangkan kamu berteduh di bawah pendopo: lantai atau plafonnya apakah dipasang genteng seperti atap luar?',
        'Benar sekali, bawahnya kan tempat orang berkumpul / plafon pendopo. Jadi alas persegi tidak ikut ditutup genteng. Tuliskan alasanmu ya!',
        'Jelaskan secara singkat kenapa bagian alas persegi 8 × 8 m tidak masuk hitungan genteng pendopo.',
      ],
    },
    'candi_borobudur': {
      1: [
        'Coba putar balok batu candi di layar! Semua sudutnya siku-siku dengan panjang, lebar, dan tinggi yang beda. Bangun ruang apa namanya?',
        'Kalau semua sisinya persegi sama besar itu kubus, tapi ini panjang 6 m, lebar 4 m, tinggi 3 m. Disebut apakah bangun ruang ini?',
        'Nama bangunnya singkat banget: terdiri dari pasangan sisi panjang × lebar × tinggi, yaitu "b...k"!',
      ],
      2: [
        'Ketuk tombol "Bongkar" atau buka tab "Jaring-jaring"! Satu balok normalnya punya 6 sisi, tapi karena sisi bawah nempel ke tanah, berapa sisi luar yang dicat?',
        'Coba hitung dari atas ke samping: 1 bidang pelataran atas + dinding depan, belakang, kiri, dan kanan. Ada berapa bidang persegi panjang seluruhnya?',
        'Betul! Ada 5 bidang persegi panjang tampak (1 atas + 4 sisi dinding). Coba tuliskan ada berapa sisi atau bagian yang dilapisi!',
      ],
      3: [
        'Pecah jadi 3 kelompok biar gampang: 1) bagian atas (6 × 4), 2) dinding depan-belakang (masing-masing 6 × 3), 3) dinding kiri-kanan (masing-masing 4 × 3). Coba hitung satu per satu dulu!',
        'Sudah dapat luas atas (6 × 4) dan sepasang dinding depan-belakang? Sekarang hitung juga sepasang dinding kiri-kanan (2 × 4 × 3) lalu jumlahkan!',
        'Hati-hati jangan kalikan dua bagian atasnya ya! Cukup: luas atas + 2 × luas depan + 2 × luas samping. Berapa totalnya?',
      ],
      4: [
        'Lihat bagian paling bawah dari batu undakan di layar (yang bergaris putus-putus saat dibongkar). Kenapa kuas cat nggak bisa menyentuh sisi itu?',
        'Karena sisi bawah menempel langsung ke tanah/pelataran dasar candi! Jadi aman nggak usah dihitung. Coba jelaskan pakai bahasamu sendiri!',
        'Tuliskan singkat kenapa dalam soal nyata bagian bawah undakan tidak ikut dilapisi anti-lumut.',
      ],
    },
    'bedug_tabung': {
      1: [
        'Putar bedug 3D-nya! Kedua ujungnya bulat kembar dan disambungkan badan lengkung. Bangun ruang sisi lengkung apa namanya?',
        'Contoh lain yang mirip banget misalnya drum atau kaleng susu dengan alas & tutup lingkaran sejajar. Namanya apa ya?',
        'Nama bangun ruang sisi lengkungnya berawalan huruf "T"—ya, "t...g"! Coba ketik!',
      ],
      2: [
        'Klik tab "Jaring-jaring"! Keren kan bentuknya saat dibuka: ada dua bangun bulat di atas-bawah dan satu lembaran tengah. Bangun datar apa saja itu?',
        'Lembaran selimut bedug kalau digunting lurus memanjang dan dibentangkan di lantai ternyata berbentuk persegi panjang lho! Jadi ada berapa lingkaran dan berapa selimut?',
        'Susunan pernis luar bedug terdiri dari 2 tutup lingkaran + 1 selimut (persegi panjang). Coba tuliskan kombinasi itu!',
      ],
      3: [
        'Biar gampang pakai π = 22/7 karena r = 7 dm bisa langsung dibagi 7! Hitung dulu luas 2 tutup lingkaran: 2 × (22/7 × 7 × 7) ya.',
        'Untuk selimut persegi panjangnya, lebarnya = tinggi 10 dm, sedangkan panjangnya = keliling lingkaran (2 × 22/7 × 7). Ketemu berapa keliling & luas selimutnya?',
        'Sekarang tinggal gabungkan luas 2 lingkaran + luas selimut persegi panjangnya! Berapa total dm² pernis seluruh bedug?',
      ],
      4: [
        'Hebat! Coba perhatikan jari-jari bedugnya r = 7 dm. Kenapa soal memilih π = 22/7 daripada 3,14 di sini?',
        'Selain r = 7 yang habis dibagi 7, bayangkan juga cara panjang selimut didapat: dari keliling lingkaran tutupnya ya kan?',
        'Tuliskan kesimpulan singkatmu: kenapa π = 22/7 memudahkan hitungan atau kenapa semua 3 bidang bedug ikut dipernis!',
      ],
    },
  };

  static String forStep(int step, int hintCount, {String topic = 'kampung_naga'}) {
    final map = _byTopic[topic] ?? _byTopic['kampung_naga']!;
    final ladder = map[step.clamp(1, 4)]!;
    final level = (hintCount + 1).clamp(1, ladder.length);
    return ladder[level - 1];
  }

  static const stepTitles = <int, String>{
    1: 'Pahami masalah',
    2: 'Rencanakan langkah',
    3: 'Hitung bareng',
    4: 'Cek kembali',
  };

  static const stepPromptsByTopic = <String, Map<int, String>>{
    'kampung_naga': {
      1: 'Kira-kira bangun ruang apa bentuk atap ini?',
      2: 'Ada bangun datar apa saja yang kena ijuk?',
      3: 'Cari sisi miring pakai Pythagoras, lalu jumlahkan!',
      4: 'Kenapa bagian alas plafon tidak dihitung?',
    },
    'pendopo_joglo': {
      1: 'Bangun ruang apa puncak atap pendopo ini?',
      2: 'Berapa banyak sisi miring yang ditutup genteng?',
      3: 'Cari tinggi sisi miringnya dulu, lalu hitung totalnya!',
      4: 'Kenapa alas persegi pendopo tidak ditutup?',
    },
    'candi_borobudur': {
      1: 'Bangun ruang apa bentuk undakan batu ini?',
      2: 'Berapa banyak sisi luar yang perlu dilapisi?',
      3: 'Hitung luas bagian atas + 4 dinding sampingnya!',
      4: 'Kenapa sisi dasar di bawah tidak ikut dilapisi?',
    },
    'bedug_tabung': {
      1: 'Bangun ruang apa bentuk bedug ini?',
      2: 'Terdiri dari bangun datar apa saja jaring-jaringnya?',
      3: 'Hitung luas 2 lingkaran dan selimut pakai π = 22/7!',
      4: 'Kenapa π = 22/7 pas banget dipakai di bedug ini?',
    },
  };

  static String promptFor(int step, {String topic = 'kampung_naga'}) {
    final prompts = stepPromptsByTopic[topic] ?? stepPromptsByTopic['kampung_naga']!;
    return prompts[step.clamp(1, 4)] ?? '';
  }

  static Map<int, String> get stepPrompts => stepPromptsByTopic['kampung_naga']!;
}
