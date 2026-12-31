import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';

/// Ce que la ligne « Carte bancaire » peut offrir sur un trajet donné.
/// Partagé par l'ancien formulaire (`prix_conditions_step.dart`) et le
/// récapitulatif du parcours en étapes.
enum TripCardStatus {
  /// Onboarding Stripe terminé et devise compatible : la carte est acceptée.
  active,

  /// Stripe couvre le pays mais l'onboarding n'est pas fait.
  notConfigured,

  /// Stripe n'ouvre pas de compte connecté dans le pays de l'utilisateur.
  countryUnavailable,

  /// La devise du trajet ne se paie pas par carte (zone CFA notamment).
  currencyUnavailable,

  /// Statut Stripe en cours de rechargement : ni « activé » ni « non
  /// configuré » tant que la réponse n'est pas arrivée.
  checking,
}

/// Statut de la carte pour un trajet en [currency].
///
/// L'ordre compte. La devise passe en premier : un trajet en XOF ne prendra
/// jamais la carte, onboarding Stripe fait ou non, et y inviter serait
/// trompeur. Le pays ensuite, puis l'onboarding lui-même. Même règle que la
/// soumission (`cardUsable` = Stripe configuré ET devise éligible) : l'écran
/// n'affiche jamais une carte « activée » qui ne partirait pas au serveur.
TripCardStatus tripCardStatusFor(
  StripeAccountState stripeState,
  SupportedCurrency currency,
) {
  if (!currency.isStripeEligible) return TripCardStatus.currencyUnavailable;
  if (stripeState is StripeAccountReady &&
      stripeState.accountStatus.isComplete) {
    return TripCardStatus.active;
  }
  if (stripeState is StripeAccountLoading) return TripCardStatus.checking;
  if (!stripeState.connectAvailableInCountry) {
    return TripCardStatus.countryUnavailable;
  }
  return TripCardStatus.notConfigured;
}

/// Le mobile money est-il possible sur un trajet en [currency] ? Zone CFA
/// (XOF, XAF), compte de versement actif, et compte dans cette devise
/// ([accountCurrencies] vide = devises inconnues, on laisse faire).
bool tripMobileMoneyUsable(
  SupportedCurrency currency, {
  required bool accountActive,
  required Set<String> accountCurrencies,
}) =>
    currency.isMobileMoneyEligible &&
    accountActive &&
    (accountCurrencies.isEmpty || accountCurrencies.contains(currency.code));

/// Le trajet n'accepterait-il que le mobile money ? Un expéditeur sans compte
/// en francs CFA (installé en Europe, par exemple) ne peut alors payer que par
/// un proche : l'écran prévient le voyageur. Une carte cochée dont le statut se
/// vérifie encore compte comme acceptée, pour ne pas prévenir à tort.
bool tripMobileMoneyOnly({
  required bool cash,
  required bool card,
  required TripCardStatus cardStatus,
  required bool mobileMoney,
  required bool mobileMoneyUsable,
}) {
  final cardAccepted =
      card &&
      (cardStatus == TripCardStatus.active ||
          cardStatus == TripCardStatus.checking);
  return mobileMoney && mobileMoneyUsable && !cash && !cardAccepted;
}
