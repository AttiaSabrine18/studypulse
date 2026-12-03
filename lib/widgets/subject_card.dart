import 'package:flutter/material.dart';
import '../models/subject.dart';
import '../utils/app_theme.dart';

/// Carte de matière affichant la priorité, la rétention et la prochaine révision.
class SubjectCard extends StatelessWidget {
  final Subject subject;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final void Function(int grade)? onReview;

  const SubjectCard({
    super.key,
    required this.subject,
    this.onTap,
    this.onDelete,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.subjectColors[subject.colorIndex % AppTheme.subjectColors.length];
    final priorityColor = AppTheme.priorityColor(subject.priorityScore);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: subject.isDue ? priorityColor.withOpacity(0.4) : AppTheme.border,
            width: subject.isDue ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Avatar matière
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      subject.name.substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Infos principales
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          _ConfidenceDots(level: subject.confidenceLevel),
                          const SizedBox(width: 8),
                          Text(
                            AppTheme.confidenceLabel(subject.confidenceLevel),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.confidenceColor(subject.confidenceLevel),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Badge priorité
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'P: ${subject.priorityScore.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: priorityColor,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert, size: 18, color: AppTheme.textSecondary),
                  itemBuilder: (_) => [
                    if (onReview != null)
                      const PopupMenuItem(value: 'review', child: Text('Marquer révisé')),
                    const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                  ],
                  onSelected: (v) {
                    if (v == 'delete') onDelete?.call();
                    if (v == 'review') _showQuickReview(context);
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Barre de rétention
            Row(
              children: [
                const Text(
                  'Rétention',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                const Spacer(),
                Text(
                  '${subject.retentionPercent.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: subject.retentionPercent / 100,
                backgroundColor: AppTheme.border,
                valueColor: AlwaysStoppedAnimation(
                  _retentionColor(subject.retentionPercent),
                ),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 10),
            // Prochaine révision
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 13,
                  color: subject.isDue ? AppTheme.warning : AppTheme.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Prochaine révision : ${subject.nextReviewLabel}',
                  style: TextStyle(
                    fontSize: 12,
                    color: subject.isDue ? AppTheme.warning : AppTheme.textSecondary,
                    fontWeight: subject.isDue ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const Spacer(),
                Text(
                  '${subject.repetitionCount} rép.',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _retentionColor(double percent) {
    if (percent >= 70) return AppTheme.success;
    if (percent >= 40) return AppTheme.warning;
    return AppTheme.danger;
  }

  void _showQuickReview(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Évaluer la révision de "${subject.name}"',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                (2, 'Difficile', AppTheme.danger),
                (3, 'Moyen', AppTheme.warning),
                (4, 'Bien', AppTheme.success),
                (5, 'Parfait', AppTheme.primaryLight),
              ].map((t) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    onReview?.call(t.$1);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: t.$3.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: t.$3.withOpacity(0.3)),
                        ),
                        child: Center(
                          child: Text(
                            '${t.$1}',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: t.$3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.$2,
                        style: TextStyle(fontSize: 12, color: t.$3, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceDots extends StatelessWidget {
  final int level;
  const _ConfidenceDots({required this.level});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.confidenceColor(level);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Container(
          width: 7,
          height: 7,
          margin: const EdgeInsets.only(right: 2),
          decoration: BoxDecoration(
            color: i < level ? color : AppTheme.border,
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}
