import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../data/topics.dart';
import '../../state/session_controller.dart';
import '../../widgets/prism_view.dart';
import '../../widgets/vel_buttons.dart';
import '../eksplorasi/eksplorasi_screen.dart';
import 'ar_stage.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  static const route = '/scan';

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

enum _ScanStatus { searching, found, lost, fallback }

class _ScanScreenState extends ConsumerState<ScanScreen> {
  bool _initializedRoute = false;
  _ScanStatus _status = _ScanStatus.searching;
  bool _noAr = false;
  String? _fallbackReason;
  Timer? _hintTimer;
  bool _showFallbackHint = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedRoute) return;
    _initializedRoute = true;
    final forceNoAr = ModalRoute.of(context)?.settings.arguments == true;
    if (forceNoAr) {
      _noAr = true;
      _status = _ScanStatus.fallback;
      _fallbackReason = 'student_choice';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(velControllerProvider.notifier).recordEvent('fallback_3d', {'reason': 'student_choice'});
      });
    } else {
      _hintTimer = Timer(const Duration(seconds: 15), () {
        if (mounted && _status != _ScanStatus.found) {
          setState(() => _showFallbackHint = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  void _onTracking(bool found) {
    if (!mounted) return;
    final next = found
        ? _ScanStatus.found
        : switch (_status) {
            _ScanStatus.found => _ScanStatus.lost,
            _ScanStatus.searching => _ScanStatus.searching,
            _ => _status,
          };
    if (next != _status) {
      setState(() => _status = next);
    }
    if (found && _hintTimer != null) {
      _hintTimer!.cancel();
      _hintTimer = null;
      ref.read(velControllerProvider.notifier).recordEvent('scan_success', {
        'marker': 'vel-roof',
        'topic': ref.read(velControllerProvider).topicId,
        'width_m': VelEnv.markerWidthMeters,
      });
    }
  }

  void _onUnavailable(String reason) {
    if (!mounted || _noAr) return;
    setState(() {
      _noAr = true;
      _fallbackReason = reason;
      _status = _ScanStatus.fallback;
    });
  }

  void _useFallback() {
    setState(() {
      _noAr = true;
      _status = _ScanStatus.fallback;
      _fallbackReason ??= 'manual';
    });
    ref.read(velControllerProvider.notifier).recordEvent('fallback_3d', {
      'reason': _fallbackReason,
    });
  }

  void _explore() {
    Navigator.of(context).pushReplacementNamed(EksplorasiScreen.route);
  }

  @override
  Widget build(BuildContext context) {
    final topic = ref.watch(velControllerProvider).activeTopic;
    final statusText = switch (_status) {
      _ScanStatus.searching => 'Arahkan kamera ke gambar marker',
      _ScanStatus.found => '${topic.shortShape} berhasil ditemukan!',
      _ScanStatus.lost => 'Ups, marker terlepas — arahkan lagi ya',
      _ScanStatus.fallback => 'Mode 3D tanpa AR',
    };

    final topBar = Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          _RoundIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Kembali',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          if (!_noAr)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(VelRadius.chip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _status == _ScanStatus.found
                        ? Icons.check_circle_outline
                        : Icons.center_focus_weak,
                    size: 15,
                    color: _status == _ScanStatus.found
                        ? VelColors.mint
                        : VelColors.bambu,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _status == _ScanStatus.found ? 'Marker terbaca' : 'Mencari marker',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                        ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    final sheet = _ScanSheet(
      topic: topic,
      status: statusText,
      detail: _detailForStatus(),
      noAr: _noAr,
      found: _status == _ScanStatus.found,
      showFallbackHint: _showFallbackHint,
      onFallback: _useFallback,
      onExplore: _explore,
    );

    if (_noAr) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: VelColors.kamera,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                topBar,
                Expanded(child: _FallbackBackdrop(topic: topic)),
                sheet,
              ],
            ),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: VelColors.kamera,
        body: Stack(
          fit: StackFit.expand,
          children: [
            ArStage(topic: topic.id.wire, onTracking: _onTracking, onUnavailable: _onUnavailable),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xCC14231D),
                      Color(0x1114231D),
                      Color(0x0014231D),
                      Color(0xE614231D),
                    ],
                    stops: [0, 0.25, 0.55, 1],
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  topBar,
                  const Spacer(),
                  _TargetFrame(found: _status == _ScanStatus.found),
                  const Spacer(),
                  sheet,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _detailForStatus() => switch (_status) {
        _ScanStatus.searching =>
          'Pastikan cahaya cukup terang dan seluruh bingkai marker masuk kamera.',
        _ScanStatus.found =>
          'Tahan HP supaya objek stabil. Gerakkan pelan untuk mengintip sisi lainnya!',
        _ScanStatus.lost => 'Jangan tutup kamera ya, dekatkan lagi ke gambar marker.',
        _ScanStatus.fallback => switch (_fallbackReason) {
            'unsupported' =>
              'HP ini belum mendukung ARCore, tapi semua fitur 3D tetap seru dipakai!',
            'camera_denied' =>
              'Izin kamera belum aktif. Tenang, mode 3D interaktif tetap siap dipakai.',
            'manual' || 'student_choice' =>
              'Geser untuk memutar bangun dan cubit buat zoom — arah atas/bawah ikut gerakan jarimu.',
            _ => 'Kamera lagi belum bisa dipakai. Yuk lanjut pakai mode 3D interaktif!',
          },
      };
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            height: VelSpace.touch,
            width: VelSpace.touch,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

class _TargetFrame extends StatelessWidget {
  const _TargetFrame({required this.found});

  final bool found;

  @override
  Widget build(BuildContext context) {
    final color = found ? VelColors.mint : VelColors.bambu;
    return SizedBox(
      width: 236,
      height: 236,
      child: CustomPaint(painter: _FramePainter(color: color)),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;

    final len = size.width * 0.20;
    final w = size.width;
    final h = size.height;

    final corners = [
      [Offset.zero, const Offset(0, 1), const Offset(1, 0)],
      [Offset(w, 0), const Offset(-1, 0), const Offset(0, 1)],
      [Offset(0, h), const Offset(0, -1), const Offset(1, 0)],
      [Offset(w, h), const Offset(-1, 0), const Offset(0, -1)],
    ];

    for (final corner in corners) {
      final o = corner[0];
      final dx = corner[1];
      final dy = corner[2];
      canvas.drawLine(o, o + dx * len, paint);
      canvas.drawLine(o, o + dy * len, paint);
    }

    final line = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(w * 0.06, h * 0.5), Offset(w * 0.94, h * 0.5), line);
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) => old.color != color;
}

class _ScanSheet extends StatelessWidget {
  const _ScanSheet({
    required this.topic,
    required this.status,
    required this.detail,
    required this.noAr,
    required this.found,
    required this.showFallbackHint,
    required this.onFallback,
    required this.onExplore,
  });

  final VelTopic topic;
  final String status;
  final String detail;
  final bool noAr;
  final bool found;
  final bool showFallbackHint;
  final VoidCallback onFallback;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 22, 24, 18 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: VelColors.hutan,
        borderRadius: BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                found ? Icons.verified_outlined : (noAr ? Icons.view_in_ar_outlined : Icons.camera_outlined),
                size: 18,
                color: VelColors.bambu,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                ),
          ),
          if (showFallbackHint && !noAr) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 15, color: VelColors.mint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Marker belum ketemu? Nggak apa-apa, yuk lanjut pakai mode 3D aja!',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: VelColors.mint),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          VelPrimaryButton(
            label: 'Jelajahi ${topic.shortShape.toLowerCase()}',
            icon: Icons.arrow_forward_rounded,
            onPressed: onExplore,
          ),
          if (!noAr) ...[
            const SizedBox(height: 8),
            VelGhostButton(
              label: 'Pakai mode 3D tanpa AR',
              icon: Icons.threed_rotation_outlined,
              dark: true,
              onPressed: onFallback,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shown when AR is unavailable: an interactive 3D shape plus dimension badge.
class _FallbackBackdrop extends StatelessWidget {
  const _FallbackBackdrop({required this.topic});

  final VelTopic topic;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: PrismView(
                topic: topic.id.wire,
                showLabels: true,
                darkBackdrop: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(VelRadius.chip),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.threed_rotation_outlined, size: 15, color: VelColors.mint),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    topic.scanCaption,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
