import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// État du colis écrit en grand en tête de la fiche du colis (« En route »,
/// « Livré », « Confirmé »), dans la couleur de l'état. Ancien tampon incliné
/// du billet, d'où son nom : le billet a laissé place à une carte d'état
/// (nouveau style, lot 2b), le libellé par statut et par rôle est le même.
class BilletStatusStamp extends StatelessWidget {
  final String status;

  /// Rôle du lecteur — déjà porté par `ColisBillet`, simplement transmis
  /// ici. Seul AWAITING_PAYMENT en dépend : côté expéditeur c'est lui qui
  /// doit payer (« À payer ») ; côté voyageur, rien à faire, juste attendre
  /// (« Paiement en attente ») — afficher « À payer » au voyageur n'a pas de
  /// sens (régression staging).
  final bool isSender;

  /// Colis carte pas encore payé ([BidModel.isAwaitingSenderCardPayment]) :
  /// côté expéditeur, PENDING s'affiche « À payer » et non « En attente ».
  final bool awaitingMyPayment;

  /// Libellé et couleur imposés (état d'un achat en ligne : « À commander »,
  /// « Commandé », « Reporté »…). Nuls : ceux du statut du colis.
  final String? label;
  final Color? color;

  const BilletStatusStamp({
    super.key,
    required this.status,
    required this.isSender,
    this.awaitingMyPayment = false,
    this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    final (Color color, String label) = switch (status) {
      'AWAITING_PAYMENT' => (
        cs.warning,
        isSender
            ? l.ticketStatusAwaitingPaymentSenderLabel
            : l.ticketStatusAwaitingPaymentTravelerLabel,
      ),
      // Côté voyageur, c'est à lui d'agir : « En attente » laissait croire
      // qu'on attendait quelqu'un d'autre (FLUTTER-4T).
      'PENDING' when isSender && awaitingMyPayment => (
        cs.warning,
        l.ticketStatusAwaitingPaymentSenderLabel,
      ),
      'PENDING' || 'PAYMENT_ESCROWED' => (
        cs.warning,
        isSender
            ? l.ticketStatusPendingLabel
            : l.ticketStatusPendingTravelerLabel,
      ),
      'ACCEPTED' => (cs.success, l.ticketStatusAcceptedLabel),
      'HANDED_OVER' => (cs.primary, l.ticketStatusHandedOverLabel),
      'IN_TRANSIT' => (cs.primary, l.ticketStatusInTransitLabel),
      'ARRIVED' => (cs.primary, l.ticketStatusArrivedLabel),
      'COMPLETED' || 'DELIVERED' => (cs.success, l.ticketStatusDeliveredLabel),
      'REJECTED' => (cs.error, l.ticketStatusRejectedLabel),
      'CANCELLED' => (cs.onSurfaceVariant, l.ticketStatusCancelledLabel),
      // Statuts terminaux back-end (BidStatus) — libellés alignés sur
      // bid_list_screen / shipment_status_filter_sheet.
      'NO_SHOW' => (cs.warning, l.ticketStatusNoShowLabel),
      'PARCEL_REFUSED' => (cs.error, l.ticketStatusParcelRefusedLabel),
      'EXPIRED' => (cs.onSurfaceVariant, l.ticketStatusExpiredLabel),
      _ => (cs.onSurfaceVariant, status),
    };

    return Text(
      this.label ?? label,
      style: DonyTypography.tabTitle.copyWith(color: this.color ?? color),
    );
  }
}
