import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../services/vel_audio.dart';

enum VelMood {
  idle,
  guiding,
  thinking,
  encouraging,
  celebrating,
}

/// Animated mascot companion ("VEL") wearing a miniature Julang Ngapak roof hat.
class VelMascot extends ConsumerStatefulWidget {
  const VelMascot({
    super.key,
    this.mood = VelMood.idle,
    this.size = 76,
    this.onTap,
  });

  final VelMood mood;
  final double size;
  final VoidCallback? onTap;

  @override
  ConsumerState<VelMascot> createState() => _VelMascotState();
}

class _VelMascotState extends ConsumerState<VelMascot>
    with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(covariant VelMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && widget.mood == VelMood.celebrating) {
      _hop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _hop.dispose();
    super.dispose();
  }

  void _handleTap() {
    _hop.forward(from: 0);
    ref.read(velAudioProvider.notifier).play(VelSfx.tap);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      label: 'Karakter pendamping VEL (${widget.mood.name})',
      button: widget.onTap != null,
      child: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_loop, _hop]),
            builder: (context, _) {
              final phase = reduceMotion ? 0.25 : _loop.value;
              final hopCurve = reduceMotion
                  ? 0.0
                  : math.sin(math.pi * _hop.value);
              return CustomPaint(
                painter: _VelMascotPainter(
                  mood: widget.mood,
                  phase: phase,
                  hop: hopCurve,
                  isDark: VelColors.isDark(context),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _VelMascotPainter extends CustomPainter {
  _VelMascotPainter({
    required this.mood,
    required this.phase,
    required this.hop,
    required this.isDark,
  });

  final VelMood mood;
  final double phase;
  final double hop;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final theta = phase * 2 * math.pi;

    // Gentle vertical float + reactive jump
    final bob = mood == VelMood.celebrating
        ? -s * (0.045 * (0.5 + 0.5 * math.sin(theta * 2)).abs() + 0.09 * hop)
        : -s * (0.028 * math.sin(theta) + 0.08 * hop);
    final tilt = switch (mood) {
      VelMood.thinking => -0.09 + 0.03 * math.sin(theta),
      VelMood.encouraging => 0.06 * math.sin(theta),
      VelMood.celebrating => 0.05 * math.sin(theta * 2),
      VelMood.guiding => 0.03 * math.sin(theta),
      VelMood.idle => 0.015 * math.sin(theta),
    };

    // Soft ground shadow
    final shadowAlpha = (0.16 - 0.06 * hop).clamp(0.05, 0.2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.92),
        width: s * (0.52 - 0.08 * hop),
        height: s * 0.11,
      ),
      Paint()..color = const Color(0xFF0F3D2E).withValues(alpha: shadowAlpha),
    );

    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.54 + bob);
    canvas.rotate(tilt);

    // Aura halo behind VEL
    final auraColor = mood == VelMood.celebrating
        ? VelColors.bambu.withValues(alpha: 0.24)
        : VelColors.mint.withValues(alpha: isDark ? 0.14 : 0.22);
    canvas.drawCircle(
      Offset(0, -s * 0.02),
      s * (0.38 + 0.02 * math.sin(theta)),
      Paint()..color = auraColor,
    );

    // Little feet
    final footPaint = Paint()..color = VelColors.bambuDark;
    canvas.drawOval(Rect.fromCenter(center: Offset(-s * 0.11, s * 0.30), width: s * 0.12, height: s * 0.06), footPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.11, s * 0.30), width: s * 0.12, height: s * 0.06), footPaint);

    // Left & right animated wings
    final leftFlap = mood == VelMood.celebrating
        ? -0.65 - 0.25 * math.sin(theta * 2)
        : -0.18 + 0.12 * math.sin(theta);
    final rightFlap = switch (mood) {
      VelMood.celebrating => 0.65 + 0.25 * math.sin(theta * 2),
      VelMood.guiding => 0.55 + 0.32 * math.sin(theta * 2),
      _ => 0.18 - 0.12 * math.sin(theta),
    };
    _drawWing(canvas, s, left: true, angle: leftFlap);
    _drawWing(canvas, s, left: false, angle: rightFlap);

    // Plump rounded owl-spirit body
    final breath = 1.0 + 0.025 * math.sin(theta);
    canvas.save();
    canvas.scale(breath, 2.0 - breath * 0.99);
    final bodyRect = Rect.fromCenter(center: Offset.zero, width: s * 0.56, height: s * 0.56);
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [VelColors.daun, VelColors.hutan],
      ).createShader(bodyRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(s * 0.26)),
      bodyPaint,
    );

    // Soft cream belly patch
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, s * 0.10), width: s * 0.36, height: s * 0.29),
      Paint()..color = VelColors.kabut,
    );

    // Cute miniature set-square (penggaris segitiga) emblem on belly
    final tri = Path()
      ..moveTo(-s * 0.055, s * 0.17)
      ..lineTo(s * 0.065, s * 0.17)
      ..lineTo(-s * 0.055, s * 0.05)
      ..close();
    canvas.drawPath(tri, Paint()..color = VelColors.bambu);
    canvas.drawPath(
      tri,
      Paint()
        ..color = VelColors.hutan
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.015
        ..strokeJoin = StrokeJoin.round,
    );

    // Face mask (mint-soft around the eyes)
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-s * 0.10, -s * 0.05), width: s * 0.23, height: s * 0.22),
      Paint()..color = VelColors.mintSoft,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.10, -s * 0.05), width: s * 0.23, height: s * 0.22),
      Paint()..color = VelColors.mintSoft,
    );

    // Natural blink every cycle (~10% of loop)
    final blinkWave = phase > 0.88 && phase < 0.96
        ? math.sin(((phase - 0.88) / 0.08) * math.pi)
        : 0.0;
    final eyeOpen = (1.0 - blinkWave).clamp(0.12, 1.0);

    _drawEye(canvas, Offset(-s * 0.105, -s * 0.055), s, eyeOpen, left: true);
    _drawEye(canvas, Offset(s * 0.105, -s * 0.055), s, eyeOpen, left: false);

    // Rosy cheeks
    final cheekPaint = Paint()..color = const Color(0xFFFF9E80).withValues(alpha: 0.45);
    canvas.drawOval(Rect.fromCenter(center: Offset(-s * 0.18, s * 0.03), width: s * 0.08, height: s * 0.045), cheekPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.18, s * 0.03), width: s * 0.08, height: s * 0.045), cheekPaint);

    // Cute beak / happy mouth
    final beak = Path()
      ..moveTo(-s * 0.042, -s * 0.025)
      ..lineTo(s * 0.042, -s * 0.025)
      ..lineTo(0, s * 0.035)
      ..close();
    canvas.drawPath(beak, Paint()..color = VelColors.bambu);
    if (mood == VelMood.guiding || mood == VelMood.celebrating) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, s * 0.015), width: s * 0.06, height: s * 0.04),
        0,
        math.pi,
        true,
        Paint()..color = VelColors.ijuk,
      );
    }

    // Miniature Julang Ngapak / Kampung Naga roof hat!
    _drawRoofHat(canvas, s, theta);
    canvas.restore();

    // Mood accents (sparkles or thinking dot)
    if (mood == VelMood.celebrating) {
      _drawSparkle(canvas, Offset(-s * 0.34, -s * 0.26 - s * 0.03 * math.sin(theta * 2)), s * 0.06, VelColors.bambu);
      _drawSparkle(canvas, Offset(s * 0.35, -s * 0.22 + s * 0.03 * math.sin(theta * 2)), s * 0.055, VelColors.mint);
      _drawSparkle(canvas, Offset(s * 0.28, -s * 0.42), s * 0.04, VelColors.bambu);
    } else if (mood == VelMood.thinking) {
      for (var i = 0; i < 3; i++) {
        final dy = math.sin(theta * 2 + i) * s * 0.015;
        canvas.drawCircle(
          Offset(s * (0.20 + i * 0.075), -s * (0.31 + i * 0.045) + dy),
          s * (0.018 + i * 0.008),
          Paint()..color = VelColors.bambu,
        );
      }
    }

    canvas.restore();
  }

  void _drawWing(Canvas canvas, double s, {required bool left, required double angle}) {
    canvas.save();
    final xSign = left ? -1.0 : 1.0;
    canvas.translate(xSign * s * 0.26, -s * 0.02);
    canvas.rotate(angle);
    final rect = Rect.fromCenter(center: Offset(xSign * s * 0.04, s * 0.06), width: s * 0.14, height: s * 0.24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(s * 0.08)),
      Paint()..color = VelColors.hutanSoft,
    );
    canvas.restore();
  }

  void _drawEye(Canvas canvas, Offset center, double s, double open, {required bool left}) {
    if (mood == VelMood.celebrating) {
      // Joyful curved '^' eyes
      final arcPaint = Paint()
        ..color = VelColors.hutan
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.032
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: center + Offset(0, s * 0.02), width: s * 0.11, height: s * 0.09),
        math.pi * 1.12,
        math.pi * 0.76,
        false,
        arcPaint,
      );
      return;
    }

    final eyeRadius = s * 0.056;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, open);
    canvas.drawCircle(Offset.zero, eyeRadius, Paint()..color = VelColors.hutan);
    // Expressive gaze shift
    final look = switch (mood) {
      VelMood.thinking => Offset(s * 0.012, -s * 0.014),
      VelMood.guiding => Offset(s * 0.008, 0),
      _ => Offset.zero,
    };
    canvas.drawCircle(
      Offset(-eyeRadius * 0.30, -eyeRadius * 0.30) + look,
      eyeRadius * 0.34,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(eyeRadius * 0.32, eyeRadius * 0.25) + look,
      eyeRadius * 0.14,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
    canvas.restore();

    if (mood == VelMood.thinking && left) {
      canvas.drawLine(
        center + Offset(-s * 0.05, -s * 0.08),
        center + Offset(s * 0.05, -s * 0.065),
        Paint()
          ..color = VelColors.hutan
          ..strokeWidth = s * 0.02
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawRoofHat(Canvas canvas, double s, double theta) {
    final hornWiggle = 0.05 * math.sin(theta);
    // Roof triangle cap
    final roof = Path()
      ..moveTo(-s * 0.27, -s * 0.20)
      ..lineTo(0, -s * 0.39)
      ..lineTo(s * 0.27, -s * 0.20)
      ..close();
    canvas.drawPath(roof, Paint()..color = VelColors.ijuk);
    canvas.drawPath(
      roof,
      Paint()
        ..color = VelColors.bambu
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.022
        ..strokeJoin = StrokeJoin.round,
    );

    // Crisscross Julang Ngapak horns at apex
    final hornPaint = Paint()
      ..color = VelColors.bambu
      ..strokeWidth = s * 0.025
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, -s * 0.37),
      Offset(-s * 0.075, -s * 0.45 + s * 0.015 * hornWiggle),
      hornPaint,
    );
    canvas.drawLine(
      Offset(0, -s * 0.37),
      Offset(s * 0.075, -s * 0.45 - s * 0.015 * hornWiggle),
      hornPaint,
    );
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VelMascotPainter old) =>
      old.mood != mood || old.phase != phase || old.hop != hop || old.isDark != isDark;
}

/// Companion card pairing the animated VEL character with a helpful speech note.
class VelCompanionCard extends StatelessWidget {
  const VelCompanionCard({
    super.key,
    required this.message,
    this.mood = VelMood.guiding,
    this.action,
  });

  final String message;
  final VelMood mood;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: isDark ? VelColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(VelRadius.card),
        border: Border.all(
          color: isDark ? VelColors.darkBorder : VelColors.mint.withValues(alpha: 0.7),
        ),
        boxShadow: isDark
            ? null
            : const [BoxShadow(color: Color(0x0D0F3D2E), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          VelMascot(mood: mood, size: 62),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VEL · Teman Belajar',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VelColors.accentTextOf(context),
                        letterSpacing: 0.4,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: VelColors.onSurfaceOf(context),
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 6),
            action!,
          ],
        ],
      ),
    );
  }
}
