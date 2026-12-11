import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Borne une saisie à [maxLength] unités UTF-16, la mesure du back
/// (`@Size(max = 200)` en Java). `TextField.maxLength` compte les caractères
/// affichés : un emoji y vaut 1 mais 2 ou plus pour le serveur, qui refusait
/// alors l'avis. Un caractère n'est jamais coupé en deux.
class Utf16LengthLimitingFormatter extends TextInputFormatter {
  const Utf16LengthLimitingFormatter(this.maxLength);

  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= maxLength) return newValue;
    // Champ déjà plein : la frappe au milieu ne doit pas rogner la fin.
    if (oldValue.text.length == maxLength && oldValue.selection.isCollapsed) {
      return oldValue;
    }
    final kept = StringBuffer();
    for (final character in newValue.text.characters) {
      if (kept.length + character.length > maxLength) break;
      kept.write(character);
    }
    final text = kept.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: min(max(newValue.selection.end, 0), text.length),
      ),
    );
  }
}
