import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

// ---------------------------------------------------------------------------
// Interactive 3D & net (jaring-jaring) painters for all VEL ethnomathematics
// geometry missions. Never reveals computed area answers (124 / 80 / 84 / 748)
// during exploration; displays only given dimensions and discovery cues.
// ---------------------------------------------------------------------------

class _V3 {
  const _V3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;

  _V3 operator +(_V3 o) => _V3(x + o.x, y + o.y, z + o.z);
  _V3 operator *(double s) => _V3(x * s, y * s, z * s);
}

class _Face {
  _Face(this.points, this.color, this.tag, {this.normal, this.showTag = true});

  final List<_V3> points;
  final Color color;
  final String tag;
  final _V3? normal;
  final bool showTag;
}

class _ShapeGeom {
  const _ShapeGeom({
    required this.centerY,
    required this.faces,
    this.uncountedOutline = const [],
    this.outlineLabel,
  });

  final double centerY;
  final List<_Face> faces;
  final List<_V3> uncountedOutline;
  final String? outlineLabel;
}

_ShapeGeom _buildShape(String topic) {
  switch (topic) {
    case 'pendopo_joglo':
      // Square pyramid: 8 x 8 m base (scaled -3.4..3.4), height 3 m (scaled 3.2).
      const hb = 3.4;
      const h = 3.2;
      final p0 = const _V3(-hb, 0, -hb);
      final p1 = const _V3(hb, 0, -hb);
      final p2 = const _V3(hb, 0, hb);
      final p3 = const _V3(-hb, 0, hb);
      final apex = const _V3(0, h, 0);
      return _ShapeGeom(
        centerY: h * 0.45,
        uncountedOutline: [p0, p1, p2, p3],
        outlineLabel: 'plafon 8×8 m',
        faces: [
          _Face([p3, p2, apex], VelColors.bambu, 'alas 8 m · t ?',
              normal: const _V3(0, 0.55, 0.83)),
          _Face([p1, p0, apex], const Color(0xFFE0A530), 'segitiga',
              normal: const _V3(0, 0.55, -0.83)),
          _Face([p0, p3, apex], VelColors.ijuk, 'tinggi 3 m',
              normal: const _V3(-0.83, 0.55, 0)),
          _Face([p2, p1, apex], const Color(0xFF5D4B3C), 'miring ?',
              normal: const _V3(0.83, 0.55, 0)),
        ],
      );

    case 'candi_borobudur':
      // Rectangular block (balok): 6 x 4 x 3 m -> scaled -3..3, y 0..3.0, z -2..2.
      const x = 3.0;
      const y = 3.0;
      const z = 2.0;
      final b0 = const _V3(-x, 0, -z);
      final b1 = const _V3(x, 0, -z);
      final b2 = const _V3(x, 0, z);
      final b3 = const _V3(-x, 0, z);
      final t0 = const _V3(-x, y, -z);
      final t1 = const _V3(x, y, -z);
      final t2 = const _V3(x, y, z);
      final t3 = const _V3(-x, y, z);
      return _ShapeGeom(
        centerY: y / 2,
        uncountedOutline: [b0, b1, b2, b3],
        outlineLabel: 'dasar tanah',
        faces: [
          _Face([t0, t1, t2, t3], VelColors.mint, 'atas 6 × 4 m',
              normal: const _V3(0, 1, 0)),
          _Face([b3, b2, t2, t3], VelColors.ijuk, '6 × 3 m',
              normal: const _V3(0, 0, 1)),
          _Face([b1, b0, t0, t1], const Color(0xFF3E3127), '6 × 3 m',
              normal: const _V3(0, 0, -1)),
          _Face([b0, b3, t3, t0], const Color(0xFF6B5949), '4 × 3 m',
              normal: const _V3(-1, 0, 0)),
          _Face([b2, b1, t1, t2], const Color(0xFF5A483A), '4 × 3 m',
              normal: const _V3(1, 0, 0)),
        ],
      );

    case 'bedug_tabung':
      // Cylinder (tabung): r = 7 dm, t = 10 dm -> scaled r = 2.6, h = 4.8.
      const n = 16;
      const r = 2.6;
      const h = 4.8;
      final bottomPts = <_V3>[];
      final topPts = <_V3>[];
      for (var i = 0; i < n; i++) {
        final a = (i / n) * 2 * math.pi;
        bottomPts.add(_V3(math.cos(a) * r, 0, math.sin(a) * r));
        topPts.add(_V3(math.cos(a) * r, h, math.sin(a) * r));
      }
      final faces = <_Face>[
        _Face(bottomPts.reversed.toList(), const Color(0xFFE0A530), 'tutup r 7 dm',
            normal: const _V3(0, -1, 0)),
        _Face(topPts, VelColors.bambu, 'tutup r 7 dm', normal: const _V3(0, 1, 0)),
      ];
      for (var i = 0; i < n; i++) {
        final next = (i + 1) % n;
        final midA = ((i + 0.5) / n) * 2 * math.pi;
        final col = i.isEven ? VelColors.ijuk : const Color(0xFF594739);
        faces.add(_Face(
          [bottomPts[i], bottomPts[next], topPts[next], topPts[i]],
          col,
          i == 3 ? 'selimut t 10 dm' : '',
          normal: _V3(math.cos(midA), 0, math.sin(midA)),
          showTag: i == 3,
        ));
      }
      return _ShapeGeom(centerY: h / 2, faces: faces);

    case 'kampung_naga':
    default:
      const hb = 3.0;
      const h = 4.0;
      const hl = 5.0;
      final a = const _V3(-hb, 0, -hl);
      final b = const _V3(hb, 0, -hl);
      final c = const _V3(0, h, -hl);
      final d = const _V3(-hb, 0, hl);
      final e = const _V3(hb, 0, hl);
      final f = const _V3(0, h, hl);
      return _ShapeGeom(
        centerY: h / 2,
        uncountedOutline: [a, b, e, d],
        outlineLabel: 'plafon',
        faces: [
          _Face([a, c, b], VelColors.mint, '6 m · t 4 m', normal: const _V3(0, 0, -1)),
          _Face([d, e, f], const Color(0xFF5CCFA0), 'segitiga', normal: const _V3(0, 0, 1)),
          _Face([a, d, f, c], VelColors.ijuk, '10 m × sisi ?', normal: const _V3(-0.8, 0.6, 0)),
          _Face([c, f, e, b], const Color(0xFF3A2E24), '10 m × sisi ?', normal: const _V3(0.8, 0.6, 0)),
        ],
      );
  }
}

