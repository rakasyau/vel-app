import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Displays the Blender-rendered architectural miniature photograph for a topic,
/// with an optional bottom gradient scrim when embedded inside the dark forest
/// `MasukScreen` header (`topInset > 0`).
class RumahAdat extends StatelessWidget {
  const RumahAdat({
    super.key,
    this.topic = 'kampung_naga',
    this.scenic = false,
    this.topInset = 0,
  });

  final String topic;
  final bool scenic;
  final double topInset;

  static const _assetMap = <String, String>{
    'kampung_naga': 'assets/images/hero_kampung_naga.png',
    'pendopo_joglo': 'assets/images/hero_pendopo_joglo.png',
    'candi_borobudur': 'assets/images/hero_candi_borobudur.png',
    'bedug_tabung': 'assets/images/hero_bedug_tabung.png',
  };

  @override
  Widget build(BuildContext context) {
    final asset = _assetMap[topic] ?? _assetMap['kampung_naga']!;

    final photo = Image.asset(
      asset,
      fit: BoxFit.cover,
      alignment: topInset > 0 ? const Alignment(0, -0.15) : Alignment.center,
      errorBuilder: (context, error, stack) => DecoratedBox(
        decoration: BoxDecoration(
          color: topInset > 0 ? VelColors.hutanSoft : VelColors.mintSoft,
        ),
        child: const Center(
          child: Icon(Icons.architecture_rounded, size: 42, color: VelColors.bambu),
        ),
      ),
    );

    final content = Stack(
      fit: StackFit.expand,
      children: [
        photo,
        if (topInset > 0)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x550F3D2E),
                  Color(0x000F3D2E),
                  Color(0xAA0F3D2E),
                  VelColors.hutan,
                ],
                stops: [0.0, 0.25, 0.78, 1.0],
              ),
            ),
          )
        else if (scenic)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x000F3D2E),
                  Color(0x280F3D2E),
                ],
                stops: [0.65, 1.0],
              ),
            ),
          ),
      ],
    );

    if (scenic) {
      return LayoutBuilder(
        builder: (context, constraints) => constraints.hasBoundedHeight
            ? content
            : AspectRatio(aspectRatio: 1.5, child: content),
      );
    }

    return AspectRatio(aspectRatio: 1.5, child: content);
  }
}
