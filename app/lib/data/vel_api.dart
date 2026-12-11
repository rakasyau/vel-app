import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class VelApiException implements Exception {
  VelApiException(this.code, [this.detail]);

  final String code;
  final String? detail;

  String get message => switch (code) {
        'invalid_code' => 'Kode kelas tidak ketemu nih. Coba cek huruf dan angkanya lagi ya!',
        'invalid_alias' => 'Nama samaran diisi 1–24 karakter ya.',
        'alias_taken' => 'Nama itu sudah dipakai temanmu. Coba nama panggilan lain!',
        'message_too_long' => 'Pesannya kepanjangan nih, coba diringkas dulu ya.',
        'limit_reached' => 'Sesi latihan topik ini sudah mencapai 30 pesan.',
        'session_not_found' => 'Sesi nggak ketemu nih. Coba masuk ulang kelas.',
        'forbidden' => 'Kamu tidak punya akses ke sesi ini.',
        _ => 'Koneksi lagi terganggu. Coba lagi sebentar ya!',
      };

  @override
  String toString() => 'VelApiException($code)';
}

/// Thin wrapper over Supabase. All LLM work happens in Edge Functions, so this
/// client never sees a provider key.
class VelApi {
  VelApi(this._client);

  final SupabaseClient _client;

  static const _tutorTimeout = Duration(seconds: 35);

  Future<void> ensureSignedIn() async {
    if (_client.auth.currentUser != null) return;
    await _client.auth.signInAnonymously();
  }

  Future<VelSession> joinClass({required String code, required String alias}) async {
    await ensureSignedIn();
    try {
      final rows = await _client.rpc<dynamic>(
        'join_class',
        params: {'p_code': code.trim().toUpperCase(), 'p_alias': alias.trim()},
      );
      final list = (rows as List).cast<dynamic>();
      if (list.isEmpty) throw VelApiException('invalid_code');
      final row = Map<String, dynamic>.from(list.first as Map);
      return VelSession.fromJoinRow(row);
    } on PostgrestException catch (e) {
      throw VelApiException(_mapPgError(e.message));
    }
  }

  Future<VelSession?> restoreSession(String sessionId) async {
    await ensureSignedIn();
    final rows = await _client.rpc<dynamic>(
      'session_state',
      params: {'p_session_id': sessionId},
    );
    final list = (rows as List).cast<dynamic>();
    if (list.isEmpty) return null;
    return VelSession.fromStateRow(Map<String, dynamic>.from(list.first as Map));
  }

  Future<Map<String, dynamic>> selectTopic({
    required String sessionId,
    required String topic,
  }) async {
    await ensureSignedIn();
    final rows = await _client.rpc<dynamic>(
      'select_topic',
      params: {'p_session_id': sessionId, 'p_topic': topic},
    );
    final list = (rows as List).cast<dynamic>();
    if (list.isEmpty) throw VelApiException('session_not_found');
    return Map<String, dynamic>.from(list.first as Map);
  }

  Future<List<VelTopicProgress>> topicProgress(String sessionId) async {
    final rows = await _client
        .from('session_topics')
        .select('topic, step, hint_count, message_count, completed_at')
        .eq('session_id', sessionId);
    return (rows as List)
        .map((e) => VelTopicProgress.fromRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<VelMessage>> messages(String sessionId, {String topic = 'kampung_naga'}) async {
    final rows = await _client
        .from('messages')
        .select('role, content, step, topic, kind, created_at')
        .eq('session_id', sessionId)
        .eq('topic', topic)
        .order('created_at', ascending: true);
    return (rows as List)
        .map((e) => VelMessage.fromRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> tutor({
    required String sessionId,
    required String message,
    required String topic,
  }) async {
    return _invoke('tutor', {
      'session_id': sessionId,
      'message': message,
      'topic': topic,
    });
  }

  Future<Map<String, dynamic>> hint(String sessionId, {required String topic}) async {
    return _invoke('hint', {'session_id': sessionId, 'topic': topic});
  }

  Future<VelSummary> summary(String sessionId, {required String topic}) async {
    final data = await _invoke('summary', {'session_id': sessionId, 'topic': topic});
    return VelSummary.fromJson(data);
  }

  Future<int> sync(String sessionId, List<Map<String, dynamic>> events) async {
    if (events.isEmpty) return 0;
    final data = await _invoke('sync', {'session_id': sessionId, 'events': events});
    return (data['inserted'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> _invoke(String name, Map<String, dynamic> body) async {
    await ensureSignedIn();
    try {
      final response = await _client.functions
          .invoke(name, body: body)
          .timeout(_tutorTimeout);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['error'] != null) {
          throw VelApiException(data['error'] as String, data['detail'] as String?);
        }
        return data;
      }
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      throw VelApiException('bad_response');
    } on TimeoutException {
      throw VelApiException('timeout');
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] != null) {
        throw VelApiException(details['error'] as String, details['detail']?.toString());
      }
      throw VelApiException('function_${e.status}');
    }
  }

  String _mapPgError(String raw) {
    for (final key in ['invalid_code', 'invalid_alias', 'alias_taken', 'not_authenticated']) {
      if (raw.contains(key)) return key;
    }
    return 'unknown';
  }
}
