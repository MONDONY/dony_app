import 'package:flutter/foundation.dart';

/// Colis « achat en ligne » : tant que le backend ne confirme pas
/// `enabled: true` (`GET /config/shopping-enabled`), tout le parcours reste
/// invisible. Repli sûr : [ShoppingConfig.off] (404, erreur réseau, corps
/// invalide ou lecture pas encore terminée).
///
/// Deux niveaux :
/// - l'interrupteur global du back ([shoppingEnabled]) ;
/// - le drapeau PostHog `shopping-achat-en-ligne` du compte
///   ([shoppingAccountFlag], posé par `ShoppingAccountFlagCubit`), qui choisit
///   les comptes qui voient le Shopping en prod.
///
/// Les points d'entrée (tuile de l'accueil, vitrine `/shopping`, site
/// marchand ouvert depuis la vitrine, « Trouver un voyageur », « En cours »,
/// proposition) lisent [shoppingVisible] : les deux à la fois. Un affichage
/// piloté par les données d'un achat déjà créé (fiche du colis, fil,
/// bandeaux, adresse de réception du voyageur, réception, commandes, carton
/// arrivé, « Commander chez ») ne lit JAMAIS le drapeau du compte : un
/// voyageur hors de la liste doit pouvoir traiter l'achat qu'un testeur lui
/// envoie.
@immutable
class ShoppingConfig {
  const ShoppingConfig({
    required this.enabled,
    this.minDaysBeforeDeparture = 2,
    this.deferralMaxDays = 60,
    this.strayPickupDays = 30,
    this.cashAllowed = false,
    this.logosEnabled = false,
  });

  const ShoppingConfig.off() : this(enabled: false);

  final bool enabled;

  /// Délai minimal entre la commande et le départ du voyageur, en jours.
  final int minDaysBeforeDeparture;

  /// Report maximal d'un colis vers un prochain trajet, en jours.
  final int deferralMaxDays;

  /// Délai de retrait d'un colis égaré, en jours.
  final int strayPickupDays;

  /// Transport payable en espèces à la livraison. Faux tant que le back ne
  /// l'annonce pas (champ absent d'un back antérieur) : aucune espèce n'est
  /// proposée.
  final bool cashAllowed;

  /// Logos des boutiques permis. Faux tant que le back ne l'annonce pas :
  /// l'app écrit alors le nom seul. Se coupe côté back, sans nouvelle version.
  final bool logosEnabled;

  @override
  bool operator ==(Object other) =>
      other is ShoppingConfig &&
      other.enabled == enabled &&
      other.minDaysBeforeDeparture == minDaysBeforeDeparture &&
      other.deferralMaxDays == deferralMaxDays &&
      other.strayPickupDays == strayPickupDays &&
      other.cashAllowed == cashAllowed &&
      other.logosEnabled == logosEnabled;

  @override
  int get hashCode => Object.hash(
    enabled,
    minDaysBeforeDeparture,
    deferralMaxDays,
    strayPickupDays,
    cashAllowed,
    logosEnabled,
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

/// Interrupteur global du back. Seul, il ne suffit pas à montrer un point
/// d'entrée du Shopping ([shoppingVisible]) ; il garde la main sur les
/// affichages d'un achat déjà créé.
bool shoppingEnabled() => _shoppingConfigNotifier.value.enabled;

final ValueNotifier<bool> _shoppingAccountNotifier = ValueNotifier(false);

/// Drapeau PostHog `shopping-achat-en-ligne` du compte courant, posé par
/// `ShoppingAccountFlagCubit` (seul écrivain hors des tests). Faux par
/// défaut, et pour une valeur inconnue, un PostHog injoignable ou un
/// consentement analytics refusé.
bool shoppingAccountFlag() => _shoppingAccountNotifier.value;

/// Réservé à `ShoppingAccountFlagCubit` (et aux tests).
void setShoppingAccountFlag(bool on) {
  _shoppingAccountNotifier.value = on;
}

/// Shopping visible pour ce compte : le back annonce `enabled` ET le drapeau
/// PostHog `shopping-achat-en-ligne` est vrai pour lui. Seule lecture des
/// points d'entrée (tuile, routes de la vitrine, de la sélection et de la
/// proposition, « En cours », « Trouver un voyageur »).
bool shoppingVisible() => shoppingEnabled() && shoppingAccountFlag();

final Listenable _shoppingVisibility = Listenable.merge([
  _shoppingConfigNotifier,
  _shoppingAccountNotifier,
]);

/// Prévient dès que [shoppingVisible] peut avoir changé (configuration du
/// back ou drapeau du compte). Toujours le même objet : un widget qui
/// l'écoute ne se réabonne pas à chaque reconstruction.
Listenable get shoppingVisibilityListenable => _shoppingVisibility;

@visibleForTesting
void resetShoppingFlagForTest() {
  _shoppingConfigNotifier.value = const ShoppingConfig.off();
  _shoppingAccountNotifier.value = false;
}
