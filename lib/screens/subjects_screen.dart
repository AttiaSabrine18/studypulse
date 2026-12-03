import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bloc/providers.dart';
import '../models/subject.dart';
import '../utils/app_theme.dart';
import '../widgets/subject_card.dart';
import 'add_subject_screen.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(subjectsNotifierProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Mes Matières'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            tooltip: 'Trier par priorité',
            onPressed: () {},
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSubject(context),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: subjectsAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: subjects.length,
            itemBuilder: (context, i) {
              final subject = subjects[i];

              return SubjectCard(
                subject: subject,
                onTap: () => _openSubjectDetail(context, ref, subject),
                onDelete: () =>
                    _deleteSubject(context, ref, subject),
                onReview: subject.id == null
                    ? null
                    : (grade) =>
                        _reviewSubject(ref, subject.id!, grade),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (e, _) => Center(
          child: Text('Erreur: $e'),
        ),
      ),
    );
  }

  void _openAddSubject(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddSubjectScreen(),
      ),
    );
  }

  void _openSubjectDetail(
    BuildContext context,
    WidgetRef ref,
    Subject subject,
  ) {
    ref.read(selectedSubjectProvider.notifier).state = subject;
  }

  void _deleteSubject(
    BuildContext context,
    WidgetRef ref,
    Subject subject,
  ) {
    final subjectId = subject.id;

    if (subjectId == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la matière ?'),
        content: Text(
          'Toutes les flashcards et sessions de '
          '"${subject.name}" seront supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.danger,
            ),
            onPressed: () {
              Navigator.pop(ctx);

              ref
                  .read(subjectsNotifierProvider.notifier)
                  .deleteSubject(subjectId);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _reviewSubject(
    WidgetRef ref,
    int subjectId,
    int grade,
  ) {
    ref
        .read(subjectsNotifierProvider.notifier)
        .reviewSubject(subjectId, grade);
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.school_outlined,
                size: 36,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucune matière',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ajoutez votre première matière\n'
              'pour démarrer votre plan de révision.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _openAddSubject(context),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une matière'),
            ),
          ],
        ),
      ),
    );
  }
}