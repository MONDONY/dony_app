import 'package:dony/core/utils/text_search.dart';

/// Libellé comparable : minuscules, sans accent, ni espace ni ponctuation
/// (« Valise 23kg » et « valise 23 KG » donnent la même clé).
///
/// Sert à la vitrine (rattacher un article à sa carte) comme au BLoC (un
/// ajout d'un article déjà enregistré devient une mise à jour).
String normalizePriceLabel(String label) =>
    normalizeSearch(label).replaceAll(RegExp(r'[^a-z0-9]'), '');
