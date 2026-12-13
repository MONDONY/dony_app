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
}) => {
  'merchant': ?merchant,
  'weight': ?weight,
  'conform': ?conform,
  'reason': ?reason?.wire.toLowerCase(),
  'error_code': ?errorCode,
  'action': ?action,
  'field': ?field,
};
