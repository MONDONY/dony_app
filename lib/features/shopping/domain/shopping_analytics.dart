import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

/// Code de boutique à mesurer : celui d'une boutique connue de
/// [kShoppingMerchants], jamais le nom libre d'un « Autre » (une saisie
/// libre peut contenir n'importe quoi).
///
/// [code] est retenu s'il est connu ; sinon [name] est comparé aux noms des
/// boutiques connues (« zara », « H&M » : les écrans d'accord et de commande
/// ne portent que le nom). Rien d'autre ne sort : `null`.
String? shoppingMerchantAnalyticsCode({String? code, String? name}) {
  final byCode = code?.trim().toLowerCase();
  final byName = name?.trim().toLowerCase();
  for (final m in kShoppingMerchants) {
    if (byCode != null && byCode.isNotEmpty && m.code == byCode) return m.code;
  }
  if (byName != null && byName.isNotEmpty) {
    for (final m in kShoppingMerchants) {
      if (m.name.toLowerCase() == byName) return m.code;
    }
  }
  return null;
}

/// Forme d'un code de boutique de la vitrine (`GET /config/shopping-merchants`,
/// validé au démarrage du back : `[a-z0-9-]{1,40}`).
final RegExp _vitrineCode = RegExp(r'^[a-z0-9][a-z0-9_-]{0,39}$');

/// Code de boutique à mesurer quand il vient de la vitrine (tuile touchée,
/// lien reconnu comme celui d'une boutique) : un code embarqué, ou le code
/// d'une boutique servie par le back. Ces codes sont des identifiants de
/// configuration, jamais une saisie : seule leur forme est vérifiée, pour
/// qu'un hôte, une URL ou un nom ne puisse jamais partir par ici. `null`
/// sinon (« Autre site »).
String? shoppingVitrineAnalyticsCode(String? code) {
  if (code == null) return null;
  return shoppingMerchantAnalyticsCode(code: code) ??
      (_vitrineCode.hasMatch(code) ? code : null);
}

/// Propriétés d'une mesure shopping : seulement des valeurs sans donnée
/// personnelle. Les clés absentes (valeur `null`) ne sont pas envoyées.
///
/// Aucun paramètre pour une adresse, un nom, un téléphone, un numéro de
/// commande, un lien ou un montant : ils ne peuvent pas partir par ici.
Map<String, Object> shoppingEventProperties({
  String? merchant,
  double? weight,
  bool? conform,
  ShoppingProblemReason? reason,
  String? errorCode,
  String? action,
  String? field,
  String? role,
  String? surface,
  String? line,
}) => {
  'merchant': ?merchant,
  'weight': ?weight,
  'conform': ?conform,
  'reason': ?reason?.wire.toLowerCase(),
  'error_code': ?errorCode,
  'action': ?action,
  'field': ?field,
  'role': ?role,
  'surface': ?surface,
  'line': ?line,
};

/// Propriétés de `shopping_parcel_created` : `merchant` (code d'une boutique
/// de la vitrine, [shoppingVitrineAnalyticsCode]), `weight`, `items`
/// (nombre d'articles de la sélection envoyés, 0 possible) et `proof` : ce
/// qui prouve le panier, `items`, `capture` ou `both` (absente pour une
/// demande sans l'un ni l'autre, que l'app n'envoie plus). Jamais un nom
/// d'article, un lien, une clé d'image ni un montant.
Map<String, Object> shoppingParcelCreatedProperties(
  ShoppingDetails details, {
  double? weight,
}) {
  final items = details.items.length;
  final capture = details.cartCaptureKey != null;
  final proof = switch ((items > 0, capture)) {
    (true, true) => 'both',
    (true, false) => 'items',
    (false, true) => 'capture',
    (false, false) => null,
  };
  return {
    ...shoppingEventProperties(
      merchant: shoppingVitrineAnalyticsCode(details.merchantCode),
      weight: weight,
    ),
    'items': items,
    'proof': ?proof,
  };
}
