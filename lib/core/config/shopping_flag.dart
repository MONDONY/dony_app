import 'package:flutter/foundation.dart';

/// Colis « achat en ligne » : tant que le backend ne confirme pas
/// `enabled: true` (`GET /config/shopping-enabled`), tout le parcours reste
/// invisible. Repli sûr : [ShoppingConfig.off] (404, erreur réseau, corps
/// invalide ou lecture pas encore terminée).
@immutable
class ShoppingConfig {
  const ShoppingConfig({
    required this.enabled,
    this.minDaysBeforeDeparture = 2,
    this.deferralMaxDays = 60,
    this.strayPickupDays = 30,
  });

  const ShoppingConfig.off() : this(enabled: false);

  final bool enabled;

  /// Délai minimal entre la commande et le départ du voyageur, en jours.
  final int minDaysBeforeDeparture;

  /// Report maximal d'un colis vers un prochain trajet, en jours.
  final int deferralMaxDays;

  /// Délai de retrait d'un colis égaré, en jours.
  final int strayPickupDays;

  @override
  bool operator ==(Object other) =>
      other is ShoppingConfig &&
      other.enabled == enabled &&
      other.minDaysBeforeDeparture == minDaysBeforeDeparture &&
      other.deferralMaxDays == deferralMaxDays &&
      other.strayPickupDays == strayPickupDays;

  @override
  int get hashCode => Object.hash(
    enabled,
    minDaysBeforeDeparture,
    deferralMaxDays,
    strayPickupDays,
  );
}

final ValueNotifier<ShoppingConfig> _shoppingConfigNotifier = ValueNotifier(
  const ShoppingConfig.off(),
);

/// Écoute la configuration chargée au démarrage ; `.value` donne l'état courant.
ValueListenable<ShoppingConfig> get shoppingConfigListenable =>
    _shoppingConfigNotifier;

void setShoppingConfig(ShoppingConfig c) {
  _shoppingConfigNotifier.value = c;
}

ShoppingConfig shoppingConfig() => _shoppingConfigNotifier.value;

bool shoppingEnabled() => _shoppingConfigNotifier.value.enabled;

@visibleForTesting
void resetShoppingFlagForTest() {
  _shoppingConfigNotifier.value = const ShoppingConfig.off();
}
