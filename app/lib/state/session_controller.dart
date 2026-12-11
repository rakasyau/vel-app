import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env.dart';
import '../data/hints.dart';
import '../data/models.dart';
import '../data/topics.dart';
import '../data/vel_api.dart';
import '../services/vel_audio.dart';

enum VelAnswerFeedback { none, stepUp, tryAgain, completed }

final velApiProvider = Provider<VelApi>((ref) => VelApi(Supabase.instance.client));

class VelState {
  const VelState({
    this.session,
    this.messages = const [],
    this.progressByTopic = const {},
    this.selectedTopic = 'kampung_naga',
    this.busy = false,
    this.hintBusy = false,
    this.topicBusy = false,
    this.typing = false,
    this.offline = false,
    this.error,
    this.pendingEvents = 0,
    this.summary,
    this.answerFeedback = VelAnswerFeedback.none,
  });

  final VelSession? session;
  final List<VelMessage> messages;
  final Map<String, VelTopicProgress> progressByTopic;
  final String selectedTopic;
  final bool busy;
  final bool hintBusy;
  final bool topicBusy;
  final bool typing;
  final bool offline;
  final String? error;
  final int pendingEvents;
  final VelSummary? summary;
  final VelAnswerFeedback answerFeedback;

  bool get hasSession => session != null;
  String get topicId => session?.topic ?? selectedTopic;
  VelTopic get activeTopic => VelTopics.of(topicId);
  int get step => session?.step ?? 1;
  int get hintCount => session?.hintCount ?? 0;
  bool get completed => session?.completed ?? false;
  int get messageCount => session?.messageCount ?? 0;
  bool get limitReached => messageCount >= VelEnv.maxMessages;

  VelState copyWith({
    VelSession? session,
    List<VelMessage>? messages,
    Map<String, VelTopicProgress>? progressByTopic,
    String? selectedTopic,
    bool? busy,
    bool? hintBusy,
    bool? topicBusy,
    bool? typing,
    bool? offline,
    String? error,
    bool clearError = false,
    bool clearSummary = false,
    int? pendingEvents,
    VelSummary? summary,
    VelAnswerFeedback? answerFeedback,
  }) =>
      VelState(
        session: session ?? this.session,
        messages: messages ?? this.messages,
        progressByTopic: progressByTopic ?? this.progressByTopic,
        selectedTopic: selectedTopic ?? this.selectedTopic,
        busy: busy ?? this.busy,
        hintBusy: hintBusy ?? this.hintBusy,
        topicBusy: topicBusy ?? this.topicBusy,
        typing: typing ?? this.typing,
        offline: offline ?? this.offline,
        error: clearError ? null : (error ?? this.error),
        pendingEvents: pendingEvents ?? this.pendingEvents,
        summary: clearSummary ? null : (summary ?? this.summary),
        answerFeedback: answerFeedback ?? this.answerFeedback,
      );
}

class VelController extends Notifier<VelState> {
  static const _kSessionId = 'vel.session_id';
  static const _kQueue = 'vel.queue';

  final _random = Random();

  @override
  VelState build() => const VelState();

  VelApi get _api => ref.read(velApiProvider);
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  // ---------------------------------------------------------------- bootstrap

  Future<void> restore() async {
    final prefs = await _store;
    final sessionId = prefs.getString(_kSessionId);
    final queue = _readQueue(prefs.getString(_kQueue));

    if (sessionId == null) {
      state = state.copyWith(pendingEvents: queue.length);
      return;
    }

    try {
      final session = await _api.restoreSession(sessionId);
      if (session == null) {
        await prefs.remove(_kSessionId);
        state = state.copyWith(pendingEvents: queue.length);
        return;
      }
      final history = await _api.messages(session.id, topic: session.topic);
      final progList = await _api.topicProgress(session.id);
      state = VelState(
        session: session,
        messages: history,
        progressByTopic: {for (final p in progList) p.topic: p},
        pendingEvents: queue.length,
      );
    } catch (_) {
      state = state.copyWith(
        offline: true,
        pendingEvents: queue.length,
      );
    }
  }

