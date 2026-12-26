import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Adresse du voyageur, par-dessus le site de la boutique : une ligne par
/// champ avec « Copier », et son numéro au toucher ([ShoppingDeliveryCard]).
abstract final class ShoppingAddressSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/address';

  static Future<void> show(BuildContext context, {required BidModel bid}) {
    final l = context.l10n;
    final traveler = shoppingTravelerMid(l, bid);
    return DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: l.shoppingDeliverTo(traveler),
      child: ShoppingDeliveryCard(
        bid: bid,
        travelerFirstName: traveler,
        showTitle: false,
        showHelp: false,
      ),
    );
  }
}

/// Bas du site ouvert pour commander un colis : chez qui faire livrer, « Son
/// adresse » et « C'est commandé ». Il remplace « Ajouter » et « Réserver »,
/// qui ne servent plus une fois le voyageur d'accord.
///
/// Sous la page, jamais par-dessus. Masqué du replay (prénom et ville).
/// Clavier ouvert, l'écran le remplace par la barre de copie.
class ShoppingParcelSiteBar extends StatelessWidget {
  const ShoppingParcelSiteBar({
    super.key,
    required this.bid,
    required this.ordering,
    required this.onOrdered,
  });

  /// Fiche du colis relue (`GET /bids/{id}`), seule source de l'adresse.
  final BidModel bid;

  /// Feuille « C'est commandé ? » déjà ouverte : un second appui n'ouvre rien.
  final bool ordering;
  final VoidCallback onOrdered;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final h = DonyLayout.hPadding(context);
    final traveler = shoppingTravelerMid(l, bid);
    final city = bid.shopping?.receptionAddress?.city.trim() ?? '';
    final day = bid.shopping?.orderBefore;
    return DonyReplayMask(
      child: DecoratedBox(
        key: const Key('shopping-parcel-bar'),
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(h, DonySpacing.sm, h, DonySpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: DonyIcon('map-pin', size: 16, color: cs.primary),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: Text(
                      city.isEmpty
                          ? l.shoppingDeliverTo(traveler)
                          : l.shoppingSiteDeliverAt(traveler, city),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              // Trop tard pour être reçu avant le départ : dit avant de payer.
              if (day != null && shoppingOrderDayPassed(day)) ...[
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.shoppingAddressOrderLate(shoppingEstimatedDayLabel(l, day)),
                  key: const Key('shopping-parcel-bar-late'),
                  style: tt.bodySmall?.copyWith(
                    color: cs.error,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: DonySpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: DonyButton(
                      key: const Key('shopping-parcel-bar-address'),
                      label: l.shoppingSiteAddressButton,
                      iconAsset: 'copy',
                      // Sous la page : sans halo qui déborderait sur le site.
                      flat: true,
                      onPressed: () => unawaited(
                        ShoppingAddressSheet.show(context, bid: bid),
                      ),
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: DonyButton(
                      key: const Key('shopping-parcel-bar-ordered'),
                      label: l.shoppingOrderPlaced,
                      variant: DonyButtonVariant.secondary,
                      onPressed: ordering ? null : onOrdered,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
