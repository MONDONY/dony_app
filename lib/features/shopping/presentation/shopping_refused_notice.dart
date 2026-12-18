import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_entry_gate.dart';
import 'package:dony/features/shopping/presentation/shopping_find_another_button.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Achat en ligne que le voyageur n'a pas pris, vu par l'expéditeur : rien n'a
/// été payé chez le marchand ni commandé, et « Trouver un autre voyageur »
/// rouvre « Voyageurs pour votre commande » avec les mêmes articles
/// ([ShoppingFindAnotherButton]).
///
/// Fiche du colis refusé ([ofBid], avec le titre « Moussa ne peut pas
/// recevoir votre colis. ») ; discussion fermée ([showTitle] faux : le
/// bandeau de clôture du fil dit déjà ce qui s'est passé).
///
/// L'avis s'affiche toujours (données de l'achat) ; seul le bouton, point
/// d'entrée d'un nouvel achat, suit la visibilité du Shopping pour ce compte
/// ([ShoppingEntryGate]).
class ShoppingRefusedNotice extends StatelessWidget {
  const ShoppingRefusedNotice({
    super.key,
    required this.parcelId,
    this.items = const [],
    this.merchantCode,
    this.merchantName,
    this.travelerName,
    this.showTitle = true,
  });

  factory ShoppingRefusedNotice.ofBid(BidModel bid, {Key? key}) =>
      ShoppingRefusedNotice(
        key: key,
        parcelId: bid.id,
        items: bid.shopping?.items ?? const [],
        merchantCode: bid.shopping?.merchantCode,
        merchantName: bid.shopping?.merchantName,
        travelerName: bid.travelerName,
      );

  /// Discussion fermée : sans titre, le bandeau du fil dit déjà l'issue.
  factory ShoppingRefusedNotice.ofNegotiation(
    BidNegotiation negotiation, {
    Key? key,
  }) => ShoppingRefusedNotice(
    key: key,
    parcelId: negotiation.bidId,
    items: negotiation.shoppingItems,
    merchantName: negotiation.shoppingMerchantName,
    showTitle: false,
  );

  /// Statuts sûrs : le voyageur n'a jamais accepté, l'expéditeur n'a donc pas
  /// vu l'adresse et n'a rien pu commander. Jamais après un accord
  /// (`CANCELLED`, `DISPUTED`, `PARCEL_REFUSED`…) : depuis la règle du 12/12,
  /// l'expéditeur a pu payer le marchand.
  static const refusedBeforeAgreement = {'REJECTED', 'NEGOTIATION_CLOSED'};

  /// Achat en ligne refusé par le voyageur (demande ferme).
  static bool showsFor(BidModel bid) =>
      bid.isShopping && refusedBeforeAgreement.contains(bid.status);

  /// Discussion d'un achat en ligne fermée avant tout accord (refus,
  /// annulation ou expiration de la négociation), vue par l'expéditeur.
  static bool showsForNegotiation(BidNegotiation negotiation) =>
      negotiation.isShopping &&
      !negotiation.isTravelerView &&
      refusedBeforeAgreement.contains(negotiation.status);

  /// Colis refusé et ses articles, repris par « Trouver un autre voyageur ».
  final String parcelId;
  final List<ShoppingItem> items;
  final String? merchantCode;
  final String? merchantName;
  final String? travelerName;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final nothingPaid = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyIcon('circle-check', size: 18, color: cs.success),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            l.shoppingRefusedNothingPaid,
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    // Bouton et son espace au-dessus : rien du tout quand le Shopping n'est
    // pas visible pour ce compte.
    Widget findAnother(double gap) => ShoppingEntryGate(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: gap),
          ShoppingFindAnotherButton(
            key: const Key('shopping-refused-find-another'),
            parcelId: parcelId,
            items: items,
            merchantCode: merchantCode,
            merchantName: merchantName,
          ),
        ],
      ),
    );
    if (!showTitle) {
      return Column(
        key: const Key('shopping-refused-notice'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [nothingPaid, findAnother(DonySpacing.md)],
      );
    }
    final name = firstNameOf(travelerName);
    return Container(
      key: const Key('shopping-refused-notice'),
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: DonyIcon(
                  'circle-x',
                  size: 22,
                  color: cs.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  l.shoppingRefusedTitle(
                    name.isEmpty ? l.shoppingTravelerFallback : name,
                  ),
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.md),
          nothingPaid,
          findAnother(DonySpacing.base),
        ],
      ),
    );
  }
}
