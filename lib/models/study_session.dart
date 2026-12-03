class StudySession {
  int? id;
  int subjectId;
  int durationSeconds;
  String sessionType;
  double performanceScore;
  DateTime startedAt;
  DateTime endedAt;
  bool completed;
  String? notes;

  StudySession({
    this.id,
    required this.subjectId,
    required this.durationSeconds,
    required this.sessionType,
    required this.performanceScore,
    required this.startedAt,
    required this.endedAt,
    this.completed = true,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'durationSeconds': durationSeconds,
      'sessionType': sessionType,
      'performanceScore': performanceScore,
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'completed': completed ? 1 : 0,
      'notes': notes,
    };
  }

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      id: map['id'] as int?,
      subjectId: map['subjectId'] as int,
      durationSeconds: map['durationSeconds'] as int,
      sessionType: map['sessionType'] as String,
      performanceScore: (map['performanceScore'] as num).toDouble(),
      startedAt: DateTime.parse(map['startedAt'] as String),
      endedAt: DateTime.parse(map['endedAt'] as String),
      completed: (map['completed'] as int) == 1,
      notes: map['notes'] as String?,
    );
  }

  String get durationLabel {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}