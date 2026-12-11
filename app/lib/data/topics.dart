import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'models.dart';

enum VelTopicId {
  kampungNaga('kampung_naga'),
  pendopoJoglo('pendopo_joglo'),
  candiBorobudur('candi_borobudur'),
  bedugTabung('bedug_tabung');

  const VelTopicId(this.wire);
  final String wire;

  static VelTopicId fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in values) {
      if (v.wire == normalized) return v;
    }
    return kampungNaga;
  }
}

class VelMeasureItem {
  const VelMeasureItem({required this.value, required this.unit, required this.label});
  final String value;
  final String unit;
  final String label;
}

class VelLegendItem {
  const VelLegendItem({required this.color, required this.label});
  final Color color;
  final String label;
}

class VelTopic {
  const VelTopic({
    required this.id,
    required this.shortShape,
    required this.title,
    required this.shapeName,
    required this.cultureTag,
    required this.missionHeadline,
    required this.missionDesc,
    required this.scanCaption,
    required this.measures,
    required this.legends,
    required this.unit,
    required this.exploreTitle,
    required this.explodeButtonLabel,
    required this.assembleButtonLabel,
    required this.explodedHint,
    required this.netOpenedHint,
    required this.netClosedHint,
    required this.summaryTitle,
    required this.summarySubtitle,
    required this.fallbackSummary,
  });

  final VelTopicId id;
  final String shortShape;
  final String title;
  final String shapeName;
  final String cultureTag;
  final String missionHeadline;
  final String missionDesc;
  final String scanCaption;
  final List<VelMeasureItem> measures;
  final List<VelLegendItem> legends;
  final String unit;
  final String exploreTitle;
  final String explodeButtonLabel;
  final String assembleButtonLabel;
  final String explodedHint;
  final String netOpenedHint;
  final String netClosedHint;
  final String summaryTitle;
  final String summarySubtitle;
  final VelSummary fallbackSummary;

  String get heroImagePath => 'assets/images/hero_${id.wire}.png';

  String greetingFor(String alias) {
    final name = alias.trim().isEmpty ? 'kawan' : alias.trim();
    return switch (id) {
      VelTopicId.kampungNaga =>
        'Halo $name! Aku Kak VEL. Kita akan menghitung luas penutup ijuk pada atap rumah Kampung Naga. '
            'Coba putar model 3D atapnya dan amati sisi depan-belakang: bangun ruang apa bentuk atap ini?',
      VelTopicId.pendopoJoglo =>
        'Halo $name! Aku Kak VEL. Kali ini kita hitung luas genteng untuk atap Pendopo Joglo. '
            'Lihat model 3D yang alasnya persegi dan meruncing ke puncak: bangun ruang apa namanya?',
      VelTopicId.candiBorobudur =>
        'Halo $name! Aku Kak VEL. Yuk kita hitung luas permukaan batu undakan Candi Borobudur yang berukuran 6 × 4 × 3 m. '
            'Amati model 3D batunya: bangun ruang apa ini?',
      VelTopicId.bedugTabung =>
        'Halo $name! Aku Kak VEL. Sekarang kita hitung luas luar bedug masjid untuk takaran pernis. '
            'Putar bedug 3D-nya dan lihat kedua ujungnya yang bulat kembar: bangun ruang sisi lengkung apa ini?',
    };
  }
}

abstract final class VelTopics {
  static const all = <VelTopic>[
    kampungNaga,
    pendopoJoglo,
    candiBorobudur,
    bedugTabung,
  ];

  static VelTopic of(String? wire) => switch (VelTopicId.fromWire(wire)) {
        VelTopicId.kampungNaga => kampungNaga,
        VelTopicId.pendopoJoglo => pendopoJoglo,
        VelTopicId.candiBorobudur => candiBorobudur,
        VelTopicId.bedugTabung => bedugTabung,
      };

