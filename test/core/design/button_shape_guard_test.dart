import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Tous les boutons ont la même forme, donnée par le thème. Un `styleFrom` qui
/// écrit son propre arrondi recrée un bouton différent des autres : ce test le
/// refuse. Seuls `DonyRadius.button` et `DonyRadius.full` sont permis.
void main() {
  final styleFrom = RegExp(
    r'\b(?:Elevated|Filled|Outlined|Text)Button\.styleFrom\(',
  );
  final radius = RegExp(r'circular\(\s*([\w.]+)');
  const allowed = {'DonyRadius.button', 'DonyRadius.full'};

  test("aucun bouton n'écrit son propre arrondi", () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    var calls = 0;
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final call in styleFrom.allMatches(source)) {
        calls++;
        final body = source.substring(call.end, _closing(source, call.end));
        for (final m in radius.allMatches(body)) {
          if (allowed.contains(m.group(1))) continue;
          final line = '\n'.allMatches(source.substring(0, call.start)).length;
          offenders.add('${file.path}:${line + 1} (${m.group(1)})');
        }
      }
    }
    // Garde-fou du garde-fou : un motif cassé ne trouverait plus rien.
    expect(calls, greaterThan(20));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}

/// Position de la parenthèse qui ferme l'appel ouvert juste avant [start].
int _closing(String source, int start) {
  var depth = 1;
  var i = start;
  while (i < source.length && depth > 0) {
    if (source[i] == '(') depth++;
    if (source[i] == ')') depth--;
    i++;
  }
  return i;
}
