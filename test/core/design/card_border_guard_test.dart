import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Décision du propriétaire du 10/12/2026 : en thème clair, plus aucune carte
/// n'a de contour gris. Une carte faite à la main prend
/// `border: donyCardBorder(context)` (aucun contour en clair, fin en sombre,
/// plein en contraste élevé), jamais `Border.all(color: cs.outline…)`.
///
/// Ce test lit les fichiers de `lib/` et refuse toute `BoxDecoration` à
/// l'arrondi de carte (`DonyRadius.card`) qui écrit son propre contour gris.
void main() {
  // Décorations à l'arrondi de carte qui ne sont pas des cartes : leur contour
  // gris est voulu. Fichier → nombre de décorations tolérées.
  const exceptions = <String, int>{
    // Zone de saisie de la discussion : contour seulement en contraste élevé.
    'lib/core/design/widgets/dony_chat_composer.dart': 1,
    // Champ « adresse » vide : se lit comme un champ de formulaire.
    'lib/features/matching/presentation/widgets/address_selector_field.dart': 1,
    // Bloc des deux champs « départ / arrivée » : champ de formulaire.
    'lib/features/city/presentation/widgets/city_corridor_fields.dart': 1,
    // Case à cocher verrouillée des engagements : contour de case.
    'lib/features/matching/presentation/screens/publish_intro_screen.dart': 1,
    // Cases du code de retrait (saisie à 4 chiffres) : champs.
    'lib/features/tracking/presentation/screens/reception_confirm_screen.dart':
        1,
    // Cadres photo et vidéo : vignettes, pas des blocs de contenu.
    'lib/features/handover_confirmation/presentation/screens/handover_photos_screen.dart':
        1,
    'lib/features/handover_confirmation/presentation/widgets/photo_slot.dart':
        1,
    'lib/features/profile/presentation/screens/help_tutorial_screen.dart': 1,
    // Encart « Créer avec l'IA » : fond coloré (primaryContainer).
    'lib/features/ai_form_draft/presentation/widgets/ai_entry_card.dart': 1,
  };

  final grayBorder = RegExp(
    r'Border\.all\(\s*color:\s*cs\.outline(?:Variant)?\b',
  );

  test("aucune carte n'écrit son propre contour gris", () {
    final found = <String, List<int>>{};
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    var decorations = 0;
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final m in RegExp(r'\bBoxDecoration\(').allMatches(source)) {
        final body = source.substring(m.end, _closing(source, m.end));
        if (!body.contains('DonyRadius.card')) continue;
        decorations++;
        if (!grayBorder.hasMatch(body)) continue;
        final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
        found.putIfAbsent(file.path, () => []).add(line);
      }
    }
    // Garde-fou du garde-fou : un motif cassé ne trouverait plus rien.
    expect(decorations, greaterThan(50));

    final offenders = <String>[
      for (final MapEntry(key: path, value: lines) in found.entries)
        if (lines.length > (exceptions[path] ?? 0))
          '$path:${lines.join(',')} (utiliser donyCardBorder(context))',
    ];
    expect(offenders, isEmpty, reason: offenders.join('\n'));

    // Une exception devenue inutile doit être retirée de la liste.
    final stale = [
      for (final path in exceptions.keys)
        if (!found.containsKey(path)) path,
    ];
    expect(stale, isEmpty, reason: 'Exceptions sans objet : $stale');
  });
}

/// Position de la parenthèse qui ferme celle ouverte juste avant [start].
int _closing(String source, int start) {
  var depth = 1;
  for (var i = start; i < source.length; i++) {
    final c = source[i];
    if (c == '(') depth++;
    if (c == ')' && --depth == 0) return i;
  }
  return source.length;
}
