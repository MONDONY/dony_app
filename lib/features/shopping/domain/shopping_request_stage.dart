import 'package:dony/features/matching/data/models/bid_negotiation.dart';

/// Où en est la demande d'un achat en ligne, vue par le client : chaque
/// moment a son écran (« Votre demande »).
enum ShoppingRequestStage {
  /// Le voyageur n'a pas encore répondu.
  waiting,

  /// Toujours pas d'accord après l'heure de relance du back : le client peut
  /// en choisir un autre, sa demande reste ouverte.
  overdue,

  /// Le voyageur propose un autre prix.
  counterOffer,

  /// Fermée avant tout accord : rien n'a été payé ni commandé.
  closed,

  /// Accepté, transport à payer par carte ou mobile money.
  toPay,

  /// Prix accepté en espèces, le voyageur doit encore confirmer.
  cashToConfirm,

  /// Accepté et réglé : l'adresse est là.
  booked,
}

/// Pourquoi une demande s'est fermée avant tout accord.
enum ShoppingRequestClosure { byTraveler, bySender, expired }

/// Statuts d'une demande fermée avant l'accord du voyageur.
const _closedBeforeAgreement = {'REJECTED', 'NEGOTIATION_CLOSED'};

/// Statuts d'une place réservée : la commande chez le marchand peut partir.
/// Une fois le colis remis, l'écran de la discussion reprend la main.
const _booked = {'ACCEPTED', 'PAYMENT_ESCROWED'};

/// Moment de [negotiation] à [now], nul quand « Votre demande » ne la montre
/// pas : colis ordinaire, voyageur, colis remis, annulé après l'accord.
ShoppingRequestStage? shoppingRequestStageOf(
  BidNegotiation negotiation, {
  required DateTime now,
}) {
  final n = negotiation;
  if (!n.isShopping || n.isTravelerView) return null;
  if (n.needsMyPayment) return ShoppingRequestStage.toPay;
  if (n.isAwaitingCashSettlement) return ShoppingRequestStage.cashToConfirm;
  if (_booked.contains(n.status)) return ShoppingRequestStage.booked;
  if (_closedBeforeAgreement.contains(n.status)) {
    return ShoppingRequestStage.closed;
  }
  if (n.isClosed) return null;
  if (n.myTurn) return ShoppingRequestStage.counterOffer;
  final due = n.shoppingReplyDueAt;
  return due != null && !now.isBefore(due)
      ? ShoppingRequestStage.overdue
      : ShoppingRequestStage.waiting;
}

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

/// Derniers mots du voyageur, laissés avec son prix ou son refus. Nul sans
/// message.
String? shoppingTravelerWords(BidNegotiation negotiation) {
  String? mine;
  for (final m in negotiation.messages) {
    if (m.kind == BidNegotiationMessageKind.proposal) {
      mine = m.authorId;
      break;
    }
  }
  for (final m in negotiation.messages.reversed) {
    if (m.authorId == mine) continue;
    final body = m.body?.trim() ?? '';
    return body.isEmpty ? null : body;
  }
  return null;
}
