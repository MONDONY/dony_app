import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_photo_picker.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille « J'ai livré » de la fiche du colis (voyageur) : destinataire,
/// lieu, photo facultative ; « Oui, je l'ai livré » dans le pied collant.
abstract final class DeliveredDeclarationSheet {
  static Future<void> show(BuildContext context, BidModel bid) {
    final l = context.l10n;
    final cubit = context.read<ParcelDeclarationCubit>();
    return DonyBottomSheet.show<void>(
      context,
      title: l.parcelDeclarationDeliveredTitle,
      analyticsName: 'declaration/delivered',
      wrapper: (child) => BlocProvider<ParcelDeclarationCubit>.value(
        value: cubit,
        child: child,
      ),
      stickyBottom: BlocBuilder<ParcelDeclarationCubit, ParcelDeclarationState>(
        builder: (context, state) => DonyButton(
          label: l.pendingAskDeliveryYes,
          isLoading: state.submitting,
          onPressed: () => cubit.declareDelivered(bid.id),
        ),
      ),
      child: DeliveredSheetBody(bid: bid),
    );
  }
}

/// Corps de la feuille « J'ai livré » (sans bouton : il est dans le pied).
class DeliveredSheetBody extends StatelessWidget {
  const DeliveredSheetBody({super.key, required this.bid});

  final BidModel bid;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cubit = context.read<ParcelDeclarationCubit>();
    final recipient = bid.recipientDeclined ? null : bid.recipientName;
    final place = bid.deliveryAddress?.label;
    return BlocConsumer<ParcelDeclarationCubit, ParcelDeclarationState>(
      listenWhen: (a, b) => a.status != b.status,
      // Livraison déclarée : la feuille se ferme, la carte affiche le message.
      // Livraison déjà tranchée par l'équipe (409 `delivery-dispute-decided`) :
      // aucune déclaration possible, la feuille se ferme aussi et la carte
      // montre le message, avec le support.
      listener: (context, state) {
        final decided =
            state.status == ParcelDeclarationStatus.failure &&
            state.error?.code == kDeliveryDisputeDecidedCode;
        if (state.status == ParcelDeclarationStatus.success || decided) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final photoFailed =
            state.status == ParcelDeclarationStatus.failure &&
            state.error?.code == kDeliveryPhotoFailedCode &&
            state.photoPath != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.parcelDeclarationDeliveredBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (recipient != null && recipient.isNotEmpty) ...[
              const SizedBox(height: DonySpacing.base),
              CounterpartLine(
                name: recipient,
                title: l.pendingDeliveryFor(recipient),
                subtitle: place,
              ),
            ] else if (place != null && place.isNotEmpty) ...[
              const SizedBox(height: DonySpacing.base),
              Text(place, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: DonySpacing.base),
            ParcelPhotoPicker(
              title: l.pendingDeliveryPhotoTitle,
              help: l.pendingDeliveryPhotoHelp,
              photoPath: state.photoPath,
              busy: state.submitting,
              onTake: cubit.takeDeliveryPhoto,
              onRemove: cubit.removeDeliveryPhoto,
            ),
            if (photoFailed)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const ValueKey('sheet-send-without-photo'),
                  onPressed: () {
                    cubit.removeDeliveryPhoto();
                    cubit.declareDelivered(bid.id);
                  },
                  child: Text(
                    l.pendingSendWithoutPhoto,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
