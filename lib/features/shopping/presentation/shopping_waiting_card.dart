import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Carte d'attente de la fiche d'un achat en ligne (étape 2) : « [Prénom]
/// regarde votre panier », ce qui se passe ensuite (une notification à sa
/// réponse), le rappel qu'aucun article n'est payé en attendant, le panier
/// envoyé (vignette de la capture sur une clé de cache stable, lien du
/// panier), puis deux sorties : « Voir d'autres trajets » et « Retour à
/// l'accueil ». Aucun bouton de paiement.
///
/// Seulement tant que le voyageur n'a pas répondu ([shows]) : une demande
/// mobile money acceptée et à payer (`AWAITING_PAYMENT`) reste à l'étape 2,
/// mais le voyageur a déjà répondu, la carte n'y est pas.
class ShoppingWaitingCard extends StatelessWidget {
  const ShoppingWaitingCard({super.key, required this.bid});

  final BidModel bid;

  /// Statuts où la demande attend la réponse du voyageur.
  static const _awaitingReply = {'NEGOTIATING', 'PENDING', 'PAYMENT_ESCROWED'};

  static bool shows(BidModel bid) =>
      shoppingSenderStep(bid) == 2 && _awaitingReply.contains(bid.status);

  void _otherTrips(BuildContext context) => context.go(
    kShoppingFindTravelerRoute,
    extra: HomeSearchFilters(
      departureCity: bid.departureCity,
      arrivalCity: bid.arrivalCity,
      // Un achat en ligne ne voyage qu'en avion.
      transportMode: TransportMode.plane,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final first = firstNameOf(bid.travelerName);
    return DonyCard(
      key: const Key('shopping-waiting-card'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: cs.warningLight,
                shape: BoxShape.circle,
              ),
              child: DonyIcon('hourglass', size: 26, color: cs.onSurface),
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          Text(
            first.isEmpty
                ? l.shoppingWaitingTitleGeneric
                : l.shoppingWaitingTitle(first),
            textAlign: TextAlign.center,
            style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.shoppingWaitingBody(
              first.isEmpty ? l.shoppingTravelerFallback : first,
            ),
            textAlign: TextAlign.center,
            style: tt.bodyLarge?.copyWith(height: 1.45),
          ),
          const SizedBox(height: DonySpacing.base),
          ShoppingRequestBlock.ofBid(bid, forTraveler: false),
          const SizedBox(height: DonySpacing.base),
          DonyButton(
            key: const Key('shopping-waiting-other-trips'),
            label: l.shoppingWaitingOtherTrips,
            iconAsset: 'search',
            variant: DonyButtonVariant.secondary,
            onPressed: () => _otherTrips(context),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('shopping-waiting-home'),
            label: l.shoppingWaitingBackHome,
            iconAsset: 'house',
            variant: DonyButtonVariant.ghost,
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
    );
  }
}
