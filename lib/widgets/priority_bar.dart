import 'package:flutter/material.dart';
import '../models/subject.dart';
import '../utils/app_theme.dart';

/// Barre de priorité compacte pour le tableau de bord.
class PriorityBar extends StatelessWidget {
  final Subject subject;

  const PriorityBar({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.subjectColors[subject.colorIndex % AppTheme.subjectColors.length];
    final priorityColor = AppTheme.priorityColor(subject.priorityScore);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          // Indicateur couleur
          Container(
            width: 6,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 12),
          // Infos matière
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subject.nextReviewLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: subject.isDue ? AppTheme.warning : AppTheme.textSecondary,
                    fontWeight: subject.isDue ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          // Score de priorité et barre
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${subject.priorityScore.toStringAsFixed(0)} / 100',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: priorityColor,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 80,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: subject.priorityScore / 100,
                    backgroundColor: priorityColor.withOpacity(0.12),
                    valueColor: AlwaysStoppedAnimation(priorityColor),
                    minHeight: 4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
