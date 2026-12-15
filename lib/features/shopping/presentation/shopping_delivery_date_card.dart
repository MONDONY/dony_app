import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// En-tête de « Voyageurs pour votre commande » : la date de livraison de
/// la commande chez le voyageur et d'où elle vient.
///
/// « Livraison estimée vers le {date} » : toujours la fin du délai de la
/// boutique, jamais un jour choisi ici (c'est elle qui livre), donc sans jour
/// de la semaine. Dessous, d'où vient cette date : le délai annoncé par la
/// boutique ([merchantName] nul : « Autre site ») et « nous retenons la fin du
/// délai ». Boutique lente ([slow]) : pastille « Livraison lente » et « Les
/// colis de cette boutique arrivent souvent en retard ».
///
/// En pied, « Trajets en avion au départ de {pays} à partir du {date} ».
/// Rien à toucher sur la carte.
class ShoppingDeliveryDateCard extends StatelessWidget {
  const ShoppingDeliveryDateCard({
    super.key,
    required this.deliveryDate,
    required this.merchantName,
    required this.minDays,
    required this.maxDays,
    required this.slow,
    required this.earliestDeparture,
    required this.departureCountry,
  });

  final DateTime deliveryDate;
  final String? merchantName;
  final int minDays;
  final int maxDays;
  final bool slow;
  final DateTime earliestDeparture;

  /// Code ISO du pays de départ des trajets (`FR`).
  final String departureCountry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const tabular = [FontFeature.tabularFigures()];
    final range = merchantName == null
        ? l.shoppingTripsOtherSiteRange(minDays, maxDays)
        : minDays == maxDays
        ? l.shoppingTripsMerchantDays(merchantName!, maxDays)
        : l.shoppingTripsMerchantRange(merchantName!, minDays, maxDays);

    return DonyCard(
      key: const Key('shopping-trips-delivery-card'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: DonySpacing.xxs),
                child: DonyIcon('calendar', size: 20, color: cs.primary),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.shoppingTripsDeliveryDate(
                      shoppingEstimatedDayLabel(l, deliveryDate),
                    ),
                    key: const Key('shopping-trips-delivery-date'),
                    style: tt.titleMedium?.copyWith(fontFeatures: tabular),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.xs),
          Padding(
            padding: const EdgeInsets.only(left: 20 + DonySpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  range,
                  key: const Key('shopping-trips-range'),
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: tabular,
                  ),
                ),
                if (slow) ...[
                  const SizedBox(height: DonySpacing.sm),
                  DonyBadge(
                    key: const Key('shopping-trips-slow-badge'),
                    label: l.shoppingTripsSlowBadge,
                    type: DonyBadgeType.warning,
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    l.shoppingTripsSlowNote,
                    key: const Key('shopping-trips-slow-note'),
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.md),
          Divider(height: 1, thickness: 1, color: cs.outline),
          const SizedBox(height: DonySpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonyIcon('plane', size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.shoppingTripsDepartureNote(
                    countryName(l, departureCountry),
                    shoppingEstimatedDayLabel(l, earliestDeparture),
                  ),
                  key: const Key('shopping-trips-departure-note'),
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: tabular,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
