import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_place_card.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/address_location_row.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Statuts pour lesquels le colis a déjà été remis au voyageur.
const kParcelHandedOverStatuses = <String>{
  'HANDED_OVER',
  'IN_TRANSIT',
  // ARRIVED implique HANDED_OVER (le scan Transit est facultatif) : le colis a
  // forcément été remis.
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};

/// Statuts où le destinataire a déjà récupéré le colis.
const _kDeliveredStatuses = <String>{'COMPLETED', 'DELIVERED'};

/// Statuts d'une demande encore dans la course : la carte Lieux n'a plus de
/// sens pour une demande refusée, annulée ou expirée.
const _kVisibleStatuses = <String>{
  'PENDING',
  'AWAITING_PAYMENT',
  'PAYMENT_ESCROWED',
  'ACCEPTED',
  ...kParcelHandedOverStatuses,
};

/// Contenu « Lieux » de la fiche colis (vue expéditeur), sur le modèle de celui
/// du détail d'un trajet : une mini-carte puis les deux adresses, « Remise du
/// colis » et « Récupération », chacune ouvrable dans l'app de carte native.
/// Sans cadre ni titre : il se pose dans les sheets des tuiles Suivi et Lieux,
/// qui portent le titre et arrondissent la mini-carte.
///
/// La mini-carte ne montre que l'étape du moment : le lieu de remise tant que
/// le colis n'est pas chez le voyageur, puis le lieu où le destinataire le
/// récupère.
///
/// Quand le trajet d'une société a un magasin de départ ou d'arrivée, la
/// carte de ce magasin ([StorePlaceCard] : nom, horaires, ouvert ou fermé,
/// Itinéraire, et Appeler si le serveur a donné le téléphone) prend la place
/// de la ligne d'adresse du même côté : l'adresse libre n'est pas écrite deux
/// fois. Sans magasin (ancien back, drapeau éteint), rien ne change.
class ParcelLocationsCard extends StatelessWidget {
  const ParcelLocationsCard({super.key, required this.bid});

  final BidModel bid;

  static bool shouldShow(BidModel bid) =>
      _kVisibleStatuses.contains(bid.status) &&
      (bid.handoverAddress != null ||
          bid.deliveryAddress != null ||
          hasStore(bid));

  /// Le trajet a un magasin de départ ou d'arrivée à montrer.
  static bool hasStore(BidModel bid) =>
      bid.departureStore != null || bid.arrivalStore != null;

  /// Le ou les noms des magasins du trajet (« Épicerie Awa · Boutique
  /// Bamako »), `null` sans magasin : sous-titre de la tuile Lieux.
  static String? storeNames(BidModel bid) {
    final names = [
      for (final store in [bid.departureStore, bid.arrivalStore])
        if (store != null && store.name.trim().isNotEmpty) store.name.trim(),
    ];
    return names.isEmpty ? null : names.join(' · ');
  }

  /// Le point d'un magasin pour la mini-carte, quand le serveur n'a donné
  /// aucune adresse libre de ce côté. Sans coordonnées lisibles (0, 0), rien.
  static AddressData? _pointOf(StoreModel? store) =>
      store == null || (store.lat == 0 && store.lng == 0)
      ? null
      : AddressData(label: store.addressLabel, lat: store.lat, lng: store.lng);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final departureStore = bid.departureStore;
    final arrivalStore = bid.arrivalStore;
    final handover = bid.handoverAddress ?? _pointOf(departureStore);
    final delivery = bid.deliveryAddress ?? _pointOf(arrivalStore);
    final hasHandover = handover != null || departureStore != null;
    final hasDelivery = delivery != null || arrivalStore != null;
    final handedOver = kParcelHandedOverStatuses.contains(bid.status);
    final delivered = _kDeliveredStatuses.contains(bid.status);

    // Étape montrée sur la carte ; à défaut d'adresse pour l'étape du moment,
    // on montre l'autre plutôt que rien.
    final showDelivery = delivery != null && (handedOver || handover == null);
    final mapped = showDelivery ? delivery : handover;

    final currentPill = AddressStepPill(
      label: l.parcelLocationsCurrentStep,
      background: showDelivery ? cs.secondary : cs.primary,
      // Les deux aplats sont clairs en thème sombre : onPrimary (blanc en
      // clair, noir en sombre) reste lisible sur les deux.
      foreground: cs.onPrimary,
    );

    final handoverPill = handedOver
        ? AddressStepPill(
            label: l.parcelLocationsHandedOver,
            background: cs.success.withValues(alpha: 0.12),
            foreground: cs.success,
          )
        : currentPill;
    final deliveryPill = delivered
        ? AddressStepPill(
            label: l.parcelLocationsDelivered,
            background: cs.success.withValues(alpha: 0.12),
            foreground: cs.success,
          )
        : showDelivery
        ? currentPill
        : AddressStepPill(
            label: l.parcelLocationsOnArrival,
            background: cs.surfaceContainerHighest,
            foreground: cs.onSurfaceVariant,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mapped != null)
          AddressPointMiniMap(
            address: mapped,
            markerHue: showDelivery
                ? BitmapDescriptor.hueOrange
                : BitmapDescriptor.hueAzure,
          ),
        if (departureStore != null)
          StorePlaceCard(
            key: const Key('parcel-location-handover'),
            store: departureStore,
            title: l.listingPickupParcelTitle,
            dimmed: handedOver,
            pill: handoverPill,
          )
        else if (handover != null)
          AddressLocationRow(
            key: const Key('parcel-location-handover'),
            iconAsset: handedOver ? 'check' : 'upload',
            iconColor: handedOver ? cs.success : cs.primary,
            iconBackground: handedOver
                ? cs.success.withValues(alpha: 0.12)
                : cs.primaryContainer,
            title: l.listingPickupParcelTitle,
            address: handover,
            dimmed: handedOver,
            pill: handoverPill,
          ),
        if (hasHandover && hasDelivery)
          Divider(height: 1, color: cs.surfaceContainerHighest),
        if (arrivalStore != null)
          StorePlaceCard(
            key: const Key('parcel-location-delivery'),
            store: arrivalStore,
            title: l.listingDeliveryPickupTitle,
            dimmed: !showDelivery,
            pill: deliveryPill,
          )
        else if (delivery != null)
          AddressLocationRow(
            key: const Key('parcel-location-delivery'),
            iconAsset: 'download',
            iconColor: cs.secondary,
            iconBackground: cs.secondaryContainer,
            title: l.listingDeliveryPickupTitle,
            address: delivery,
            dimmed: !showDelivery,
            pill: deliveryPill,
          ),
      ],
    );
  }
}
