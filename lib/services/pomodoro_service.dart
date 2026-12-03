import 'dart:async';
import 'package:flutter/foundation.dart';

/// États possibles du minuteur Pomodoro
enum PomodoroState { idle, running, paused, breakTime, completed }

/// Type de session Pomodoro
enum SessionType { pomodoro, shortBreak, longBreak, focus }

/// Service de minuteur Pomodoro adaptatif.
/// Utilise un [Timer] périodique avec notifications d'état.
class PomodoroService extends ChangeNotifier {
  // ── Paramètres par défaut (en secondes) ─────────────────────────────────
  static const Map<SessionType, int> _defaultDurations = {
    SessionType.pomodoro: 25 * 60,
    SessionType.shortBreak: 5 * 60,
    SessionType.longBreak: 15 * 60,
    SessionType.focus: 50 * 60,
  };

  // ── État interne ─────────────────────────────────────────────────────────
  PomodoroState _state = PomodoroState.idle;
  SessionType _sessionType = SessionType.pomodoro;
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  int _completedPomodoros = 0;
  int? _currentSubjectId;
  Timer? _timer;

  // ── Callbacks ────────────────────────────────────────────────────────────
  VoidCallback? onSessionCompleted;
  VoidCallback? onBreakCompleted;

  // ── Getters publics ──────────────────────────────────────────────────────
  PomodoroState get state => _state;
  SessionType get sessionType => _sessionType;
  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  int get completedPomodoros => _completedPomodoros;
  int? get currentSubjectId => _currentSubjectId;
  bool get isRunning => _state == PomodoroState.running;
  bool get isPaused => _state == PomodoroState.paused;

  /// Progression de 0.0 à 1.0 pour l'animation circulaire
  double get progress {
    if (_totalSeconds == 0) return 0.0;
    return 1.0 - (_remainingSeconds / _totalSeconds);
  }

  /// Affichage mm:ss
  String get displayTime {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// Configure et démarre une session avec durée personnalisée (en minutes)
  void start({
    required int subjectId,
    required SessionType type,
    int? customMinutes,
  }) {
    _currentSubjectId = subjectId;
    _sessionType = type;
    _totalSeconds = customMinutes != null
        ? customMinutes * 60
        : _defaultDurations[type]!;
    _remainingSeconds = _totalSeconds;
    _state = PomodoroState.running;
    _startTimer();
    notifyListeners();
  }

  /// Met en pause le minuteur
  void pause() {
    if (_state == PomodoroState.running) {
      _timer?.cancel();
      _state = PomodoroState.paused;
      notifyListeners();
    }
  }

  /// Reprend le minuteur après une pause
  void resume() {
    if (_state == PomodoroState.paused) {
      _state = PomodoroState.running;
      _startTimer();
      notifyListeners();
    }
  }

  /// Arrête et remet à zéro
  void stop() {
    _timer?.cancel();
    _state = PomodoroState.idle;
    _remainingSeconds = _totalSeconds;
    notifyListeners();
  }

  /// Passe directement à la pause suivante
  void skipToBreak() {
    _timer?.cancel();
    _completedPomodoros++;
    _startBreak();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds <= 0) {
        _onTimerComplete();
      } else {
        _remainingSeconds--;
        notifyListeners();
      }
    });
  }

  void _onTimerComplete() {
    _timer?.cancel();

    if (_sessionType == SessionType.pomodoro || _sessionType == SessionType.focus) {
      _completedPomodoros++;
      _state = PomodoroState.completed;
      onSessionCompleted?.call();
    } else {
      _state = PomodoroState.idle;
      onBreakCompleted?.call();
    }
    notifyListeners();
  }

  void _startBreak() {
    final isLongBreak = _completedPomodoros % 4 == 0;
    _sessionType = isLongBreak ? SessionType.longBreak : SessionType.shortBreak;
    _totalSeconds = _defaultDurations[_sessionType]!;
    _remainingSeconds = _totalSeconds;
    _state = PomodoroState.breakTime;
    _startTimer();
    notifyListeners();
  }

  /// Durée totale étudiée en secondes (session courante)
  int get elapsedSeconds => _totalSeconds - _remainingSeconds;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
