import 'dart:math' as math;

import 'package:dony/features/shopping/domain/shopping_selection.dart';

/// Pas du poids d'une demande, en kilos : celui du compteur « − » / « + ».
const double kShoppingWeightStepKg = 0.5;

const int _stepGrams = 500;

/// Poids d'un article dont le nom ne dit rien, emballage compris.
const double kShoppingDefaultItemKg = 0.5;

/// Poids par type d'article, en grammes, emballage compris. Ce sont des
/// HYPOTHÈSES de départ, à corriger ici avec les poids réels relevés par les
/// voyageurs à la réception.
///
/// Mots sans accent ni majuscule, en français et en anglais (les boutiques de
/// la vitrine). Une expression de plusieurs mots compte en
/// entier : « t shirt » n'est pas « shirt ».
const Map<int, List<String>> _gramsByWords = {
  100: [
    'chaussette', 'culotte', 'slip', 'boxer', 'string', 'soutien gorge',
    'collier', 'bracelet', 'bague', 'boucle', 'bijou', 'montre', 'coque',
    'sock', 'bra', 'brief', 'necklace', 'ring', 'earring', 'jewelry', 'watch',
    'case', //
  ],
  200: [
    't shirt', 'tee shirt', 'tshirt', 'debardeur', 'top', 'crop top',
    'casquette', 'bonnet', 'chapeau', 'ceinture', 'foulard', 'echarpe',
    'maillot de bain', // i18n-ignore : mot de la table
    'legging', 'collant', 'maquillage', 'rouge a levre',
    'serum', 'creme', 'cap', 'hat', 'beanie', 'belt', 'scarf', 'swimsuit',
    'bikini', 'makeup', 'lipstick', 'cream', //
  ],
  300: [
    'chemise', 'chemisier', 'blouse', 'polo', 'short', 'jupe', 'shirt',
    'skirt', 'portefeuille', 'wallet', //
  ],
  400: [
    'robe', 'tunique', 'pyjama', 'parfum', 'livre', 'casque', 'dress',
    'perfume', 'fragrance', 'pajama', 'book', 'headphone', //
  ],
  600: [
    'pantalon', 'jean', 'jogging', 'survetement', 'pull', 'sweat', 'hoodie',
    'gilet', 'cardigan', 'combinaison', 'sandale', 'tong', 'claquette',
    'trouser', 'pant', 'sweater', 'sweatshirt', 'jumper', 'jumpsuit',
    'sandal', 'slipper', //
  ],
  800: [
    'veste', 'blouson', 'blazer', 'sac', 'sac a dos', 'cartable', 'tablette',
    'jacket', 'bag', 'handbag', 'backpack', 'tablet', 'ipad', //
  ],
  1000: [
    'chaussure', 'basket', 'sneaker', 'tennis', 'mocassin', 'escarpin',
    'talon', 'ballerine', 'derby', 'costume', 'tailleur', 'shoe', 'trainer',
    'loafer', 'heel', 'suit', //
  ],
  1200: [
    'manteau', 'doudoune', 'parka', 'trench', 'coat', 'puffer', //
  ],
  1400: [
    'botte', 'bottine', 'boot', //
  ],
  2500: [
    'ordinateur', 'laptop', 'macbook', 'console', //
  ],
  3000: [
    'valise', 'suitcase', 'luggage', //
  ],
};

/// [_gramsByWords], chaque expression écrite comme un nom passé par [_words].
final Map<int, List<String>> _table = {
  for (final MapEntry(key: grams, value: types) in _gramsByWords.entries)
    grams: [for (final type in types) _words(type).join(' ')],
};

/// Poids proposé pour [items], au demi-kilo supérieur, sans dépasser [maxKg]
/// (place du voyageur, ou ce qu'il accepte par commande). Zéro sans article.
///
/// Un nom qui correspond à plusieurs types prend le plus lourd : une valise
/// trop pleine coûte plus cher au client qu'un demi-kilo de marge.
double estimateShoppingWeightKg(
  Iterable<ShoppingSelectionItem> items, {
  required double maxKg,
}) {
  var grams = 0;
  for (final item in items) {
    grams += _itemGramsOf(item.name) * item.quantity;
  }
  if (grams == 0) return 0;
  final rounded = (grams / _stepGrams).ceil() * _stepGrams / 1000;
  return math.min(rounded, maxKg);
}

/// Poids d'un exemplaire d'après son nom ([kShoppingDefaultItemKg] sinon).
double shoppingItemKgOf(String name) => _itemGramsOf(name) / 1000;

int _itemGramsOf(String name) {
  final words = ' ${_words(name).join(' ')} ';
  int? found;
  for (final MapEntry(key: grams, value: types) in _table.entries) {
    if (found != null && grams <= found) continue;
    if (types.any((type) => _names(words, type))) found = grams;
  }
  return found ?? (kShoppingDefaultItemKg * 1000).round();
}

/// Expressions où un mot de la table change de sens.
const _notShirt = [' t shirt ', ' tee shirt ', ' sweat shirt '];

bool _names(String words, String type) {
  if (type == 'shirt' && _notShirt.any(words.contains)) return false;
  return words.contains(' $type ');
}

/// Lettres à remplacer, dans l'ordre de [_plain].
const _accented = 'àâäáçéèêëîïíôöóùûüúÿñ'; // i18n-ignore : table de lettres
const _plain = 'aaaaceeeeiiiooouuuuyn';

/// Lettre sans accent ; « œ » et « æ » s'écrivent en deux lettres.
String _unaccented(String letter) {
  final index = _accented.indexOf(letter);
  if (index >= 0) return _plain[index];
  return switch (letter) {
    'œ' => 'oe', // i18n-ignore : table de lettres
    'æ' => 'ae', // i18n-ignore : table de lettres
    _ => letter,
  };
}

/// Mots de [name] : minuscules, sans accent, au singulier.
Iterable<String> _words(String name) {
  final buffer = StringBuffer();
  for (final char in name.toLowerCase().split('')) {
    buffer.write(_unaccented(char));
  }
  return buffer
      .toString()
      .split(RegExp('[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .map(_singular);
}

/// Pluriels courants : « baskets », « manteaux », « watches », « dress »
/// gardé tel quel.
String _singular(String word) {
  if (word.length < 4 || word.endsWith('ss')) return word;
  if (word.endsWith('ches') || word.endsWith('shes')) {
    return word.substring(0, word.length - 2);
  }
  if (word.endsWith('sses')) return word.substring(0, word.length - 2);
  if (word.endsWith('s') || word.endsWith('eaux') || word.endsWith('oux')) {
    return word.substring(0, word.length - 1);
  }
  return word;
}
