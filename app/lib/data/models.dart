class VelSession {
  const VelSession({
    required this.id,
    required this.alias,
    required this.classId,
    required this.className,
    required this.classCode,
    required this.step,
    required this.hintCount,
    required this.messageCount,
    required this.completed,
    this.topic = 'kampung_naga',
  });

  final String id;
  final String alias;
  final String classId;
  final String className;
  final String classCode;
  final int step;
  final int hintCount;
  final int messageCount;
  final bool completed;
  final String topic;

  factory VelSession.fromJoinRow(Map<String, dynamic> row) => VelSession(
        id: row['session_id'] as String,
        alias: row['alias'] as String,
        classId: row['class_id'] as String,
        className: (row['class_name'] ?? 'Kelas') as String,
        classCode: (row['class_code'] ?? '') as String,
        step: (row['step'] as num?)?.toInt() ?? 1,
        hintCount: (row['hint_count'] as num?)?.toInt() ?? 0,
        messageCount: (row['message_count'] as num?)?.toInt() ?? 0,
        completed: row['completed_at'] != null,
        topic: (row['topic'] ?? 'kampung_naga') as String,
      );

  factory VelSession.fromStateRow(Map<String, dynamic> row) => VelSession(
        id: row['session_id'] as String,
        alias: row['alias'] as String,
        classId: row['class_id'] as String,
        className: (row['class_name'] ?? 'Kelas') as String,
        classCode: (row['class_code'] ?? '') as String,
        step: (row['step'] as num?)?.toInt() ?? 1,
        hintCount: (row['hint_count'] as num?)?.toInt() ?? 0,
        messageCount: (row['message_count'] as num?)?.toInt() ?? 0,
        completed: row['completed_at'] != null,
        topic: (row['topic'] ?? 'kampung_naga') as String,
      );

  VelSession copyWith({
    int? step,
    int? hintCount,
    int? messageCount,
    bool? completed,
    String? alias,
    String? topic,
  }) =>
      VelSession(
        id: id,
        alias: alias ?? this.alias,
        classId: classId,
        className: className,
        classCode: classCode,
        step: step ?? this.step,
        hintCount: hintCount ?? this.hintCount,
        messageCount: messageCount ?? this.messageCount,
        completed: completed ?? this.completed,
        topic: topic ?? this.topic,
      );
}

enum VelRole { student, tutor, system }

class VelMessage {
  const VelMessage({
    required this.role,
    required this.content,
    required this.step,
    this.topic = 'kampung_naga',
    this.kind = 'chat',
    this.pending = false,
    this.createdAt,
  });

  final VelRole role;
  final String content;
  final int step;
  final String topic;
  final String kind;
  final bool pending;
  final DateTime? createdAt;

  bool get isStudent => role == VelRole.student;
  bool get isHint => kind == 'hint';

  factory VelMessage.fromRow(Map<String, dynamic> row) => VelMessage(
        role: switch (row['role']) {
          'student' => VelRole.student,
          'system' => VelRole.system,
          _ => VelRole.tutor,
        },
        content: row['content'] as String,
        step: (row['step'] as num?)?.toInt() ?? 1,
        topic: (row['topic'] ?? 'kampung_naga') as String,
        kind: (row['kind'] ?? 'chat') as String,
        createdAt: DateTime.tryParse((row['created_at'] ?? '') as String),
      );

  VelMessage copyWith({String? content, bool? pending}) => VelMessage(
        role: role,
        content: content ?? this.content,
        step: step,
        topic: topic,
        kind: kind,
        pending: pending ?? this.pending,
        createdAt: createdAt,
      );
}

class VelBreakdownItem {
  const VelBreakdownItem({required this.label, required this.detail, required this.area});

  final String label;
  final String detail;
  final num area;

  factory VelBreakdownItem.fromJson(Map<String, dynamic> json) => VelBreakdownItem(
        label: json['label'] as String,
        detail: json['detail'] as String,
        area: json['area'] as num,
      );
}

class VelSummary {
  const VelSummary({
    required this.roofArea,
    required this.breakdown,
    required this.hintCount,
    required this.reflection,
    required this.completed,
    required this.step,
    this.topic = 'kampung_naga',
    this.title = 'Atap Kampung Naga',
    this.unit = 'm²',
  });

  final num roofArea;
  final List<VelBreakdownItem> breakdown;
  final int hintCount;
  final String reflection;
  final bool completed;
  final int step;
  final String topic;
  final String title;
  final String unit;

  factory VelSummary.fromJson(Map<String, dynamic> json) => VelSummary(
        topic: (json['topic'] ?? 'kampung_naga') as String,
        title: (json['title'] ?? 'Atap Kampung Naga') as String,
        unit: (json['unit'] ?? 'm²') as String,
        roofArea: (json['figures']?['roofArea'] as num?) ??
            (json['figures']?['totalArea'] as num?) ??
            124,
        breakdown: ((json['breakdown'] as List?) ?? const [])
            .map((e) => VelBreakdownItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        hintCount: (json['hint_count'] as num?)?.toInt() ?? 0,
        reflection: (json['reflection'] ?? '') as String,
        completed: json['completed'] == true,
        step: (json['step'] as num?)?.toInt() ?? 1,
      );

  static const fallback = VelSummary(
    topic: 'kampung_naga',
    title: 'Atap Kampung Naga',
    unit: 'm²',
    roofArea: 124,
    breakdown: [
      VelBreakdownItem(label: 'Dua segitiga depan & belakang', detail: '2 x (1/2 x 6 x 4)', area: 24),
      VelBreakdownItem(label: 'Dua bidang miring ijuk', detail: '2 x (5 x 10)', area: 100),
      VelBreakdownItem(label: 'Total luas ijuk atap', detail: 'tanpa alas & plafon', area: 124),
    ],
    hintCount: 0,
    reflection: 'Kenapa sih bidang alas atau plafon nggak ikut dihitung saat pasang ijuk?',
    completed: false,
    step: 4,
  );
}

class VelTopicProgress {
  const VelTopicProgress({
    required this.topic,
    required this.step,
    required this.hintCount,
    required this.messageCount,
    required this.completed,
  });

  final String topic;
  final int step;
  final int hintCount;
  final int messageCount;
  final bool completed;

  factory VelTopicProgress.fromRow(Map<String, dynamic> row) => VelTopicProgress(
        topic: (row['topic'] ?? 'kampung_naga') as String,
        step: (row['step'] as num?)?.toInt() ?? 1,
        hintCount: (row['hint_count'] as num?)?.toInt() ?? 0,
        messageCount: (row['message_count'] as num?)?.toInt() ?? 0,
        completed: row['completed_at'] != null,
      );
}
