import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/subject.dart';
import '../models/flashcard.dart';
import '../models/study_session.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _db;

  DatabaseService._();
  static DatabaseService get instance => _instance ??= DatabaseService._();

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'studypulse.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE subjects (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            confidenceLevel INTEGER NOT NULL,
            intervalHours REAL NOT NULL,
            easeFactor REAL NOT NULL,
            repetitionCount INTEGER NOT NULL,
            nextReviewDate TEXT NOT NULL,
            sessionScores TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            colorIndex INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE flashcards (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            subjectId INTEGER NOT NULL,
            question TEXT NOT NULL,
            answer TEXT NOT NULL,
            difficulty INTEGER NOT NULL,
            reviewCount INTEGER NOT NULL,
            lastCorrectDate TEXT,
            isAiGenerated INTEGER NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE study_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            subjectId INTEGER NOT NULL,
            durationSeconds INTEGER NOT NULL,
            sessionType TEXT NOT NULL,
            performanceScore REAL NOT NULL,
            startedAt TEXT NOT NULL,
            endedAt TEXT NOT NULL,
            completed INTEGER NOT NULL,
            notes TEXT
          )
        ''');
      },
    );
  }

  // ── SUBJECTS ──────────────────────────────────────────────────────────────

  Future<List<Subject>> getAllSubjects() async {
    final d = await db;
    final maps = await d.query('subjects');
    return maps.map(Subject.fromMap).toList();
  }

  Future<Subject?> getSubjectById(int id) async {
    final d = await db;
    final maps = await d.query('subjects', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Subject.fromMap(maps.first);
  }

  Future<int> saveSubject(Subject subject) async {
    final d = await db;
    if (subject.id == null) {
      return d.insert('subjects', subject.toMap());
    } else {
      await d.update('subjects', subject.toMap(),
          where: 'id = ?', whereArgs: [subject.id]);
      return subject.id!;
    }
  }

  Future<void> deleteSubject(int id) async {
    final d = await db;
    await d.delete('subjects', where: 'id = ?', whereArgs: [id]);
    await d.delete('flashcards', where: 'subjectId = ?', whereArgs: [id]);
    await d.delete('study_sessions', where: 'subjectId = ?', whereArgs: [id]);
  }

  Future<List<Subject>> getDueSubjects() async {
    final all = await getAllSubjects();
    return all.where((s) => s.isDue).toList()
      ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));
  }

  // ── FLASHCARDS ────────────────────────────────────────────────────────────

  Future<List<Flashcard>> getFlashcardsForSubject(int subjectId) async {
    final d = await db;
    final maps = await d.query('flashcards',
        where: 'subjectId = ?', whereArgs: [subjectId]);
    return maps.map(Flashcard.fromMap).toList();
  }

  Future<int> saveFlashcard(Flashcard card) async {
    final d = await db;
    if (card.id == null) {
      return d.insert('flashcards', card.toMap());
    } else {
      await d.update('flashcards', card.toMap(),
          where: 'id = ?', whereArgs: [card.id]);
      return card.id!;
    }
  }

  Future<void> saveFlashcards(List<Flashcard> cards) async {
    final d = await db;
    final batch = d.batch();
    for (final card in cards) {
      batch.insert('flashcards', card.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteFlashcard(int id) async {
    final d = await db;
    await d.delete('flashcards', where: 'id = ?', whereArgs: [id]);
  }

  // ── SESSIONS ──────────────────────────────────────────────────────────────

  Future<int> saveSession(StudySession session) async {
    final d = await db;
    return d.insert('study_sessions', session.toMap());
  }

  Future<List<StudySession>> getRecentSessions({int days = 7}) async {
    final d = await db;
    final since = DateTime.now().subtract(Duration(days: days)).toIso8601String();
    final maps = await d.query('study_sessions',
        where: 'startedAt > ?', whereArgs: [since], orderBy: 'startedAt DESC');
    return maps.map(StudySession.fromMap).toList();
  }

  // ── DASHBOARD ─────────────────────────────────────────────────────────────

  Future<DashboardStats> getDashboardStats() async {
    final subjects = await getAllSubjects();
    final recentSessions = await getRecentSessions(days: 7);
    final d = await db;
    final countResult = await d.rawQuery('SELECT COUNT(*) as c FROM flashcards');
    final totalFlashcards = (countResult.first['c'] as int?) ?? 0;

    final totalStudyMinutes = recentSessions.fold<int>(
        0, (sum, s) => sum + (s.durationSeconds ~/ 60));

    final avgRetention = subjects.isEmpty
        ? 0.0
        : subjects.map((s) => s.retentionPercent).reduce((a, b) => a + b) /
            subjects.length;

    return DashboardStats(
      totalSubjects: subjects.length,
      totalFlashcards: totalFlashcards,
      dueCount: subjects.where((s) => s.isDue).length,
      weeklyStudyMinutes: totalStudyMinutes,
      averageRetention: avgRetention,
      sessionsThisWeek: recentSessions.length,
    );
  }
}

class DashboardStats {
  final int totalSubjects;
  final int totalFlashcards;
  final int dueCount;
  final int weeklyStudyMinutes;
  final double averageRetention;
  final int sessionsThisWeek;

  const DashboardStats({
    required this.totalSubjects,
    required this.totalFlashcards,
    required this.dueCount,
    required this.weeklyStudyMinutes,
    required this.averageRetention,
    required this.sessionsThisWeek,
  });

  String get weeklyStudyLabel {
    if (weeklyStudyMinutes >= 60) {
      final h = weeklyStudyMinutes ~/ 60;
      final m = weeklyStudyMinutes % 60;
      return '${h}h${m > 0 ? ' ${m}min' : ''}';
    }
    return '$weeklyStudyMinutes min';
  }
}