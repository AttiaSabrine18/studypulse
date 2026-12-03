import 'package:flutter_test/flutter_test.dart';
import 'package:studypulse/models/subject.dart';
import 'package:studypulse/services/spaced_repetition_service.dart';

/// Helper pour créer un Subject avec une nextReviewDate personnalisée
Subject makeSubject({
  required String name,
  required int confidenceLevel,
  DateTime? nextReviewDate,
}) {
  final s = Subject(name: name, confidenceLevel: confidenceLevel);
  if (nextReviewDate != null) s.nextReviewDate = nextReviewDate;
  return s;
}

void main() {
  late SpacedRepetitionService sr;
  late Subject testSubject;

  setUp(() {
    sr = SpacedRepetitionService();
    testSubject = Subject(name: 'Test', confidenceLevel: 3);
  });

  group('SpacedRepetitionService – SM-2', () {
    test('Première révision réussie (grade 4) → intervalle 24h', () {
      final updated = sr.updateAfterReview(testSubject, 4);
      expect(updated.repetitionCount, 1);
      expect(updated.intervalHours, closeTo(24.0, 0.1));
    });

    test('Deuxième révision réussie → intervalle 144h', () {
      var s = sr.updateAfterReview(testSubject, 4);
      s = sr.updateAfterReview(s, 4);
      expect(s.repetitionCount, 2);
      expect(s.intervalHours, closeTo(144.0, 0.1));
    });

    test('Troisième révision réussie → intervalle > 144h (EF × intervalle)', () {
      var s = sr.updateAfterReview(testSubject, 5);
      s = sr.updateAfterReview(s, 5);
      s = sr.updateAfterReview(s, 5);
      expect(s.intervalHours, greaterThan(144.0));
    });

    test('Révision échouée (grade 1) → réinitialisation', () {
      var s = sr.updateAfterReview(testSubject, 5);
      s = sr.updateAfterReview(s, 5);
      s = sr.updateAfterReview(s, 1);
      expect(s.repetitionCount, 0);
      expect(s.intervalHours, closeTo(24.0, 0.1));
    });

    test('Le facteur de facilité ne descend pas en dessous de 1.3', () {
      var s = testSubject;
      for (int i = 0; i < 10; i++) {
        s = sr.updateAfterReview(s, 0);
      }
      expect(s.easeFactor, greaterThanOrEqualTo(1.3));
    });

    test('Le facteur de facilité ne monte pas au-dessus de 3.5', () {
      var s = testSubject;
      for (int i = 0; i < 20; i++) {
        s = sr.updateAfterReview(s, 5);
      }
      expect(s.easeFactor, lessThanOrEqualTo(3.5));
    });

    test('L\'historique de sessions est plafonné à 50 entrées', () {
      var s = testSubject;
      for (int i = 0; i < 60; i++) {
        s = sr.updateAfterReview(s, 4);
      }
      expect(s.sessionScores.length, lessThanOrEqualTo(50));
    });

    test('Score de priorité plus élevé pour matière en retard', () {
      final dueSubject = makeSubject(
        name: 'En retard',
        confidenceLevel: 1,
        nextReviewDate: DateTime.now().subtract(const Duration(hours: 48)),
      );
      final freshSubject = makeSubject(
        name: 'Récent',
        confidenceLevel: 5,
        nextReviewDate: DateTime.now().add(const Duration(days: 7)),
      );
      expect(dueSubject.priorityScore, greaterThan(freshSubject.priorityScore));
    });

    test('Tri par priorité place les matières critiques en premier', () {
      final subjects = [
        makeSubject(name: 'B', confidenceLevel: 4,
            nextReviewDate: DateTime.now().add(const Duration(days: 3))),
        makeSubject(name: 'A', confidenceLevel: 1,
            nextReviewDate: DateTime.now().subtract(const Duration(hours: 10))),
        makeSubject(name: 'C', confidenceLevel: 5,
            nextReviewDate: DateTime.now().add(const Duration(days: 10))),
      ];
      final sorted = sr.prioritize(subjects);
      expect(sorted.first.name, 'A');
    });

    test('Durée Pomodoro recommandée cohérente avec la priorité', () {
      final highPrioritySubject = makeSubject(
        name: 'Urgent',
        confidenceLevel: 1,
        nextReviewDate: DateTime.now().subtract(const Duration(hours: 72)),
      );
      final lowPrioritySubject = makeSubject(
        name: 'Facile',
        confidenceLevel: 5,
        nextReviewDate: DateTime.now().add(const Duration(days: 14)),
      );
      final highDuration = sr.recommendedPomodoroDuration(highPrioritySubject);
      final lowDuration = sr.recommendedPomodoroDuration(lowPrioritySubject);
      expect(highDuration, greaterThanOrEqualTo(lowDuration));
    });
  });

  group('Subject – Propriétés calculées', () {
    test('retentionPercent est entre 0 et 100', () {
      expect(testSubject.retentionPercent, inInclusiveRange(0.0, 100.0));
    });

    test('averageScore vaut confidenceLevel/5 sans sessions', () {
      expect(testSubject.averageScore, closeTo(0.6, 0.01));
    });

    test('isDue est vrai si nextReviewDate est dans le passé', () {
      final pastSubject = makeSubject(
        name: 'Past',
        confidenceLevel: 3,
        nextReviewDate: DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(pastSubject.isDue, true);
    });
  });
}