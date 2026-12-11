import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../data/hints.dart';
import '../../data/models.dart';
import '../../services/vel_audio.dart';
import '../../state/session_controller.dart';
import '../../widgets/update_sheet.dart';
import '../../widgets/vel_buttons.dart';
import '../../widgets/vel_mascot.dart';
import '../apresiasi/apresiasi_screen.dart';
import '../eksplorasi/eksplorasi_screen.dart';
import '../ringkasan/ringkasan_screen.dart';

class TutorScreen extends ConsumerStatefulWidget {
  const TutorScreen({super.key});

  static const route = '/tutor';

  @override
  ConsumerState<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends ConsumerState<TutorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _scrollToEnd();
    await ref.read(velControllerProvider.notifier).send(text);
    _scrollToEnd();
  }

  Future<void> _hint() async {
    await ref.read(velControllerProvider.notifier).requestHint();
    _scrollToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(velControllerProvider);
    final session = state.session;
    final topic = state.activeTopic;
    final controller = ref.read(velControllerProvider.notifier);
    final isDark = VelColors.isDark(context);

    ref.listen(velControllerProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length) _scrollToEnd();
    });

    final greeting = VelMessage(
      role: VelRole.tutor,
      content: topic.greetingFor(session?.alias ?? 'kawan'),
      step: 1,
      topic: topic.id.wire,
    );

    final needsGreeting = state.messages.isEmpty ||
        state.messages.first.isStudent ||
        state.messages.first.isHint;
    final messages = needsGreeting ? [greeting, ...state.messages] : state.messages;

    final mood = (state.typing || state.hintBusy)
        ? VelMood.thinking
        : (state.completed || state.answerFeedback == VelAnswerFeedback.stepUp)
            ? VelMood.celebrating
            : state.answerFeedback == VelAnswerFeedback.tryAgain
                ? VelMood.encouraging
                : VelMood.guiding;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
              topicLabel: topic.shortShape,
              step: state.step,
              hintCount: state.hintCount,
              mood: mood,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            _StepIndicator(step: state.step, completed: state.completed),
            if (state.offline)
              Container(
                width: double.infinity,
                color: isDark ? const Color(0xFF3A2F12) : const Color(0xFFFFF3D6),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 15,
                      color: isDark ? VelColors.bambu : const Color(0xFF7A5600),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.pendingEvents > 0
                            ? 'Mode luring · ${state.pendingEvents} aktivitas menunggu sinkron'
                            : 'Mode luring · petunjuk tetap bisa dipakai!',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isDark ? VelColors.bambu : const Color(0xFF7A5600),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            if (state.completed)
              Container(
                width: double.infinity,
                color: isDark ? VelColors.hutanSoft : VelColors.mintSoft,
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_outlined,
                      size: 18,
                      color: VelColors.accentTextOf(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Keempat langkah ${topic.shortShape.toLowerCase()} sudah selesai.',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: VelColors.accentTextOf(context),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                      onPressed: () => Navigator.of(context).pushNamed(RingkasanScreen.route),
                      child: Text(
                        'Lihat hasil',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: VelColors.accentTextOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                itemCount: messages.length + (state.typing ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index >= messages.length) return const _TypingBubble();
                  return _Bubble(message: messages[index]);
                },
              ),
            ),
            if (state.error != null)
              Container(
                width: double.infinity,
                color: isDark ? const Color(0xFF421C1A) : const Color(0xFFFFE9E6),
                padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 16,
                      color: isDark ? VelColors.dangerDark : VelColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.error!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark ? VelColors.dangerDark : VelColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: controller.clearError,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      tooltip: 'Tutup pesan',
                    ),
                  ],
                ),
              ),
            if (state.completed)
              _CompletionActionsDock(
                topicLabel: topic.shortShape.toLowerCase(),
                onFinish: () {
                  ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ApresiasiScreen(preferNextTopic: false),
                    ),
                  );
                },
                onContinue: () {
                  ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ApresiasiScreen(preferNextTopic: true),
                    ),
                  );
                },
                onSummary: () {
                  ref.read(velAudioProvider.notifier).play(VelSfx.tap);
                  Navigator.of(context).pushNamed(RingkasanScreen.route);
                },
              )
            else
              _Composer(
                controller: _input,
                focusNode: _focus,
                busy: state.busy,
                hintBusy: state.hintBusy,
                limitReached: state.limitReached,
                hintsLeft: VelEnv.maxHints - state.hintCount,
                onSend: _send,
                onHint: _hint,
                onSeeRoof: () => Navigator.of(context).pushNamed(
                  EksplorasiScreen.route,
                  arguments: true,
                ),
                stepHint: VelHints.promptFor(state.step, topic: state.topicId),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.topicLabel,
    required this.step,
    required this.hintCount,
    required this.mood,
    required this.onBack,
  });

  final String topicLabel;
  final int step;
  final int hintCount;
  final VelMood mood;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    final exhausted = hintCount >= VelEnv.maxHints;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
      child: Row(
        children: [
          SizedBox(
            width: VelSpace.touch,
            height: VelSpace.touch,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Lihat model 3D',
            ),
          ),
          VelMascot(mood: mood, size: 44),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kak VEL', style: Theme.of(context).textTheme.titleLarge),
                Text(
                  '$topicLabel · ${VelHints.stepTitles[step]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: VelColors.mutedOf(context),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          VelPill(
            label: '$hintCount/${VelEnv.maxHints}',
            background: exhausted
                ? (isDark ? const Color(0xFF421C1A) : const Color(0xFFFFE9E6))
                : (isDark ? VelColors.hutanSoft : VelColors.mintSoft),
            foreground: exhausted
                ? (isDark ? VelColors.dangerDark : VelColors.danger)
                : VelColors.accentTextOf(context),
            icon: Icons.lightbulb_outline,
          ),
          const SizedBox(width: 6),
          const VelAudioToggleButton(),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step, required this.completed});

  final int step;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 1; i <= 4; i++) ...[
            Expanded(
              flex: 2,
              child: _Dot(index: i, step: step, completed: completed),
            ),
            if (i < 4)
              Expanded(
                flex: 1,
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: step > i || completed
                        ? (isDark ? VelColors.mint : VelColors.daun)
                        : (isDark ? VelColors.darkBorder : const Color(0x1F0F3D2E)),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.index, required this.step, required this.completed});

  final int index;
  final int step;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final done = completed || step > index;
    final active = !completed && step == index;
    final isDark = VelColors.isDark(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 28,
          width: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? (isDark ? VelColors.mint : VelColors.daun)
                : active
                    ? VelColors.bambu
                    : (isDark ? VelColors.darkCard : const Color(0xFFE6EDE8)),
          ),
          child: Center(
            child: done
                ? Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: isDark ? VelColors.hutan : Colors.white,
                  )
                : Text(
                    '$index',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active ? VelColors.hutan : VelColors.mutedOf(context),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          const ['', 'Pahami', 'Rencana', 'Hitung', 'Periksa'][index],
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 10,
            fontWeight: active || done ? FontWeight.w800 : FontWeight.w600,
            color: active || done ? VelColors.onSurfaceOf(context) : VelColors.mutedOf(context),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final VelMessage message;

  @override
  Widget build(BuildContext context) {
    final isStudent = message.isStudent;
    final isHint = message.isHint;
    final isDark = VelColors.isDark(context);

    final bg = isStudent
        ? VelColors.daun
        : isHint
            ? (isDark ? const Color(0xFF3A2F12) : const Color(0xFFFFF3D6))
            : VelColors.cardOf(context);
    final fg = isStudent ? Colors.white : VelColors.onSurfaceOf(context);
    final hintLabelColor = isDark ? VelColors.bambu : const Color(0xFF7A5600);

    return Align(
      alignment: isStudent ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        child: Opacity(
          opacity: message.pending ? 0.62 : 1,
          child: Column(
            crossAxisAlignment: isStudent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (isHint)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lightbulb_outline, size: 12, color: hintLabelColor),
                      const SizedBox(width: 4),
                      Text(
                        'Petunjuk Kak VEL · ${VelHints.stepTitles[message.step]?.split(' ').first ?? ''}',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: hintLabelColor,
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isStudent ? 18 : 6),
                    bottomRight: Radius.circular(isStudent ? 6 : 18),
                  ),
                  border: isHint
                      ? Border.all(color: const Color(0x4DFFC247))
                      : (isStudent ? null : Border.all(color: VelColors.borderOf(context))),
                  boxShadow: isStudent || isDark
                      ? null
                      : const [
                          BoxShadow(color: Color(0x0D0F3D2E), blurRadius: 10, offset: Offset(0, 4)),
                        ],
                ),
                child: Text(
                  message.content,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: fg,
                        height: 1.45,
                        fontSize: 14.5,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: VelColors.cardOf(context),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(color: VelColors.borderOf(context)),
        ),
        child: const _Dots(),
      ),
    );
  }
}

