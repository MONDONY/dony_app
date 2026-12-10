import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Carte compacte posée juste au-dessus de la saisie d'une question avant
/// réservation, toujours visible (maquette du lot C).
///
/// Question sur un trajet : « Prêt à réserver ? », le trajet en sous-titre,
/// « Faire une demande » rouvre sa fiche. Question à un GP Pro sans trajet
/// ([gpPro]) : « Prêt à envoyer un colis ? », « Voir ses départs » ouvre son
/// profil. Dans les deux cas, la demande lève la limite de messages.
class InquiryBookingCard extends StatelessWidget {
  final String routeLabel;
  final String detailLine;
  final bool gpPro;
  final VoidCallback onBook;

  const InquiryBookingCard({
    super.key,
    this.routeLabel = '',
    this.detailLine = '',
    this.gpPro = false,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final subtitle = gpPro
        ? ''
        : detailLine.isEmpty
        ? routeLabel
        : '$routeLabel · $detailLine';
    return Container(
      key: const Key('inquiry-booking-card'),
      margin: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.base,
        DonySpacing.sm,
      ),
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.md,
        DonySpacing.md,
        DonySpacing.md,
        DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.outline),
        boxShadow: DonyShadow.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
            ),
            child: DonyIcon(
              gpPro ? 'package' : 'plane',
              size: 18,
              color: cs.primary,
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  gpPro ? l.inquiryGpProCardTitle : l.inquiryBookingCardTitle,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          FilledButton(
            key: const Key('inquiry-booking-button'),
            onPressed: onBook,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: tt.labelLarge,
            ),
            child: Text(
              gpPro ? l.inquiryGpProSeeTrips : l.listingMakeRequestButton,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}
