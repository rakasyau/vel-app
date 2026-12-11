import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/topics.dart';
import '../../state/session_controller.dart';
import '../../widgets/vel_buttons.dart';
import '../masuk/masuk_screen.dart';
import '../pengantar/pengantar_screen.dart';

class RingkasanScreen extends ConsumerStatefulWidget {
  const RingkasanScreen({super.key});

  static const route = '/ringkasan';

  @override
  ConsumerState<RingkasanScreen> createState() => _RingkasanScreenState();
}

class _RingkasanScreenState extends ConsumerState<RingkasanScreen> {
  VelSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final summary = await ref.read(velControllerProvider.notifier).loadSummary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    });
  }

  Future<void> _finish() async {
    await ref.read(velControllerProvider.notifier).leaveClass();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MasukScreen()),
      (_) => false,
    );
  }

  void _tryAnotherTopic() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const PengantarScreen(resume: true)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(velControllerProvider);
    final summary = _summary ?? state.summary;
    final topic = VelTopics.of(summary?.topic ?? state.topicId);
    final muted = VelColors.mutedOf(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _loading || summary == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  24 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      topic.summaryTitle,
                      style: Theme.of(context).textTheme.displayLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      topic.summarySubtitle,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: muted),
                    ),
                    const SizedBox(height: 22),
                    _AreaHero(area: summary.roofArea, unit: summary.unit, topic: topic),
                    const SizedBox(height: 18),
                    _BreakdownCard(items: summary.breakdown, unit: summary.unit),
                    const SizedBox(height: 14),
                    _StatsRow(
                      hintCount: summary.hintCount,
                      step: summary.step,
                      completed: summary.completed,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: VelColors.cardOf(context),
                        borderRadius: BorderRadius.circular(VelRadius.cardLarge),
                        border: Border.all(color: VelColors.borderOf(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.psychology_alt_outlined,
                                size: 18,
                                color: VelColors.accentTextOf(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Yuk renungkan sebentar',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            summary.reflection,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ceritain juga alasanmu ke guru atau teman sekelas ya!',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    VelPrimaryButton(
                      label: 'Pilih soal lain',
                      icon: Icons.grid_view_rounded,
                      onPressed: _tryAnotherTopic,
                    ),
                    const SizedBox(height: 10),
                    VelGhostButton(
                      label: 'Selesai & keluar sesi',
                      icon: Icons.logout_rounded,
                      onPressed: _finish,
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        'Progres & obrolanmu tersimpan rapi biar gurumu gampang membantu.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _AreaHero extends StatelessWidget {
  const _AreaHero({required this.area, required this.unit, required this.topic});

  final num area;
  final String unit;
  final VelTopic topic;

  String get _subtitle => switch (topic.id) {
        VelTopicId.kampungNaga => 'Tanpa bidang alas dan plafon',
        VelTopicId.pendopoJoglo => '4 sisi segitiga miring tanpa alas plafon',
        VelTopicId.candiBorobudur => '5 sisi tampak tanpa dasar tanah',
        VelTopicId.bedugTabung => '2 tutup lingkaran + selimut tabung',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [VelColors.hutan, VelColors.daun],
        ),
        borderRadius: BorderRadius.circular(VelRadius.cardLarge),
        boxShadow: const [
          BoxShadow(color: Color(0x330F3D2E), blurRadius: 24, offset: Offset(0, 12)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: VelColors.bambu,
                  borderRadius: BorderRadius.circular(VelRadius.chip),
                ),
                child: Text(
                  'TOTAL LUAS · ${topic.shortShape.toUpperCase()}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VelColors.hutan,
                        letterSpacing: 1,
                      ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.roofing_outlined, size: 26, color: VelColors.mint),
            ],
          ),
          const SizedBox(height: 18),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: area.round().toString(),
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 62,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -2,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: VelColors.mint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.80),
                ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.items, required this.unit});

  final List<VelBreakdownItem> items;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    final muted = VelColors.mutedOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
      decoration: BoxDecoration(
        color: VelColors.cardOf(context),
        borderRadius: BorderRadius.circular(VelRadius.cardLarge),
        border: Border.all(color: VelColors.borderOf(context)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Container(
                    height: 34,
                    width: 34,
                    decoration: BoxDecoration(
                      color: i == items.length - 1
                          ? VelColors.bambu
                          : (isDark ? VelColors.hutanSoft : VelColors.mintSoft),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      i == items.length - 1 ? Icons.roofing_outlined : Icons.crop_square_rounded,
                      size: 16,
                      color: i == items.length - 1
                          ? VelColors.hutan
                          : VelColors.onSurfaceOf(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].label,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                        ),
                        Text(
                          items[i].detail,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${items[i].area.round()} $unit',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: VelColors.accentTextOf(context),
                        ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.hintCount,
    required this.step,
    required this.completed,
  });

  final int hintCount;
  final int step;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Stat(
            icon: Icons.lightbulb_outline,
            value: '$hintCount',
            label: 'petunjuk dipakai',
            tint: VelColors.bambu,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Stat(
            icon: Icons.stairs_outlined,
            value: completed ? '4/4' : '$step/4',
            label: 'langkah Polya',
            tint: VelColors.mint,
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    final muted = VelColors.mutedOf(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VelColors.cardOf(context),
        borderRadius: BorderRadius.circular(VelRadius.card),
        border: Border.all(color: VelColors.borderOf(context)),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: isDark ? 0.25 : 0.35),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: VelColors.onSurfaceOf(context)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
