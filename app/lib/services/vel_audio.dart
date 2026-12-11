import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum VelSfx {
  correct('audio/sfx_correct.wav'),
  wrong('audio/sfx_wrong.wav'),
  celebrate('audio/sfx_celebrate.wav'),
  tap('audio/sfx_tap.wav');

  const VelSfx(this.assetPath);
  final String assetPath;
}

class VelAudioState {
  const VelAudioState({
    this.musicEnabled = true,
    this.sfxEnabled = true,
    this.initialized = false,
  });

  final bool musicEnabled;
  final bool sfxEnabled;
  final bool initialized;

  VelAudioState copyWith({
    bool? musicEnabled,
    bool? sfxEnabled,
    bool? initialized,
  }) =>
      VelAudioState(
        musicEnabled: musicEnabled ?? this.musicEnabled,
        sfxEnabled: sfxEnabled ?? this.sfxEnabled,
        initialized: initialized ?? this.initialized,
      );
}

/// Manages looping Nusantara ambient background music and responsive SFX.
class VelAudioController extends Notifier<VelAudioState> {
  static const _kMusic = 'vel.music_enabled';
  static const _kSfx = 'vel.sfx_enabled';

  AudioPlayer? _bgmPlayer;
  AudioPlayer? _sfxPlayer;
  bool _foreground = true;

  bool get _canPlayAudio => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  VelAudioState build() {
    ref.onDispose(() {
      unawaited(_disposePlayers());
    });
    return const VelAudioState();
  }

  Future<void> _disposePlayers() async {
    try {
      await _bgmPlayer?.dispose();
      await _sfxPlayer?.dispose();
    } catch (_) {}
    _bgmPlayer = null;
    _sfxPlayer = null;
  }

  Future<void> init() async {
    if (state.initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final music = prefs.getBool(_kMusic) ?? true;
      final sfx = prefs.getBool(_kSfx) ?? true;
      state = VelAudioState(musicEnabled: music, sfxEnabled: sfx, initialized: true);
      if (music && _foreground) {
        await _startBgm();
      }
    } catch (_) {
      state = state.copyWith(initialized: true);
    }
  }

  Future<void> _ensurePlayers() async {
    if (!_canPlayAudio) return;
    _bgmPlayer ??= AudioPlayer(playerId: 'vel_bgm');
    _sfxPlayer ??= AudioPlayer(playerId: 'vel_sfx');
    try {
      await _bgmPlayer?.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      await _sfxPlayer?.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> _startBgm() async {
    if (!_canPlayAudio || !state.musicEnabled || !_foreground) return;
    try {
      await _ensurePlayers();
      final player = _bgmPlayer;
      if (player == null) return;
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(0.55);
      if (player.state != PlayerState.playing) {
        await player.play(AssetSource('audio/bgm_vel.wav'));
      }
    } on MissingPluginException {
      // Ignore in widget tests without platform channels.
    } catch (_) {}
  }

  Future<void> _pauseBgm() async {
    try {
      await _bgmPlayer?.pause();
    } catch (_) {}
  }

  Future<void> setLifecycle(AppLifecycleState lifecycle) async {
    final active = lifecycle == AppLifecycleState.resumed;
    if (_foreground == active) return;
    _foreground = active;
    if (active && state.musicEnabled) {
      await _startBgm();
    } else if (!active) {
      await _pauseBgm();
    }
  }

  Future<void> toggleMusic() async {
    final next = !state.musicEnabled;
    state = state.copyWith(musicEnabled: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMusic, next);
    } catch (_) {}
    if (next) {
      await _startBgm();
    } else {
      await _pauseBgm();
    }
  }

  Future<void> toggleSfx() async {
    final next = !state.sfxEnabled;
    state = state.copyWith(sfxEnabled: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSfx, next);
    } catch (_) {}
    if (next) {
      await play(VelSfx.tap);
    }
  }

  Future<void> play(VelSfx sfx) async {
    if (!state.sfxEnabled || !_canPlayAudio) return;
    try {
      await _ensurePlayers();
      final player = _sfxPlayer;
      if (player == null) return;
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(sfx == VelSfx.tap ? 0.85 : 1.0);
      await player.play(AssetSource(sfx.assetPath));
    } on MissingPluginException {
      // Ignore in widget tests without platform channels.
    } catch (_) {}
  }
}

final velAudioProvider = NotifierProvider<VelAudioController, VelAudioState>(
  VelAudioController.new,
);
