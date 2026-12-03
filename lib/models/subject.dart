class Subject {
  int? id;
  String name;
  int confidenceLevel;
  double intervalHours;
  double easeFactor;
  int repetitionCount;
  DateTime nextReviewDate;
  List<double> sessionScores;
  DateTime createdAt;
  int colorIndex;

  Subject({
    this.id,
    required this.name,
    required this.confidenceLevel,
    this.intervalHours = 24.0,
    this.easeFactor = 2.5,
    this.repetitionCount = 0,
    this.colorIndex = 0,
    DateTime? nextReviewDate,
    List<double>? sessionScores,
    DateTime? createdAt,
  })  : nextReviewDate = nextReviewDate ?? DateTime.now().add(const Duration(hours: 24)),
        sessionScores = sessionScores ?? [],
        createdAt = createdAt ?? DateTime.now();

  // ── SQLite conversion ──────────────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'confidenceLevel': confidenceLevel,
      'intervalHours': intervalHours,
      'easeFactor': easeFactor,
      'repetitionCount': repetitionCount,
      'nextReviewDate': nextReviewDate.toIso8601String(),
      'sessionScores': sessionScores.join(','),
      'createdAt': createdAt.toIso8601String(),
      'colorIndex': colorIndex,
    };
  }

  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'] as int?,
      name: map['name'] as String,
      confidenceLevel: map['confidenceLevel'] as int,
      intervalHours: (map['intervalHours'] as num).toDouble(),
      easeFactor: (map['easeFactor'] as num).toDouble(),
      repetitionCount: map['repetitionCount'] as int,
      nextReviewDate: DateTime.parse(map['nextReviewDate'] as String),
      sessionScores: (map['sessionScores'] as String).isEmpty
          ? []
          : (map['sessionScores'] as String)
              .split(',')
              .map(double.parse)
              .toList(),
      createdAt: DateTime.parse(map['createdAt'] as String),
      colorIndex: map['colorIndex'] as int,
    );
  }

  Subject copyWith({
    int? id,
    String? name,
    int? confidenceLevel,
    double? intervalHours,
    double? easeFactor,
    int? repetitionCount,
    DateTime? nextReviewDate,
    List<double>? sessionScores,
    DateTime? createdAt,
    int? colorIndex,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      confidenceLevel: confidenceLevel ?? this.confidenceLevel,
      intervalHours: intervalHours ?? this.intervalHours,
      easeFactor: easeFactor ?? this.easeFactor,
      repetitionCount: repetitionCount ?? this.repetitionCount,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      sessionScores: sessionScores ?? this.sessionScores,
      createdAt: createdAt ?? this.createdAt,
      colorIndex: colorIndex ?? this.colorIndex,
    );
  }

  // ── Algorithme SM-2 ────────────────────────────────────────────────────
  double get priorityScore {
    final now = DateTime.now();
    final hoursOverdue = now.difference(nextReviewDate).inMinutes / 60.0;
    final urgency = hoursOverdue > 0
        ? (hoursOverdue / intervalHours).clamp(0.0, 3.0)
        : 0.0;
    final confidenceFactor = (6 - confidenceLevel) / 5.0;
    final retentionDecay = _estimateRetentionDecay();
    return ((urgency * 40) + (confidenceFactor * 35) + (retentionDecay * 25))
        .clamp(0.0, 100.0);
  }

  double _estimateRetentionDecay() {
    final now = DateTime.now();
    final hoursSinceLastReview = now
        .difference(nextReviewDate.subtract(Duration(hours: intervalHours.round())))
        .inHours
        .toDouble();
    if (hoursSinceLastReview <= 0) return 0.0;
    final stability = intervalHours * easeFactor;
    final retention = _exponentialDecay(hoursSinceLastReview, stability);
    return (1.0 - retention).clamp(0.0, 1.0);
  }

  double _exponentialDecay(double t, double s) {
    if (s <= 0) return 1.0;
    return (1.0 / (1.0 + (t / s))).clamp(0.0, 1.0);
  }

  double get retentionPercent =>
      ((1.0 - _estimateRetentionDecay()) * 100).clamp(0.0, 100.0);

  double get averageScore {
    if (sessionScores.isEmpty) return confidenceLevel / 5.0;
    return sessionScores.reduce((a, b) => a + b) / sessionScores.length;
  }

  bool get isDue => DateTime.now().isAfter(nextReviewDate);

  String get nextReviewLabel {
    final now = DateTime.now();
    final diff = nextReviewDate.difference(now);
    if (diff.isNegative) return 'En retard !';
    if (diff.inMinutes < 60) return 'Dans ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Dans ${diff.inHours}h';
    return 'Dans ${diff.inDays}j';
  }
}