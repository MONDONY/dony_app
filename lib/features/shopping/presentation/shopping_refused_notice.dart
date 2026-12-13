import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Achat en ligne que le voyageur n'a pas pris, vu par l'expéditeur : rien n'a
/// été payé chez le marchand ni commandé, et « Trouver un autre voyageur »
/// rouvre la recherche des trajets en avion du même parcours (recherche
/// existante, `/home/recherche`).
///
/// Fiche du colis refusé ([ofBid], avec le titre « Moussa ne peut pas
/// recevoir votre colis. ») ; discussion fermée ([showTitle] faux : le
/// bandeau de clôture du fil dit déjà ce qui s'est passé).
class ShoppingRefusedNotice extends StatelessWidget {
  const ShoppingRefusedNotice({
    super.key,
    this.travelerName,
    this.departureCity,
    this.arrivalCity,
    this.showTitle = true,
  });

  factory ShoppingRefusedNotice.ofBid(BidModel bid, {Key? key}) =>
      ShoppingRefusedNotice(
        key: key,
        travelerName: bid.travelerName,
        departureCity: bid.departureCity,
        arrivalCity: bid.arrivalCity,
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

  final String? travelerName;
  final String? departureCity;
  final String? arrivalCity;
  final bool showTitle;

  void _findAnother(BuildContext context) => context.go(
    kShoppingFindTravelerRoute,
    extra: HomeSearchFilters(
      departureCity: departureCity,
      arrivalCity: arrivalCity,
      // Un achat en ligne ne voyage qu'en avion.
      transportMode: TransportMode.plane,
    ),
  );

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
    final button = DonyButton(
      key: const Key('shopping-refused-find-another'),
      label: l.shoppingRefusedFindAnother,
      onPressed: () => _findAnother(context),
    );
    if (!showTitle) {
      return Column(
        key: const Key('shopping-refused-notice'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nothingPaid,
          const SizedBox(height: DonySpacing.md),
          button,
        ],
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
          const SizedBox(height: DonySpacing.base),
          button,
        ],
      ),
    );
  }
}
