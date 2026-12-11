import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nouveau style, lot 3b : plus aucun arrondi de 10 ou plus écrit en dur.
///
/// Un `BorderRadius.circular(16)` recrée une forme à part, ni carte (23), ni
/// champ (20), ni feuille (30) : il passe le jeton le plus proche
/// (`DonyRadius.card`, `field`, `sheet`, `md`, `lg`, `xl`, `iconBtn`, `full`).
/// Les petits rayons (< 10 : barres, poignées, coins de bulle) restent libres.
void main() {
  final hardCoded = RegExp(r'BorderRadius\.circular\(\s*(\d+(?:\.\d+)?)\s*\)');

  // Exceptions admises, une par ligne de fichier, avec leur raison. Vide
  // aujourd'hui : tout passe par les jetons.
  const exceptions = <String>{};

  test('aucun BorderRadius.circular(n) en dur avec n ≥ 10 dans lib/', () {
    final offenders = <String>[];
    var small = 0;
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        for (final m in hardCoded.allMatches(lines[i])) {
          final value = double.parse(m.group(1)!);
          if (value < 10) {
            small++;
            continue;
          }
          final where = '${file.path}:${i + 1}';
          if (exceptions.contains(where)) continue;
          offenders.add('$where (${m.group(1)})');
        }
      }
    }
    // Garde-fou du garde-fou : le motif trouve bien les petits rayons
    // légitimes, il n'est donc pas cassé.
    expect(small, greaterThan(5));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
