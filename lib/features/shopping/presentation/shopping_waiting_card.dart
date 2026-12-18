import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_entry_gate.dart';
import 'package:dony/features/shopping/presentation/shopping_find_another_button.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Carte d'attente de la fiche d'un achat en ligne (étape 2) : « [Prénom]
/// regarde votre panier », ce qui se passe ensuite (une notification à sa
/// réponse), le rappel qu'aucun article n'est payé en attendant, le panier
/// envoyé (vignette de la capture sur une clé de cache stable, lien du
/// panier), puis deux sorties : « Trouver un autre voyageur » (mêmes
/// articles, [ShoppingFindAnotherButton]) et « Retour à l'accueil ». Aucun
/// bouton de paiement.
///
/// Seulement tant que le voyageur n'a pas répondu ([shows]) : une demande
/// mobile money acceptée et à payer (`AWAITING_PAYMENT`) reste à l'étape 2,
/// mais le voyageur a déjà répondu, la carte n'y est pas.
///
/// Prix accepté en espèces à la livraison, voyageur pas encore engagé
/// ([shoppingCashAgreementPending]) : « Prix accepté », il doit confirmer le
/// colis, ne commandez rien avant (son adresse viendra à sa confirmation).
/// Ni « Trouver un autre voyageur » (le prix est accepté) ni paiement.
///
/// La carte s'affiche toujours (données de l'achat) ; « Trouver un autre
/// voyageur », point d'entrée d'un nouvel achat, suit la visibilité du
/// Shopping pour ce compte ([ShoppingEntryGate]).
class ShoppingWaitingCard extends StatelessWidget {
  const ShoppingWaitingCard({super.key, required this.bid});

  final BidModel bid;

  /// Statuts où la demande attend la réponse du voyageur.
  static const _awaitingReply = {'NEGOTIATING', 'PENDING', 'PAYMENT_ESCROWED'};

  static bool shows(BidModel bid) =>
      shoppingSenderStep(bid) == 2 && _awaitingReply.contains(bid.status);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final first = firstNameOf(bid.travelerName);
    final traveler = first.isEmpty ? l.shoppingTravelerFallback : first;
    final cashAgreed = shoppingCashAgreementPending(bid);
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
              child: DonyIcon(
                cashAgreed ? 'banknote' : 'hourglass',
                size: 26,
                color: cs.onSurface,
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          Text(
            cashAgreed
                ? l.shoppingWaitingCashTitle
                : first.isEmpty
                ? l.shoppingWaitingTitleGeneric
                : l.shoppingWaitingTitle(first),
            textAlign: TextAlign.center,
            style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            cashAgreed
                ? l.shoppingWaitingCashBody(traveler)
                : l.shoppingWaitingBody(traveler),
            key: const Key('shopping-waiting-body'),
            textAlign: TextAlign.center,
            style: tt.bodyLarge?.copyWith(height: 1.45),
          ),
          const SizedBox(height: DonySpacing.base),
          ShoppingRequestBlock.ofBid(bid, forTraveler: false),
          const SizedBox(height: DonySpacing.base),
          if (!cashAgreed)
            ShoppingEntryGate(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShoppingFindAnotherButton(
                    key: const Key('shopping-waiting-other-trips'),
                    parcelId: bid.id,
                    items: bid.shopping?.items ?? const [],
                    merchantCode: bid.shopping?.merchantCode,
                    merchantName: bid.shopping?.merchantName,
                    iconAsset: 'search',
                    variant: DonyButtonVariant.secondary,
                  ),
                  const SizedBox(height: DonySpacing.sm),
                ],
              ),
            ),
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
