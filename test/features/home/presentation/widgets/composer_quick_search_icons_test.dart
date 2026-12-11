import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Une icône nommée sans fichier SVG s'affiche comme un carré vide, sans
/// erreur : seule une vérification des fichiers l'attrape.
void main() {
  test('chaque icône de la recherche rapide a son fichier SVG', () {
    final source = File(
      'lib/features/home/presentation/widgets/composer_quick_search.dart',
    ).readAsStringSync();
    final names = RegExp(
      r"icon: '([a-z0-9-]+)'",
    ).allMatches(source).map((m) => m.group(1)!).toSet();

    expect(names, isNotEmpty);
    for (final name in names) {
      expect(
        File('assets/icons/$name.svg').existsSync(),
        isTrue,
        reason: 'assets/icons/$name.svg',
      );
    }
  });
}
