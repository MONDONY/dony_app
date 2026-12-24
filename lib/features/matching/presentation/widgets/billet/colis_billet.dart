import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_route.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_status_stamp.dart';
import 'package:dony/features/matching/presentation/widgets/billet/billet_talon.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_stepper.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// En-tête de la fiche du colis (nouveau style, lot 2b) : une carte d'état
/// blanche, puis le talon dessous.
///
/// La carte dit l'état en grand (« Votre colis est » / « En route », du même
/// libellé que l'ancien tampon, [BilletStatusStamp]), la phrase de l'étape en
/// cours et les quatre étapes du suivi ([ShipmentStepper]) quand le colis est
/// sur ses rails, puis le trajet en clair et les dates ([BilletDates], partagé
/// avec la fiche trajet vue par un expéditeur, FLUTTER-GG). Plus d'en-tête
/// « YADONY · TRANSPORT DE COLIS », de codes d'aéroport ni de perforation.
///
/// Le talon ([BilletTalon] : QR et code de retrait, blocs d'un colis clos,
/// numéro de suivi) vient sous la carte, avec le même contenu qu'avant. Quand
/// il n'a rien à montrer ([BilletTalon.isShown] faux : voyageur, colis
/// accepté pas encore remis), la carte d'état est seule.
///
/// Le nom de la classe vient de l'ancien billet ; les fiches expéditeur et
/// voyageur et leurs tests la trouvent sous ce nom.
class ColisBillet extends StatelessWidget {
  final BidModel bid;
  final bool isSender;

  /// Transmis au talon : voir [BilletTalon.showQrInTalon].
  final bool showQrInTalon;

  const ColisBillet({
    super.key,
    required this.bid,
    required this.isSender,
    this.showQrInTalon = false,
  });

  @override
  Widget build(BuildContext context) {
    final talon = BilletTalon.isShown(
      bid,
      isSender: isSender,
      showQrInTalon: showQrInTalon,
    );

    return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusCard(bid: bid, isSender: isSender),
            if (talon) ...[
              const SizedBox(height: DonySpacing.md),
              BilletTalon(
                bid: bid,
                isSender: isSender,
                showQrInTalon: showQrInTalon,
              ),
            ],
          ],
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.04, curve: Curves.easeOutCubic);
  }
}

// ── Carte d'état ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final BidModel bid;
  final bool isSender;
  const _StatusCard({required this.bid, required this.isSender});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    // Achat en ligne : six étapes et tampon propres (À commander, Commandé,
    // Reçu, Reporté, Problème signalé), le reste comme un colis ordinaire.
    final step = bid.isShopping
        ? shoppingParcelStepFor(bid)
        : shipmentStepFor(bid.status);
    final stepLabel = shipmentStepLabel(l, bid, isSender: isSender);
    final stamp = shoppingStampFor(bid);
    // Achat commandé, vu par l'expéditeur : où est le colis, et quatre dates.
    final track = isSender ? shoppingTrackOf(bid) : null;
    if (track != null) {
      return DonyCard(
        key: const Key('colis-status-card'),
        child: ShoppingParcelTrackView(bid: bid, track: track),
      );
    }
    final departure = bid.departureCity ?? 'Paris'; // i18n-ignore: nom propre
    final arrival = bid.arrivalCity ?? 'Dakar'; // i18n-ignore: nom propre
    final cityStyle = DonyTypography.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: cs.onSurface,
    );

    return DonyCard(
      key: const Key('colis-status-card'),
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.base,
              DonySpacing.base,
              DonySpacing.base,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSender
                      ? l.parcelStatusLeadSender
                      : l.parcelStatusLeadTraveler,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                BilletStatusStamp(
                  status: bid.status,
                  isSender: isSender,
                  awaitingMyPayment: bid.isAwaitingSenderCardPayment,
                  label: stamp == null ? null : shoppingStampLabel(l, stamp),
                  color: stamp == null ? null : shoppingStampColor(cs, stamp),
                ),
                if (stepLabel.isNotEmpty) ...[
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    stepLabel,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
                if (step != null) ...[
                  const SizedBox(height: DonySpacing.base),
                  if (bid.isShopping)
                    ShoppingStepper(
                      currentStep: step,
                      labels: shoppingStepperLabels(l, bid, isSender: isSender),
                      showNext: stamp != ShoppingStamp.problem,
                    )
                  else
                    ShipmentStepper(currentStep: step),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
              vertical: DonySpacing.base,
            ),
            child: Divider(height: 1, color: cs.outline),
          ),
          Semantics(
            label: '$departure → $arrival',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: DonySpacing.sm,
                children: [
                  Text(
                    departure,
                    key: const Key('billet_departure_city'),
                    style: cityStyle,
                  ),
                  DonyIcon('plane', size: 18, color: cs.onSurfaceVariant),
                  Text(
                    arrival,
                    key: const Key('billet_arrival_city'),
                    style: cityStyle,
                  ),
                ],
              ),
            ),
          ),
          BilletDates(
            departureDate: bid.departureDate,
            departureTime: bid.departureTime,
            arrivalDate: bid.arrivalDate,
            arrivalTime: bid.arrivalTime,
          ),
        ],
      ),
    );
  }
}
