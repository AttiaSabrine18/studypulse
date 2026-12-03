# StudyPulse 🎯
### Planificateur de Révision Intelligent & Performant

> Application mobile Flutter hors-ligne, propulsée par l'algorithme SM-2 et l'IA générative.

---

## Table des matières
1. [Vue d'ensemble](#vue-densemble)
2. [Architecture](#architecture)
3. [Structure des fichiers](#structure-des-fichiers)
4. [Algorithme SM-2](#algorithme-sm-2)
5. [Installation](#installation)
6. [Configuration IA](#configuration-ia)
7. [Tests](#tests)
8. [Performances & optimisations](#performances--optimisations)
9. [Roadmap](#roadmap)

---

## Vue d'ensemble

StudyPulse résout le problème de la planification manuelle des révisions en appliquant automatiquement l'algorithme de **répétition espacée SM-2** combiné à la **courbe d'oubli d'Ebbinghaus**. L'étudiant n'a plus qu'à noter sa confiance, l'application calcule quand et combien de temps réviser.

### Fonctionnalités principales
| Fonctionnalité | Description |
|---|---|
| **Score de priorité dynamique** | Calcul temps réel basé sur urgence + confiance + rétention |
| **Algorithme SM-2** | Intervalles de révision adaptatifs, facteur de facilité personnalisé |
| **Génération IA de flashcards** | Via Gemini 1.5 Flash-8B (ou fallback hors-ligne) |
| **Timer Pomodoro adaptatif** | Durée calculée selon la priorité de la matière |
| **Tableau de bord réactif** | Graphiques de rétention, statistiques hebdomadaires |
| **100% hors-ligne** | Base Isar locale, aucun serveur requis |

---

## Architecture

```
studypulse/
├── lib/
│   ├── main.dart                    # Point d'entrée, init Isar + Riverpod
│   ├── models/                      # Entités de données (Isar @collection)
│   │   ├── subject.dart             # Matière + algorithme SM-2 embarqué
│   │   ├── flashcard.dart           # Carte de révision (IA ou manuelle)
│   │   └── study_session.dart       # Session Pomodoro enregistrée
│   ├── services/                    # Logique métier
│   │   ├── spaced_repetition_service.dart   # Algorithme SM-2 pur Dart
│   │   ├── database_service.dart            # CRUD Isar + agrégations
│   │   ├── ai_service.dart                  # Génération flashcards Gemini
│   │   └── pomodoro_service.dart            # Timer adaptatif ChangeNotifier
│   ├── bloc/
│   │   └── providers.dart           # Riverpod providers (state management)
│   ├── screens/                     # Écrans de l'application
│   │   ├── home_screen.dart         # Navigation principale (BottomNavBar)
│   │   ├── dashboard_screen.dart    # Tableau de bord + graphiques fl_chart
│   │   ├── subjects_screen.dart     # Liste des matières triée par priorité
│   │   ├── add_subject_screen.dart  # Formulaire d'ajout de matière
│   │   ├── pomodoro_screen.dart     # Timer circulaire + sélection matière
│   │   └── flashcards_screen.dart   # Révision + génération IA
│   ├── widgets/                     # Composants réutilisables
│   │   ├── subject_card.dart        # Carte matière avec rétention + priorité
│   │   ├── stat_card.dart           # Carte statistique (dashboard)
│   │   └── priority_bar.dart        # Barre de priorité compacte
│   └── utils/
│       └── app_theme.dart           # Design system (palette, typographie, tokens)
├── test/
│   └── spaced_repetition_test.dart  # 10 tests unitaires SM-2
├── android/
│   └── app/src/main/AndroidManifest.xml
└── pubspec.yaml                     # Dépendances
```

### Pattern d'architecture : **Riverpod + Repository**

```
UI (Screens/Widgets)
        ↕ ref.watch / ref.read
Providers (bloc/providers.dart)
        ↕
Services (spaced_repetition, ai, pomodoro)
        ↕
Database (Isar — NoSQL local)
```

---

## Algorithme SM-2

L'algorithme **SuperMemo 2** (Wozniak, 1990) ajuste automatiquement la fréquence de révision selon la performance de l'étudiant.

### Formules

**Mise à jour du facteur de facilité (EF) :**
```
EF' = EF + (0.1 − (5 − grade) × (0.1 + (5 − grade) × 0.02))
EF' = max(1.3, min(3.5, EF'))
```

**Intervalles de révision :**
```
n=1 : I₁ = 1 jour
n=2 : I₂ = 6 jours
n≥3 : Iₙ = Iₙ₋₁ × EF
```

**Score de priorité StudyPulse (0–100) :**
```
Priorité = (Urgence × 40) + (Confiance_inversée × 35) + (Oubli_Ebbinghaus × 25)
```

**Rétention Ebbinghaus (simplifiée) :**
```
R(t) = 1 / (1 + t/S)      où S = intervalHours × easeFactor
```

### Grille de notation (grade 0–5) :
| Grade | Signification | Action |
|---|---|---|
| 5 | Réponse parfaite | EF augmente |
| 4 | Correct avec légère hésitation | EF stable+ |
| 3 | Correct avec difficulté | EF stable |
| 2 | Incorrect mais souvenir immédiat | Reset intervalle |
| 1 | Incorrect, souvenir difficile | Reset + EF baisse |
| 0 | Aucun souvenir | Reset total |

---

## Installation

### Prérequis
- Flutter SDK ≥ 3.0.0
- Dart SDK ≥ 3.0.0
- Android Studio / VS Code avec plugin Flutter

### Étapes

```bash
# 1. Cloner le projet
git clone https://github.com/votre-compte/studypulse.git
cd studypulse

# 2. Installer les dépendances
flutter pub get

# 3. Générer les fichiers Isar (models/*.g.dart)
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Lancer en mode debug
flutter run

# 5. Build APK de production
flutter build apk --release --obfuscate --split-debug-info=build/debug-info
```

---

## Configuration IA

La génération de flashcards par IA utilise **Gemini 1.5 Flash-8B** (modèle ultra-léger).

### Avec clé API (recommandé)
```bash
# Lancer avec la clé API Gemini
flutter run --dart-define=GEMINI_API_KEY=votre_cle_api
```

Obtenir une clé gratuite : https://aistudio.google.com/app/apikey

### Sans clé API (mode hors-ligne)
L'application fonctionne parfaitement sans clé. Le service `AiService` bascule automatiquement sur un générateur de templates locaux (`_generateOfflineFallback`).

---

## Tests

```bash
# Lancer tous les tests
flutter test

# Avec couverture de code
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html

# Tests spécifiques
flutter test test/spaced_repetition_test.dart -v
```

### Tests implémentés (10 cas)
- ✅ Première révision : intervalle 24h
- ✅ Deuxième révision : intervalle 144h
- ✅ Troisième révision : intervalle croissant
- ✅ Révision échouée : réinitialisation
- ✅ Facteur de facilité min 1.3
- ✅ Facteur de facilité max 3.5
- ✅ Historique plafonné à 50 sessions
- ✅ Priorité plus haute pour matière en retard
- ✅ Tri par priorité décroissante
- ✅ Durée Pomodoro proportionnelle à la priorité

---

## Performances & optimisations

| Technique | Implémentation |
|---|---|
| **Isar DB** | NoSQL embarqué, accès mémoire <1ms, indexes automatiques |
| **Riverpod** | State management réactif, rebuild minimal des widgets |
| **Dart Isolates** | Calculs lourds hors thread UI (via `compute()`) |
| **IndexedStack** | Navigation sans reconstruction des écrans |
| **AnimatedContainer** | Animations natives 60fps sans bibliothèque externe |
| **FutureProvider.family** | Cache des requêtes par `subjectId` |

### Métriques cibles
- **Cold start** : < 800ms
- **Accès DB** : < 2ms (Isar)
- **Génération flashcards IA** : < 3s (réseau) / instantané (offline)
- **Consommation mémoire** : < 60MB en utilisation normale

---

## Roadmap

### v1.1
- [ ] Notifications locales de rappel de révision
- [ ] Mode sombre (dark theme)
- [ ] Export PDF du planning de révision

### v1.2
- [ ] Mode quiz interactif (QCM avec score)
- [ ] Import depuis Anki (.apkg)
- [ ] Statistiques avancées (courbe d'apprentissage)

### v2.0
- [ ] Synchronisation cloud optionnelle (Firebase)
- [ ] Partage de flashcards entre étudiants
- [ ] IA on-device (MediaPipe LLM Inference)

---

## Auteur
**Attia Sabrine** – ING-A3-G4  
Projet : StudyPulse – Planificateur de Révision Intelligent
