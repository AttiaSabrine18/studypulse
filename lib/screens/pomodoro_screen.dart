import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;

import '../bloc/providers.dart';
import '../models/subject.dart';
import '../services/pomodoro_service.dart';
import '../services/spaced_repetition_service.dart';
import '../utils/app_theme.dart';

class PomodoroScreen extends ConsumerStatefulWidget {
  const PomodoroScreen({super.key});

  @override
  ConsumerState<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends ConsumerState<PomodoroScreen> {
  Subject? _selectedSubject;

  @override
  Widget build(BuildContext context) {
    final pomodoro = ref.watch(pomodoroServiceProvider);
    final subjectsAsync = ref.watch(subjectsNotifierProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Session de travail'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            subjectsAsync.when(
              data: (subjects) =>
                  _buildSubjectSelector(subjects, pomodoro),
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 32),
            _buildCircularTimer(pomodoro),
            const SizedBox(height: 32),
            _buildControls(pomodoro),
            const SizedBox(height: 24),
            _buildSessionTypePicker(pomodoro),
            const SizedBox(height: 24),
            _buildPomodoroCounter(pomodoro.completedPomodoros),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelector(
    List<Subject> subjects,
    PomodoroService pomodoro,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Subject>(
          value: _selectedSubject,
          isExpanded: true,
          hint: const Text('Choisir une matière'),
          items: subjects.map((s) {
            final color = AppTheme.subjectColors[
                s.colorIndex % AppTheme.subjectColors.length];

            return DropdownMenuItem(
              value: s,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'P: ${s.priorityScore.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.priorityColor(s.priorityScore),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: pomodoro.isRunning
              ? null
              : (s) {
                  setState(() {
                    _selectedSubject = s;
                  });
                },
        ),
      ),
    );
  }

  Widget _buildCircularTimer(PomodoroService pomodoro) {
    final isBreak = pomodoro.state == PomodoroState.breakTime;
    final color = isBreak ? AppTheme.success : AppTheme.primary;

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 240,
          height: 240,
          child: CustomPaint(
            painter: _TimerPainter(
              progress: pomodoro.progress,
              color: color,
              trackColor: color.withOpacity(0.1),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              pomodoro.displayTime,
              style: const TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                letterSpacing: -2,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _stateLabel(pomodoro.state),
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _stateLabel(PomodoroState state) {
    switch (state) {
      case PomodoroState.idle:
        return 'Prêt à démarrer';
      case PomodoroState.running:
        return 'En cours…';
      case PomodoroState.paused:
        return 'En pause';
      case PomodoroState.breakTime:
        return 'Pause méritée !';
      case PomodoroState.completed:
        return 'Session terminée !';
    }
  }

  Widget _buildControls(PomodoroService pomodoro) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ControlButton(
          icon: Icons.refresh,
          onPressed: pomodoro.state != PomodoroState.idle
              ? () => _onReset(pomodoro)
              : null,
          size: 48,
        ),
        const SizedBox(width: 16),
        _MainControlButton(
          state: pomodoro.state,
          onPlay: _selectedSubject?.id != null
              ? () => _onStart(pomodoro)
              : null,
          onPause: pomodoro.pause,
          onResume: pomodoro.resume,
        ),
        const SizedBox(width: 16),
        _ControlButton(
          icon: Icons.skip_next,
          onPressed:
              pomodoro.isRunning ? pomodoro.skipToBreak : null,
          size: 48,
        ),
      ],
    );
  }

  void _onStart(PomodoroService pomodoro) {
    final subject = _selectedSubject;
    final subjectId = subject?.id;

    if (subject == null || subjectId == null) return;

    final sr = ref.read(spacedRepetitionProvider);
    final duration = sr.recommendedPomodoroDuration(subject);

    pomodoro.start(
      subjectId: subjectId,
      type: SessionType.pomodoro,
      customMinutes: duration,
    );
  }

  void _onReset(PomodoroService pomodoro) {
    pomodoro.stop();

    if (pomodoro.state == PomodoroState.completed &&
        _selectedSubject?.id != null) {
      _showReviewDialog();
    }
  }

  void _showReviewDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Session terminée !'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comment s\'est passée la révision ?',
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _GradeButton(
                  grade: 2,
                  label: 'Difficile',
                  color: AppTheme.danger,
                  onTap: (g) => _submitReview(ctx, g),
                ),
                _GradeButton(
                  grade: 3,
                  label: 'Moyen',
                  color: AppTheme.warning,
                  onTap: (g) => _submitReview(ctx, g),
                ),
                _GradeButton(
                  grade: 4,
                  label: 'Bien',
                  color: AppTheme.success,
                  onTap: (g) => _submitReview(ctx, g),
                ),
                _GradeButton(
                  grade: 5,
                  label: 'Parfait',
                  color: AppTheme.primaryLight,
                  onTap: (g) => _submitReview(ctx, g),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _submitReview(BuildContext ctx, int grade) {
    Navigator.pop(ctx);

    final subjectId = _selectedSubject?.id;

    if (subjectId == null) return;

    ref
        .read(subjectsNotifierProvider.notifier)
        .reviewSubject(subjectId, grade);
  }

  Widget _buildSessionTypePicker(PomodoroService pomodoro) {
    final types = [
      (SessionType.pomodoro, '25 min', Icons.timer),
      (SessionType.focus, '50 min', Icons.psychology),
      (SessionType.shortBreak, '5 min', Icons.coffee_outlined),
      (
        SessionType.longBreak,
        '15 min',
        Icons.self_improvement_outlined,
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: types.map((t) {
        final isSelected = pomodoro.sessionType == t.$1;

        return ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(t.$3, size: 14),
              const SizedBox(width: 4),
              Text(t.$2),
            ],
          ),
          selected: isSelected,
          onSelected: pomodoro.isRunning ? null : (v) {},
          selectedColor: AppTheme.primary,
          labelStyle: TextStyle(
            color: isSelected
                ? Colors.white
                : AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPomodoroCounter(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Pomodoros : ',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        ...List.generate(4, (i) {
          return Container(
            width: 16,
            height: 16,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: i < (count % 4)
                  ? AppTheme.danger
                  : AppTheme.border,
              shape: BoxShape.circle,
            ),
          );
        }),
        const SizedBox(width: 4),
        Text(
          '($count total)',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _TimerPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _TimerPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = size.width / 2 - 10;
    const strokeWidth = 10.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    canvas.drawArc(
      Rect.fromCircle(
        center: center,
        radius: radius,
      ),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TimerPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.trackColor != trackColor;
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;

  const _ControlButton({
    required this.icon,
    this.onPressed,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: const BorderSide(color: AppTheme.border),
        ),
        child: Icon(icon, size: 22),
      ),
    );
  }
}

class _MainControlButton extends StatelessWidget {
  final PomodoroState state;
  final VoidCallback? onPlay;
  final VoidCallback onPause;
  final VoidCallback onResume;

  const _MainControlButton({
    required this.state,
    required this.onPlay,
    required this.onPause,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    VoidCallback? onTap;

    switch (state) {
      case PomodoroState.idle:
      case PomodoroState.completed:
        icon = Icons.play_arrow_rounded;
        onTap = onPlay;
        break;

      case PomodoroState.running:
      case PomodoroState.breakTime:
        icon = Icons.pause_rounded;
        onTap = onPause;
        break;

      case PomodoroState.paused:
        icon = Icons.play_arrow_rounded;
        onTap = onResume;
        break;
    }

    return SizedBox(
      width: 72,
      height: 72,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: AppTheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Icon(
          icon,
          size: 32,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _GradeButton extends StatelessWidget {
  final int grade;
  final String label;
  final Color color;
  final void Function(int) onTap;

  const _GradeButton({
    required this.grade,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(grade),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withOpacity(0.3),
              ),
            ),
            child: Center(
              child: Text(
                '$grade',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}