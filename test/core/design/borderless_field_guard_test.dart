import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `border: InputBorder.none` ne suffit pas à retirer le contour d'un champ :
/// `enabledBorder` et `focusedBorder` viennent alors du thème, et un second
/// cadre arrondi apparaît à l'intérieur du conteneur.
void main() {
  test('un champ sans contour le dit pour tous ses états', () {
    final offenders = <String>[];
    var borderless = 0;
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final call in RegExp(r'InputDecoration\(').allMatches(source)) {
        var depth = 1;
        var i = call.end;
        while (i < source.length && depth > 0) {
          if (source[i] == '(') depth++;
          if (source[i] == ')') depth--;
          i++;
        }
        final body = source.substring(call.end, i);
        if (!body.contains(RegExp(r'\bborder: InputBorder\.none'))) continue;
        borderless++;
        if (body.contains('enabledBorder:') &&
            body.contains('focusedBorder:')) {
          continue;
        }
        final line = '\n'.allMatches(source.substring(0, call.start)).length;
        offenders.add('${file.path}:${line + 1}');
      }
    }
    expect(borderless, greaterThan(5));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
