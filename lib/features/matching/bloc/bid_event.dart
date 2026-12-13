import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';

abstract class BidEvent {
  const BidEvent();
}

class BidCheckoutRequested extends BidEvent {
  final String announcementId;
  final double weightKg;
  final String description;
  final String contentCategory;
  final String? recipientName;
  final String? recipientPhone;

  /// Identifiant Yadony du destinataire, exclusif avec nom et numéro.
  final String? recipientUsername;

  /// Articles de la grille sélectionnés (mode MIXED). Null si aucun article.
  /// Format: [{'announcementGridItemId': String, 'quantity': int}]
  final List<Map<String, dynamic>>? gridItems;

  /// Clés S3 des photos déjà uploadées (≤ 4). Null/empty si aucune.
  final List<String>? photoKeys;

  /// Valeur estimée du colis, dans la devise de l'annonce (le back n'a pas de
  /// devise pour une demande : il prend celle du trajet).
  final double parcelValue;

  /// Signature de la version longue de la carte douane (colis de plus de
  /// 500 €). Faux sous le seuil.
  final bool customsRiskAcknowledged;

  /// Achat en ligne : boutique, date de livraison et panier. Nul pour un
  /// colis ordinaire (la clé `shopping` est alors absente du corps).
  final ShoppingDetails? shopping;

  BidCheckoutRequested({
    required this.announcementId,
    required this.weightKg,
    required this.description,
    required this.contentCategory,
    this.recipientName,
    this.recipientPhone,
    this.recipientUsername,
    this.gridItems,
    this.photoKeys,
    required this.parcelValue,
    required this.customsRiskAcknowledged,
    this.shopping,
  });
}

class BidCreateRequested extends BidEvent {
  final String announcementId;
  final double weightKg;
  final String description;
  final String contentCategory;
  final String? recipientName;
  final String? recipientPhone;

  /// Identifiant Yadony du destinataire, exclusif avec nom et numéro.
  final String? recipientUsername;
  final BidPaymentMethod paymentMethod;

  /// Code pays ISO 3166-1 alpha-2 (requis si WAVE ou ORANGE_MONEY).
  /// Ex: 'CI', 'SN', 'ML', 'GN', 'BF', 'CM'
  final String? countryCode;

  /// Articles de la grille sélectionnés (mode MIXED). Null si aucun article.
  /// Format: [{'announcementGridItemId': String, 'quantity': int}]
  final List<Map<String, dynamic>>? gridItems;

  /// Code promo optionnel — stocké sur le bid, validé au paiement.
  final String? promoCode;

  /// Clés S3 des photos déjà uploadées (≤ 4). Null/empty si aucune.
  final List<String>? photoKeys;

  /// Valeur estimée du colis, dans la devise de l'annonce.
  final double parcelValue;

  /// Signature de la version longue de la carte douane (colis de plus de
  /// 500 €). Faux sous le seuil.
  final bool customsRiskAcknowledged;

  /// Achat en ligne : boutique, date de livraison et panier. Nul pour un
  /// colis ordinaire (la clé `shopping` est alors absente du corps).
  final ShoppingDetails? shopping;

  BidCreateRequested({
    required this.announcementId,
    required this.weightKg,
    required this.description,
    required this.contentCategory,
    this.recipientName,
    this.recipientPhone,
    this.recipientUsername,
    this.paymentMethod = BidPaymentMethod.stripe,
    this.countryCode,
    this.promoCode,
    this.gridItems,
    this.photoKeys,
    required this.parcelValue,
    required this.customsRiskAcknowledged,
    this.shopping,
  });
}

/// Calcule le devis pour un bid (net, commission, total) avec promo éventuel.
/// Supporte les trois modes : KG ([weightKg] seul), GRID ([gridItems] seuls)
/// et MIXED (les deux) — le promo est ainsi reflété quel que soit le mode.
class BidQuoteRequested extends BidEvent {
  final String announcementId;
  final double? weightKg;
  final String? promoCode;

  /// Articles de la grille : `[{'announcementGridItemId': String, 'quantity': int}]`.
  final List<Map<String, dynamic>>? gridItems;

  /// Non nul pour un devis d'arrière-plan (sous grille de commission, sans
  /// code, pour connaître le taux spécial ou le bon de l'expéditeur) : pas de
  /// [BidQuoteLoading], et un échec rend [BidQuoteBackgroundFailed] au lieu
  /// d'une erreur affichée. La clé revient dans l'état, pour écarter une
  /// réponse périmée (saisie changée entre-temps).
  final String? backgroundKey;

  BidQuoteRequested({
    required this.announcementId,
    this.weightKg,
    this.promoCode,
    this.gridItems,
    this.backgroundKey,
  });
}

