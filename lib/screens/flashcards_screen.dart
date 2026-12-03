import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../bloc/providers.dart';
import '../models/subject.dart';
import '../models/flashcard.dart';
import '../utils/app_theme.dart';

class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  Subject? _selectedSubject;
  final _topicController = TextEditingController();
  String? _uploadedCourseText; // 👈 Stocke le texte du cours uploadé

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  // 👇 Nouvelle méthode pour uploader et lire un fichier
Future<void> _pickAndReadFile() async {
  // 1. Utiliser FilePicker.platform.pickFiles
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'txt'],
  );

  if (result != null) {
    // 2. Utiliser result.files.first au lieu de result.first
    final file = result.files.first; 
    final filePath = file.path;
    
    if (filePath == null) return;

    final fileToRead = File(filePath);
    String text = '';

    try {
      if (file.extension == 'pdf') {
        final bytes = await fileToRead.readAsBytes();
        final document = PdfDocument(inputBytes: bytes);
        text = PdfTextExtractor(document).extractText();
        document.dispose();
      } else {
        text = await fileToRead.readAsString();
      }

      setState(() {
        _uploadedCourseText = text;
        _topicController.text = file.name; 
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de lecture : $e')),
        );
      }
    }
  }
} // 👈 CETTE ACCOLADE EST CRUCIALE : elle ferme la méthode _pickAndReadFile
  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsNotifierProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Flashcards')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: subjectsAsync.when(
              data: (subjects) => _buildSubjectPicker(subjects),
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
          if (_selectedSubject != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _buildAiGenerator(),
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildFlashcardList()),
          ] else
            Expanded(child: _buildNoSubjectState()),
        ],
      ),
    );
  }

Widget _buildSubjectPicker(List<Subject> subjects) {
  // 👇 On vérifie que l'ID sélectionné existe toujours dans la liste
  final selectedId = _selectedSubject?.id;
  final isValidSelection = selectedId == null || 
      subjects.any((s) => s.id == selectedId);

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppTheme.border),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<int>( // 👈 On utilise int (l'ID) au lieu de Subject
        value: isValidSelection ? selectedId : null, // 👈 Sécurité
        isExpanded: true,
        hint: const Text('Sélectionnez une matière'),
        items: subjects.map((s) {
          final color = AppTheme.subjectColors[
              s.colorIndex % AppTheme.subjectColors.length];

          return DropdownMenuItem<int>( // 👈 int au lieu de Subject
            value: s.id,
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
                Text(s.name),
              ],
            ),
          );
        }).toList(),
        onChanged: (id) { // 👈 id est un int?
          // On retrouve l'objet Subject correspondant à l'ID
          final selected = subjects.firstWhere((s) => s.id == id);
          setState(() => _selectedSubject = selected);

          if (id != null) {
            ref
                .read(flashcardsNotifierProvider.notifier)
                .setSubjectId(id);
          }
        },
      ),
    ),
  );
}

  Widget _buildAiGenerator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withOpacity(0.08),
            AppTheme.primaryLight.withOpacity(0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.accent.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppTheme.accent,
              ),
              const SizedBox(width: 6),
              const Text(
                'Générer des flashcards par IA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _topicController,
                  decoration: const InputDecoration(
                    hintText: 'Entrez une notion ou uploadez un cours…',
                    hintStyle: TextStyle(fontSize: 13),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 14),
                  textInputAction: TextInputAction.send,
                  // 👇 Force la reconstruction du bouton à chaque frappe
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _generateFlashcards(),
                ),
              ),
              const SizedBox(width: 8),
              // 👇 Bouton d'upload
              IconButton(
                icon: const Icon(Icons.upload_file),
                onPressed: _pickAndReadFile,
                tooltip: 'Uploader un cours (PDF/TXT)',
                color: AppTheme.accent,
              ),
              const SizedBox(width: 8),
              FilledButton(
                // 👇 Actif si un texte OU un cours est présent
                onPressed: (_topicController.text.isNotEmpty || _uploadedCourseText != null)
                    ? _generateFlashcards
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                child: const Text(
                  'Générer',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _generateFlashcards() {
    final topic = _topicController.text.trim();
    final subjectId = _selectedSubject?.id;
    final courseText = _uploadedCourseText;

    // 👇 On génère si on a un sujet OU un texte de cours
    if ((topic.isEmpty && courseText == null) || subjectId == null) return;

    ref
        .read(flashcardsNotifierProvider.notifier)
        .generateAiFlashcards(
          topic, 
          subjectId,
          courseText: courseText, // 👈 Transmet le texte du cours
        );

    _topicController.clear();
    setState(() {
      _uploadedCourseText = null; // Réinitialise après génération
    });
  }

  Widget _buildFlashcardList() {
    final flashcardsAsync = ref.watch(flashcardsNotifierProvider);

    return flashcardsAsync.when(
      data: (cards) {
        if (cards.isEmpty) {
          return _buildEmptyCards();
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          itemCount: cards.length,
          itemBuilder: (ctx, i) {
            final card = cards[i];

            return _FlashcardTile(
              card: card,
              onCorrect: () => _markReviewed(card, true),
              onIncorrect: () => _markReviewed(card, false),
              onDelete: () {
                final cardId = card.id;

                if (cardId != null) {
                  ref
                      .read(flashcardsNotifierProvider.notifier)
                      .deleteCard(cardId);
                }
              },
            );
          },
        );
      },
      loading: () => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Génération en cours…',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
      error: (e, _) => Center(child: Text('Erreur: $e')),
    );
  }

  void _markReviewed(Flashcard card, bool correct) {
    ref
        .read(flashcardsNotifierProvider.notifier)
        .markReviewed(card, correct);
  }

  Widget _buildEmptyCards() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.style_outlined,
              size: 48,
              color: AppTheme.textSecondary.withOpacity(0.4),
            ),
            const SizedBox(height: 12),
            const Text(
              'Aucune flashcard',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Utilisez le générateur IA ci-dessus\n'
              'pour créer vos premières cartes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoSubjectState() {
    return const Center(
      child: Text(
        'Sélectionnez une matière pour voir ses flashcards.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.textSecondary),
      ),
    );
  }
}

