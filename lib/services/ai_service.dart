import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/flashcard.dart';

/// Service de génération de flashcards par IA via Firebase AI Logic.
/// Ne nécessite plus de clé API en dur, utilise l'authentification Firebase.
class AiService {
  late final GenerativeModel _model;
  bool _isInitialized = false;

  AiService() {
    try {
      // Initialisation avec Firebase AI (plus de clé API !)
      _model = FirebaseAI.googleAI()
          .generativeModel(model: 'gemini-3.8-flash'); // Modèle récent
      _isInitialized = true;
      print('✅ Firebase AI initialisé avec succès');
    } catch (e) {
      print('❌ Erreur init Firebase AI : $e');
      _isInitialized = false;
    }
  }

  bool get isAvailable => _isInitialized;

  /// Génère [count] flashcards à partir d'une notion de cours ou d'un texte uploadé.
  ///
  /// [topic]     : la notion saisie par l'étudiant
  /// [subjectId] : ID de la matière associée
  /// [count]     : nombre de flashcards à générer (défaut : 5)
  /// [courseText]: le texte complet du cours uploadé (optionnel)
Future<List<Flashcard>> generateFlashcards({
  required String topic,
  required int subjectId,
  int count = 5,
  String? courseText,
}) async {
  if (!isAvailable) {
    return _generateOfflineFallback(topic: topic, subjectId: subjectId, count: count);
  }

  final prompt = (courseText != null && courseText.isNotEmpty)
      ? _buildPromptFromCourse(courseText: courseText, count: count)
      : _buildPrompt(topic: topic, count: count);

  // 👇 Logique de retry (3 tentatives)
  int maxRetries = 3;
  for (int attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final jsonText = response.text ?? '[]';
      return _parseFlashcardsJson(jsonText, subjectId);
    } catch (e) {
      print('❌ Tentative $attempt/$maxRetries échouée: $e');
      
      // Si c'est la dernière tentative, on abandonne et on utilise le fallback
      if (attempt == maxRetries) {
        print('❌ Toutes les tentatives ont échoué. Fallback hors-ligne.');
        return _generateOfflineFallback(topic: topic, subjectId: subjectId, count: count);
      }
      
      // Attendre avant de réessayer (2s, puis 4s)
      await Future.delayed(Duration(seconds: attempt * 2));
    }
  }
  
  // Ce code ne sera jamais atteint, mais Dart l'exige
  return _generateOfflineFallback(topic: topic, subjectId: subjectId, count: count);
}

  String _buildPrompt({required String topic, required int count}) => '''
Tu es un assistant pédagogique expert. Génère exactement $count flashcards de révision
sur le sujet suivant : "$topic".

Réponds UNIQUEMENT avec un tableau JSON valide, sans aucun texte autour.
Format attendu :
[
  {
    "question": "Question claire et précise ?",
    "answer": "Réponse concise et complète.",
    "difficulty": 1
  }
]
Règles :
- difficulty : 0 = facile, 1 = moyen, 2 = difficile
- Questions variées : définitions, applications, comparaisons, exemples
- Réponses en 1 à 3 phrases maximum
- Langue de l'étudiant (détecte automatiquement depuis le sujet)
''';

  // 👇 Prompt pour le texte de cours
  String _buildPromptFromCourse(
          {required String courseText, required int count}) =>
      '''
Tu es un assistant pédagogique expert. Voici un extrait de cours fourni par l'étudiant :

"""
$courseText
"""

Génère exactement $count flashcards de révision UNIQUEMENT à partir des informations contenues dans ce texte.
Réponds UNIQUEMENT avec un tableau JSON valide, sans aucun texte autour.
Format attendu :
[
  {
    "question": "Question claire et précise ?",
    "answer": "Réponse concise et complète.",
    "difficulty": 1
  }
]
Règles :
- difficulty : 0 = facile, 1 = moyen, 2 = difficile
- Base-toi STRICTEMENT sur le texte fourni, n'invente rien.
- Langue de l'étudiant (détecte automatiquement depuis le texte).
''';

  List<Flashcard> _parseFlashcardsJson(String jsonText, int subjectId) {
    try {
      // Nettoyer le JSON au cas où le modèle ajoute des balises markdown
      final clean = jsonText
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final List<dynamic> data = json.decode(clean);
      return data.map((item) {
        return Flashcard(
          subjectId: subjectId,
          question: item['question'] as String? ?? '',
          answer: item['answer'] as String? ?? '',
          difficulty: (item['difficulty'] as int?) ?? 1,
          isAiGenerated: true,
        );
      }).where((f) => f.question.isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  /// Génération locale hors-ligne (templates simples, sans API)
  List<Flashcard> _generateOfflineFallback({
    required String topic,
    required int subjectId,
    required int count,
  }) {
    final templates = [
      {'q': 'Définissez le concept de "$topic".', 'd': 1},
      {'q': 'Quelles sont les propriétés principales de "$topic" ?', 'd': 1},
      {'q': 'Donnez un exemple concret de "$topic".', 'd': 0},
      {'q': 'Quelles sont les limites ou exceptions de "$topic" ?', 'd': 2},
      {'q': 'Comment "$topic" s\'applique-t-il dans un contexte réel ?', 'd': 2},
    ];

    return List.generate(count.clamp(1, templates.length), (i) {
      final t = templates[i];
      return Flashcard(
        subjectId: subjectId,
        question: t['q'] as String,
        answer: 'Répondez en vous basant sur vos notes de cours.',
        difficulty: t['d'] as int,
        isAiGenerated: false,
      );
    });
  }
}