/// Computes updated pitch in radians from vertical drag delta `dy`.
/// Pulling up (`dy < 0`) reduces pitch so the front surface tilts upward cleanly.
double applyVerticalDragPitch(double currentPitch, double dy) {
  return (currentPitch + dy * 0.010).clamp(-1.1, 1.1);
}

class PrismView extends StatefulWidget {
  const PrismView({
    super.key,
    this.topic = 'kampung_naga',
    this.showLabels = false,
    this.exploded = false,
    this.darkBackdrop = false,
  });

  final String topic;
  final bool showLabels;
  final bool exploded;
  final bool darkBackdrop;

  @override
  State<PrismView> createState() => PrismViewState();
}

class PrismViewState extends State<PrismView> with SingleTickerProviderStateMixin {
  late final AnimationController _explode = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: widget.exploded ? 1 : 0,
  );

  double _yaw = -0.55;
  double _pitch = 0.36;
  double _zoom = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _explode.duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 520);
  }

  @override
  void didUpdateWidget(covariant PrismView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exploded != widget.exploded) {
      if (widget.exploded) {
        _explode.forward();
      } else {
        _explode.reverse();
      }
    }
    if (oldWidget.topic != widget.topic) {
      _yaw = -0.55;
      _pitch = 0.36;
      _zoom = 1.0;
    }
  }

  @override
  void dispose() {
    _explode.dispose();
    super.dispose();
  }

  void _onScale(ScaleUpdateDetails details) {
    setState(() {
      _yaw += details.focalPointDelta.dx * 0.010;
      _pitch = applyVerticalDragPitch(_pitch, details.focalPointDelta.dy);
      if (details.scale != 1.0) {
        _zoom = (_zoom * details.scale).clamp(0.7, 2.4);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onScaleStart: (_) {},
      onScaleUpdate: _onScale,
      onDoubleTap: () => setState(() {
        _yaw = -0.55;
        _pitch = 0.36;
        _zoom = 1.0;
      }),
      child: AnimatedBuilder(
        animation: _explode,
        builder: (context, _) => CustomPaint(
          painter: _PrismPainter(
            topic: widget.topic,
            yaw: _yaw,
            pitch: _pitch,
            zoom: _zoom,
            explode: _explode.value,
            showLabels: widget.showLabels || _explode.value > 0.55,
            edgeColor: widget.darkBackdrop
                ? Colors.white.withValues(alpha: 0.72)
                : VelColors.hutan.withValues(alpha: 0.62),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _PrismPainter extends CustomPainter {
  _PrismPainter({
    required this.topic,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.explode,
    required this.showLabels,
    required this.edgeColor,
  });

  final String topic;
  final double yaw;
  final double pitch;
  final double zoom;
  final double explode;
  final bool showLabels;
  final Color edgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final geom = _buildShape(topic);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final focal = math.min(size.width, size.height) * 0.95 * zoom;
    const camera = 17.0;

    _V3 project(_V3 p) {
      final p0 = p + _V3(0, -geom.centerY, 0);
      final cosY = math.cos(yaw), sinY = math.sin(yaw);
      final x1 = p0.x * cosY + p0.z * sinY;
      final z1 = -p0.x * sinY + p0.z * cosY;
      final cosP = math.cos(pitch), sinP = math.sin(pitch);
      final y2 = p0.y * cosP - z1 * sinP;
      final z2 = p0.y * sinP + z1 * cosP;
      final denom = camera - z2;
      final k = focal / math.max(4.0, denom);
      return _V3(cx + x1 * k, cy - y2 * k, z2);
    }

    const light = _V3(-0.35, 0.86, -0.38);

    if (explode > 0.1 && geom.uncountedOutline.isNotEmpty) {
      final basePts = geom.uncountedOutline.map(project).toList();
      final basePath = Path()..moveTo(basePts.first.x, basePts.first.y);
      for (final p in basePts.skip(1)) {
        basePath.lineTo(p.x, p.y);
      }
      basePath.close();
      _dashPath(canvas, basePath, edgeColor.withValues(alpha: 0.48 * explode));
    }

    final drawn = <(_Face, List<_V3>, double)>[];
    for (final face in geom.faces) {
      final offset = (face.normal ?? const _V3(0, 0, 0)) * (explode * 1.9);
      final projected = face.points.map((p) => project(p + offset)).toList();
      final depth = projected.fold<double>(0, (acc, p) => acc + p.z) / projected.length;
      drawn.add((face, projected, depth));
    }
    drawn.sort((x, y) => x.$3.compareTo(y.$3));

    final labels = <(Offset, String)>[];
    for (final entry in drawn) {
      final face = entry.$1;
      final pts = entry.$2;

      final n = face.normal ?? const _V3(0, 1, 0);
      final lambert = (n.x * light.x + n.y * light.y + n.z * light.z).clamp(-1.0, 1.0);
      final shade = 0.74 + 0.26 * ((lambert + 1) / 2);

      final path = Path()..moveTo(pts.first.x, pts.first.y);
      for (final p in pts.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..color = _shade(face.color, shade)
          ..style = PaintingStyle.fill,
      );

      final isCylinderWall = topic == 'bedug_tabung' && face.points.length == 4;
      canvas.drawPath(
        path,
        Paint()
          ..color = edgeColor.withValues(alpha: isCylinderWall ? 0.28 : edgeColor.a)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCylinderWall ? 0.9 : 1.6
          ..strokeJoin = StrokeJoin.round,
      );

      if (showLabels && face.showTag && face.tag.isNotEmpty) {
        final c = pts.fold<Offset>(Offset.zero, (a, p) => a + Offset(p.x, p.y)) /
            pts.length.toDouble();
        labels.add((c, face.tag));
      }
    }

    for (final (pos, tag) in labels) {
      _drawLabel(canvas, pos, tag);
    }
  }

  void _dashPath(Canvas canvas, Path path, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final next = math.min(d + 5, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d += 10;
      }
    }
  }

  void _drawLabel(Canvas canvas, Offset at, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: at,
        width: painter.width + 14,
        height: painter.height + 8,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = VelColors.hutan.withValues(alpha: 0.92));
    painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
  }

  Color _shade(Color base, double f) => Color.from(
        alpha: base.a,
        red: (base.r * f).clamp(0.0, 1.0),
        green: (base.g * f).clamp(0.0, 1.0),
        blue: (base.b * f).clamp(0.0, 1.0),
      );

  @override
  bool shouldRepaint(covariant _PrismPainter old) =>
      old.topic != topic ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.zoom != zoom ||
      old.explode != explode ||
      old.showLabels != showLabels ||
      old.edgeColor != edgeColor;
}

// ---------------------------------------------------------------------------
// Interactive buka-tutup net (jaring-jaring) view for all 4 topics
// ---------------------------------------------------------------------------

class NetView extends StatefulWidget {
  const NetView({super.key, this.topic = 'kampung_naga', this.opened = true});

  final String topic;
  final bool opened;

  @override
  State<NetView> createState() => _NetViewState();
}

class _NetViewState extends State<NetView> with SingleTickerProviderStateMixin {
  late final AnimationController _fold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: widget.opened ? 1.0 : 0.25,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _fold.duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 560);
  }

  @override
  void didUpdateWidget(covariant NetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.opened != widget.opened) {
      if (widget.opened) {
        _fold.forward();
      } else {
        _fold.animateTo(0.25, curve: Curves.easeInOutCubic);
      }
    }
  }

  @override
  void dispose() {
    _fold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = VelColors.isDark(context);
    return AnimatedBuilder(
      animation: _fold,
      builder: (context, _) => CustomPaint(
        painter: _NetPainter(
          topic: widget.topic,
          openness: Curves.easeOutCubic.transform(_fold.value),
          isDark: isDark,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _NetPainter extends CustomPainter {
  const _NetPainter({
    required this.topic,
    required this.openness,
    required this.isDark,
  });

  final String topic;
  final double openness;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeColor = isDark ? Colors.white.withValues(alpha: 0.72) : VelColors.hutan;
    final mutedColor = isDark ? VelColors.teksSekunderGelap : VelColors.teksSekunder;

    void label(String text, Offset at, {Color? color, double fontSize = 11}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: color ?? strokeColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
    }

    void drawPoly(List<Offset> pts, Color fill) {
      final p = Path()..moveTo(pts.first.x, pts.first.y);
      for (final pt in pts.skip(1)) {
        p.lineTo(pt.dx, pt.dy);
      }
      p.close();
      canvas.drawPath(p, Paint()..color = fill);
      canvas.drawPath(
        p,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );
    }

    switch (topic) {
      case 'pendopo_joglo':
        _paintLimasNet(canvas, size, strokeColor, mutedColor, label, drawPoly);
      case 'candi_borobudur':
        _paintBalokNet(canvas, size, strokeColor, mutedColor, label);
      case 'bedug_tabung':
        _paintTabungNet(canvas, size, strokeColor, mutedColor, label);
      case 'kampung_naga':
      default:
        _paintPrismaNet(canvas, size, strokeColor, mutedColor, label, drawPoly);
    }
  }

  void _paintPrismaNet(
    Canvas canvas,
    Size size,
    Color strokeColor,
    Color mutedColor,
    void Function(String, Offset, {Color? color, double fontSize}) label,
    void Function(List<Offset>, Color) drawPoly,
  ) {
    final w = size.width;
    final h = size.height;
    final stripW = math.min(w * 0.78, h * 0.92);
    final stripH = stripW * 0.42;
    final gap = 6.0 * openness;
    final halfW = stripW / 2;
    final top = (h - stripH) / 2;

    final triBase = stripW * 0.56;
    final triH = triBase * 0.58 * (0.45 + 0.55 * openness);

    final rectScaleX = 0.68 + 0.32 * openness;
    final rectW = halfW * rectScaleX;
    final rectL = Rect.fromLTWH(w / 2 - rectW - gap / 2, top, rectW, stripH);
    final rectR = Rect.fromLTWH(w / 2 + gap / 2, top, rectW, stripH);

    canvas.drawRect(rectL, Paint()..color = VelColors.ijuk);
    canvas.drawRect(rectR, Paint()..color = const Color(0xFF3A2E24));
    for (final r in [rectL, rectR]) {
      canvas.drawRect(
        r,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
    label('sisi ?', rectL.center, color: Colors.white, fontSize: 12);
    label('10 m', rectR.center, color: Colors.white, fontSize: 12);

    final triTopY = top - gap;
    drawPoly(
      [Offset(w / 2, triTopY - triH), Offset(w / 2 - triBase / 2, triTopY), Offset(w / 2 + triBase / 2, triTopY)],
      VelColors.mint,
    );
    label('6 m · t 4 m', Offset(w / 2, triTopY - triH * 0.36), color: VelColors.hutan);

    final bottom = top + stripH + gap;
    drawPoly(
      [Offset(w / 2, bottom + triH * 0.85), Offset(w / 2 - triBase / 2, bottom), Offset(w / 2 + triBase / 2, bottom)],
      const Color(0xFF5CCFA0),
    );
    label('segitiga 2', Offset(w / 2, bottom + triH * 0.34), color: VelColors.hutan);

    final noteY = math.min(h - 14, bottom + triH * 0.85 + 22);
    label('alas / plafon (6 × 10 m) · tidak ditutup ijuk', Offset(w / 2, noteY), color: mutedColor);
  }

  void _paintLimasNet(
    Canvas canvas,
    Size size,
    Color strokeColor,
    Color mutedColor,
    void Function(String, Offset, {Color? color, double fontSize}) label,
    void Function(List<Offset>, Color) drawPoly,
  ) {
    final c = Offset(size.width / 2, size.height / 2 - 6);
    final sq = math.min(size.width, size.height) * 0.25;
    final half = sq / 2;
    final triH = sq * (0.48 + 0.44 * openness);
    final gap = 5.0 * openness;

    final baseRect = Rect.fromCenter(center: c, width: sq, height: sq);
    canvas.drawRect(
      baseRect,
      Paint()
        ..color = VelColors.mint.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      baseRect,
      Paint()
        ..color = strokeColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    label('plafon\n8×8 m', c, color: mutedColor, fontSize: 10);

    // 4 triangular petals pointing outward.
    drawPoly(
      [Offset(c.dx - half, c.dy - half - gap), Offset(c.dx + half, c.dy - half - gap), Offset(c.dx, c.dy - half - gap - triH)],
      VelColors.bambu,
    );
    label('t miring ?', Offset(c.dx, c.dy - half - gap - triH * 0.38), color: VelColors.hutan, fontSize: 10);

    drawPoly(
      [Offset(c.dx - half, c.dy + half + gap), Offset(c.dx + half, c.dy + half + gap), Offset(c.dx, c.dy + half + gap + triH)],
      VelColors.bambu,
    );
    label('alas 8 m', Offset(c.dx, c.dy + half + gap + triH * 0.36), color: VelColors.hutan, fontSize: 10);

    drawPoly(
      [Offset(c.dx - half - gap, c.dy - half), Offset(c.dx - half - gap, c.dy + half), Offset(c.dx - half - gap - triH, c.dy)],
      const Color(0xFFE5A935),
    );
    drawPoly(
      [Offset(c.dx + half + gap, c.dy - half), Offset(c.dx + half + gap, c.dy + half), Offset(c.dx + half + gap + triH, c.dy)],
      const Color(0xFFE5A935),
    );

    label(
      '4 segitiga atap · alas tidak ditutup genteng',
      Offset(c.dx, math.min(size.height - 14, c.dy + half + gap + triH + 18)),
      color: mutedColor,
    );
  }

  void _paintBalokNet(
    Canvas canvas,
    Size size,
    Color strokeColor,
    Color mutedColor,
    void Function(String, Offset, {Color? color, double fontSize}) label,
  ) {
    final c = Offset(size.width / 2, size.height / 2 - 8);
    final unit = math.min(size.width * 0.14, size.height * 0.15);
    final cw = unit * 1.9; // 6 m
    final ch = unit * 1.3; // 4 m
    final wall = unit * (0.62 + 0.45 * openness); // 3 m folded out
    final gap = 4.0 * openness;

    final topRect = Rect.fromCenter(center: c, width: cw, height: ch);
    final front = Rect.fromLTWH(topRect.left, topRect.bottom + gap, cw, wall);
    final back = Rect.fromLTWH(topRect.left, topRect.top - gap - wall, cw, wall);
    final left = Rect.fromLTWH(topRect.left - gap - wall, topRect.top, wall, ch);
    final right = Rect.fromLTWH(topRect.right + gap, topRect.top, wall, ch);

    for (final (rect, fill, text, txtCol) in [
      (topRect, VelColors.mint, '6 × 4 m', VelColors.hutan),
      (back, VelColors.ijuk, '6 × 3 m', Colors.white),
      (front, const Color(0xFF3A2E24), '6 × 3 m', Colors.white),
      (left, const Color(0xFF6B5949), '4×3', Colors.white),
      (right, const Color(0xFF5A483A), '4×3', Colors.white),
    ]) {
      canvas.drawRect(rect, Paint()..color = fill);
      canvas.drawRect(
        rect,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
      label(text, rect.center, color: txtCol, fontSize: 10);
    }

    label(
      '5 sisi tampak · sisi dasar menempel tanah',
      Offset(c.dx, math.min(size.height - 14, front.bottom + 20)),
      color: mutedColor,
    );
  }

  void _paintTabungNet(
    Canvas canvas,
    Size size,
    Color strokeColor,
    Color mutedColor,
    void Function(String, Offset, {Color? color, double fontSize}) label,
  ) {
    final c = Offset(size.width / 2, size.height / 2 - 4);
    final bodyW = math.min(size.width * 0.72, 230.0) * (0.68 + 0.32 * openness);
    final bodyH = math.min(size.height * 0.28, 96.0);
    final r = math.min(bodyH * 0.44, 40.0) * (0.72 + 0.28 * openness);
    final gap = 8.0 * openness;

    final body = Rect.fromCenter(center: c, width: bodyW, height: bodyH);
    canvas.drawRect(body, Paint()..color = VelColors.ijuk);
    canvas.drawRect(
      body,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    label('selimut = keliling × 10 dm', body.center, color: Colors.white, fontSize: 11);

    final topCircle = Offset(c.dx, body.top - gap - r);
    final botCircle = Offset(c.dx, body.bottom + gap + r);
    for (final (center, txt) in [
      (topCircle, 'r = 7'),
      (botCircle, 'tutup'),
    ]) {
      canvas.drawCircle(center, r, Paint()..color = VelColors.bambu);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      label(txt, center, color: VelColors.hutan, fontSize: 10);
    }

    label(
      '2 tutup lingkaran + 1 selimut persegi panjang',
      Offset(c.dx, math.min(size.height - 14, botCircle.dy + r + 18)),
      color: mutedColor,
    );
  }

  @override
  bool shouldRepaint(covariant _NetPainter old) =>
      old.topic != topic || old.openness != openness || old.isDark != isDark;
}

extension on Offset {
  double get x => dx;
  double get y => dy;
}