class _FlashcardTile extends StatefulWidget {
  final Flashcard card;
  final VoidCallback onCorrect;
  final VoidCallback onIncorrect;
  final VoidCallback onDelete;

  const _FlashcardTile({
    required this.card,
    required this.onCorrect,
    required this.onIncorrect,
    required this.onDelete,
  });

  @override
  State<_FlashcardTile> createState() => _FlashcardTileState();
}

class _FlashcardTileState extends State<_FlashcardTile> {
  bool _showAnswer = false;

  static const _difficultyColors = [
    AppTheme.success,
    AppTheme.warning,
    AppTheme.danger,
  ];

  static const _difficultyLabels = [
    'Facile',
    'Moyen',
    'Difficile',
  ];

  @override
  Widget build(BuildContext context) {
    final diff = widget.card.difficulty.clamp(0, 2);
    final diffColor = _difficultyColors[diff];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: diffColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _difficultyLabels[diff],
                    style: TextStyle(
                      fontSize: 11,
                      color: diffColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.card.isAiGenerated) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.auto_awesome,
                    size: 12,
                    color: AppTheme.accent,
                  ),
                ],
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: widget.onDelete,
                  color: AppTheme.textSecondary,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              widget.card.question,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          if (_showAnswer) ...[
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Divider(
                color: AppTheme.border,
                height: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Text(
                widget.card.answer,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _showAnswer = !_showAnswer;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: BorderSide(color: AppTheme.border),
                    ),
                    child: Text(
                      _showAnswer ? 'Masquer' : 'Voir la réponse',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (_showAnswer) ...[
                  const SizedBox(width: 8),
                  _ReviewButton(
                    icon: Icons.close,
                    color: AppTheme.danger,
                    onTap: () {
                      widget.onIncorrect();
                      setState(() => _showAnswer = false);
                    },
                  ),
                  const SizedBox(width: 6),
                  _ReviewButton(
                    icon: Icons.check,
                    color: AppTheme.success,
                    onTap: () {
                      widget.onCorrect();
                      setState(() => _showAnswer = false);
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ReviewButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: color.withOpacity(0.3),
          ),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}