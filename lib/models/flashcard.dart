class Flashcard {
  int? id;
  int subjectId;
  String question;
  String answer;
  int difficulty;
  int reviewCount;
  DateTime? lastCorrectDate;
  bool isAiGenerated;
  DateTime createdAt;

  Flashcard({
    this.id,
    required this.subjectId,
    required this.question,
    required this.answer,
    this.difficulty = 1,
    this.reviewCount = 0,
    this.lastCorrectDate,
    this.isAiGenerated = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'question': question,
      'answer': answer,
      'difficulty': difficulty,
      'reviewCount': reviewCount,
      'lastCorrectDate': lastCorrectDate?.toIso8601String(),
      'isAiGenerated': isAiGenerated ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Flashcard.fromMap(Map<String, dynamic> map) {
    return Flashcard(
      id: map['id'] as int?,
      subjectId: map['subjectId'] as int,
      question: map['question'] as String,
      answer: map['answer'] as String,
      difficulty: map['difficulty'] as int,
      reviewCount: map['reviewCount'] as int,
      lastCorrectDate: map['lastCorrectDate'] != null
          ? DateTime.parse(map['lastCorrectDate'] as String)
          : null,
      isAiGenerated: (map['isAiGenerated'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  Flashcard copyWith({
    int? id,
    int? subjectId,
    String? question,
    String? answer,
    int? difficulty,
    int? reviewCount,
    DateTime? lastCorrectDate,
    bool? isAiGenerated,
    DateTime? createdAt,
  }) {
    return Flashcard(
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      difficulty: difficulty ?? this.difficulty,
      reviewCount: reviewCount ?? this.reviewCount,
      lastCorrectDate: lastCorrectDate ?? this.lastCorrectDate,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get needsReview {
    if (lastCorrectDate == null) return true;
    return DateTime.now().difference(lastCorrectDate!).inHours > 48;
  }
}