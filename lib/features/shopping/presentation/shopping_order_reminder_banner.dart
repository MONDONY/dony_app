import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart'
    show showSenderCancelBidDialog;
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Bannière de rappel de la fiche d'un achat en ligne accepté sans commande
/// (étape 3) : « Vous avez payé chez [marchand] ? Enregistrez votre commande
/// pour que [prénom] sache quoi attendre. » et « C'est commandé », qui
/// ouvre la feuille de commande ([onRegister]).
///
/// Un seul « C'est commandé » sur l'écran : avec un site du marchand à
/// ouvrir, la bannière le porte et le pied ne garde que « Commander chez
/// [marchand] » ; sans site, le pied le porte en bouton principal (avec sa
/// mise en avant) et la bannière ne garde que son texte
/// ([carriesOrderButton]).
///
/// Absente dès qu'une commande est enregistrée, quand les commandes ne sont
/// plus modifiables (reçu, problème signalé), ou pour un colis reporté : rien
/// n'est rendu.
class ShoppingOrderReminderBanner extends StatelessWidget {
  const ShoppingOrderReminderBanner({
    super.key,
    required this.bid,
    required this.onRegister,
  });

  final BidModel bid;

  /// Ouvre la feuille de commande.
  final VoidCallback onRegister;

  static bool shows(BidModel bid) => shoppingAwaitsOrder(bid);

  /// La bannière porte « C'est commandé » : seulement quand le pied a un
  /// site du marchand à ouvrir (`ShoppingSenderFooter` : site connu de la
  /// boutique, sinon origine du premier article).
  static bool carriesOrderButton(BidModel bid) {
    final shopping = bid.shopping;
    return shopping != null && shoppingMerchantUri(shopping) != null;
  }

  @override
  Widget build(BuildContext context) {
    if (!shows(bid)) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final merchant = bid.shopping?.merchantName.trim() ?? '';
    final traveler = firstNameOf(bid.travelerName);
    final day = bid.shopping?.orderBefore;
    // Dernier jour passé : l'achat arriverait après le départ, annuler se
    // propose ici.
    final late = day != null && shoppingOrderDayPassed(day);
    return Container(
      key: const Key('shopping-order-reminder'),
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.surface,
                  shape: BoxShape.circle,
                ),
                child: DonyIcon(
                  'clipboard-check',
                  size: 22,
                  color: cs.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.shoppingReminderTitle(
                        merchant.isEmpty
                            ? l.shoppingMerchantFallback
                            : merchant,
                      ),
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xs),
                    Text(
                      l.shoppingReminderBody(
                        traveler.isEmpty
                            ? l.shoppingTravelerFallbackMid
                            : traveler,
                      ),
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSecondaryContainer,
                        height: 1.4,
                      ),
                    ),
                    // Jusqu'à quand commander, ou que c'est trop tard.
                    if (day != null) ...[
                      const SizedBox(height: DonySpacing.xs),
                      Text(
                        late
                            ? l.shoppingAddressOrderLate(
                                shoppingEstimatedDayLabel(l, day),
                              )
                            : l.shoppingAddressOrderBefore(
                                shoppingEstimatedDayLabel(l, day),
                              ),
                        key: const Key('shopping-reminder-order-before'),
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (carriesOrderButton(bid)) ...[
            const SizedBox(height: DonySpacing.md),
            DonyButton(
              key: const Key('shopping-reminder-register'),
              label: l.shoppingOrderPlaced,
              iconAsset: 'clipboard-check',
              onPressed: onRegister,
            ),
          ],
          if (late) ...[
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('shopping-reminder-cancel'),
              label: l.bidDetailCancelRequestLabel,
              variant: DonyButtonVariant.secondary,
              onPressed: () => showSenderCancelBidDialog(context, bid),
            ),
          ],
        ],
      ),
    );
  }
}
