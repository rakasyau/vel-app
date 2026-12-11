// Shared topic catalog & pedagogical specs aligned with Alifia Aqila Putri's
// KTI (LKTI PMAT): ethnomathematics, Polya heuristics, ZPD scaffolding,
// Dual Coding visual cues, and anti-passive-prompting guardrails.

export type TopicId =
  | "kampung_naga"
  | "pendopo_joglo"
  | "candi_borobudur"
  | "bedug_tabung";

export interface BreakdownItem {
  label: string;
  detail: string;
  area: number;
}

export interface TopicSpec {
  id: TopicId;
  title: string;
  shapeName: string;
  unit: string;
  dimensionsSummary: string;
  culturalContext: string;
  missionGoal: string;
  answerArea: number;
  breakdown: BreakdownItem[];
  internalRubric: string;
  stageGoals: Record<number, string>;
  stepPrompts: Record<number, string>;
  hintLadder: Record<number, string[]>;
  fallbackHints: Record<number, string>;
  antiSpoilerReply: Record<number, string>;
  followUpQuestions: Record<number, string>;
  reflections: string[];
  leakRules: Array<{ leak: RegExp; spoken: RegExp; minStep?: number }>;
}

const RECT_RE = "(?:persegi\\s*panjang|persegipanjang|persegi-panjang)";
const NUM2 = "(?:2|dua)";
const NUM4 = "(?:4|empat)";
const NUM5 = "(?:5|lima)";

