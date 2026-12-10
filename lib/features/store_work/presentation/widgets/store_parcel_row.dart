import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Un colis de « Colis du magasin » (maquette 31) : numéro et pastille
/// d'état, puis « contenu · poids · de {expéditeur} », puis le départ (côté
/// départ) ou « Pour {destinataire} » (côté arrivée).
///
/// Vie privée : jamais de téléphone ni de nom complet (le modèle ne les lit
/// pas) ; le destinataire n'apparaît que côté arrivée
/// ([StoreParcelModel.visibleRecipientName]).
class StoreParcelRow extends StatelessWidget {
  const StoreParcelRow({super.key, required this.parcel, this.onTap});

  final StoreParcelModel parcel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final muted = tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant);

    final details = [
      ?parcel.content,
      if (parcel.weightKg != null)
        l.storeParcelWeight(_weight(parcel.weightKg!, l.localeName)),
      if (parcel.senderShortName != null)
        l.storeParcelFrom(parcel.senderShortName!),
    ].join(' · ');

    final recipient = parcel.visibleRecipientName;
    final date = parcel.departureDate;
    final route = parcel.routeLabel;
    final String? third;
    if (recipient != null) {
      third = l.storeParcelFor(recipient);
    } else if (date != null) {
      final day = DateFormat.MMMMEEEEd(l.localeName).format(date);
      third = route == null
          ? l.storeParcelDepartureNoRoute(day)
          : l.storeParcelDeparture(day, route);
    } else {
      third = route;
    }

    return DonyCard(
      key: Key('store-parcel-${parcel.bidId}'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  parcel.trackingNumber,
                  style: tt.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ?_statusPill(context, parcel),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.xs),
            Text(details, style: muted),
          ],
          if (third != null) ...[
            const SizedBox(height: DonySpacing.xxs),
            Text(third, style: muted),
          ],
        ],
      ),
    );
  }

  static String _weight(double kg, String locale) =>
      NumberFormat('#,##0.#', locale).format(kg);

  /// Pastille d'état ; aucune pour un statut inconnu (back plus récent).
  /// Côté départ, un colis remis au magasin se lit « Reçu, à remettre »
  /// (au voyageur), distinct d'« Attendu » (pas encore déposé).
  static Widget? _statusPill(BuildContext context, StoreParcelModel parcel) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (parcel.status) {
      _ when parcel.isToHandOver => (
        l.storeParcelStatusToHandOver,
        cs.successLight,
        cs.success,
      ),
      'ACCEPTED' => (l.storeParcelStatusExpected, cs.warningLight, cs.warning),
      'HANDED_OVER' || 'IN_TRANSIT' => (
        l.storeParcelStatusOnTheWay,
        cs.primaryContainer,
        cs.primary,
      ),
      'ARRIVED' => (l.storeParcelStatusArrived, cs.successLight, cs.success),
      _ => (null, null, null),
    };
    if (label == null) return null;
    return Container(
      margin: const EdgeInsets.only(left: DonySpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm + 2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
