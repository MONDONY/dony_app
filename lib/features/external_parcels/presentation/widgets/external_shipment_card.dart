import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/external_shipments.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

/// Ligne « Pour {destinataire} » (lecteur expéditeur) ou « De {expéditeur} »
/// (lecteur destinataire) ; `null` quand le prénom de l'autre partie manque.
String? externalShipmentCounterpartLine(
  AppLocalizations l,
  MyExternalParcel parcel,
) {
  final name = parcel.counterpartFirstName?.trim();
  if (name == null || name.isEmpty) return null;
  return parcel.role == ExternalParcelRole.sender
      ? l.externalShipmentFor(name)
      : l.externalShipmentFrom(name);
}

/// Nature et poids : « Vêtements & tissus · 12 kg ».
String externalShipmentTitle(AppLocalizations l, MyExternalParcel parcel) =>
    l.externalParcelTitle(
      externalParcelCategoryName(l, parcel.contentCategory),
      formatWeightValue(l.localeName, parcel.weightKg),
    );

/// Carte d'un colis hors Yadony dans Mes colis (maquette HY9), même anatomie
/// que `ShipmentCard` : trajet et pastille « HORS YADONY », nature et poids,
/// l'autre partie, date de départ, frise `ShipmentStepper`, voyageur. Aucun
/// prix, paiement, annulation, avis ni litige : ce colis ne passe pas par
/// Yadony.
class ExternalShipmentCard extends StatelessWidget {
  const ExternalShipmentCard({
    super.key,
    required this.parcel,
    required this.onTap,
    required this.index,
  });

  final MyExternalParcel parcel;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final step = externalShipmentStepFor(parcel.status);
    final stepLabel = externalParcelStepLabel(l, parcel.status);
    final counterpart = externalShipmentCounterpartLine(l, parcel);
    final departure = parcel.departureAt?.toLocal();
    final traveler = parcel.travelerFirstName?.trim();
    final stepColor = externalParcelStepColor(cs, parcel.status);

    final card = Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(DonyRadius.card),
            border: Border.all(color: cs.outline),
            boxShadow: const [
              BoxShadow(
                color: DonyColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(DonySpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _RouteRow(
                      from: parcel.departureCity,
                      to: parcel.arrivalCity,
                    ),
                  ),
                  const SizedBox(width: DonySpacing.sm),
                  const ExternalBadge(),
                ],
              ),
              const SizedBox(height: DonySpacing.xs),
              Text(
                externalShipmentTitle(l, parcel),
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (counterpart != null) ...[
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  counterpart,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (departure != null) ...[
                const SizedBox(height: DonySpacing.xxs + 1),
                Row(
                  children: [
                    DonyIcon('calendar', size: 13, color: cs.onSurfaceVariant),
                    const SizedBox(width: DonySpacing.xxs + 1),
                    Flexible(
                      child: Text(
                        DateFormat.yMMMEd(l.localeName).format(departure),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              if (step != null) ...[
                const SizedBox(height: DonySpacing.md),
                ShipmentStepper(currentStep: step),
              ],
              if (stepLabel != null) ...[
                SizedBox(
                  height: step != null ? DonySpacing.xs : DonySpacing.sm,
                ),
                Text(
                  stepLabel,
                  style: tt.bodySmall?.copyWith(
                    color: stepColor,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: DonySpacing.md),
              Divider(height: 1, thickness: 1, color: cs.outline),
              const SizedBox(height: DonySpacing.sm),
              Row(
                children: [
                  if (traveler != null && traveler.isNotEmpty) ...[
                    DonyAvatar(name: traveler, size: DonyAvatarSize.sm),
                    const SizedBox(width: DonySpacing.xs),
                    Expanded(
                      child: Text(
                        traveler,
                        style: tt.titleSmall?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else
                    const Spacer(),
                  Text(
                    l.shipmentCtaDetails,
                    maxLines: 1,
                    softWrap: false,
                    style: tt.titleSmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return card
        .animate(delay: Duration(milliseconds: DonyCurve.staggerMs * index))
        .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.04, duration: 300.ms, curve: Curves.easeOutCubic);
  }
}

/// « Paris → Dakar » : même entête que la carte d'un colis Yadony.
class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.from, required this.to});

  final String from;
  final String to;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(
      context,
    ).textTheme.headlineMedium?.copyWith(color: cs.onSurface);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            from.isEmpty ? '-' : from,
            style: style,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
          child: DonyIcon('arrow-right', size: 16, color: cs.primary),
        ),
        Flexible(
          child: Text(
            to.isEmpty ? '-' : to,
            style: style,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
