import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../services/vel_audio.dart';
import '../../state/session_controller.dart';
import '../../widgets/prism_view.dart';
import '../../widgets/vel_buttons.dart';
import '../../widgets/vel_mascot.dart';
import '../tutor/tutor_screen.dart';

class EksplorasiScreen extends ConsumerStatefulWidget {
  const EksplorasiScreen({super.key});

  static const route = '/eksplorasi';

  @override
  ConsumerState<EksplorasiScreen> createState() => _EksplorasiScreenState();
}

class _EksplorasiScreenState extends ConsumerState<EksplorasiScreen> {
  bool _net = false;
  bool _exploded = false;
  bool _netOpened = true;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(velControllerProvider);
    final session = state.session;
    final topic = state.activeTopic;
    final currentStep = state.progressByTopic[topic.id.wire]?.step ?? session?.step ?? 1;
    final fromTutor = ModalRoute.of(context)?.settings.arguments == true;
    final isDark = VelColors.isDark(context);
    final muted = VelColors.mutedOf(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
              child: Row(
                children: [
                  SizedBox(
                    width: VelSpace.touch,
                    height: VelSpace.touch,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Kembali',
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topic.exploreTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          session == null
                              ? topic.title
                              : '${topic.title} · ${session.alias}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  VelPill(
                    label: 'Langkah $currentStep/4',
                    background: isDark ? VelColors.hutanSoft : VelColors.mintSoft,
                    foreground: isDark ? VelColors.mint : VelColors.daun,
                    icon: Icons.stairs_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _Tabs(
                net: _net,
                onChanged: (net) {
                  setState(() => _net = net);
                  ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                  ref.read(velControllerProvider.notifier).recordEvent(
                    net ? 'net_opened' : 'model_opened',
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  decoration: BoxDecoration(
                    color: VelColors.cardOf(context),
                    borderRadius: BorderRadius.circular(VelRadius.cardLarge),
                    border: Border.all(color: VelColors.borderOf(context)),
                    boxShadow: isDark
                        ? null
                        : const [
                            BoxShadow(color: Color(0x120F3D2E), blurRadius: 22, offset: Offset(0, 8)),
                          ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: _net
                              ? NetView(topic: topic.id.wire, opened: _netOpened)
                              : PrismView(
                                  topic: topic.id.wire,
                                  exploded: _exploded,
                                  darkBackdrop: isDark,
                                ),
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: VelColors.borderOf(context))),
                        ),
                        child: Row(
                          children: [
                            VelMascot(
                              mood: (_net || _exploded)
                                  ? VelMood.celebrating
                                  : VelMood.guiding,
                              size: 46,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _net
                                    ? (_netOpened ? topic.netOpenedHint : topic.netClosedHint)
                                    : _exploded
                                        ? topic.explodedHint
                                        : 'Geser bebas buat putar · cubit untuk zoom · ketuk 2× reset',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: muted,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 44),
                              ),
                              onPressed: () {
                                ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                                if (_net) {
                                  setState(() => _netOpened = !_netOpened);
                                  ref.read(velControllerProvider.notifier).recordEvent(
                                    _netOpened ? 'net_unfolded' : 'net_folded',
                                  );
                                } else {
                                  setState(() => _exploded = !_exploded);
                                  ref.read(velControllerProvider.notifier).recordEvent(
                                    _exploded ? 'roof_exploded' : 'roof_assembled',
                                  );
                                }
                              },
                              child: Text(
                                _net
                                    ? (_netOpened ? 'Rapatkan' : 'Buka jaring')
                                    : (_exploded ? topic.assembleButtonLabel : topic.explodeButtonLabel),
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      color: VelColors.accentTextOf(context),
                                      fontWeight: FontWeight.w800,
                                    ),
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
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final legend in topic.legends)
                    _Legend(color: legend.color, label: legend.label),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                16 + MediaQuery.of(context).padding.bottom,
              ),
              child: VelPrimaryButton(
                label: fromTutor ? 'Balik ngobrol ke Kak VEL' : 'Tanya & hitung bareng Kak VEL',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () {
                  if (fromTutor) {
                    Navigator.of(context).pop();
                  } else {
                    Navigator.of(context).pushNamed(TutorScreen.route);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.net, required this.onChanged});

  final bool net;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? VelColors.darkCard : const Color(0x140F3D2E),
        borderRadius: BorderRadius.circular(VelRadius.chip),
      ),
      child: Row(
        children: [
          _TabButton(label: 'Bentuk 3D', active: !net, onTap: () => onChanged(false)),
          _TabButton(label: 'Jaring-jaring', active: net, onTap: () => onChanged(true)),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = VelColors.mutedOf(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? VelColors.bambu : Colors.transparent,
            borderRadius: BorderRadius.circular(VelRadius.chip),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 14,
                  color: active ? VelColors.hutan : muted,
                ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: VelColors.mutedOf(context),
              ),
        ),
      ],
    );
  }
}