class BidListRequested extends BidEvent {
  final String announcementId;

  /// Relecture silencieuse d'une liste déjà affichée (retour d'un autre
  /// écran) : ni `BidLoading` (l'écran ne repasse pas par son indicateur de
  /// chargement), ni `BidError` (la dernière liste reste affichée si la
  /// relecture échoue). Un 404 émet toujours `BidNotFound`.
  final bool silent;

  BidListRequested(this.announcementId, {this.silent = false});
}

class BidMyListRequested extends BidEvent {}

/// Rafraîchit la liste si les données sont périmées (TTL 3 min).
/// [force] = true bypasse le TTL (pull-to-refresh manuel).
class BidMyListAutoRefreshRequested extends BidEvent {
  final bool force;
  const BidMyListAutoRefreshRequested({this.force = false});
}

/// Oublie tout ce que porte le bloc : la session a changé de compte.
///
/// L'instance globale (`app.dart`) survit à la déconnexion. Sans ce reset, le
/// compte suivant héritait de « mes colis » du précédent : la carte d'un
/// trajet rappelait le colis de l'ancien compte et l'ouvrait en vue voyageur,
/// boutons Accepter / Refuser compris (Sentry FLUTTER-XF, refusé par le back
/// en 403).
class BidSessionReset extends BidEvent {
  const BidSessionReset();
}

class BidDetailRequested extends BidEvent {
  final String bidId;
  BidDetailRequested(this.bidId);
}

/// La fiche affichée est remplacée par [bid], rendu par le back après un
/// geste sur ce colis (commande d'un achat en ligne enregistrée, modifiée ou
/// retirée) : aucune relecture, le relevé périodique reprend ensuite.
class BidDetailReplaced extends BidEvent {
  final BidModel bid;
  BidDetailReplaced(this.bid);
}

/// La fiche d'un colis a peut-être changé hors de l'écran : application
/// revenue au premier plan ([push] `null`), ou push reçue application
/// ouverte ([push] = son `data`). Une push relit le colis seulement si son
/// `bidId` est celui de [bidId] (ex. `PARCEL_RETURNED` : le voyageur a
/// restitué le colis, Sentry FLUTTER-FN).
class BidDetailExternalChangeDetected extends BidEvent {
  final String bidId;
  final Map<String, dynamic>? push;
  BidDetailExternalChangeDetected(this.bidId, {this.push});
}

class BidAcceptRequested extends BidEvent {
  final String bidId;
  BidAcceptRequested(this.bidId);
}

/// Acceptation dédiée d'un bid réglé en mobile money (pawaPay) par le
/// voyageur : contrairement au cash (BidAcceptanceBloc) ou à la carte, aucune
/// interaction Stripe n'est nécessaire côté voyageur, d'où un event distinct
/// porté directement par [BidBloc].
class BidAcceptMobileMoneyRequested extends BidEvent {
  final String bidId;
  BidAcceptMobileMoneyRequested(this.bidId);
}

class BidRejectRequested extends BidEvent {
  final String bidId;
  final String? reason;
  BidRejectRequested(this.bidId, {this.reason});
}

class BidConfirmPresenceRequested extends BidEvent {
  final String bidId;
  BidConfirmPresenceRequested(this.bidId);
}

class BidCancelRequested extends BidEvent {
  final String bidId;
  final String? reason;

  /// Qui annule : `sender` ou `traveler`. Part tel quel dans l'analytics.
  final String actor;
  BidCancelRequested(this.bidId, {this.reason, required this.actor});
}

class BidHideRequested extends BidEvent {
  final String bidId;
  BidHideRequested(this.bidId);
}

/// « Annuler la demande » de l'expéditeur sur un colis qui attend son
/// paiement (`AWAITING_PAYMENT`) : vraie annulation côté back, repli sur le
/// masquage ([BidDeleteRequested]) si le back ne connaît pas encore l'endpoint.
class BidCancelBeforePaymentRequested extends BidEvent {
  final String bidId;

  /// Rail du colis (`stripe`, `mobile_money`), pour l'analytics seulement.
  final String paymentMethod;
  BidCancelBeforePaymentRequested(this.bidId, {required this.paymentMethod});
}

class BidDeleteRequested extends BidEvent {
  final String bidId;
  BidDeleteRequested(this.bidId);
}

class BidTravelerDismissRequested extends BidEvent {
  final String bidId;
  BidTravelerDismissRequested(this.bidId);
}

// La confirmation du paiement ne passe plus par un event : elle doit survivre
// à la fermeture de l'écran qui la déclenche (et donc du BLoC qu'il détient).
// Voir `matching/data/confirm_bid_payment.dart`.
