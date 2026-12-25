import 'package:dony/features/matching/data/models/bid_negotiation.dart';

/// Où en est la demande d'un achat en ligne, vue par le lecteur : ce que la
/// discussion lui dit et lui propose suit ce moment.
enum ShoppingRequestStage {
  // ── Vu par le client ──

  /// Le voyageur n'a pas encore répondu.
  waiting,

  /// Toujours pas d'accord après l'heure de relance du back : le client peut
  /// en choisir un autre, sa demande reste ouverte.
  overdue,

  /// Le voyageur propose un autre prix.
  counterOffer,

  /// Accepté, transport à payer par carte ou mobile money.
  toPay,

  /// Prix accepté en espèces, le voyageur doit encore confirmer.
  cashToConfirm,

  /// Transport payé, mais l'accord n'a pas pu se conclure seul (trajet rempli
  /// entre-temps) : le voyageur doit encore confirmer, l'adresse n'est pas là.
  paidToConfirm,

  /// Accepté et réglé : l'adresse est là.
  booked,

  // ── Vu par le voyageur ──

  /// À lui d'accepter, de refuser ou de proposer un prix.
  toAnswer,

  /// Il a proposé un prix, le client doit répondre.
  awaitingSender,

  /// Accord conclu, le client doit payer le transport.
  awaitingPayment,

  /// Accord en espèces : il confirme en réglant les frais de service.
  commissionToSettle,

  /// Demande déjà payée, ou sans négociation : il l'accepte ou la refuse.
  paidToAnswer,

  /// Colis confirmé, l'achat arrivera chez lui.
  confirmed,

  // ── Les deux ──

  /// Fermée avant tout accord : rien n'a été payé ni commandé.
  closed,

  /// Colis remis, en route, arrivé ou livré.
  underway,

  /// Terminée après l'accord sans livraison (annulé, refusé au contrôle…) : la
  /// fiche du colis dit la suite.
  ended,
}

/// Pourquoi une demande s'est fermée avant tout accord.
enum ShoppingRequestClosure { byTraveler, bySender, expired }

/// Statuts d'une demande fermée avant l'accord du voyageur.
const _closedBeforeAgreement = {'REJECTED', 'NEGOTIATION_CLOSED'};

/// Statuts d'une demande arrêtée sans refus : fermée si personne n'avait
/// accepté, terminée sinon.
const _stopped = {'CANCELLED', 'EXPIRED'};

const _underway = {
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'DELIVERED',
  'COMPLETED',
};

/// Moment de [negotiation] à [now], nul pour un colis ordinaire.
ShoppingRequestStage? shoppingRequestStageOf(
  BidNegotiation negotiation, {
  required DateTime now,
}) {
  final n = negotiation;
  if (!n.isShopping) return null;
  if (_closedBeforeAgreement.contains(n.status) || _neverAgreed(n)) {
    return ShoppingRequestStage.closed;
  }
  if (_underway.contains(n.status)) return ShoppingRequestStage.underway;
  return n.isTravelerView ? _travelerStage(n) : _senderStage(n, now);
}

ShoppingRequestStage _senderStage(BidNegotiation n, DateTime now) {
  switch (n.status) {
    case 'AWAITING_PAYMENT':
      return ShoppingRequestStage.toPay;
    case 'PENDING':
      return ShoppingRequestStage.cashToConfirm;
    case 'PAYMENT_ESCROWED':
      return ShoppingRequestStage.paidToConfirm;
    case 'ACCEPTED':
      return ShoppingRequestStage.booked;
    case 'NEGOTIATING':
      if (n.myTurn) return ShoppingRequestStage.counterOffer;
      final due = n.shoppingReplyDueAt;
      return due != null && !now.isBefore(due)
          ? ShoppingRequestStage.overdue
          : ShoppingRequestStage.waiting;
    default:
      return ShoppingRequestStage.ended;
  }
}

ShoppingRequestStage _travelerStage(BidNegotiation n) => switch (n.status) {
  'NEGOTIATING' =>
    n.myTurn
        ? ShoppingRequestStage.toAnswer
        : ShoppingRequestStage.awaitingSender,
  'AWAITING_PAYMENT' => ShoppingRequestStage.awaitingPayment,
  // Sans aucune proposition, la demande n'est pas passée par la négociation :
  // elle s'accepte ou se refuse comme celle d'un colis ordinaire.
  'PENDING' =>
    n.messages.isEmpty
        ? ShoppingRequestStage.paidToAnswer
        : ShoppingRequestStage.commissionToSettle,
  'PAYMENT_ESCROWED' => ShoppingRequestStage.paidToAnswer,
  'ACCEPTED' => ShoppingRequestStage.confirmed,
  _ => ShoppingRequestStage.ended,
};

bool _agreed(BidNegotiation n) =>
    n.messages.any((m) => m.kind == BidNegotiationMessageKind.accept);

/// Trajet annulé pendant l'attente : le back annule la demande (`CANCELLED`)
/// sans que personne n'ait accepté. Après un accord, le client a pu payer le
/// marchand : ce n'est plus « rien commandé ».
bool _neverAgreed(BidNegotiation n) =>
    _stopped.contains(n.status) && n.messages.isNotEmpty && !_agreed(n);

/// Demande refusée alors que le client avait déjà payé le transport : il lui
/// est rendu. En espèces, rien n'a été payé dans l'app.
bool shoppingRequestRefunded(BidNegotiation negotiation) =>
    negotiation.status == 'REJECTED' &&
    !negotiation.isCashOnDelivery &&
    _agreed(negotiation);

/// Qui a fermé [negotiation]. Le statut est le même pour tous ; un message de
/// refus n'existe que si l'une des deux parties a fermé, et le client est
/// l'auteur de la première proposition.
ShoppingRequestClosure shoppingRequestClosureOf(BidNegotiation negotiation) {
  final messages = negotiation.messages;
  String? author(BidNegotiationMessageKind kind) {
    for (final m in messages) {
      if (m.kind == kind) return m.authorId;
    }
    return null;
  }

  final refusedBy = author(BidNegotiationMessageKind.reject);
  if (refusedBy == null) {
    return negotiation.status == 'REJECTED'
        ? ShoppingRequestClosure.byTraveler
        : ShoppingRequestClosure.expired;
  }
  return refusedBy == author(BidNegotiationMessageKind.proposal)
      ? ShoppingRequestClosure.bySender
      : ShoppingRequestClosure.byTraveler;
}
