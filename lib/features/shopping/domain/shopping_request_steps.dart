import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:flutter/foundation.dart';

/// Étape de la négociation d'un achat en ligne, telle que la discussion la
/// montre au lecteur. Le paiement et la commande n'en sont pas : le back les
/// écrit lui-même dans la conversation.
@immutable
sealed class ShoppingRequestStep {
  const ShoppingRequestStep({required this.id, required this.at});

  final String id;

  /// Instant (UTC), nul si le back ne le dit pas.
  final DateTime? at;
}

/// La demande du client, avec son mot.
final class ShoppingRequestSent extends ShoppingRequestStep {
  const ShoppingRequestSent({
    required super.id,
    required super.at,
    required this.mine,
    this.price,
    this.words,
  });

  final bool mine;
  final double? price;
  final String? words;
}

/// Un autre prix, de l'un ou de l'autre.
final class ShoppingPriceOffered extends ShoppingRequestStep {
  const ShoppingPriceOffered({
    required super.id,
    required super.at,
    required this.mine,
    this.price,
    this.previous,
    this.words,
  });

  final bool mine;
  final double? price;

  /// Prix d'avant, s'il est connu et différent.
  final double? previous;
  final String? words;
}

/// Prix accepté.
final class ShoppingPriceAgreed extends ShoppingRequestStep {
  const ShoppingPriceAgreed({required super.id, required super.at, this.price});

  final double? price;
}

/// Demande refusée ou arrêtée.
final class ShoppingRequestStopped extends ShoppingRequestStep {
  const ShoppingRequestStopped({
    required super.id,
    required super.at,
    required this.mine,
    this.words,
  });

  final bool mine;
  final String? words;
}

/// Étapes de [n], de la plus ancienne à la plus récente.
///
/// Chacun lit SON montant : le client le brut qu'il paie, le voyageur le net
/// qu'il touche ([shoppingRequestPriceOf]), jamais celui de l'autre.
List<ShoppingRequestStep> shoppingRequestSteps(BidNegotiation n) {
  String? sender;
  for (final m in n.messages) {
    if (m.kind == BidNegotiationMessageKind.proposal) {
      sender = m.authorId;
      break;
    }
  }
  final steps = <ShoppingRequestStep>[];
  double? last;
  for (final m in n.messages) {
    final mine = (m.authorId == sender) != n.isTravelerView;
    final at = _utc(m.createdAt);
    final body = m.body?.trim() ?? '';
    final words = body.isEmpty ? null : body;
    switch (m.kind) {
      case BidNegotiationMessageKind.proposal when steps.isEmpty:
        last = shoppingRequestPriceOf(n, m);
        steps.add(
          ShoppingRequestSent(
            id: m.id,
            at: at,
            mine: mine,
            price: last,
            words: words,
          ),
        );
      case BidNegotiationMessageKind.proposal ||
          BidNegotiationMessageKind.counter:
        final price = shoppingRequestPriceOf(n, m);
        steps.add(
          ShoppingPriceOffered(
            id: m.id,
            at: at,
            mine: mine,
            price: price,
            previous: price == null || price == last ? null : last,
            words: words,
          ),
        );
        last = price ?? last;
      case BidNegotiationMessageKind.accept:
        steps.add(ShoppingPriceAgreed(id: m.id, at: at, price: last));
      case BidNegotiationMessageKind.reject:
        steps.add(
          ShoppingRequestStopped(id: m.id, at: at, mine: mine, words: words),
        );
    }
  }
  return steps;
}

/// Montant de [message] pour le lecteur : le brut pour le client, le net pour
/// le voyageur. Le net absent d'un message (ancien back) se reprend du fil si
/// c'est le prix en cours ; sinon nul, jamais le brut.
double? shoppingRequestPriceOf(
  BidNegotiation n,
  BidNegotiationMessage message,
) {
  final gross = message.proposedGrossEur;
  if (!n.isTravelerView) return gross;
  return message.proposedNetEur ??
      (gross != null && gross == n.proposedGrossEur ? n.netEur : null);
}

/// Prix en cours pour le lecteur, nul s'il est inconnu.
double? shoppingRequestPrice(BidNegotiation n) {
  if (n.isTravelerView) return n.netEur;
  return n.proposedGrossEur > 0 ? n.proposedGrossEur : null;
}

/// Le back sert l'heure d'un message en UTC, sans fuseau : lue telle quelle,
/// elle serait décalée et se mélangerait aux messages de la conversation.
DateTime? _utc(DateTime? value) => value == null || value.isUtc
    ? value
    : DateTime.utc(
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
      );