  // --------------------------------------------------------------------- join

  Future<VelSession?> join({required String code, required String alias}) async {
    state = state.copyWith(busy: true, clearError: true, offline: false);
    try {
      final session = await _api.joinClass(code: code, alias: alias);
      final prefs = await _store;
      await prefs.setString(_kSessionId, session.id);
      state = VelState(
        session: session,
        messages: const [],
        progressByTopic: {
          session.topic: VelTopicProgress(
            topic: session.topic,
            step: session.step,
            hintCount: session.hintCount,
            messageCount: session.messageCount,
            completed: session.completed,
          ),
        },
      );
      unawaited(flushQueue());
      unawaited(ref.read(velAudioProvider.notifier).play(VelSfx.correct));
      return session;
    } on VelApiException catch (e) {
      unawaited(ref.read(velAudioProvider.notifier).play(VelSfx.wrong));
      state = state.copyWith(
        busy: false,
        error: e.message,
        offline: !_isServerError(e.code),
      );
      return null;
    } catch (_) {
      unawaited(ref.read(velAudioProvider.notifier).play(VelSfx.wrong));
      state = state.copyWith(
        busy: false,
        error: 'Tidak bisa menghubungi server. Periksa koneksi internet dulu ya!',
      );
      return null;
    }
  }

  Future<void> selectTopic(String topicId) async {
    final session = state.session;
    if (session == null) {
      state = state.copyWith(selectedTopic: topicId, clearSummary: true, clearError: true);
      return;
    }
    if (state.topicBusy || session.topic == topicId) return;
    unawaited(ref.read(velAudioProvider.notifier).play(VelSfx.tap));

    // Save current topic progress in local map immediately.
    final nextMap = Map<String, VelTopicProgress>.from(state.progressByTopic);
    nextMap[session.topic] = VelTopicProgress(
      topic: session.topic,
      step: session.step,
      hintCount: session.hintCount,
      messageCount: session.messageCount,
      completed: session.completed,
    );

    state = state.copyWith(
      topicBusy: true,
      clearError: true,
      clearSummary: true,
      progressByTopic: nextMap,
    );

    try {
      final row = await _api.selectTopic(sessionId: session.id, topic: topicId);
      final newTopic = (row['topic'] ?? topicId) as String;
      final newStep = (row['step'] as num?)?.toInt() ?? 1;
      final newHint = (row['hint_count'] as num?)?.toInt() ?? 0;
      final newCount = (row['message_count'] as num?)?.toInt() ?? 0;
      final newCompleted = row['completed_at'] != null;

      final history = await _api.messages(session.id, topic: newTopic);
      nextMap[newTopic] = VelTopicProgress(
        topic: newTopic,
        step: newStep,
        hintCount: newHint,
        messageCount: newCount,
        completed: newCompleted,
      );

      state = state.copyWith(
        topicBusy: false,
        offline: false,
        session: session.copyWith(
          topic: newTopic,
          step: newStep,
          hintCount: newHint,
          messageCount: newCount,
          completed: newCompleted,
        ),
        messages: history,
        progressByTopic: nextMap,
      );
    } catch (_) {
      final saved = nextMap[topicId];
      state = state.copyWith(
        topicBusy: false,
        offline: true,
        session: session.copyWith(
          topic: topicId,
          step: saved?.step ?? 1,
          hintCount: saved?.hintCount ?? 0,
          messageCount: saved?.messageCount ?? 0,
          completed: saved?.completed ?? false,
        ),
        messages: const [],
        progressByTopic: nextMap,
      );
    }
  }

  Future<void> leaveClass() async {
    final prefs = await _store;
    await prefs.remove(_kSessionId);
    state = const VelState();
  }

  // ------------------------------------------------------------------- tutor

