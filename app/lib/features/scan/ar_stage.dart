import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Native Android ARCore AugmentedImage wrapper for `marker.png` (12 cm).
///
/// Streams via Flutter `SurfaceProducer` -> [Texture] and dynamically renders
/// the 3D geometry matching [topic]. Any failure calls [onUnavailable] so
/// [ScanScreen] falls back cleanly to the offline 3D mode (PRD F3).
class ArStage extends StatefulWidget {
  const ArStage({
    super.key,
    required this.topic,
    required this.onTracking,
    required this.onUnavailable,
  });

  final String topic;
  final void Function(bool found) onTracking;
  final void Function(String reason) onUnavailable;

  @override
  State<ArStage> createState() => _ArStageState();
}

class _ArStageState extends State<ArStage> {
  static const _permissionChannel = MethodChannel('vel_ar_permissions');
  static const _sessionChannel = MethodChannel('vel_ar_session');

  int? _textureId;
  Size? _lastStartedPx;
  bool _starting = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _sessionChannel.setMethodCallHandler(_handleSessionCall);
  }

  @override
  void didUpdateWidget(covariant ArStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topic != widget.topic && _textureId != null) {
      unawaited(_sessionChannel.invokeMethod('setTopic', {'topic': widget.topic}));
    }
  }

  Future<dynamic> _handleSessionCall(MethodCall call) async {
    if (!mounted) return;
    if (call.method == 'onTracking') {
      widget.onTracking(call.arguments == true);
    } else if (call.method == 'onUnavailable') {
      _fail((call.arguments ?? 'unsupported').toString());
    }
  }

  Size _targetPixelSize(BoxConstraints constraints, double dpr) {
    final logicalW = constraints.maxWidth.isFinite && constraints.maxWidth > 0
        ? constraints.maxWidth
        : 360.0;
    final logicalH = constraints.maxHeight.isFinite && constraints.maxHeight > 0
        ? constraints.maxHeight
        : 720.0;
    var w = logicalW * dpr;
    var h = logicalH * dpr;
    if (w > 1080) {
      final scale = 1080 / w;
      w = 1080;
      h = h * scale;
    }
    return Size(
      math.max(240, w).roundToDouble(),
      math.max(240, h).roundToDouble(),
    );
  }

  Future<void> _ensureStarted(Size targetPx) async {
    if (_starting || _failed) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _fail('unsupported');
      return;
    }

    if (_textureId != null) {
      if (_lastStartedPx != targetPx) {
        _lastStartedPx = targetPx;
        unawaited(_sessionChannel.invokeMethod('resize', {
          'width': targetPx.width.toInt(),
          'height': targetPx.height.toInt(),
        }));
      }
      return;
    }

    _starting = true;
    try {
      final granted = await _permissionChannel.invokeMethod<bool>('ensureCameraPermission');
      if (!mounted) return;
      if (granted != true) {
        _fail('camera_denied');
        return;
      }

      final texId = await _sessionChannel.invokeMethod<int>('start', {
        'width': targetPx.width.toInt(),
        'height': targetPx.height.toInt(),
        'topic': widget.topic,
      });
      if (!mounted) {
        unawaited(_sessionChannel.invokeMethod('stop'));
        return;
      }
      if (texId == null) {
        _fail('texture_unavailable');
        return;
      }
      setState(() {
        _textureId = texId;
        _lastStartedPx = targetPx;
      });
    } on PlatformException catch (e) {
      _fail((e.message ?? e.code).toString());
    } catch (e) {
      _fail(e.toString());
    } finally {
      _starting = false;
    }
  }

  void _fail(String reason) {
    if (_failed) return;
    _failed = true;
    if (mounted) widget.onUnavailable(reason);
  }

  @override
  void dispose() {
    _sessionChannel.setMethodCallHandler(null);
    unawaited(_sessionChannel.invokeMethod('stop').catchError((_) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final px = _targetPixelSize(constraints, dpr);
        if (_textureId == null || _lastStartedPx != px) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_ensureStarted(px));
          });
        }

        if (_textureId == null) {
          return const ColoredBox(
            color: Color(0xFF14231D),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                valueColor: AlwaysStoppedAnimation(Color(0xFFFFC247)),
              ),
            ),
          );
        }

        return SizedBox.expand(
          child: Texture(
            textureId: _textureId!,
            filterQuality: FilterQuality.medium,
          ),
        );
      },
    );
  }
}
