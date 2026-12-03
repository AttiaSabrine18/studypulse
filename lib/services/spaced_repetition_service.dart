import '../models/subject.dart';

/// Implémentation de l'algorithme SM-2 (SuperMemo 2) adapté pour StudyPulse.
///
/// Référence : P.A. Wozniak, 1990. Algorithme standard avec modifications
/// pour intégrer la confiance initiale de l'étudiant et la courbe d'Ebbinghaus.
class SpacedRepetitionService {
  // ── Constantes SM-2 ──────────────────────────────────────────────────────
  static const double _minEaseFactor = 1.3;
  static const double _maxEaseFactor = 3.5;
  static const double _initialEaseFactor = 2.5;
  static const double _easeFactorStep = 0.1;

  /// Met à jour l'intervalle et le facteur de facilité d'une matière
  /// après une session de révision.
  ///
  /// [subject] : la matière révisée
  /// [grade]   : note de qualité de la réponse (0–5), convention SM-2 :
  ///   5 = réponse parfaite
  ///   4 = réponse correcte avec légère hésitation
  ///   3 = réponse correcte avec difficulté
  ///   2 = réponse incorrecte mais souvenir immédiat après
  ///   1 = réponse incorrecte mais souvenir facile
  ///   0 = aucun souvenir
  Subject updateAfterReview(Subject subject, int grade) {
    assert(grade >= 0 && grade <= 5, 'La note doit être entre 0 et 5.');

    if (grade >= 3) {
      // ── Réponse réussie ──────────────────────────────────────────────
      if (subject.repetitionCount == 0) {
        subject.intervalHours = 24.0; // 1 jour
      } else if (subject.repetitionCount == 1) {
        subject.intervalHours = 144.0; // 6 jours
      } else {
        subject.intervalHours = (subject.intervalHours * subject.easeFactor)
            .clamp(24.0, 8760.0); // max 1 an
      }
      subject.repetitionCount += 1;
    } else {
      // ── Réponse échouée : réinitialiser l'intervalle ─────────────────
      subject.repetitionCount = 0;
      subject.intervalHours = 24.0;
    }

    // ── Mise à jour du facteur de facilité (EF') ─────────────────────────
    final newEF = subject.easeFactor
        + (0.1 - (5 - grade) * (_easeFactorStep + (5 - grade) * 0.02));
    subject.easeFactor = newEF.clamp(_minEaseFactor, _maxEaseFactor);

    // ── Recalculer la note de confiance basée sur la performance ─────────
    subject.confidenceLevel = _gradeToConfidence(grade, subject.averageScore);

    // ── Planifier la prochaine révision ───────────────────────────────────
    subject.nextReviewDate = DateTime.now()
        .add(Duration(minutes: (subject.intervalHours * 60).round()));

    // ── Enregistrer le score de session ──────────────────────────────────
    final sessionScore = grade / 5.0;
    subject.sessionScores = [...subject.sessionScores, sessionScore];
    if (subject.sessionScores.length > 50) {
      // Conserver uniquement les 50 dernières sessions
      subject.sessionScores = subject.sessionScores.sublist(
        subject.sessionScores.length - 50,
      );
    }

    return subject;
  }

  /// Convertit une note SM-2 (0–5) en niveau de confiance (1–5)
  int _gradeToConfidence(int grade, double avgScore) {
    if (grade >= 5) return 5;
    if (grade >= 4 && avgScore > 0.8) return 5;
    if (grade >= 4) return 4;
    if (grade >= 3) return 3;
    if (grade >= 2) return 2;
    return 1;
  }

  /// Trie une liste de matières par score de priorité décroissant
  List<Subject> prioritize(List<Subject> subjects) {
    final sorted = List<Subject>.from(subjects);
    sorted.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));
    return sorted;
  }

  /// Calcule la durée Pomodoro recommandée (en minutes) selon la priorité
  int recommendedPomodoroDuration(Subject subject) {
    final score = subject.priorityScore;
    if (score >= 75) return 50; // haute priorité → session longue
    if (score >= 50) return 35;
    if (score >= 25) return 25; // durée Pomodoro standard
    return 20; // matière bien maîtrisée
  }

  /// Prédit le taux de rétention dans N heures avec la courbe d'Ebbinghaus
  double predictRetention(Subject subject, {int hoursAhead = 24}) {
    final futureHours = subject.intervalHours + hoursAhead;
    final stability = subject.intervalHours * subject.easeFactor;
    if (stability <= 0) return 0.0;
    return (1.0 / (1.0 + (futureHours / stability))).clamp(0.0, 1.0);
  }

  /// Réinitialise une matière (nouveau départ, conserve l'historique)
  Subject reset(Subject subject) {
    subject.intervalHours = 24.0;
    subject.easeFactor = _initialEaseFactor;
    subject.repetitionCount = 0;
    subject.nextReviewDate = DateTime.now().add(const Duration(hours: 24));
    return subject;
  }
}
