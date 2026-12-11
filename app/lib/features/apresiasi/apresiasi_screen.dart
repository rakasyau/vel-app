import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/topics.dart';
import '../../services/vel_audio.dart';
import '../../state/session_controller.dart';
import '../../widgets/vel_buttons.dart';
import '../../widgets/vel_mascot.dart';
import '../masuk/masuk_screen.dart';
import '../pengantar/pengantar_screen.dart';
import '../ringkasan/ringkasan_screen.dart';

class ApresiasiScreen extends ConsumerStatefulWidget {
  const ApresiasiScreen({super.key, this.preferNextTopic = false});

  static const route = '/apresiasi';

  final bool preferNextTopic;

  @override
  ConsumerState<ApresiasiScreen> createState() => _ApresiasiScreenState();
}

class _ApresiasiScreenState extends ConsumerState<ApresiasiScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(velAudioProvider.notifier).play(VelSfx.celebrate);
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _goNextTopic(VelTopic? nextTopic) async {
    ref.read(velAudioProvider.notifier).play(VelSfx.tap);
    if (nextTopic != null) {
      await ref.read(velControllerProvider.notifier).selectTopic(nextTopic.id.wire);
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const PengantarScreen(resume: true)),
      (_) => false,
    );
  }

  Future<void> _finishAndExit() async {
    ref.read(velAudioProvider.notifier).play(VelSfx.tap);
    await ref.read(velControllerProvider.notifier).leaveClass();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MasukScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(velControllerProvider);
    final topic = state.activeTopic;
    final alias = state.session?.alias ?? 'Sobat VEL';
    final isDark = VelColors.isDark(context);
    final muted = VelColors.mutedOf(context);
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final completedCount = VelTopics.all.where((t) {
      if (t.id == topic.id && state.completed) return true;
      return state.progressByTopic[t.id.wire]?.completed ?? false;
    }).length;

    VelTopic? nextTopic;
    for (final t in VelTopics.all) {
      final done = (t.id == topic.id && state.completed) ||
          (state.progressByTopic[t.id.wire]?.completed ?? false);
      if (!done) {
        nextTopic = t;
        break;
      }
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confetti,
                builder: (_, _) => CustomPaint(
                  painter: _ConfettiPainter(
                    progress: reduceMotion ? 0.25 : _confetti.value,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: VelPill(
                      label: 'SOAL SELESAI · 4/4 LANGKAH POLYA',
                      background: VelColors.bambu,
                      foreground: VelColors.hutan,
                      icon: Icons.emoji_events_rounded,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: VelMascot(
                      mood: VelMood.celebrating,
                      size: 148,
                      onTap: () => ref.read(velAudioProvider.notifier).play(VelSfx.celebrate),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Selamat, $alias!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kamu sudah menuntaskan soal ${topic.title} (${topic.shapeName}) sampai akhir dengan teliti.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [VelColors.hutan, VelColors.daun],
                      ),
                      borderRadius: BorderRadius.circular(VelRadius.cardLarge),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x330F3D2E),
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: i == 1 ? 38 : 30,
                                  color: VelColors.bambu,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          topic.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Semua langkah Polya beres tanpa menyerah. VEL bangga sama usahamu!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.86),
                              ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _BadgeStat(
                                value: '4/4',
                                label: 'Langkah',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BadgeStat(
                                value: '${state.hintCount}',
                                label: 'Petunjuk',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BadgeStat(
                                value: '$completedCount/${VelTopics.all.length}',
                                label: 'Soal',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (widget.preferNextTopic && nextTopic != null) ...[
                    VelPrimaryButton(
                      label: 'Lanjut: ${nextTopic.title}',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => _goNextTopic(nextTopic),
                    ),
                    const SizedBox(height: 10),
                    VelGhostButton(
                      label: 'Lihat rincian hasil & refleksi',
                      icon: Icons.receipt_long_rounded,
                      onPressed: () {
                        ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                        Navigator.of(context).pushNamed(RingkasanScreen.route);
                      },
                    ),
                  ] else ...[
                    VelPrimaryButton(
                      label: 'Lihat rincian hasil & refleksi',
                      icon: Icons.receipt_long_rounded,
                      onPressed: () {
                        ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                        Navigator.of(context).pushNamed(RingkasanScreen.route);
                      },
                    ),
                    const SizedBox(height: 10),
                    VelGhostButton(
                      label: nextTopic != null
                          ? 'Lanjut: ${nextTopic.title}'
                          : 'Pilih soal lain',
                      icon: Icons.grid_view_rounded,
                      onPressed: () => _goNextTopic(nextTopic),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: _finishAndExit,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(
                        'Keluar sesi kelas',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeStat extends StatelessWidget {
  const _BadgeStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: VelColors.bambu,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.90),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.isDark});

  final double progress;
  final bool isDark;

  static const _colors = [
    VelColors.bambu,
    VelColors.mint,
    VelColors.daun,
    Color(0xFFFF8A65),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    for (var i = 0; i < 24; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble();
      final speed = 0.65 + rng.nextDouble() * 0.7;
      final y = ((baseY + progress * speed) % 1.0) * size.height;
      final sway = math.sin(progress * 2 * math.pi + i) * 14;
      final radius = 3.5 + rng.nextDouble() * 4.5;
      final color = _colors[i % _colors.length].withValues(alpha: isDark ? 0.30 : 0.36);

      canvas.save();
      canvas.translate(baseX + sway, y);
      canvas.rotate(progress * 4 * math.pi + i);
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: radius * 2.1, height: radius),
            const Radius.circular(2),
          ),
          Paint()..color = color,
        );
      } else {
        canvas.drawCircle(Offset.zero, radius * 0.75, Paint()..color = color);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress || old.isDark != isDark;
}
