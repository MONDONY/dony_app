import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:equatable/equatable.dart';

sealed class BidNegotiationEvent extends Equatable {
  const BidNegotiationEvent();

  @override
  List<Object?> get props => [];
}

/// Chargement du fil complet (ouverture de l'écran, retour d'une action).
class BidNegotiationFetchRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationFetchRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}

/// Relecture silencieuse du fil affiché : application revenue au premier
/// plan, écran du fil revenu au-dessus d'un autre, push reçue application
/// ouverte ([push] = son `data`), action refusée par le serveur.
///
/// Sans état de chargement ni message d'erreur : le fil affiché reste tant
/// que la lecture n'a pas abouti, et un échec le garde tel quel. Une push ne
/// relit le fil que si son `bidId` est [bidId] et qu'elle n'est pas un
/// message de chat (`NEW_MESSAGE` : il ne change pas le fil). Une lecture à
/// la fois ; jamais avant le premier chargement ni pendant une action, dont
/// le résultat n'est jamais remplacé par une relecture partie avant elle.
class BidNegotiationRefreshRequested extends BidNegotiationEvent {
  final String bidId;
  final Map<String, dynamic>? push;

  const BidNegotiationRefreshRequested(this.bidId, {this.push});

  @override
  List<Object?> get props => [bidId, push];
}

/// L'expéditeur ouvre le mode négociation depuis le détail du trajet.
/// N'appelle aucun endpoint : sert uniquement à mesurer l'entonnoir.
class BidNegotiationOpenRequested extends BidNegotiationEvent {
  final String announcementId;

  const BidNegotiationOpenRequested(this.announcementId);

  @override
  List<Object?> get props => [announcementId];
}

/// Première proposition de l'expéditeur sur un trajet négociable.
class BidNegotiationProposeRequested extends BidNegotiationEvent {
  final String announcementId;
  final double? weightKg;
  final String description;
  final String contentCategory;
  final String? recipientName;
  final String? recipientPhone;

  /// Identifiant Yadony du destinataire, exclusif avec nom et numéro.
  final String? recipientUsername;
  final double proposedTotalEur;
  final BidPaymentMethod paymentMethod;
  final String? countryCode;
  final List<String>? photoKeys;
  final List<Map<String, dynamic>>? customItems;
  final List<Map<String, dynamic>>? gridItems;

  /// Valeur estimée du colis, dans la devise de l'annonce.
  final double parcelValue;

  /// Signature de la version longue de la carte douane (colis de plus de
  /// 500 €). Faux sous le seuil.
  final bool customsRiskAcknowledged;

  const BidNegotiationProposeRequested({
    required this.announcementId,
    required this.weightKg,
    required this.description,
    required this.contentCategory,
    this.recipientName,
    this.recipientPhone,
    this.recipientUsername,
    required this.proposedTotalEur,
    this.paymentMethod = BidPaymentMethod.stripe,
    this.countryCode,
    this.photoKeys,
    this.customItems,
    this.gridItems,
    required this.parcelValue,
    required this.customsRiskAcknowledged,
  });

  @override
  List<Object?> get props => [
    announcementId,
    weightKg,
    description,
    contentCategory,
    recipientName,
    recipientPhone,
    recipientUsername,
    proposedTotalEur,
    paymentMethod,
    countryCode,
    photoKeys,
    customItems,
    gridItems,
    parcelValue,
    customsRiskAcknowledged,
  ];
}

/// Contre-offre de l'une des deux parties.
/// Contre-offre : exactement un des deux montants. Le brut
/// ([proposedTotalEur]) pour l'expéditeur, ou pour un voyageur face à un
/// serveur antérieur ; le net ([proposedNetEur]) pour le voyageur quand le fil
/// sert son taux (FLUTTER-NS). Le serveur refuse les deux à la fois
/// (`counter-amount-ambiguous`).
class BidNegotiationCounterRequested extends BidNegotiationEvent {
  final String bidId;
  final double? proposedTotalEur;
  final double? proposedNetEur;
  final String? body;

  const BidNegotiationCounterRequested(
    this.bidId, {
    this.proposedTotalEur,
    this.proposedNetEur,
    this.body,
  }) : assert(
         (proposedTotalEur == null) != (proposedNetEur == null),
         'Exactly one amount: gross or net',
       );

  @override
  List<Object?> get props => [bidId, proposedTotalEur, proposedNetEur, body];
}

class BidNegotiationAcceptRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationAcceptRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}

class BidNegotiationRejectRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationRejectRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}

class BidNegotiationCancelRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationCancelRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}

/// Marque le fil comme lu (badge de non-lus). Sans état ni erreur visible.
class BidNegotiationReadRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationReadRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}

/// Ouvre le paiement d'un accord scellé côté carte (`AWAITING_PAYMENT`).
///
/// Aucun montant n'est porté : le serveur rejoue le prix figé à l'acceptation.
/// Un accord en espèces (`PENDING`) ne passe jamais par là, c'est le voyageur
/// qui règle la commission par le geste existant.
class BidNegotiationCheckoutRequested extends BidNegotiationEvent {
  final String bidId;

  const BidNegotiationCheckoutRequested(this.bidId);

  @override
  List<Object?> get props => [bidId];
}
