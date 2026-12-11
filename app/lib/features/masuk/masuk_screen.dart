import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../services/app_updater.dart';
import '../../services/vel_audio.dart';
import '../../state/session_controller.dart';
import '../../widgets/rumah_adat.dart';
import '../../widgets/update_sheet.dart';
import '../../widgets/vel_buttons.dart';
import '../pengantar/pengantar_screen.dart';

class MasukScreen extends ConsumerStatefulWidget {
  const MasukScreen({super.key});

  static const route = '/masuk';

  @override
  ConsumerState<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends ConsumerState<MasukScreen> {
  final _code = TextEditingController();
  final _alias = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _code.dispose();
    _alias.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      ref.read(velAudioProvider.notifier).play(VelSfx.wrong);
      return;
    }

    final session = await ref.read(velControllerProvider.notifier).join(
          code: _code.text,
          alias: _alias.text,
        );

    if (!mounted) return;
    if (session != null) {
      Navigator.of(context).pushReplacementNamed(PengantarScreen.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(velControllerProvider);
    final sheetColor = VelColors.cardOf(context);
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: VelColors.hutan,
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight =
                (constraints.maxHeight * 0.28).clamp(150.0, 235.0) + topInset;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: heroHeight,
                          child: RumahAdat(scenic: true, topInset: topInset),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Belajar bangun ruang\ndari arsitektur nyata',
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                    color: Colors.white,
                                    height: 1.15,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Masukkan kode kelas dari gurumu. Nama aslimu tetap aman dan tidak disimpan.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
                    decoration: BoxDecoration(
                      color: sheetColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(VelRadius.sheet),
                      ),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (ref.watch(velUpdateProvider).hasUpdate &&
                              !ref.watch(velUpdateProvider).dismissed) ...[
                            const VelUpdateBanner(),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _code,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.next,
                            maxLength: 8,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                              _UpperCaseFormatter(),
                            ],
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                              color: VelColors.onSurfaceOf(context),
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Kode kelas',
                              hintText: 'Contoh: VEL123',
                              counterText: '',
                              prefixIcon: Icon(Icons.vpn_key_outlined, size: 20),
                            ),
                            validator: (value) {
                              final v = (value ?? '').trim();
                              if (v.isEmpty) return 'Kode kelas wajib diisi.';
                              if (v.length < 5) return 'Kode kelas terdiri atas 5–8 karakter.';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _alias,
                            textInputAction: TextInputAction.done,
                            maxLength: 24,
                            onFieldSubmitted: (_) => _submit(),
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: VelColors.onSurfaceOf(context),
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Nama panggilan / samaran',
                              hintText: 'Contoh: Raka, Nadia, Bima',
                              counterText: '',
                              prefixIcon: Icon(Icons.face_outlined, size: 20),
                            ),
                            validator: (value) {
                              final v = (value ?? '').trim();
                              if (v.isEmpty) return 'Nama samaran wajib diisi.';
                              if (v.length > 24) return 'Maksimal 24 karakter.';
                              return null;
                            },
                          ),
                          if (state.error != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 16,
                                  color: VelColors.isDark(context)
                                      ? VelColors.dangerDark
                                      : VelColors.danger,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    state.error!,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: VelColors.isDark(context)
                                              ? VelColors.dangerDark
                                              : VelColors.danger,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 18),
                          VelPrimaryButton(
                            label: 'Masuk kelas',
                            icon: Icons.arrow_forward_rounded,
                            loading: state.busy,
                            onPressed: state.busy ? null : _submit,
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: Text(
                              'Mendukung kamera AR dan tampilan 3D langsung di HP',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: VelColors.mutedOf(context),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
