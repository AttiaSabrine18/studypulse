import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bloc/providers.dart';
import '../models/subject.dart';
import '../utils/app_theme.dart';

class AddSubjectScreen extends ConsumerStatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  ConsumerState<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends ConsumerState<AddSubjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  int _confidenceLevel = 3;
  int _colorIndex = 0;
  bool _isSaving = false;

  static const List<String> _colorLabels = [
    'Bleu', 'Violet', 'Vert', 'Ambre', 'Rouge',
    'Cyan', 'Rose', 'Lime', 'Orange', 'Indigo',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final subject = Subject(
      name: _nameController.text.trim(),
      confidenceLevel: _confidenceLevel,
      colorIndex: _colorIndex,
    );

    await ref.read(subjectsNotifierProvider.notifier).addSubject(subject);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${subject.name}" ajoutée avec succès'),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Nouvelle matière'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('Nom de la matière'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Ex : Algorithmes, Thermodynamique…',
                  prefixIcon: Icon(Icons.school_outlined),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Entrez un nom de matière.';
                  if (v.trim().length < 2) return 'Minimum 2 caractères.';
                  return null;
                },
              ),
              const SizedBox(height: 28),
              _buildLabel('Niveau de confiance initial'),
              const SizedBox(height: 4),
              Text(
                'Évaluez honnêtement votre maîtrise actuelle',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _buildConfidenceSelector(),
              const SizedBox(height: 28),
              _buildLabel('Couleur d\'identification'),
              const SizedBox(height: 12),
              _buildColorPicker(),
              const SizedBox(height: 40),
              _buildPreview(),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Ajouter la matière'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildConfidenceSelector() {
    return Row(
      children: List.generate(5, (i) {
        final level = i + 1;
        final isSelected = _confidenceLevel == level;
        final color = AppTheme.confidenceColor(level);
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _confidenceLevel = level),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: i < 4 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? color : color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? color : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '$level',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ['Nul', 'Faible', 'Moyen', 'Bien', 'Expert'][i],
                    style: TextStyle(
                      fontSize: 9,
                      color: isSelected ? Colors.white70 : color.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildColorPicker() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(AppTheme.subjectColors.length, (i) {
        final color = AppTheme.subjectColors[i];
        final isSelected = _colorIndex == i;
        return GestureDetector(
          onTap: () => setState(() => _colorIndex = i),
          child: Tooltip(
            message: _colorLabels[i],
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppTheme.textPrimary : Colors.transparent,
                  width: 3,
                ),
                boxShadow: isSelected
                    ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, spreadRadius: 2)]
                    : null,
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPreview() {
    final name = _nameController.text.trim().isEmpty
        ? 'Nom de la matière'
        : _nameController.text.trim();
    final color = AppTheme.subjectColors[_colorIndex];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                name.substring(0, name.length.clamp(0, 1)).toUpperCase(),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  AppTheme.confidenceLabel(_confidenceLevel),
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.confidenceColor(_confidenceLevel),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'J+1',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
