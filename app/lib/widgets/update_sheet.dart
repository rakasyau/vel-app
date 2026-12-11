import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../services/app_updater.dart';
import '../services/vel_audio.dart';
import 'vel_buttons.dart';

/// Compact alert banner shown when a newer GitHub Release exists.
class VelUpdateBanner extends ConsumerWidget {
  const VelUpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(velUpdateProvider);
    final release = update.latest;
    if (release == null || !update.hasUpdate || update.dismissed) {
      return const SizedBox.shrink();
    }
    final isDark = VelColors.isDark(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3A2F12) : const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(VelRadius.card),
        border: Border.all(
          color: isDark ? VelColors.bambu.withValues(alpha: 0.4) : VelColors.bambu,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.system_update_rounded,
            size: 20,
            color: isDark ? VelColors.bambu : VelColors.hutan,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Versi baru ${release.tagName} tersedia',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isDark ? VelColors.bambu : VelColors.hutan,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  'Update langsung dari aplikasi (${release.sizeLabel})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: VelColors.onSurfaceOf(context).withValues(alpha: 0.78),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              backgroundColor: VelColors.bambu,
              foregroundColor: VelColors.hutan,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () {
              ref.read(velAudioProvider.notifier).play(VelSfx.tap);
              showVelUpdateSheet(context);
            },
            child: const Text(
              'Update',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            onPressed: ref.read(velUpdateProvider.notifier).dismissBanner,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: VelColors.mutedOf(context),
            ),
            tooltip: 'Tutup',
          ),
        ],
      ),
    );
  }
}

void showVelUpdateSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VelColors.surfaceOf(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
    ),
    builder: (_) => const _UpdateSheetContent(),
  );
}

class _UpdateSheetContent extends ConsumerWidget {
  const _UpdateSheetContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(velUpdateProvider);
    final notifier = ref.read(velUpdateProvider.notifier);
    final release = state.latest;
    final muted = VelColors.mutedOf(context);
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: VelColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: VelColors.mintSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.system_update_alt_rounded, color: VelColors.hutan),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      release == null ? 'Pembaruan Aplikasi' : 'Update ke ${release.tagName}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      release == null
                          ? (state.stage == VelUpdateStage.upToDate
                                ? 'Aplikasi sudah versi terbaru (v${state.currentVersion})'
                                : state.stage == VelUpdateStage.checking
                                    ? 'Mengecek rilis terbaru di GitHub...'
                                    : 'Versi terpasang: v${state.currentVersion}')
                          : (release.sizeLabel.isEmpty
                                ? 'Terpasang v${state.currentVersion} → Baru ${release.tagName}'
                                : 'Terpasang v${state.currentVersion} → Baru ${release.tagName} (${release.sizeLabel})'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (release != null && release.notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              constraints: const BoxConstraints(maxHeight: 160),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: VelColors.cardOf(context),
                borderRadius: BorderRadius.circular(VelRadius.card),
                border: Border.all(color: VelColors.borderOf(context)),
              ),
              child: SingleChildScrollView(
                child: Text(
                  release.notes,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
                ),
              ),
            ),
          ],
          if (state.stage == VelUpdateStage.downloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: state.progress > 0 ? state.progress : null,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: VelColors.borderOf(context),
              valueColor: const AlwaysStoppedAnimation(VelColors.daun),
            ),
            const SizedBox(height: 8),
            Text(
              'Mengunduh APK... ${(state.progress * 100).round()}% '
              '(${(state.downloadedBytes / (1024 * 1024)).toStringAsFixed(1)} MB)',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: VelColors.accentTextOf(context),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
          if (state.stage == VelUpdateStage.needsPermission) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3D6),
                borderRadius: BorderRadius.circular(VelRadius.card),
              ),
              child: Text(
                'Aktifkan izin "Izinkan dari sumber ini" agar Android bisa memasang update APK.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF7A5600),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(height: 12),
            VelPrimaryButton(
              label: 'Buka Pengaturan Izin',
              icon: Icons.settings_outlined,
              onPressed: notifier.openInstallPermissionSettings,
            ),
            const SizedBox(height: 8),
            VelGhostButton(
              label: 'Sudah diizinkan · Pasang Sekarang',
              icon: Icons.install_mobile_rounded,
              onPressed: notifier.retryInstallAfterPermission,
            ),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(
              state.error!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: VelColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
          if (state.stage != VelUpdateStage.needsPermission) ...[
            const SizedBox(height: 18),
            if (release != null)
              VelPrimaryButton(
                label: state.stage == VelUpdateStage.readyToInstall
                    ? 'Pasang APK Sekarang'
                    : 'Download & Update Sekarang',
                icon: Icons.download_rounded,
                loading: state.stage == VelUpdateStage.downloading,
                onPressed: state.stage == VelUpdateStage.downloading
                    ? null
                    : notifier.downloadAndInstall,
              )
            else
              VelGhostButton(
                label: state.stage == VelUpdateStage.checking
                    ? 'Memeriksa pembaruan...'
                    : 'Cek Ulang Pembaruan',
                icon: Icons.refresh_rounded,
                onPressed: state.stage == VelUpdateStage.checking
                    ? null
                    : () => notifier.checkForUpdate(force: true),
              ),
          ],
        ],
      ),
    );
  }
}

/// Compact button to toggle background music and SFX quickly from headers.
class VelAudioToggleButton extends ConsumerWidget {
  const VelAudioToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(velAudioProvider);
    final isDark = VelColors.isDark(context);
    final allMuted = !audio.musicEnabled && !audio.sfxEnabled;

    return Tooltip(
      message: 'Pengaturan suara & musik',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _showAudioControls(context),
        child: Container(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? VelColors.darkCard : const Color(0x140F3D2E),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(
            allMuted ? Icons.volume_off_rounded : Icons.music_note_rounded,
            size: 18,
            color: VelColors.onSurfaceOf(context),
          ),
        ),
      ),
    );
  }

  void _showAudioControls(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: VelColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VelRadius.sheet)),
      ),
      builder: (_) => _AudioControlSheet(parentContext: context),
    );
  }
}

class _AudioControlSheet extends ConsumerWidget {
  const _AudioControlSheet({required this.parentContext});

  final BuildContext parentContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(velAudioProvider);
    final ctrl = ref.read(velAudioProvider.notifier);
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Suara & Musik', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            value: audio.musicEnabled,
            onChanged: (_) => ctrl.toggleMusic(),
            secondary: const Icon(Icons.music_note_rounded),
            title: const Text('Musik latar belajar'),
            subtitle: const Text('Alunan lembut pengiring saat belajar'),
            activeThumbColor: VelColors.daun,
          ),
          SwitchListTile.adaptive(
            value: audio.sfxEnabled,
            onChanged: (_) => ctrl.toggleSfx(),
            secondary: const Icon(Icons.graphic_eq_rounded),
            title: const Text('Efek suara (SFX)'),
            subtitle: const Text('Bunyi saat jawaban tepat, salah, atau selesai'),
            activeThumbColor: VelColors.daun,
          ),
          const Divider(height: 20),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: const Icon(Icons.system_update_rounded),
            title: const Text('Cek pembaruan aplikasi'),
            subtitle: Text('Versi terpasang v${ref.watch(velUpdateProvider).currentVersion}'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.of(context).pop();
              ref.read(velUpdateProvider.notifier).checkForUpdate(force: true);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (parentContext.mounted) {
                  showVelUpdateSheet(parentContext);
                }
              });
            },
          ),
        ],
      ),
    );
  }
}