class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_c.value + i * 0.22) % 1.0;
            final lift = 1 - (phase < 0.5 ? phase * 2 : (1 - phase) * 2);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: Transform.translate(
                offset: Offset(0, -3.5 * lift),
                child: Container(
                  height: 7,
                  width: 7,
                  decoration: BoxDecoration(
                    color: VelColors.mutedOf(context).withValues(alpha: 0.55 + 0.35 * lift),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _CompletionActionsDock extends StatelessWidget {
  const _CompletionActionsDock({
    required this.topicLabel,
    required this.onFinish,
    required this.onContinue,
    required this.onSummary,
  });

  final String topicLabel;
  final VoidCallback onFinish;
  final VoidCallback onContinue;
  final VoidCallback onSummary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VelColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
        boxShadow: const [BoxShadow(color: Color(0x140F3D2E), blurRadius: 20, offset: Offset(0, -6))],
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const VelMascot(mood: VelMood.celebrating, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keempat langkah $topicLabel tuntas!',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      'Pilih Selesai atau Lanjut untuk ke halaman apresiasi.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: VelColors.mutedOf(context),
                          ),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
                onPressed: onSummary,
                child: Text(
                  'Hasil',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: VelColors.accentTextOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: VelGhostButton(
                  label: 'Selesai',
                  icon: Icons.emoji_events_outlined,
                  onPressed: onFinish,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: VelPrimaryButton(
                  label: 'Lanjut',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: onContinue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.busy,
    required this.hintBusy,
    required this.limitReached,
    required this.hintsLeft,
    required this.onSend,
    required this.onHint,
    required this.onSeeRoof,
    required this.stepHint,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool busy;
  final bool hintBusy;
  final bool limitReached;
  final int hintsLeft;
  final VoidCallback onSend;
  final VoidCallback onHint;
  final VoidCallback onSeeRoof;
  final String stepHint;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    final canHint = !hintBusy && hintsLeft > 0;
    return Container(
      decoration: BoxDecoration(
        color: VelColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
        boxShadow: const [BoxShadow(color: Color(0x140F3D2E), blurRadius: 20, offset: Offset(0, -6))],
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: canHint ? onHint : null,
                    icon: hintBusy
                        ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lightbulb_outline, size: 17),
                    label: Text(
                      hintsLeft > 0 ? 'Minta petunjuk ($hintsLeft)' : 'Petunjuk habis',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: hintsLeft > 0
                                ? VelColors.accentTextOf(context)
                                : VelColors.mutedOf(context),
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onSeeRoof,
                icon: const Icon(Icons.threed_rotation_outlined, size: 17),
                label: Text(
                  'Lihat 3D',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: VelColors.accentTextOf(context),
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: !limitReached,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 15,
                    color: VelColors.onSurfaceOf(context),
                  ),
                  decoration: InputDecoration(
                    hintText: limitReached ? 'Batas 30 pesan tercapai' : stepHint,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    fillColor: VelColors.cardOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Kirim',
                child: SizedBox(
                  height: VelSpace.touch,
                  width: VelSpace.touch,
                  child: Material(
                    color: limitReached
                        ? (isDark ? VelColors.darkCard : const Color(0xFFE2D9C4))
                        : VelColors.bambu,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: busy || limitReached ? null : onSend,
                      child: Center(
                        child: busy
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  valueColor: AlwaysStoppedAnimation(VelColors.hutan),
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20, color: VelColors.hutan),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