export const TOPICS: Record<TopicId, TopicSpec> = {
  kampung_naga: {
    id: "kampung_naga",
    title: "Atap Kampung Naga",
    shapeName: "Prisma Segitiga",
    unit: "m²",
    dimensionsSummary: "alas segitiga 6 m, tinggi atap 4 m, panjang 10 m",
    culturalContext:
      "Atap ijuk rumah adat Kampung Naga (Tasikmalaya). Bagian bawahnya berupa plafon rumah, sehingga hanya penutup ijuk luar yang dihitung (tanpa alas/plafon).",
    missionGoal: "Menghitung luas total penutup ijuk atap (124 m² tanpa membuka angka ke siswa).",
    answerArea: 124,
    breakdown: [
      { label: "Dua segitiga depan & belakang", detail: "2 x (1/2 x 6 x 4)", area: 24 },
      { label: "Dua bidang miring ijuk", detail: "2 x (5 x 10)", area: 100 },
      { label: "Total luas ijuk atap", detail: "tanpa alas & plafon", area: 124 },
    ],
    internalRubric: [
      "Bangun ruang: prisma segitiga sama kaki.",
      "Bidang kena ijuk: 2 segitiga (depan & belakang) + 2 persegi panjang miring (kiri & kanan). Alas plafon 6 x 10 TIDAK kena ijuk.",
      "Langkah hitung benar: garis tinggi 4 m membagi alas 6 m menjadi dua sehingga membentuk segitiga siku-siku dengan alas 3 m dan tinggi 4 m. Dengan Pythagoras akar(3^2 + 4^2), sisi miringnya 5 m. Luas 2 segitiga = 24 m2, luas 2 sisi miring = 100 m2, total benar HANYA = 124 m2.",
      "VALIDASI KETAT: Setiap angka tebakan total selain 124 (misal 148, 168, atau 184) adalah SALAH. Jangan pernah membenarkan 148 atau menyebutnya hasil yang benar—katakan ramah bahwa hitungannya belum pas dan bantu cek langkah mana yang keliru tanpa membocorkan 124!",
    ].join(" "),
    stageGoals: {
      1: "Siswa mengenali nama bangun ruang atap (prisma segitiga) dari mengamati model 3D.",
      2: "Siswa menyebutkan susunan jaring-jaring yang terkena ijuk (2 segitiga dan 2 persegi panjang, tanpa alas).",
      3: "Siswa menemukan sisi miring segitiga dengan Pythagoras (dari 3 m dan 4 m) lalu menghitung total luas seluruh permukaan ijuk.",
      4: "Siswa menjelaskan mengapa bidang alas/plafon tidak dihitung sebagai ijuk dan mengevaluasi kewajaran hasil secara kontekstual.",
    },
    stepPrompts: {
      1: "Kira-kira bangun ruang apa bentuk atap ini?",
      2: "Ada bangun datar apa saja pada selimut ijuknya?",
      3: "Yuk cari sisi miring dulu pakai Pythagoras, lalu jumlahkan luasnya!",
      4: "Kenapa bagian plafon bawah tidak ikut dihitung?",
    },
    hintLadder: {
      1: [
        "Coba putar model 3D di tab Bentuk 3D! Sisi depan & belakang atap bentuknya apa tuh?",
        "Nah, depan-belakangnya segitiga kembar yang sejajar terus memanjang ke belakang. Bangun ruang kayak gitu namanya apa ya?",
        "Petunjuk terakhir nih: bangun ruang dengan dua segitiga sejajar dan sisi tegak lurus disebut 'p... s...'. Coba ketik namanya!",
      ],
      2: [
        "Klik tab 'Jaring-jaring' atau 'Bongkar atapnya' biar kelihatan semua sisinya. Mana saja sih yang ketutup ijuk?",
        "Atap rumah punya bagian depan, belakang, sisi miring kiri, dan sisi miring kanan (plafon bawah nggak kena ijuk). Ada berapa segitiga dan persegi panjang?",
        "Yuk hitung bareng dari jaring-jaringnya: 2 segitiga di ujung + 2 persegi panjang miring. Coba tuliskan kombinasi itu!",
      ],
      3: [
        "Untuk lebar persegi panjang miring, bagi alas 6 m jadi dua bagian (masing-masing 3 m), lalu pasangkan dengan tinggi 4 m. Pakai Pythagoras ya!",
        "Mantap! Segitiga siku-sikunya punya sisi 3 m dan 4 m. Berapa akar dari 3 kuadrat ditambah 4 kuadrat? Itu lebar sisi miringnya!",
        "Setelah sisi miringnya ketemu: luas 2 segitiga = 2 × (1/2 × 6 × 4), lalu luas 2 persegi panjang = 2 × (sisi miring × 10). Berapa total semuanya?",
      ],
      4: [
        "Bayangin kamu berdiri di dalam rumah adat Kampung Naga dan lihat ke atas. Apakah plafon dalam rumah ditutupi ijuk atap?",
        "Betul banget, ijuk cuma dipasang di luar buat lindungi dari hujan. Jadi bidang alas/plafon itu perlu dihitung atau nggak?",
        "Terakhir nih: tuliskan alasanmu sendiri kenapa bidang alas/plafon tidak ikut dihitung ya!",
      ],
    },
    fallbackHints: {
      1: "Wah, seru nih! Coba putar model 3D atap Kampung Naga di layarmu: sisi depan dan belakangnya kembar, lalu memanjang ke belakang. Kira-kira nama bangun ruangnya apa ya?",
      2: "Sip! Biar nggak kebayang abstrak, buka tab Jaring-jaring lalu rebahkan atapnya ya. Kalau bagian plafon nggak ditutup ijuk, ada berapa segitiga dan persegi panjang yang kena ijuk?",
      3: "Ayo pecah pelan-pelan! Garis tinggi 4 m membagi alas 6 m jadi dua segitiga siku-siku berukuran 3 m dan 4 m—pakai Pythagoras dulu yuk untuk nemuin sisi miringnya?",
      4: "Hampir selesai nih! Coba bayangkan posisi ijuk di atas rumah adat Kampung Naga: kenapa bagian alas atau plafon di bawah nggak ikut dihitung?",
    },
    antiSpoilerReply: {
      1: "Asik, makasih udah coba jawab! Tapi biar makin nempel di ingatanmu, amati lagi dua ujung depan-belakang yang kembar di model 3D yuk. Menurutmu nama bangun ruangnya apa?",
      2: "Pelan-pelan aja, nggak usah buru-buru! Coba buka tab Jaring-jaring di menu Eksplorasi terus hitung bidang coklat dan mint-nya: ada berapa segitiga dan persegi panjang yang kena ijuk?",
      3: "Eits, seru lho kalau ketemu sendiri angkanya! Coba mulai dari segitiga siku-siku setengah alas (3 m) dan tinggi (4 m) pakai Pythagoras dulu, ketemu berapa sisi miringnya?",
      4: "Mantap! Sebagai langkah akhir sebelum lihat ringkasan, coba jelaskan pakai bahasamu sendiri: kenapa bagian alas atau plafon nggak ikut kena ijuk?",
    },
    followUpQuestions: {
      1: "Coba perhatikan model 3D-nya, nama bangun ruang atap ini apa ya?",
      2: "Kalau dibuka jadi jaring-jaring, ada berapa segitiga dan persegi panjang yang ditutup ijuk?",
      3: "Pakai segitiga siku-siku 3 m dan 4 m dulu ya—berapa panjang sisi miringnya?",
      4: "Menurutmu, kenapa bagian alas atau plafon rumah tidak perlu dihitung?",
    },
    reflections: [
      "Kenapa sih bidang alas atau plafon nggak ikut dihitung saat pasang ijuk?",
      "Kalau pengrajin butuh 25 ikat ijuk per 1 m² plus cadangan 5%, kira-kira perlu menyiapkan sekitar berapa ikat ijuk ya?",
      "Bagian mana yang paling menantang tadi: cari sisi miring Pythagoras atau baca jaring-jaringnya?",
    ],
    leakRules: [
      { leak: /\bprisma\s*segitiga\b/i, spoken: /\bprisma\b/i, minStep: 2 },
      { leak: /\b(?:124|seratus\s+dua\s+puluh\s+empat)\b/i, spoken: /\b124\b/, minStep: 4 },
      { leak: /\b(?:24|dua\s+puluh\s+empat)\b/i, spoken: /\b24\b/, minStep: 3 },
      { leak: /\b(?:100|seratus)\b/i, spoken: /\b100\b/, minStep: 3 },
      { leak: /\b(?:5|lima)\s*(?:m|meter)\b/i, spoken: /\b5(?:\s*(?:m|meter))?\b/i, minStep: 3 },
      { leak: /\b(?:dua|2)\s*(?:kali|×|x)\s*(?:12|50)\b/i, spoken: /\bnever_match\b/, minStep: 4 },
      { leak: /\b12\s*(?:m2|m²|meter persegi)\b/i, spoken: /\bnever_match\b/, minStep: 4 },
      { leak: /\b50\s*(?:m2|m²|meter persegi)\b/i, spoken: /\bnever_match\b/, minStep: 4 },
    ],
  },

  pendopo_joglo: {
    id: "pendopo_joglo",
    title: "Atap Pendopo Joglo",
    shapeName: "Limas Segiempat",
    unit: "m²",
    dimensionsSummary: "alas persegi 8 m × 8 m, tinggi puncak atap 3 m",
    culturalContext:
      "Atap utama pendopo joglo berbentuk limas segiempat yang ditutup genteng di keempat sisi segitiga miringnya saja (plafon bawah tidak ikut ditutup).",
    missionGoal: "Menghitung luas genteng atap pendopo berbentuk limas segiempat (80 m² tanpa membuka angka ke siswa).",
    answerArea: 80,
    breakdown: [
      { label: "Satu segitiga sisi miring", detail: "1/2 x 8 x 5 (sisi miring 5 m)", area: 20 },
      { label: "Empat sisi segitiga atap", detail: "4 x 20 (tanpa alas & plafon)", area: 80 },
      { label: "Total luas genteng pendopo", detail: "seluruh penutup atap", area: 80 },
    ],
    internalRubric: [
      "Bangun ruang: limas segiempat beralas persegi 8 m x 8 m dengan tinggi puncak 3 m.",
      "Bidang yang ditutup genteng hanya 4 segitiga miring yang bertemu di puncak. Alas persegi di bawah adalah ruang terbuka/plafon pendopo sehingga tidak ditutup genteng.",
      "Langkah hitung benar: jarak dari titik tengah alas ke tepi sisi adalah setengah dari 8 m yaitu 4 m. Dengan tinggi limas 3 m, tinggi bidang segitiga miring (apotema) memakai Pythagoras akar(4^2 + 3^2) = 5 m. Luas 1 segitiga = 1/2 x 8 x 5 = 20 m2, total 4 segitiga = 80 m2.",
      "Jika siswa salah mengalikan pakai tinggi 3 m langsung (dapat 48) atau menghitung alas (tambah 64), koreksi konsepnya secara ramah tanpa memberi jawaban jadi.",
    ].join(" "),
    stageGoals: {
      1: "Siswa mengenali bentuk puncak pendopo sebagai bangun ruang limas segiempat (limas).",
      2: "Siswa menyebutkan bahwa bagian yang kena genteng adalah 4 bidang segitiga sisi tegaknya (alas tidak ditutup).",
      3: "Siswa mencari tinggi segitiga sisi miring memakai Pythagoras (dari 4 m dan 3 m) lalu menghitung total luas 4 segitiga.",
      4: "Siswa menjelaskan alasan alas/plafon pendopo tidak ditutup genteng.",
    },
    stepPrompts: {
      1: "Bentuk puncak pendopo ini bangun ruang apa ya?",
      2: "Kalau genteng dipasang di sisi miring, ada berapa bidang apa saja?",
      3: "Cari tinggi sisi miring pakai Pythagoras (4 m & 3 m), lalu hitung total luasnya!",
      4: "Kenapa alas persegi pendopo tidak ditutup genteng?",
    },
    hintLadder: {
      1: [
        "Lihat model 3D pendopo dari samping dan atas! Alasnya persegi dan semua sisi miringnya ketemu di satu titik puncak—bangun apa tuh?",
        "Bangun ruang yang punya satu alas persegi dan sisi-sisi segitiga mengerucut ke satu puncak disebut l... s.... Coba sebut namanya!",
        "Kata kuncinya berawalan 'limas' dengan alas segiempat. Coba tulis nama bangun ruangnya ya!",
      ],
      2: [
        "Coba ketuk 'Buka jaring-jaring'! Bagian alas terbuka jadi plafon pendopo, jadi yang ditutup genteng cuma sisi miringnya saja. Ada berapa segitiga?",
        "Hitung kelopak segitiganya di jaring-jaring: alasnya persegi, jadi tiap rusuk alas punya satu segitiga tegak. Total ada berapa segitiga?",
        "Ada 4 sisi segitiga miring yang sama besar dan nggak pakai alas. Coba tuliskan jumlah bidang segitiganya!",
      ],
      3: [
        "Hati-hati! Tinggi 3 m itu tinggi tegak di dalam ruangan, bukan tinggi segitiga miringnya. Dari pusat alas ke tengah sisi jaraknya setengah dari 8 m (yaitu 4 m).",
        "Pasangkan jarak tengah 4 m dengan tinggi pendopo 3 m pakai Pythagoras: berapa akar dari 4 kuadrat ditambah 3 kuadrat?",
        "Kalau tinggi miring segitiga sudah ketemu, hitung 1 segitiga dulu = 1/2 × 8 × tinggi miring, lalu kalikan 4 segitiga ya!",
      ],
      4: [
        "Coba bayangkan kamu berteduh di bawah pendopo: lantai atau plafonnya apakah dipasang genteng seperti atap luar?",
        "Benar sekali, bawahnya kan tempat orang berkumpul / plafon pendopo. Jadi alas persegi tidak ikut ditutup genteng. Tuliskan alasanmu ya!",
        "Jelaskan secara singkat kenapa bagian alas persegi 8 × 8 m tidak masuk hitungan genteng pendopo.",
      ],
    },
    fallbackHints: {
      1: "Yuk intip model 3D puncak pendopo! Alasnya persegi 8 × 8 m, lalu semua sisinya meruncing ke satu titik puncak. Itu bangun ruang apa namanya?",
      2: "Klik tab Jaring-jaring biar kebayang jelas! Kalau alas bawahnya terbuka sebagai ruang pendopo, ada berapa bidang segitiga yang dipasang genteng?",
      3: "Jangan ketukar ya: 3 m itu tinggi ke puncak dari tengah ruangan! Ambil setengah alas (4 m) dan tinggi (3 m), lalu pakai Pythagoras untuk cari tinggi miring atapnya dulu?",
      4: "Tinggal satu langkah lagi nih! Kenapa bagian alas persegi 8 × 8 m pada pendopo tidak ikut dihitung untuk kebutuhan genteng?",
    },
    antiSpoilerReply: {
      1: "Semangat banget! Biar ketemu sendiri, lihat puncaknya yang runcing di model 3D dengan alas persegi di bawah—kira-kira bangun ruang apa namanya?",
      2: "Nggak perlu nebak angka dulu kok! Buka tab Jaring-jaring sebentar, lalu hitung ada berapa kelopak segitiga miring yang kena genteng?",
      3: "Yuk hitung bareng pelan-pelan! Dari pusat alas ke sisi luar jaraknya 4 m dan tingginya 3 m—pakai Pythagoras dulu yuk, ketemu berapa tinggi sisi miringnya?",
      4: "Mantap hitungannya! Terakhir, jelaskan alasanmu kenapa bagian alas/plafon pendopo tidak ditutup genteng ya?",
    },
    followUpQuestions: {
      1: "Dari ciri alas persegi dan satu titik puncak, bangun ruang ini disebut apa?",
      2: "Berapa banyak bidang segitiga miring yang perlu ditutup genteng?",
      3: "Dari segitiga siku-siku 4 m dan 3 m, berapa tinggi segitiga sisi miringnya?",
      4: "Kenapa bagian alas persegi di bawah tidak perlu dipasang genteng?",
    },
    reflections: [
      "Kenapa tinggi limas 3 m nggak bisa langsung dipakai sebagai tinggi segitiga pada rumus luas segitiga?",
      "Kalau setiap 1 m² atap pendopo butuh 15 buah sirap kayu, berapa total sirap yang harus dibeli?",
      "Apa bedanya cara menghitung jaring-jaring limas atap dengan jaring-jaring prisma atap?",
    ],
    leakRules: [
      { leak: /\blimas\b/i, spoken: /\blimas\b/i, minStep: 2 },
      { leak: /\b(?:80|delapan\s+puluh)\b/i, spoken: /\b80\b/, minStep: 4 },
      { leak: /\b(?:20|dua\s+puluh)\s*(?:m2|m²|meter\s+persegi)\b/i, spoken: /\b20\b/, minStep: 3 },
      { leak: /\b(?:5|lima)\s*(?:m|meter)\b/i, spoken: /\b5(?:\s*(?:m|meter))?\b/i, minStep: 3 },
    ],
  },

  candi_borobudur: {
    id: "candi_borobudur",
    title: "Undakan Batu Candi",
    shapeName: "Balok",
    unit: "m²",
    dimensionsSummary: "panjang 6 m, lebar 4 m, tinggi 3 m",
    culturalContext:
      "Struktur undakan batu andesit pada arsitektur Candi Borobudur berbentuk balok. Untuk perawatan anti-lumut, hanya 5 sisi luar yang tampak (1 atas + 4 dinding samping) yang dilapisi; sisi dasar menempel tanah tidak dilapisi.",
    missionGoal: "Menghitung luas 5 bidang permukaan undakan candi berbentuk balok yang tampak (84 m² tanpa membuka jawaban).",
    answerArea: 84,
    breakdown: [
      { label: "Bidang pelataran atas", detail: "6 x 4", area: 24 },
      { label: "Dinding depan & belakang", detail: "2 x (6 x 3)", area: 36 },
      { label: "Dinding kiri & kanan", detail: "2 x (4 x 3)", area: 24 },
      { label: "Total permukaan anti-lumut", detail: "5 sisi tanpa dasar tanah", area: 84 },
    ],
    internalRubric: [
      "Bangun ruang: balok berukuran panjang 6 m, lebar 4 m, tinggi 3 m.",
      "Bagian yang dilapisi anti-lumut: 5 persegi panjang (1 bidang atas 6x4 = 24 m2, 2 dinding depan-belakang 6x3 = 36 m2, 2 dinding kiri-kanan 4x3 = 24 m2). Sisi bawah 6x4 menempel di tanah jadi tidak dilapisi.",
      "Total luas = 24 + 36 + 24 = 84 m2.",
      "Jika siswa menghitung 6 sisi lengkap (108 m2), ingatkan dengan ramah bahwa bagian dasar menempel ke tanah sehingga tidak bisa dicat.",
    ].join(" "),
    stageGoals: {
      1: "Siswa mengenali bentuk struktur undakan batu candi sebagai bangun ruang balok.",
      2: "Siswa mengidentifikasi 5 bidang persegi panjang luar (1 atap atas + 4 dinding samping) dan mengeluarkan sisi dasar bawah.",
      3: "Siswa menghitung luas tiap pasangan bidang tampak lalu menjumlahkan total luas pelapisan.",
      4: "Siswa menjelaskan alasan sisi dasar bawah tidak dihitung karena menempel di tanah.",
    },
    stepPrompts: {
      1: "Struktur undakan batu ini bangun ruang apa?",
      2: "Ada berapa bidang luar yang terlihat dan dilapisi?",
      3: "Hitung luas bagian atas dan 4 dindingnya, lalu jumlahkan!",
      4: "Kenapa sisi paling bawah tidak dilapisi anti-lumut?",
    },
    hintLadder: {
      1: [
        "Coba putar balok batu candi di layar! Semua sudutnya siku-siku dengan panjang, lebar, dan tinggi yang beda. Bangun ruang apa namanya?",
        "Kalau semua sisinya persegi sama besar itu kubus, tapi ini panjang 6 m, lebar 4 m, tinggi 3 m. Disebut apakah bangun ruang ini?",
        "Nama bangunnya singkat banget: terdiri dari pasangan sisi panjang × lebar × tinggi, yaitu 'b...k'!",
      ],
      2: [
        "Ketuk tombol 'Bongkar' atau buka tab 'Jaring-jaring'! Satu balok normalnya punya 6 sisi, tapi karena sisi bawah nempel ke tanah, berapa sisi luar yang dicat?",
        "Coba hitung dari atas ke samping: 1 bidang pelataran atas + dinding depan, belakang, kiri, dan kanan. Ada berapa bidang persegi panjang seluruhnya?",
        "Betul! Ada 5 bidang persegi panjang tampak (1 atas + 4 sisi dinding). Coba tuliskan ada berapa sisi atau bagian yang dilapisi!",
      ],
      3: [
        "Pecah jadi 3 kelompok biar gampang: 1) bagian atas (6 × 4), 2) dinding depan-belakang (masing-masing 6 × 3), 3) dinding kiri-kanan (masing-masing 4 × 3). Coba hitung satu per satu dulu!",
        "Sudah dapat luas atas (6 × 4) dan sepasang dinding depan-belakang? Sekarang hitung juga sepasang dinding kiri-kanan (2 × 4 × 3) lalu jumlahkan!",
        "Hati-hati jangan kalikan dua bagian atasnya ya! Cukup: luas atas + 2 × luas depan + 2 × luas samping. Berapa totalnya?",
      ],
      4: [
        "Lihat bagian paling bawah dari batu undakan di layar (yang bergaris putus-putus saat dibongkar). Kenapa kuas cat nggak bisa menyentuh sisi itu?",
        "Karena sisi bawah menempel langsung ke tanah/pelataran dasar candi! Jadi aman nggak usah dihitung. Coba jelaskan pakai bahasamu sendiri!",
        "Tuliskan singkat kenapa dalam soal nyata bagian bawah undakan tidak ikut dilapisi anti-lumut.",
      ],
    },
    fallbackHints: {
      1: "Yuk amati undakan batu Candi Borobudur di layar! Bentuknya kotak memanjang berukuran 6 × 4 × 3 m bersudut siku-siku. Bangun ruang apa tuh?",
      2: "Klik tab Jaring-jaring ya! Balok biasanya punya 6 sisi, tapi undakan ini menapak di tanah—jadi ada berapa bidang tampak yang perlu dilapisi?",
      3: "Supaya rapi, hitung per bagian dulu: atas (6 × 4), sepasang dinding depan-belakang (6 × 3), dan sepasang kiri-kanan (4 × 3). Bagian mana yang sudah kamu hitung?",
      4: "Keren! Tinggal refleksi akhir: kenapa bagian alas bawah pada undakan batu candi ini tidak ikut dilapisi cairan anti-lumut?",
    },
    antiSpoilerReply: {
      1: "Keren mau coba langsung! Lihat rusuk panjang 6 m, lebar 4 m, tinggi 3 m di model 3D—kira-kira bangun ruang apa namanya?",
      2: "Yuk jangan buru-buru ke angka! Buka tab Jaring-jaring lalu hitung berapa sisi balok yang menghadap ke luar dan bisa kena kuas pelapis?",
      3: "Eits, biar nggak kejebak menghitung sisi yang di tanah, hitung 1 bidang atas (6 × 4) + 2 depan/belakang + 2 kiri/kanan dulu ya—berapa luas bidang atasnya?",
      4: "Mantap banget! Terakhir, jelaskan singkat alasan sisi alas bawah undakan candi tidak perlu dilapisi ya?",
    },
    followUpQuestions: {
      1: "Bangun ruang kotak dengan panjang 6 m, lebar 4 m, tinggi 3 m disebut apa?",
      2: "Kalau sisi bawah nempel tanah, berapa total sisi yang tampak dan perlu dilapisi?",
      3: "Coba hitung luas pelataran atas (6 × 4) dan empat dinding sampingnya—berapa totalnya?",
      4: "Mengapa bagian dasar bawah balok candi tidak ikut dihitung?",
    },
    reflections: [
      "Kalau orang lupa dan memakai rumus lengkap balok 2 × (pl + pt + lt), berapa selisih kelebihan luasnya?",
      "Kenapa penting banget cek konteks nyata (mana sisi yang nempel tanah) sebelum asal pakai rumus?",
      "Kalau ada 2 undakan ditumpuk persis, sisi mana lagi yang bakal tertutup dan tidak perlu dicat?",
    ],
    leakRules: [
      { leak: /\bbalok\b/i, spoken: /\bbalok\b/i, minStep: 2 },
      { leak: /\b(?:84|delapan\s+puluh\s+empat)\b/i, spoken: /\b84\b/, minStep: 4 },
      { leak: /\b(?:108|seratus\s+delapan)\b/i, spoken: /\b108\b/, minStep: 4 },
      { leak: /\b(?:36|tiga\s+puluh\s+enam)\b/i, spoken: /\b36\b/, minStep: 3 },
      { leak: /\b(?:24|dua\s+puluh\s+empat)\b/i, spoken: /\b24\b/, minStep: 3 },
    ],
  },

  bedug_tabung: {
    id: "bedug_tabung",
    title: "Bedug Masjid",
    shapeName: "Tabung",
    unit: "dm²",
    dimensionsSummary: "jari-jari r = 7 dm, tinggi t = 10 dm (π = 22/7)",
    culturalContext:
      "Bedug masjid berbentuk tabung dengan jari-jari 7 dm dan tinggi 10 dm. Seluruh permukaan luarnya (selimut melengkung dan dua tutup lingkaran kulit) akan dipernis agar awet.",
    missionGoal: "Menghitung luas permukaan lengkap bedug berbentuk tabung (748 dm² tanpa membuka jawaban).",
    answerArea: 748,
    breakdown: [
      { label: "Dua tutup lingkaran", detail: "2 x (22/7 x 7 x 7)", area: 308 },
      { label: "Selimut lengkung bedug", detail: "2 x (22/7 x 7 x 10)", area: 440 },
      { label: "Total permukaan bedug", detail: "selimut + 2 tutup lingkaran", area: 748 },
    ],
    internalRubric: [
      "Bangun ruang: tabung (bangun ruang sisi lengkung) berjari-jari 7 dm dan tinggi 10 dm, pi = 22/7.",
      "Bidang penyusun jaring-jaring: 2 tutup berbentuk lingkaran + 1 selimut melingkar yang jika dibentangkan menjadi persegi panjang dengan panjang sama dengan keliling lingkaran (2 x pi x r = 44 dm) dan lebar sama dengan tinggi tabung (10 dm).",
      "Langkah hitung benar: luas 1 lingkaran = 22/7 x 7 x 7 = 154 dm2 (jadi 2 tutup = 308 dm2). Luas selimut = 44 x 10 = 440 dm2. Total = 308 + 440 = 748 dm2.",
      "Jika siswa bingung panjang selimut persegi panjangnya, bantu hubungkan bahwa panjang persegi panjang itu persis melingkari tepi tutup lingkaran (keliling = 2 x pi x r).",
    ].join(" "),
    stageGoals: {
      1: "Siswa mengenali bentuk bedug sebagai bangun ruang sisi lengkung tabung.",
      2: "Siswa mengidentifikasi penyusun jaring-jaring tabung: 2 lingkaran tutup dan 1 selimut berbentuk persegi panjang.",
      3: "Siswa menghitung luas dua tutup lingkaran dan selimut lalu menjumlahkannya menjadi luas total permukaan bedug.",
      4: "Siswa menjelaskan hubungan pemakaian pi = 22/7 dan keliling lingkaran dengan panjang selimut.",
    },
    stepPrompts: {
      1: "Bentuk bedug ini bangun ruang sisi lengkung apa?",
      2: "Jika jaring-jaringnya dibuka, terdiri dari bangun datar apa saja?",
      3: "Pakai π = 22/7 untuk hitung 2 lingkaran + selimutnya!",
      4: "Kenapa π = 22/7 pas banget buat bedug ini?",
    },
    hintLadder: {
      1: [
        "Putar bedug 3D-nya! Kedua ujungnya bulat kembar dan disambungkan badan lengkung. Bangun ruang sisi lengkung apa namanya?",
        "Contoh lain yang mirip banget misalnya drum atau kaleng susu dengan alas & tutup lingkaran sejajar. Namanya apa ya?",
        "Nama bangun ruang sisi lengkungnya berawalan huruf 'T'—ya, 't...g'! Coba ketik!",
      ],
      2: [
        "Klik tab 'Jaring-jaring'! Keren kan bentuknya saat dibuka: ada dua bangun bulat di atas-bawah dan satu lembaran tengah. Bangun datar apa saja itu?",
        "Lembaran selimut bedug kalau digunting lurus memanjang dan dibentangkan di lantai ternyata berbentuk persegi panjang lho! Jadi ada berapa lingkaran dan berapa selimut?",
        "Susunan pernis luar bedug terdiri dari 2 tutup lingkaran + 1 selimut (persegi panjang). Coba tuliskan kombinasi itu!",
      ],
      3: [
        "Biar gampang pakai π = 22/7 karena r = 7 dm bisa langsung dibagi 7! Hitung dulu luas 2 tutup lingkaran: 2 × (22/7 × 7 × 7) ya.",
        "Untuk selimut persegi panjangnya, lebarnya = tinggi 10 dm, sedangkan panjangnya = keliling lingkaran (2 × 22/7 × 7). Ketemu berapa keliling & luas selimutnya?",
        "Sekarang tinggal gabungkan luas 2 lingkaran + luas selimut persegi panjangnya! Berapa total dm² pernis seluruh bedug?",
      ],
      4: [
        "Hebat! Coba perhatikan jari-jari bedugnya r = 7 dm. Kenapa soal memilih π = 22/7 daripada 3,14 di sini?",
        "Selain r = 7 yang habis dibagi 7, bayangkan juga cara panjang selimut didapat: dari keliling lingkaran tutupnya ya kan?",
        "Tuliskan kesimpulan singkatmu: kenapa π = 22/7 memudahkan hitungan atau kenapa semua 3 bidang bedug ikut dipernis!",
      ],
    },
    fallbackHints: {
      1: "Yuk intip bedug Nusantara di model 3D! Kedua ujungnya berupa lingkaran kembar dengan badan melengkung. Bangun ruang apa namanya?",
      2: "Buka tab Jaring-jaring sebentar biar kebayang! Kalau kulit dan badan bedug dibentangkan datar, ada 2 bangun apa dan 1 selimut berbentuk apa?",
      3: "Enak nih angkanya! Karena r = 7 dm kelipatan 7, pakai π = 22/7 untuk cari luas 2 lingkaran lalu selimut (keliling × tinggi 10 dm). Berapa hasilmu?",
      4: "Sedikit lagi beres! Jelaskan dengan singkat kenapa π = 22/7 cocok untuk jari-jari 7 dm atau kenapa ketiga bagian bedug ikut dihitung semua?",
    },
    antiSpoilerReply: {
      1: "Asik! Amati kedua sisi tutupnya yang bulat di model 3D—kira-kira bangun ruang sisi lengkung apa namanya?",
      2: "Buka tab Jaring-jaring yuk biar gampang! Ada berapa tutup lingkaran dan berbentuk apa lembaran selimut tengahnya saat dibuka?",
      3: "Jangan asal tebak dulu ya—karena r = 7 dm, coba hitung dulu keliling lingkarannya memakai 2 × 22/7 × 7! Berapa hasilnya?",
      4: "Keren banget! Sebagai penutup, jelaskan singkat alasan pemakaian π = 22/7 pada bedug ini ya?",
    },
    followUpQuestions: {
      1: "Bedug dengan dua ujung lingkaran dan badan lengkung ini termasuk bangun ruang apa?",
      2: "Saat jaring-jaring bedug dibuka, ada 2 bangun datar apa dan selimut berbentuk apa?",
      3: "Dengan r = 7 dm dan t = 10 dm (π = 22/7), berapa luas 2 lingkaran atau luas selimutnya?",
      4: "Kenapa π = 22/7 lebih praktis dipakai untuk bedug ini, atau mengapa semua sisi dihitung?",
    },
    reflections: [
      "Kenapa panjang selimut tabung pada jaring-jaring selalu sama dengan keliling tutup lingkarannya?",
      "Seandainya yang dipernis hanya badan kayu samping tanpa kulit tutupnya, bagian mana yang dikurangi?",
      "Apa manfaat memakai π = 22/7 ketika jari-jari adalah kelipatan 7?",
    ],
    leakRules: [
      { leak: /\btabung\b/i, spoken: /\btabung\b/i, minStep: 2 },
      { leak: /\b(?:748|tujuh\s+ratus\s+empat\s+puluh\s+delapan)\b/i, spoken: /\b748\b/, minStep: 4 },
      { leak: /\b(?:440|empat\s+ratus\s+empat\s+puluh)\b/i, spoken: /\b440\b/, minStep: 3 },
      { leak: /\b(?:308|tiga\s+ratus\s+delapan)\b/i, spoken: /\b308\b/, minStep: 3 },
      { leak: /\b(?:154|seratus\s+lima\s+puluh\s+empat)\b/i, spoken: /\b154\b/, minStep: 3 },
    ],
  },
};