  Future<void> send(String text) async {
    final session = state.session;
    if (session == null) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.busy) return;
    if (state.limitReached) {
      state = state.copyWith(error: 'Sesi latihan topik ini sudah mencapai 30 pesan.');
      return;
    }

    final optimistic = VelMessage(
      role: VelRole.student,
      content: trimmed,
      step: session.step,
      topic: session.topic,
      pending: true,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, optimistic],
      busy: true,
      typing: true,
      clearError: true,
    );

    try {
      final data = await _api.tutor(
        sessionId: session.id,
        message: trimmed,
        topic: session.topic,
      );
      final reply = (data['reply'] ?? '') as String;
      final newStep = (data['step'] as num?)?.toInt() ?? session.step;
      final completed = data['completed'] == true;
      final hints = (data['hint_count'] as num?)?.toInt() ?? session.hintCount;
      final newMsgCount = (data['message_count'] as num?)?.toInt() ?? (session.messageCount + 2);

      final updatedSession = session.copyWith(
        step: newStep,
        hintCount: hints,
        completed: completed,
        messageCount: newMsgCount,
      );
      final updatedProgress = Map<String, VelTopicProgress>.from(state.progressByTopic)
        ..[session.topic] = VelTopicProgress(
          topic: session.topic,
          step: newStep,
          hintCount: hints,
          messageCount: newMsgCount,
          completed: completed,
        );

      final feedback = completed
          ? VelAnswerFeedback.completed
          : (newStep > session.step ? VelAnswerFeedback.stepUp : VelAnswerFeedback.tryAgain);

      state = state.copyWith(
        busy: false,
        typing: false,
        offline: false,
        session: updatedSession,
        progressByTopic: updatedProgress,
        answerFeedback: feedback,
        messages: [
          ...state.messages.map((m) => m.pending ? m.copyWith(pending: false) : m),
          VelMessage(
            role: VelRole.tutor,
            content: reply,
            step: newStep,
            topic: session.topic,
            createdAt: DateTime.now(),
          ),
        ],
      );
      unawaited(
        ref.read(velAudioProvider.notifier).play(
          switch (feedback) {
            VelAnswerFeedback.completed => VelSfx.celebrate,
            VelAnswerFeedback.stepUp => VelSfx.correct,
            VelAnswerFeedback.tryAgain => VelSfx.wrong,
            VelAnswerFeedback.none => VelSfx.tap,
          },
        ),
      );
      unawaited(flushQueue());
    } catch (_) {
      final hint = VelHints.forStep(session.step, session.hintCount, topic: session.topic);
      state = state.copyWith(
        busy: false,
        typing: false,
        offline: true,
        session: session.copyWith(messageCount: session.messageCount + 2),
        messages: [
          ...state.messages.map((m) => m.pending ? m.copyWith(pending: false) : m),
          VelMessage(
            role: VelRole.tutor,
            content: hint,
            step: session.step,
            topic: session.topic,
            kind: 'hint',
            createdAt: DateTime.now(),
          ),
        ],
      );
      await _enqueue({
        'type': 'tutor_offline',
        'payload': {'topic': session.topic, 'step': session.step},
        'client_event_id': _eventId(),
      });
    }
  }

  // -------------------------------------------------------------------- hint

  Future<void> requestHint() async {
    final session = state.session;
    if (session == null || state.hintBusy) return;

    state = state.copyWith(
      hintBusy: true,
      clearError: true,
      answerFeedback: VelAnswerFeedback.none,
    );
    unawaited(ref.read(velAudioProvider.notifier).play(VelSfx.tap));

    try {
      final data = await _api.hint(session.id, topic: session.topic);
      final hint = (data['hint'] ?? '') as String;
      final count = (data['hint_count'] as num?)?.toInt() ?? session.hintCount;

      final updatedProgress = Map<String, VelTopicProgress>.from(state.progressByTopic)
        ..[session.topic] = VelTopicProgress(
          topic: session.topic,
          step: session.step,
          hintCount: count,
          messageCount: session.messageCount,
          completed: session.completed,
        );

      state = state.copyWith(
        hintBusy: false,
        offline: false,
        session: session.copyWith(hintCount: count),
        progressByTopic: updatedProgress,
        messages: [
          ...state.messages,
          VelMessage(
            role: VelRole.tutor,
            content: hint,
            step: session.step,
            topic: session.topic,
            kind: 'hint',
            createdAt: DateTime.now(),
          ),
        ],
      );
      unawaited(flushQueue());
    } catch (_) {
      final count = min(VelEnv.maxHints, session.hintCount + 1);
      final updatedProgress = Map<String, VelTopicProgress>.from(state.progressByTopic)
        ..[session.topic] = VelTopicProgress(
          topic: session.topic,
          step: session.step,
          hintCount: count,
          messageCount: session.messageCount,
          completed: session.completed,
        );
      state = state.copyWith(
        hintBusy: false,
        offline: true,
        session: session.copyWith(hintCount: count),
        progressByTopic: updatedProgress,
        messages: [
          ...state.messages,
          VelMessage(
            role: VelRole.tutor,
            content: VelHints.forStep(session.step, session.hintCount, topic: session.topic),
            step: session.step,
            topic: session.topic,
            kind: 'hint',
            createdAt: DateTime.now(),
          ),
        ],
      );
      await _enqueue({
        'type': 'hint_used',
        'payload': {'topic': session.topic, 'step': session.step, 'offline': true},
        'client_event_id': _eventId(),
      });
    }
  }

  // ----------------------------------------------------------------- summary

  Future<VelSummary> loadSummary() async {
    final session = state.session;
    if (session == null) return VelSummary.fallback;
    try {
      final summary = await _api.summary(session.id, topic: session.topic);
      state = state.copyWith(summary: summary, offline: false);
      return summary;
    } catch (_) {
      final base = VelTopics.of(session.topic).fallbackSummary;
      final fallback = VelSummary(
        topic: base.topic,
        title: base.title,
        unit: base.unit,
        roofArea: base.roofArea,
        breakdown: base.breakdown,
        hintCount: session.hintCount,
        reflection: base.reflection,
        completed: session.completed,
        step: session.step,
      );
      state = state.copyWith(summary: fallback, offline: true);
      return fallback;
    }
  }

  // ------------------------------------------------------------------ events

  Future<void> recordEvent(String type, [Map<String, dynamic>? payload]) async {
    final session = state.session;
    if (session == null) return;
    final event = {
      'type': type,
      'payload': {'topic': session.topic, ...?payload},
      'client_event_id': _eventId(),
    };
    try {
      await _api.sync(session.id, [event]);
    } catch (_) {
      await _enqueue(event);
    }
  }

  Future<void> _enqueue(Map<String, dynamic> event) async {
    final prefs = await _store;
    final queue = _readQueue(prefs.getString(_kQueue))..add(event);
    await prefs.setString(_kQueue, jsonEncode(queue));
    state = state.copyWith(pendingEvents: queue.length, offline: true);
  }

  Future<void> flushQueue() async {
    final session = state.session;
    if (session == null) return;
    final prefs = await _store;
    final queue = _readQueue(prefs.getString(_kQueue));
    if (queue.isEmpty) return;
    try {
      await _api.sync(session.id, queue);
      await prefs.remove(_kQueue);
      state = state.copyWith(pendingEvents: 0, offline: false);
    } catch (_) {
      // Keep the queue for the next attempt.
    }
  }

  void clearError() => state = state.copyWith(clearError: true);

  List<Map<String, dynamic>> _readQueue(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  String _eventId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 20)}';

  bool _isServerError(String code) =>
      code == 'invalid_code' ||
      code == 'invalid_alias' ||
      code == 'alias_taken' ||
      code == 'forbidden';
}

final velControllerProvider =
    NotifierProvider<VelController, VelState>(VelController.new);
