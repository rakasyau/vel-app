import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/apresiasi/apresiasi_screen.dart';
import 'features/eksplorasi/eksplorasi_screen.dart';
import 'features/masuk/masuk_screen.dart';
import 'features/pengantar/pengantar_screen.dart';
import 'features/ringkasan/ringkasan_screen.dart';
import 'features/scan/scan_screen.dart';
import 'features/tutor/tutor_screen.dart';
import 'services/app_updater.dart';
import 'services/vel_audio.dart';
import 'state/session_controller.dart';
import 'widgets/rumah_adat.dart';

class VelApp extends StatelessWidget {
  const VelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VEL',
      debugShowCheckedModeBanner: false,
      theme: buildVelTheme(),
      darkTheme: buildVelDarkTheme(),
      themeMode: ThemeMode.system,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final style = (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: style,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _BootGate(),
      routes: {
        MasukScreen.route: (_) => const MasukScreen(),
        PengantarScreen.route: (_) => const PengantarScreen(),
        ScanScreen.route: (_) => const ScanScreen(),
        EksplorasiScreen.route: (_) => const EksplorasiScreen(),
        TutorScreen.route: (_) => const TutorScreen(),
        ApresiasiScreen.route: (_) => const ApresiasiScreen(),
        RingkasanScreen.route: (_) => const RingkasanScreen(),
      },
    );
  }
}

/// Restores saved session, starts BGM + lifecycle audio hook, and checks for OTA updates.
class _BootGate extends ConsumerStatefulWidget {
  const _BootGate();

  @override
  ConsumerState<_BootGate> createState() => _BootGateState();
}

class _BootGateState extends ConsumerState<_BootGate> with WidgetsBindingObserver {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      unawaited(ref.read(velAudioProvider.notifier).init());
      unawaited(ref.read(velUpdateProvider.notifier).checkForUpdate());
      await ref.read(velControllerProvider.notifier).restore();
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(ref.read(velAudioProvider.notifier).setLifecycle(state));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const VelSplash();

    final session = ref.watch(velControllerProvider).session;
    if (session == null) return const MasukScreen();
    return const PengantarScreen(resume: true);
  }
}

class VelSplash extends StatelessWidget {
  const VelSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VelColors.hutan,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(VelRadius.cardLarge),
              child: SizedBox(
                width: 210,
                child: const RumahAdat(),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'VEL',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    letterSpacing: 6,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pendamping Belajar Geometri SMP',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
            ),
            const SizedBox(height: 40),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                valueColor: AlwaysStoppedAnimation(VelColors.bambu),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