export function resolveTopic(raw?: string | null): TopicSpec {
  const key = (raw ?? "kampung_naga").trim().toLowerCase() as TopicId;
  return TOPICS[key] ?? TOPICS.kampung_naga;
}

function chronologicalCheck(
  step3Msgs: string[],
  firstRe: RegExp,
  finalRe: RegExp,
): boolean {
  let firstIdx = -1;
  let finalIdx = -1;
  for (let i = 0; i < step3Msgs.length; i++) {
    const s = step3Msgs[i].toLowerCase();
    if (firstIdx === -1 && firstRe.test(s)) firstIdx = i;
    if (finalRe.test(s)) finalIdx = i;
  }
  return firstIdx !== -1 && finalIdx >= firstIdx;
}

export function advanceStep(
  topic: TopicSpec,
  step: number,
  stageMessages: string[],
  latestMessage: string,
): number {
  const stageSpoken = [...stageMessages, latestMessage].join(" ").toLowerCase();
  const ordered = [...stageMessages, latestMessage];
  const has = (re: RegExp) => re.test(stageSpoken);

  if (topic.id === "kampung_naga") {
    if (step === 1) return has(/prisma/) && has(/segitiga/) ? 2 : 1;
    if (step === 2) {
      const triangles = has(new RegExp(`${NUM2}\\s*segitiga`)) || has(/dua\s+bidang\s+segitiga/);
      const rects = has(new RegExp(`${NUM2}\\s*${RECT_RE}`)) || has(/dua\s+(?:bidang\s+)?persegi/);
      return triangles && rects ? 3 : 2;
    }
    if (step === 3) {
      return chronologicalCheck(
        ordered,
        /(?:\b5\b|\b5(?=\s*m\b|m\b)|\blima\b)/,
        /(?:\b124\b|\b124(?=\s*m|m))/,
      )
        ? 4
        : 3;
    }
    if (step === 4) {
      const mentionsArea = has(/(plafon|langit-langit|alas|dasar|bawah)/);
      const givesReason = has(/(tidak|nggak|gak|enggak|bukan|karena|soalnya|sebab|dalam\s*rumah)/);
      return mentionsArea && givesReason ? 5 : 4;
    }
  }

  if (topic.id === "pendopo_joglo") {
    if (step === 1) return has(/limas/) ? 2 : 1;
    if (step === 2) {
      return has(new RegExp(NUM4)) && has(/segitiga/) ? 3 : 2;
    }
    if (step === 3) {
      return chronologicalCheck(
        ordered,
        /(?:\b5\b|\b5(?=\s*m\b|m\b)|\b20\b|\blima\b)/,
        /(?:\b80\b|\b80(?=\s*m|m))/,
      )
        ? 4
        : 3;
    }
    if (step === 4) {
      const mentionsBase = has(/(plafon|alas|dasar|bawah|persegi|ruang)/);
      const givesReason = has(/(tidak|nggak|gak|enggak|bukan|karena|soalnya|sebab|terbuka)/);
      return mentionsBase && givesReason ? 5 : 4;
    }
  }

  if (topic.id === "candi_borobudur") {
    if (step === 1) return has(/balok/) ? 2 : 1;
    if (step === 2) {
      const mentions5 =
        (has(new RegExp(NUM5)) && has(/(?:sisi|bidang|persegi|permukaan)/)) ||
        (has(/atas/) && has(/(?:samping|dinding)/));
      return mentions5 ? 3 : 2;
    }
    if (step === 3) {
      return chronologicalCheck(
        ordered,
        /(?:\b24\b|\b36\b|\b18\b|\b12\b)/,
        /(?:\b84\b|\b84(?=\s*m|m))/,
      )
        ? 4
        : 3;
    }
    if (step === 4) {
      const mentionsGround = has(/(tanah|alas|dasar|bawah|nempel|menempel|tertutup)/);
      const givesReason = has(/(tidak|nggak|gak|enggak|bukan|karena|soalnya|sebab|tanah)/);
      return mentionsGround && givesReason ? 5 : 4;
    }
  }

  if (topic.id === "bedug_tabung") {
    if (step === 1) return has(/(tabung|silinder)/) ? 2 : 1;
    if (step === 2) {
      const circles = has(/(?:2|dua)?\s*lingkaran/) || has(/tutup/);
      const body = has(/selimut/) || has(new RegExp(RECT_RE));
      return circles && body ? 3 : 2;
    }
    if (step === 3) {
      return chronologicalCheck(
        ordered,
        /(?:\b440\b|\b308\b|\b154\b|\b44\b)/,
        /(?:\b748\b|\b748(?=\s*dm|dm))/,
      )
        ? 4
        : 3;
    }
    if (step === 4) {
      const explains =
        has(/(kelipatan|habis|dibagi|7|keliling|semua|tutup|selimut|22\/7|pernis|karena|soalnya)/) &&
        latestMessage.trim().length >= 8;
      return explains ? 5 : 4;
    }
  }

  return step;
}

export function leaksKey(
  topic: TopicSpec,
  reply: string,
  spokenText: string,
  step = 1,
): boolean {
  return topic.leakRules.some((rule) => {
    if (!rule.leak.test(reply)) return false;
    if (rule.minStep && step < rule.minStep) return true;
    return !rule.spoken.test(spokenText);
  });
}
