import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Un seul mot pour les articles choisis dans le Shopping : « Ma liste »
/// (« My list »). « Sélection » était un deuxième mot pour la même chose, à
/// côté du panier du marchand.
void main() {
  for (final (file, word) in [
    ('lib/l10n/app_fr.arb', RegExp('s[ée]lection', caseSensitive: false)),
    ('lib/l10n/app_en.arb', RegExp('selection', caseSensitive: false)),
  ]) {
    test('$file : « $word » n’apparaît plus dans le Shopping', () {
      final texts =
          jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
      final wrong = [
        for (final MapEntry(:key, :value) in texts.entries)
          if (key.startsWith('shopping') && '$value'.contains(word)) key,
      ];
      expect(wrong, isEmpty);
    });
  }
}
