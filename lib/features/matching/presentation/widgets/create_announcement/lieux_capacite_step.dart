// Étape 1 du formulaire "Publier un trajet" : Lieux de remise + Capacité.
// Extrait de create_announcement_bottom_sheet.dart — refactor pur pour la partie
// lieux ; swap CapacitySelector → CapacityControl pour la partie capacité.
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ai_form_draft/presentation/widgets/ai_field_mark.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_event.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/presentation/widgets/address_selector_field.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/capacity_control.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trip_missing_fields.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Corps de l'étape 1 (Lieux de remise + Capacité disponible) du formulaire
/// de création d'annonce.
///
/// Les adresses sélectionnées sont remontées via [onPickupSaved],
/// [onPickupChanged], [onDeliverySaved] et [onDeliveryChanged].
/// Le state parent ([_CreateAnnouncementContentState]) reste propriétaire des
/// variables [_pickupAddress] et [_deliveryAddress] (nécessaires pour [_submit]).
///
/// La partie capacité utilise [CapacityControl] (autonome : lit/écrit
/// [AnnouncementFormBloc] lui-même sans paramètres).
class LieuxCapaciteStep extends StatelessWidget {
  final AddressData? initialPickupAddress;
  final AddressData? initialDeliveryAddress;

  /// Appelé lorsque le formulaire est sauvegardé (Form.save()).
  final void Function(AddressData? addr) onPickupSaved;
  final void Function(AddressData? addr) onDeliverySaved;

  /// Appelé à chaque changement (saisie confirmée dans le champ adresse).
  /// La remontée vers [AnnouncementFormBloc] est effectuée ici dans le step.
  final void Function(AddressData? addr) onPickupChanged;
  final void Function(AddressData? addr) onDeliveryChanged;

  /// Capacité verrouillée (kg) : fixée par la demande dans le flux trajet dédié.
  /// Si non-null, la capacité interactive ([CapacityControl]) est remplacée par
  /// un affichage en lecture seule. Les adresses restent éditables.
  final double? lockedCapacityKg;

  /// Messages des adresses obligatoires non renseignées.
  ///
  /// Nuls par défaut : le parent ne les publie qu'après une première
  /// interaction avec l'étape.
  final String? pickupAddressError;
  final String? deliveryAddressError;

  /// Ancres de défilement des deux adresses (pastilles des champs manquants).
  final GlobalKey? pickupKey;
  final GlobalKey? deliveryKey;

  /// Astérisque sur « Lieux de remise » et « Capacité disponible » : blocs
  /// obligatoires de la publication d'un trajet.
  final bool requiredLabels;

  /// Trajet de société : ses magasins, en tête des deux feuilles d'adresse
  /// (« Mes magasins »). Vide pour tout autre compte : feuilles d'avant.
  final List<StoreModel> stores;

  /// Le serveur a refusé de changer ce côté (un colis y est déjà passé) :
  /// la carte ne s'ouvre plus et un message dit pourquoi.
  final bool departureStoreLocked;
  final bool arrivalStoreLocked;

  /// Un magasin vient d'être choisi pour la remise / la livraison (mesure).
  final VoidCallback? onPickupStoreChosen;
  final VoidCallback? onDeliveryStoreChosen;

  /// « Voyageur du trajet (facultatif) », entre les lieux et la capacité
  /// (maquette 6). `null` hors société.
  final Widget? carrierField;

  const LieuxCapaciteStep({
    super.key,
    this.initialPickupAddress,
    this.initialDeliveryAddress,
    required this.onPickupSaved,
    required this.onDeliverySaved,
    required this.onPickupChanged,
    required this.onDeliveryChanged,
    this.lockedCapacityKg,
    this.pickupAddressError,
    this.deliveryAddressError,
    this.pickupKey,
    this.deliveryKey,
    this.requiredLabels = false,
    this.stores = const [],
    this.departureStoreLocked = false,
    this.arrivalStoreLocked = false,
    this.onPickupStoreChosen,
    this.onDeliveryStoreChosen,
    this.carrierField,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── LIEUX DE REMISE ─────────────────────────────────────────────────
        CaSectionLabel(
          label: l.tripPublishHandoverLocationsLabel,
          iconAsset: 'arrow-left-right',
          isRequired: requiredLabels,
        ),
        const SizedBox(height: DonySpacing.xs),
        Text(
          l.tripPublishHandoverLocationsSubtitle,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        // Adresse vide signalée : contour et message couleur
        // d'avertissement (TripMissingFieldFrame).
        KeyedSubtree(
          key: pickupKey,
          child: TripMissingFieldFrame(
            marked: pickupAddressError != null,
            messages: [?pickupAddressError],
            messageKey: const Key('pickup-address-error'),
            child: AddressSelectorField(
              type: AddressSelectorType.remise,
              value: initialPickupAddress,
              stores: stores,
              locked: departureStoreLocked,
              lockedMessage: l.tripStoreLockedDeparture,
              onChanged: (addr) {
                if (addr is StoreAddressData) onPickupStoreChosen?.call();
                onPickupChanged(addr);
                onPickupSaved(addr);
                if (context.mounted) {
                  context.read<AnnouncementFormBloc>().add(
                    PickupAddressChanged(addr),
                  );
                }
              },
            ).animate().fadeIn(delay: 80.ms),
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        KeyedSubtree(
          key: deliveryKey,
          child: TripMissingFieldFrame(
            marked: deliveryAddressError != null,
            messages: [?deliveryAddressError],
            messageKey: const Key('delivery-address-error'),
            child: AddressSelectorField(
              type: AddressSelectorType.livraison,
              value: initialDeliveryAddress,
              stores: stores,
              locked: arrivalStoreLocked,
              lockedMessage: l.tripStoreLockedArrival,
              onChanged: (addr) {
                if (addr is StoreAddressData) onDeliveryStoreChosen?.call();
                onDeliveryChanged(addr);
                onDeliverySaved(addr);
                if (context.mounted) {
                  context.read<AnnouncementFormBloc>().add(
                    DeliveryAddressChanged(addr),
                  );
                }
              },
            ).animate().fadeIn(delay: 90.ms),
          ),
        ),
        const SizedBox(height: DonySpacing.xxl),

        // ── VOYAGEUR DU TRAJET (société) ────────────────────────────────────
        ?carrierField,

        // ── CAPACITÉ DISPONIBLE ─────────────────────────────────────────────
        AiFieldMark(
          fields: const ['availableKg', 'capacityUnit'],
          child: CaSectionLabel(
            label: l.tripPublishCapacityAvailableLabel,
            iconAsset: 'luggage',
            isRequired: requiredLabels,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        // Trajet dédié : capacité fixée par la demande → affichage verrouillé.
        lockedCapacityKg != null
            ? _LockedCapacityDisplay(kg: lockedCapacityKg!)
            : const CapacityControl(),
        const SizedBox(height: DonySpacing.xxl),
      ],
    );
  }
}

/// Affichage en lecture seule de la capacité quand elle est imposée par la
/// demande (flux trajet dédié). Remplace [CapacityControl].
class _LockedCapacityDisplay extends StatelessWidget {
  const _LockedCapacityDisplay({required this.kg});
  final double kg;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Container(
      key: const Key('locked-capacity-display'),
      width: double.infinity,
      padding: const EdgeInsets.all(DonySpacing.lg),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(color: cs.outline),
      ),
      child: Row(
        children: [
          DonyIcon('luggage', color: cs.onSurfaceVariant),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${kg.toStringAsFixed(0)} kg',
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  l.tripPublishLockedCapacityNote,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          DonyIcon('lock', size: 16, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
