import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_orders_list.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:flutter/material.dart';

/// Section « achat en ligne » de la fiche colis de l'expéditeur, posée sous
/// la carte d'état : la réception par le voyageur quand elle existe, les
/// commandes enregistrées, puis l'adresse du voyageur à recopier chez le
/// marchand (« Livrer chez [prénom] »).
///
/// Sans commande, l'adresse vient seule (écran 14) ; avec, la commande passe
/// devant (écran 19) et l'adresse reste en dessous pour une commande de
/// plus. Rien pour un colis ordinaire, ni avant l'acceptation du voyageur
/// (le back ne sert pas l'adresse), ni sans bloc `shopping`.
class ShoppingSenderSection extends StatelessWidget {
  const ShoppingSenderSection({super.key, required this.bid});

  final BidModel bid;

  static bool shows(BidModel bid) =>
      ShoppingDeliveryCard.shows(bid) ||
      ShoppingOrdersList.shows(bid) ||
      ShoppingReceptionCard.shows(bid);

  @override
  Widget build(BuildContext context) {
    final first = firstNameOf(bid.travelerName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.base,
      children: [
        if (ShoppingReceptionCard.shows(bid))
          ShoppingReceptionCard(bid: bid, travelerFirstName: first),
        if (ShoppingOrdersList.shows(bid)) ShoppingOrdersList(bid: bid),
        if (ShoppingDeliveryCard.shows(bid))
          ShoppingDeliveryCard(bid: bid, travelerFirstName: first),
      ],
    );
  }
}
