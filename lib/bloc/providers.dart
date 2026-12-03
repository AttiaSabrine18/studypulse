import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/subject.dart';
import '../models/flashcard.dart';
import '../services/database_service.dart';
import '../services/spaced_repetition_service.dart';
import '../services/ai_service.dart';
import '../services/pomodoro_service.dart';

// ── Services ──────────────────────────────────────────────────────────────────

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

final spacedRepetitionProvider = Provider<SpacedRepetitionService>((ref) {
  return SpacedRepetitionService();
});

final aiServiceProvider = Provider<AiService>((ref) {
  return AiService();
});

final pomodoroServiceProvider = ChangeNotifierProvider<PomodoroService>((ref) {
  return PomodoroService();
});

// ── Dashboard ─────────────────────────────────────────────────────────────────

final dashboardStatsProvider = FutureProvider((ref) async {
  final db = ref.watch(databaseServiceProvider);
  return db.getDashboardStats();
});

// ── Subjects ──────────────────────────────────────────────────────────────────

class SubjectsNotifier extends AsyncNotifier<List<Subject>> {
  @override
  Future<List<Subject>> build() async {
    final db = ref.watch(databaseServiceProvider);
    final sr = ref.watch(spacedRepetitionProvider);
    final subjects = await db.getAllSubjects();
    return sr.prioritize(subjects);
  }

  Future<void> addSubject(Subject subject) async {
    final db = ref.read(databaseServiceProvider);
    final id = await db.saveSubject(subject);
    subject.id = id;
    ref.invalidateSelf();
  }

  Future<void> updateSubject(Subject subject) async {
    final db = ref.read(databaseServiceProvider);
    await db.saveSubject(subject);
    ref.invalidateSelf();
  }

  Future<void> deleteSubject(int id) async {
    final db = ref.read(databaseServiceProvider);
    await db.deleteSubject(id);
    ref.invalidateSelf();
    ref.invalidate(dashboardStatsProvider);
  }

  Future<void> reviewSubject(int subjectId, int grade) async {
    final db = ref.read(databaseServiceProvider);
    final sr = ref.read(spacedRepetitionProvider);
    final subject = await db.getSubjectById(subjectId);
    if (subject == null) return;
    final updated = sr.updateAfterReview(subject, grade);
    await db.saveSubject(updated);
    ref.invalidateSelf();
    ref.invalidate(dashboardStatsProvider);
  }
}

final subjectsNotifierProvider =
    AsyncNotifierProvider<SubjectsNotifier, List<Subject>>(SubjectsNotifier.new);

final subjectsProvider = FutureProvider<List<Subject>>((ref) async {
  final db = ref.watch(databaseServiceProvider);
  final sr = ref.watch(spacedRepetitionProvider);
  final subjects = await db.getAllSubjects();
  return sr.prioritize(subjects);
});

// ── Flashcards ────────────────────────────────────────────────────────────────

class FlashcardsNotifier extends AsyncNotifier<List<Flashcard>> {
  int? _subjectId;

  void setSubjectId(int id) {
    _subjectId = id;
    ref.invalidateSelf();
  }

  @override
  Future<List<Flashcard>> build() async {
    if (_subjectId == null) return [];
    final db = ref.watch(databaseServiceProvider);
    return db.getFlashcardsForSubject(_subjectId!);
  }

  // 👇 Modifié pour accepter courseText
  Future<void> generateAiFlashcards(
    String topic,
    int subjectId, {
    String? courseText,
  }) async {
    final ai = ref.read(aiServiceProvider);
    final db = ref.read(databaseServiceProvider);
    state = const AsyncLoading();
    try {
      final cards = await ai.generateFlashcards(
        topic: topic,
        subjectId: subjectId,
        count: 5,
        courseText: courseText, // 👈 Transmis au service
      );
      await db.saveFlashcards(cards);
      _subjectId = subjectId;
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> markReviewed(Flashcard card, bool correct) async {
    final db = ref.read(databaseServiceProvider);
    final updated = card.copyWith(
      reviewCount: card.reviewCount + 1,
      lastCorrectDate: correct ? DateTime.now() : card.lastCorrectDate,
    );
    await db.saveFlashcard(updated);
    ref.invalidateSelf();
  }

  Future<void> deleteCard(int id) async {
    final db = ref.read(databaseServiceProvider);
    await db.deleteFlashcard(id);
    ref.invalidateSelf();
  }
}

final flashcardsNotifierProvider =
    AsyncNotifierProvider<FlashcardsNotifier, List<Flashcard>>(
        FlashcardsNotifier.new);

// ── UI State ──────────────────────────────────────────────────────────────────

final navIndexProvider = StateProvider<int>((ref) => 0);
final selectedSubjectProvider = StateProvider<Subject?>((ref) => null);