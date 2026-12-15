import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// En-tête de « Voyageurs pour votre commande » : la date de livraison de
/// la commande chez le voyageur et d'où elle vient.
///
/// « Livraison prévue le {date} », la fourchette de la boutique
/// ([merchantName] nul : « Autre site »), puis :
/// - boutique lente ([slow]) : pastille « Livraison lente » et « Date fixe :
///   les colis de cette boutique arrivent souvent en retard », aucun
///   calendrier ;
/// - sinon, si [canChangeDate] : « Changer », qui ouvre le calendrier
///   (limité à la fourchette par l'appelant) ; grisé, sans disparaître,
///   tant que [onChangeDate] est nul (relecture en cours) : la ligne ne
///   bouge pas.
///
/// En pied, « Trajets en avion au départ de {pays} à partir du {date} ».
/// Chiffres tabulaires : la date ne fait pas bouger la ligne quand elle
/// change.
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
    this.canChangeDate = false,
    this.onChangeDate,
  });

  final DateTime deliveryDate;
  final String? merchantName;
  final int minDays;
  final int maxDays;
  final bool slow;
  final DateTime earliestDeparture;

  /// Code ISO du pays de départ des trajets (`FR`).
  final String departureCountry;

  /// « Changer » affiché : faux pour une boutique lente ou une fourchette
  /// d'un jour.
  final bool canChangeDate;

  /// Ouvre le calendrier ; nul : « Changer » grisé (relecture en cours).
  final VoidCallback? onChangeDate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const tabular = [FontFeature.tabularFigures()];
    final date = DateFormat.MMMMEEEEd(l.localeName).format(deliveryDate);
    final departure = DateFormat.MMMMd(l.localeName).format(earliestDeparture);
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
                    l.shoppingTripsDeliveryDate(date),
                    key: const Key('shopping-trips-delivery-date'),
                    style: tt.titleMedium?.copyWith(fontFeatures: tabular),
                  ),
                ),
              ),
              if (slow) ...[
                const SizedBox(width: DonySpacing.sm),
                DonyBadge(
                  key: const Key('shopping-trips-slow-badge'),
                  label: l.shoppingTripsSlowBadge,
                  type: DonyBadgeType.warning,
                ),
              ] else if (canChangeDate) ...[
                const SizedBox(width: DonySpacing.xs),
                TextButton(
                  key: const Key('shopping-trips-change-date'),
                  onPressed: onChangeDate,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      kDonyMinTapTarget,
                      kDonyMinTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonySpacing.sm,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    l.shoppingTripsChangeDate,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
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
                    departure,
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
