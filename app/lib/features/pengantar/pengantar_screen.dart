import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/topics.dart';
import '../../services/app_updater.dart';
import '../../state/session_controller.dart';
import '../../widgets/rumah_adat.dart';
import '../../widgets/update_sheet.dart';
import '../../widgets/vel_buttons.dart';
import '../../widgets/vel_mascot.dart';
import '../scan/scan_screen.dart';

class PengantarScreen extends ConsumerWidget {
  const PengantarScreen({super.key, this.resume = false});

  static const route = '/pengantar';

  final bool resume;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(velControllerProvider);
    final session = state.session;
    final topic = state.activeTopic;
    final progress = state.progressByTopic[topic.id.wire];
    final currentStep = progress?.step ?? session?.step ?? 1;
    final isDark = VelColors.isDark(context);
    final muted = VelColors.mutedOf(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              VelPill(
                                label: session?.className ?? 'Kelas',
                                background: isDark ? VelColors.hutanSoft : VelColors.mintSoft,
                                foreground: isDark ? VelColors.mint : VelColors.daun,
                                icon: Icons.groups_outlined,
                              ),
                              if (session != null)
                                VelPill(
                                  label: 'Hai, ${session.alias}!',
                                  background: isDark
                                      ? VelColors.darkCard
                                      : const Color(0x140F3D2E),
                                  foreground: VelColors.onSurfaceOf(context),
                                  icon: Icons.face_outlined,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const VelAudioToggleButton(),
                      ],
                    ),
                    if (ref.watch(velUpdateProvider).hasUpdate &&
                        !ref.watch(velUpdateProvider).dismissed) ...[
                      const SizedBox(height: 12),
                      const VelUpdateBanner(),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Pilih soal bangun ruang',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final t in VelTopics.all) ...[
                            _TopicSelectorCard(
                              topic: t,
                              selected: t.id == topic.id,
                              completed: state.progressByTopic[t.id.wire]?.completed ?? false,
                              step: state.progressByTopic[t.id.wire]?.step ?? 1,
                              busy: state.topicBusy && t.id == topic.id,
                              onTap: state.topicBusy
                                  ? null
                                  : () => ref.read(velControllerProvider.notifier).selectTopic(t.id.wire),
                            ),
                            if (t != VelTopics.all.last) const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(VelRadius.cardLarge),
                      child: AspectRatio(
                        aspectRatio: 1.55,
                        child: RumahAdat(topic: topic.id.wire, scenic: true),
                      ),
                    ),
                    const SizedBox(height: 14),
                    VelPill(
                      label: '${topic.shapeName} · ${topic.cultureTag}',
                      background: isDark ? VelColors.hutanSoft : VelColors.mintSoft,
                      foreground: isDark ? VelColors.mint : VelColors.daun,
                      icon: Icons.architecture_rounded,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      topic.missionHeadline,
                      style: Theme.of(context).textTheme.displayLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      topic.missionDesc,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: VelColors.onSurfaceOf(context).withValues(alpha: 0.88),
                          ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        for (int i = 0; i < topic.measures.length; i++) ...[
                          Expanded(
                            child: _MeasureCard(
                              value: topic.measures[i].value,
                              unit: topic.measures[i].unit,
                              label: topic.measures[i].label,
                            ),
                          ),
                          if (i < topic.measures.length - 1) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    VelCompanionCard(
                      mood: (progress?.completed ?? false)
                          ? VelMood.celebrating
                          : VelMood.guiding,
                      message: (progress?.completed ?? false)
                          ? 'Soal ${topic.title} sudah selesai! Kamu boleh melihat ulang atau pilih soal lain.'
                          : 'Aku VEL! Yuk buka ${topic.title} dan amati sisi-sisinya di 3D bareng-bareng.',
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? VelColors.darkCard : VelColors.mintSoft,
                        borderRadius: BorderRadius.circular(VelRadius.card),
                        border: Border.all(
                          color: isDark
                              ? VelColors.darkBorder
                              : VelColors.mint.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.print_outlined,
                            size: 18,
                            color: VelColors.accentTextOf(context),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sudah cetak marker 12 cm? Pakai kamera AR untuk menampilkannya. Kalau belum ada, langsung buka model 3D saja.',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: VelColors.accentTextOf(context),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if ((resume || currentStep > 1 || (progress?.completed ?? false)) && session != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(
                            (progress?.completed ?? false)
                                ? Icons.verified_rounded
                                : Icons.history_rounded,
                            size: 16,
                            color: VelColors.accentTextOf(context),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              (progress?.completed ?? false)
                                  ? 'Soal ${topic.shortShape.toLowerCase()} sudah selesai! Kamu tetap bisa melihatnya ulang.'
                                  : 'Progres tersimpan · langkah $currentStep dari 4',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: VelColors.accentTextOf(context),
                                    fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                16 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: VelColors.surfaceOf(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
                boxShadow: const [
                  BoxShadow(color: Color(0x140F3D2E), blurRadius: 18, offset: Offset(0, -6)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VelPrimaryButton(
                    label: 'Buka kamera AR',
                    icon: Icons.photo_camera_outlined,
                    loading: state.topicBusy,
                    onPressed: state.topicBusy
                        ? null
                        : () => Navigator.of(context).pushNamed(ScanScreen.route),
                  ),
                  const SizedBox(height: 10),
                  VelGhostButton(
                    label: 'Lihat model 3D langsung',
                    icon: Icons.threed_rotation_outlined,
                    onPressed: state.topicBusy
                        ? null
                        : () => Navigator.of(context).pushNamed(
                              ScanScreen.route,
                              arguments: true,
                            ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicSelectorCard extends StatelessWidget {
  const _TopicSelectorCard({
    required this.topic,
    required this.selected,
    required this.completed,
    required this.step,
    required this.busy,
    required this.onTap,
  });

  final VelTopic topic;
  final bool selected;
  final bool completed;
  final int step;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    final bg = selected
        ? (isDark ? VelColors.hutanSoft : VelColors.mintSoft)
        : VelColors.cardOf(context);
    final borderColor = selected
        ? (isDark ? VelColors.mint : VelColors.daun)
        : VelColors.borderOf(context);
    final accent = isDark ? VelColors.mint : VelColors.daun;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Pilih soal ${topic.title} (${topic.shortShape})',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(VelRadius.card),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 168, maxWidth: 268, minHeight: 58),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(VelRadius.card),
                border: Border.all(color: borderColor, width: selected ? 1.8 : 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      topic.heroImagePath,
                      width: 48,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 48,
                        height: 36,
                        color: VelColors.hutanSoft,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                topic.shortShape,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: selected ? accent : VelColors.mutedOf(context),
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (busy)
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                              )
                            else if (completed)
                              Icon(Icons.check_circle_rounded, size: 14, color: accent)
                            else if (step > 1)
                              Text(
                                '$step/4',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          topic.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: VelColors.onSurfaceOf(context),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MeasureCard extends StatelessWidget {
  const _MeasureCard({required this.value, required this.unit, required this.label});

  final String value;
  final String unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    final muted = VelColors.mutedOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: VelColors.cardOf(context),
        borderRadius: BorderRadius.circular(VelRadius.card),
        border: Border.all(color: VelColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontSize: 26),
                ),
                TextSpan(
                  text: ' $unit',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: VelColors.accentTextOf(context),
                ),
          ),
        ],
      ),
    );
  }
}
