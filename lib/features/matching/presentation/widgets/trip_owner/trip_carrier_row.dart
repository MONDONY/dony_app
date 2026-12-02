import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_picker_sheet.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Statuts où le voyageur du trajet se change encore (le back refuse ensuite
/// avec `trip-already-started`).
const _carrierChangeableStatuses = {'DRAFT', 'ACTIVE', 'FULL'};

/// Le voyageur de [trip] peut-il encore changer depuis « Gérer mon trajet » ?
/// Trajet de société seulement ([AnnouncementModel.isCompanyTrip]), avant le
/// départ. Un colis déjà remis le fige aussi : le serveur le dit alors dans
/// la feuille (`carrier-locked-parcel-remitted`).
bool tripCarrierChangeable(AnnouncementModel trip) =>
    trip.isCompanyTrip && _carrierChangeableStatuses.contains(trip.status);

/// Ouvre « Voyageur du trajet » (maquette 30) pour [trip] depuis l'écran du
/// trajet : équipe lue, choix enregistré sur le serveur, puis l'écran relit
/// le trajet (`AnnouncementDetailRequested`) et confirme d'un message. Une
/// équipe illisible (réseau) ouvre la feuille sur son message et
/// « Réessayer », jamais sur « Ajoutez d'abord un voyageur ».
Future<void> openTripCarrierSheet(
  BuildContext context,
  AnnouncementModel trip,
) async {
  if (!getIt.isRegistered<CarrierPickerCubit>()) return;
  final cubit = getIt<CarrierPickerCubit>(
    param1: CarrierPickerArgs(announcementId: trip.id, carrier: trip.carrier),
  );
  try {
    await cubit.load(isCompany: true);
    if (!context.mounted) return;
    final saved = await CarrierPickerSheet.show(context, cubit);
    if (saved != true || !context.mounted) return;
    if (cubit.state.selectedId == trip.carrier?.id) return;
    DonySnackbar.show(
      context,
      message: context.l10n.tripCarrierSaved,
      type: DonySnackbarType.success,
    );
    maybeRead<AnnouncementBloc>(
      context,
    )?.add(AnnouncementDetailRequested(trip.id));
  } finally {
    await cubit.close();
  }
}

/// Ligne « Voyageur du trajet » de « Gérer mon trajet » (maquette 30) :
/// initiales et nom du voyageur, « À choisir », ou « Vous transportez les
/// colis » quand la société transporte elle-même. Rien pour un trajet
/// ordinaire ou un serveur qui ne sert pas l'état du porteur. Sans [onTap]
/// (trajet parti), la ligne se lit seulement.
class TripCarrierRow extends StatelessWidget {
  const TripCarrierRow({super.key, required this.trip, this.onTap});

  final AnnouncementModel trip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (!trip.isCompanyTrip) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final carrier = trip.carrier;
    final value = carrier != null && carrier.displayName.isNotEmpty
        ? carrier.displayName
        : trip.carrierState == 'COMPANY_FALLBACK'
        ? l.tripCarrierSelf
        : l.tripCarrierPending;
    return DonyCard(
      key: const Key('trip-carrier-row'),
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Row(
        children: [
          if (carrier != null)
            CarrierAvatar(initials: carrier.initials)
          else
            DonyIconContainer(
              iconAsset: 'users',
              backgroundColor: cs.primaryContainer,
              iconColor: cs.primary,
              borderRadius: DonyRadius.md,
            ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tripCarrierTitle,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleLarge?.copyWith(color: cs.onSurface),
                ),
              ],
            ),
          ),
          if (onTap != null)
            DonyIcon('chevron-right', color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