  static const kampungNaga = VelTopic(
    id: VelTopicId.kampungNaga,
    shortShape: 'Prisma',
    title: 'Atap Kampung Naga',
    shapeName: 'Prisma Segitiga',
    cultureTag: 'Tasikmalaya',
    missionHeadline: 'Hitung luas ijuk\natap Kampung Naga',
    missionDesc:
        'Atap rumah adat Kampung Naga berbentuk prisma segitiga. '
        'Hitung luas penutup ijuk luarnya — bagian plafon bawah tidak ikut ditutup.',
    scanCaption: 'Prisma segitiga · alas 6 m · tinggi 4 m · panjang 10 m',
    measures: [
      VelMeasureItem(value: '6', unit: 'm', label: 'alas'),
      VelMeasureItem(value: '4', unit: 'm', label: 'tinggi'),
      VelMeasureItem(value: '10', unit: 'm', label: 'panjang'),
    ],
    legends: [
      VelLegendItem(color: VelColors.mint, label: '2 segitiga depan-belakang'),
      VelLegendItem(color: VelColors.ijuk, label: '2 bidang miring ijuk'),
    ],
    unit: 'm²',
    exploreTitle: 'Eksplorasi atap',
    explodeButtonLabel: 'Bongkar atapnya',
    assembleButtonLabel: 'Rapikan atap',
    explodedHint: 'Atap dibongkar: cek tiap sisi ijuk & bagian plafon yang kosong!',
    netOpenedHint: 'Jaring-jaring terbuka: 2 segitiga + 2 bidang miring ijuk.',
    netClosedHint: 'Jaring-jaring dirapatkan untuk membandingkan sisinya.',
    summaryTitle: 'Luas ijuk atap selesai dihitung',
    summarySubtitle: 'Rincian luas penutup ijuk atap Kampung Naga tanpa alas dan plafon.',
    fallbackSummary: VelSummary(
      topic: 'kampung_naga',
      title: 'Atap Kampung Naga',
      unit: 'm²',
      roofArea: 124,
      breakdown: [
        VelBreakdownItem(label: 'Dua segitiga depan & belakang', detail: '2 x (1/2 x 6 x 4)', area: 24),
        VelBreakdownItem(label: 'Dua bidang miring ijuk', detail: '2 x (5 x 10)', area: 100),
        VelBreakdownItem(label: 'Total luas ijuk atap', detail: 'tanpa alas & plafon', area: 124),
      ],
      hintCount: 0,
      reflection: 'Kenapa sih bidang alas atau plafon nggak ikut dihitung saat pasang ijuk?',
      completed: false,
      step: 4,
    ),
  );

  static const pendopoJoglo = VelTopic(
    id: VelTopicId.pendopoJoglo,
    shortShape: 'Limas',
    title: 'Atap Pendopo Joglo',
    shapeName: 'Limas Segiempat',
    cultureTag: 'Arsitektur Jawa',
    missionHeadline: 'Hitung genteng atap\npendopo joglo',
    missionDesc:
        'Atap utama pendopo berbentuk limas segiempat beralas 8 × 8 m dan tinggi 3 m. '
        'Hitung luas keempat sisi segitiga luarnya tanpa bagian plafon bawah.',
    scanCaption: 'Limas segiempat · alas 8 × 8 m · tinggi 3 m',
    measures: [
      VelMeasureItem(value: '8', unit: 'm', label: 'sisi alas'),
      VelMeasureItem(value: '3', unit: 'm', label: 'tinggi puncak'),
      VelMeasureItem(value: '4', unit: 'sisi', label: 'bidang miring'),
    ],
    legends: [
      VelLegendItem(color: VelColors.bambu, label: '4 sisi segitiga atap'),
      VelLegendItem(color: VelColors.mint, label: 'alas plafon (tidak ditutup)'),
    ],
    unit: 'm²',
    exploreTitle: 'Eksplorasi pendopo',
    explodeButtonLabel: 'Bongkar sisi atap',
    assembleButtonLabel: 'Satukan lagi',
    explodedHint: 'Sisi miring dibuka: perhatikan tinggi miringnya pakai Pythagoras!',
    netOpenedHint: 'Jaring-jaring terbuka: 4 kelopak segitiga sama kaki.',
    netClosedHint: 'Jaring-jaring dirapatkan untuk melihat bentuk piramidanya.',
    summaryTitle: 'Luas atap pendopo selesai',
    summarySubtitle: 'Rincian luas empat sisi segitiga atap Pendopo Joglo tanpa plafon.',
    fallbackSummary: VelSummary(
      topic: 'pendopo_joglo',
      title: 'Atap Pendopo Joglo',
      unit: 'm²',
      roofArea: 80,
      breakdown: [
        VelBreakdownItem(label: 'Satu segitiga sisi miring', detail: '1/2 x 8 x 5 (sisi miring 5 m)', area: 20),
        VelBreakdownItem(label: 'Empat sisi segitiga atap', detail: '4 x 20 (tanpa alas & plafon)', area: 80),
        VelBreakdownItem(label: 'Total luas genteng pendopo', detail: 'seluruh penutup atap', area: 80),
      ],
      hintCount: 0,
      reflection: 'Kenapa tinggi limas 3 m nggak bisa langsung dipakai sebagai tinggi segitiga pada rumus luas?',
      completed: false,
      step: 4,
    ),
  );

