import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show shoppingMinDaysBeforeDeparture;
import 'package:flutter/foundation.dart';

export 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show
        kShoppingSlowDeliveryDays,
        kShoppingDefaultDeliveryCountry,
        kShoppingOtherMerchantCode;

/// Fourchette « Autre site » (saisie libre, boutique hors vitrine ou sans
/// délais connus) : 10 à 25 jours, donc toujours lente (décision du 15/12,
/// `yadony.shopping.unknown-merchant-days-min/max` du back).
const int kShoppingUnknownDaysMin = 10;
const int kShoppingUnknownDaysMax = 25;

/// Fenêtre de livraison d'une commande chez le voyageur : la boutique la plus
/// lente fixe tout (règle C2 du lot 3, calquée sur `ShoppingDeliveryWindows`
/// du back). Sert à l'affichage et au repli local : le back reste juge.
///
/// [min] est le plancher (aucune date avant), [max] la fin de fourchette.
/// [slow] : une fin de fourchette atteint [kShoppingSlowDeliveryDays], la
/// date est alors figée à [max] (seule la fin compte, comme le back : le
/// drapeau `slowDelivery` d'une boutique n'y change rien). [deliveryCountry] est le pays de livraison
/// de la boutique la plus lente (pays de départ des trajets), [slowestCode]
/// son code, nul pour « Autre site ».
@immutable
class ShoppingDeliveryWindow {
  const ShoppingDeliveryWindow({
    required this.min,
    required this.max,
    required this.slow,
    this.deliveryCountry = kShoppingDefaultDeliveryCountry,
    this.slowestCode,
  });

  final DateTime min;
  final DateTime max;
  final bool slow;
  final String deliveryCountry;
  final String? slowestCode;

  /// Date retenue pour [requested] : nulle → [max] ; boutique lente → au
  /// moins [max] ; sinon au moins [min]. Une date plus tardive reste telle
  /// quelle (plus tard est sûr). Jour seul, sans heure.
  DateTime deliveryDateFor(DateTime? requested) {
    if (requested == null) return max;
    final day = _day(requested);
    final floor = slow ? max : min;
    return day.isBefore(floor) ? floor : day;
  }

  @override
  bool operator ==(Object other) =>
      other is ShoppingDeliveryWindow &&
      other.min == min &&
      other.max == max &&
      other.slow == slow &&
      other.deliveryCountry == deliveryCountry &&
      other.slowestCode == slowestCode;

  @override
  int get hashCode => Object.hash(min, max, slow, deliveryCountry, slowestCode);

  @override
  String toString() =>
      'ShoppingDeliveryWindow(slow: $slow, '
      'slowest: ${slowestCode ?? kShoppingOtherMerchantCode})';
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Fenêtre de livraison pour les boutiques [merchants] d'une commande, à
/// partir d'[today] (jour civil de ses champs : passer une date UTC pour
/// compter comme le back). Une boutique nulle ou sans fourchette
/// compte comme « Autre site » ([kShoppingUnknownDaysMin]..
/// [kShoppingUnknownDaysMax]) ; une liste vide aussi.
///
/// Plancher = aujourd'hui + plus grand minimum ; fin = aujourd'hui + plus
/// grande fin ; à égalité de fin, la boutique la plus haute dans la vitrine
/// (plus petit `order`) donne le pays et le code, « Autre site » en dernier.
ShoppingDeliveryWindow shoppingDeliveryWindowFor(
  Iterable<ShoppingMerchant?> merchants, {
  required DateTime today,
}) {
  final entries = <({ShoppingMerchant? merchant, int min, int max})>[
    for (final m in merchants)
      if (m != null && m.hasDeliveryRange)
        (merchant: m, min: m.deliveryDaysMin!, max: m.deliveryDaysMax!)
      else
        (
          merchant: null,
          min: kShoppingUnknownDaysMin,
          max: kShoppingUnknownDaysMax,
        ),
  ];
  if (entries.isEmpty) {
    entries.add((
      merchant: null,
      min: kShoppingUnknownDaysMin,
      max: kShoppingUnknownDaysMax,
    ));
  }
  var minDays = entries.first.min;
  var maxDays = entries.first.max;
  for (final e in entries) {
    if (e.min > minDays) minDays = e.min;
    if (e.max > maxDays) maxDays = e.max;
  }
  ShoppingMerchant? slowest;
  for (final e in entries.where((e) => e.max == maxDays)) {
    final m = e.merchant;
    if (m == null) continue;
    if (slowest == null || m.order < slowest.order) slowest = m;
  }
  final day = _day(today);
  return ShoppingDeliveryWindow(
    min: DateTime(day.year, day.month, day.day + minDays),
    max: DateTime(day.year, day.month, day.day + maxDays),
    // Comme le back : seule la plus grande fin de fourchette compte.
    slow: maxDays >= kShoppingSlowDeliveryDays,
    deliveryCountry:
        slowest?.deliveryCountry ?? kShoppingDefaultDeliveryCountry,
    slowestCode: slowest?.code,
  );
}

/// Boutiques du [catalog] pour les [codes] d'une commande : nulle pour
/// `other`, un code inconnu ou vide (« Autre site »).
List<ShoppingMerchant?> shoppingMerchantsForCodes(
  Iterable<String> codes,
  List<ShoppingMerchant> catalog,
) => [
  for (final code in codes)
    code.trim().isEmpty ? null : shoppingMerchantByCode(catalog, code.trim()),
];

/// Premier départ compatible avec une livraison le jour [delivery] : ce jour
/// plus la marge `minDaysBeforeDeparture` de [cfg] (2 jours par défaut).
/// Affichage et repli local seulement : le back sert `earliestDeparture`.
DateTime shoppingEarliestDeparture(DateTime delivery, ShoppingConfig cfg) {
  final day = _day(delivery);
  return DateTime(
    day.year,
    day.month,
    day.day + shoppingMinDaysBeforeDeparture(cfg),
  );
}