  static const candiBorobudur = VelTopic(
    id: VelTopicId.candiBorobudur,
    shortShape: 'Balok',
    title: 'Undakan Batu Candi',
    shapeName: 'Balok',
    cultureTag: 'Candi Borobudur',
    missionHeadline: 'Hitung pelapis batu\nundakan candi',
    missionDesc:
        'Undakan batu candi berukuran 6 × 4 × 3 m perlu dilapisi pelindung lumut. '
        'Hitung luas 5 sisi luar yang terlihat saja—sisi bawah yang menempel tanah tidak dilapisi.',
    scanCaption: 'Balok batu · panjang 6 m · lebar 4 m · tinggi 3 m',
    measures: [
      VelMeasureItem(value: '6', unit: 'm', label: 'panjang'),
      VelMeasureItem(value: '4', unit: 'm', label: 'lebar'),
      VelMeasureItem(value: '3', unit: 'm', label: 'tinggi'),
    ],
    legends: [
      VelLegendItem(color: VelColors.daun, label: '1 pelataran atas (6 × 4)'),
      VelLegendItem(color: VelColors.ijuk, label: '4 dinding samping tampak'),
    ],
    unit: 'm²',
    exploreTitle: 'Eksplorasi candi',
    explodeButtonLabel: 'Bongkar baloknya',
    assembleButtonLabel: 'Susun ulang',
    explodedHint: 'Balok dibongkar: 5 sisi dicat, sisi dasar menempel tanah kosong.',
    netOpenedHint: 'Jaring-jaring terbuka: 1 bidang atas + 4 dinding samping.',
    netClosedHint: 'Jaring-jaring dilipat mendekati bentuk balok aslinya.',
    summaryTitle: 'Luas batu candi selesai',
    summarySubtitle: 'Rincian luas lima sisi luar undakan batu Candi Borobudur.',
    fallbackSummary: VelSummary(
      topic: 'candi_borobudur',
      title: 'Undakan Batu Candi',
      unit: 'm²',
      roofArea: 84,
      breakdown: [
        VelBreakdownItem(label: 'Bidang pelataran atas', detail: '6 x 4', area: 24),
        VelBreakdownItem(label: 'Dinding depan & belakang', detail: '2 x (6 x 3)', area: 36),
        VelBreakdownItem(label: 'Dinding kiri & kanan', detail: '2 x (4 x 3)', area: 24),
        VelBreakdownItem(label: 'Total permukaan anti-lumut', detail: '5 sisi tanpa dasar tanah', area: 84),
      ],
      hintCount: 0,
      reflection: 'Kenapa penting banget cek konteks nyata sebelum asal pakai rumus luas permukaan lengkap balok?',
      completed: false,
      step: 4,
    ),
  );

  static const bedugTabung = VelTopic(
    id: VelTopicId.bedugTabung,
    shortShape: 'Tabung',
    title: 'Bedug Masjid',
    shapeName: 'Tabung',
    cultureTag: 'Sisi Lengkung',
    missionHeadline: 'Hitung pernis badan\ndan kulit bedug',
    missionDesc:
        'Sebuah bedug berbentuk tabung berjari-jari 7 dm dan tinggi 10 dm akan dipernis seluruh bagian luarnya. '
        'Hitung luas kedua tutup lingkaran dan selimutnya dengan π = 22/7.',
    scanCaption: 'Tabung · jari-jari 7 dm · tinggi 10 dm · π = 22/7',
    measures: [
      VelMeasureItem(value: '7', unit: 'dm', label: 'jari-jari'),
      VelMeasureItem(value: '10', unit: 'dm', label: 'tinggi'),
      VelMeasureItem(value: '22/7', unit: 'π', label: 'konstanta'),
    ],
    legends: [
      VelLegendItem(color: VelColors.bambu, label: '2 tutup kulit lingkaran'),
      VelLegendItem(color: VelColors.ijuk, label: '1 selimut badan bedug'),
    ],
    unit: 'dm²',
    exploreTitle: 'Eksplorasi bedug',
    explodeButtonLabel: 'Buka tutup & selimut',
    assembleButtonLabel: 'Pasang lagi',
    explodedHint: 'Bedug dibuka: bayangkan panjang selimut = keliling lingkarannya!',
    netOpenedHint: 'Jaring-jaring terbuka: 2 tutup lingkaran + 1 persegi panjang selimut.',
    netClosedHint: 'Jaring-jaring digulung kembali menjadi badan bedug.',
    summaryTitle: 'Luas permukaan bedug selesai',
    summarySubtitle: 'Rincian luas dua tutup lingkaran dan selimut badan Bedug Masjid.',
    fallbackSummary: VelSummary(
      topic: 'bedug_tabung',
      title: 'Bedug Masjid',
      unit: 'dm²',
      roofArea: 748,
      breakdown: [
        VelBreakdownItem(label: 'Dua tutup lingkaran', detail: '2 x (22/7 x 7 x 7)', area: 308),
        VelBreakdownItem(label: 'Selimut lengkung bedug', detail: '2 x (22/7 x 7 x 10)', area: 440),
        VelBreakdownItem(label: 'Total permukaan bedug', detail: 'selimut + 2 tutup lingkaran', area: 748),
      ],
      hintCount: 0,
      reflection: 'Kenapa panjang selimut tabung pada jaring-jaring selalu sama dengan keliling tutup lingkarannya?',
      completed: false,
      step: 4,
    ),
  );
}
