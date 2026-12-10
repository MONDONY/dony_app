import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_share_sheet.dart';
import 'package:dony/features/external_parcels/presentation/widgets/trip_external_parcels_scope.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille de détail d'un colis hors Yadony pour le voyageur (analytics
/// `external-parcel/owner-detail`), ouverte en touchant la carte du colis
/// dans la feuille « Colis » du trajet ou la liste « Colis ».
///
/// Contenu : photo, nature et poids, numéro, statut, expéditeur et
/// destinataire (nom et téléphone). Pied collant, boutons empilés en pleine
/// largeur, selon les règles du back :
/// - « J'ai livré » et « Prévenir » : colis arrivé (comme sur la carte) ;
/// - « Rendu à l'expéditeur » ([canReturnExternalParcel]) : colis enregistré,
///   remis au voyageur ou arrivé ;
/// - « Annuler le colis » ([canCancelExternalParcel]) : colis enregistré ou
///   remis, et trajet pas encore parti ([tripStatus] ACTIVE ou FULL ; `null`,
///   statut inconnu : pas proposé). Le back rend les kilos.
///
/// Le rendu et l'annulation demandent une confirmation (`DonyDialog`
/// destructif). Les gestes passent par [TripExternalParcelsCubit.act], le même
/// que les cartes (mesure `external_parcel_action`, 409 : liste relue et
/// message « déjà mis à jour »). Un geste accepté referme la feuille puis
/// appelle [onChanged] : le trajet est relu (les kilos changent).
///
/// [cubit] est fourni à la feuille ; la feuille suit la liste de ce cubit (le
/// colis d'ouverture, [parcel], sert tant qu'il n'y est pas). Rend quand elle
/// est refermée.
Future<void> openExternalParcelOwnerDetail(
  BuildContext context, {
  required ExternalParcel parcel,
  required TripExternalParcelsCubit cubit,
  required String? tripStatus,
  VoidCallback? onChanged,
}) {
  return DonyBottomSheet.show<void>(
    context,
    title: context.l10n.externalParcelOwnerDetailTitle,
    analyticsName: 'external-parcel/owner-detail',
    wrapper: (content) => BlocProvider<TripExternalParcelsCubit>.value(
      value: cubit,
      child: content,
    ),
    child: _OwnerDetailContent(parcel: parcel, tripStatus: tripStatus),
    footer: _OwnerDetailFooter(
      parcel: parcel,
      tripStatus: tripStatus,
      onChanged: onChanged,
    ),
  );
}

/// Colis [initial] tel que la liste du cubit le connaît à présent, sinon
/// [initial].
ExternalParcel _current(
  TripExternalParcelsState state,
  ExternalParcel initial,
) {
  for (final p in state.parcels) {
    if (p.id == initial.id) return p;
  }
  return initial;
}

class _OwnerDetailContent extends StatelessWidget {
  const _OwnerDetailContent({required this.parcel, required this.tripStatus});

  final ExternalParcel parcel;
  final String? tripStatus;

  @override
  Widget build(BuildContext context) {
    // Le Builder présente l'erreur d'un geste (409 : « déjà mis à jour »).
    return TripExternalParcelsBuilder(
      builder: (context, state, _) {
        final current = _current(state, parcel);
        final l = context.l10n;
        final tt = Theme.of(context).textTheme;
        final cs = Theme.of(context).colorScheme;
        final step = externalParcelStepLabel(l, current.status);
        final cancelBlockedByDeparture =
            (current.status == ExternalParcelStatus.atDepartureStore ||
                current.status == ExternalParcelStatus.withTraveler) &&
            tripStatus != null &&
            !externalTripNotDeparted(tripStatus);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (current.photoUrl != null) ...[
              _Photo(url: current.photoUrl!),
              const SizedBox(height: DonySpacing.base),
            ],
            Text(
              l.externalParcelTitle(
                externalParcelCategoryName(l, current.contentCategory),
                formatWeightValue(l.localeName, current.weightKg),
              ),
              key: const Key('external-parcel-owner-title'),
              style: tt.titleMedium?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: DonySpacing.xxs),
            Text(
              l.externalParcelNumber(current.trackingNumber),
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.sm),
            Wrap(
              spacing: DonySpacing.sm,
              runSpacing: DonySpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const ExternalBadge(),
                if (step != null)
                  ExternalParcelStepChip(
                    label: step,
                    color: externalParcelStepColor(cs, current.status),
                  ),
              ],
            ),
            const SizedBox(height: DonySpacing.lg),
            _Party(
              keyPrefix: 'external-parcel-owner-sender',
              title: l.externalParcelFormSenderSection,
              name: current.senderName,
              phone: current.senderPhone,
            ),
            const SizedBox(height: DonySpacing.base),
            _Party(
              keyPrefix: 'external-parcel-owner-recipient',
              title: l.externalParcelFormRecipientSection,
              name: current.recipientName,
              phone: current.recipientPhone,
            ),
            if (cancelBlockedByDeparture) ...[
              const SizedBox(height: DonySpacing.lg),
              Text(
                l.externalParcelCancelUnavailable,
                key: const Key('external-parcel-owner-cancel-unavailable'),
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Une partie du colis : titre de section, nom, téléphone.
class _Party extends StatelessWidget {
  const _Party({
    required this.keyPrefix,
    required this.title,
    required this.name,
    required this.phone,
  });

  final String keyPrefix;
  final String title;
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: tt.labelMedium?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: DonySpacing.xxs),
        Text(
          name,
          key: Key('$keyPrefix-name'),
          style: tt.bodyLarge?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (phone.isNotEmpty)
          Text(
            phone,
            key: Key('$keyPrefix-phone'),
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(child: DonyIcon('inbox', size: 28, color: cs.outline)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(DonyRadius.card),
      child: SizedBox(
        height: 180,
        child: CachedNetworkImage(
          imageUrl: url,
          cacheKey: DonyImage.stableCacheKey(url),
          fit: BoxFit.cover,
          placeholder: (_, _) => ColoredBox(color: cs.surfaceContainerHighest),
          errorWidget: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}

/// Pied collant : les gestes permis sur le colis, empilés en pleine largeur,
/// le principal en haut. Sans geste (colis clos), seule la marge de la zone
/// sûre reste.
class _OwnerDetailFooter extends StatelessWidget {
  const _OwnerDetailFooter({
    required this.parcel,
    required this.tripStatus,
    required this.onChanged,
  });

  final ExternalParcel parcel;
  final String? tripStatus;
  final VoidCallback? onChanged;

  /// Referme la feuille si elle est au premier plan (une confirmation ou une
  /// erreur ouverte par-dessus n'est jamais refermée à sa place).
  static bool _closeIfOnTop(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return false;
    Navigator.of(context).pop();
    return true;
  }

  Future<void> _perform(
    BuildContext context,
    TripExternalParcelsCubit cubit,
    ExternalParcel current,
    ExternalParcelAction action,
  ) async {
    final l = context.l10n;
    if (action == ExternalParcelAction.returnToSender ||
        action == ExternalParcelAction.cancel) {
      final isReturn = action == ExternalParcelAction.returnToSender;
      final confirmed = await DonyDialog.show(
        context,
        title: isReturn
            ? l.externalParcelReturnConfirmTitle
            : l.externalParcelCancelConfirmTitle,
        message: isReturn
            ? l.externalParcelReturnConfirmBody
            : l.externalParcelCancelConfirmBody,
        confirmLabel: isReturn
            ? l.externalParcelReturnConfirmYes
            : l.externalParcelCancelConfirmYes,
        cancelLabel: l.commonBack,
        variant: DonyDialogVariant.destructive,
        iconAsset: isReturn ? 'package' : 'circle-alert',
      );
      if (confirmed != true || !context.mounted) return;
    }
    final done = await cubit.act(current.id, action);
    if (!done) return;
    // Le colis a changé de statut (et les kilos du trajet avec lui) : la
    // feuille se ferme, la carte de la liste montre le nouveau statut.
    final changed = onChanged;
    if (context.mounted) _closeIfOnTop(context);
    changed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TripExternalParcelsCubit, TripExternalParcelsState>(
      builder: (context, state) {
        final cubit = context.read<TripExternalParcelsCubit>();
        final current = _current(state, parcel);
        final l = context.l10n;
        final busy = state.busyId == current.id;
        final arrived = current.status == ExternalParcelStatus.arrived;
        final canReturn = canReturnExternalParcel(current.status);
        final canCancel = canCancelExternalParcel(
          current.status,
          tripStatus: tripStatus,
        );
        final buttons = <Widget>[
          if (arrived)
            DonyButton(
              key: const Key('external-parcel-owner-deliver'),
              label: l.externalParcelDelivered,
              variant: DonyButtonVariant.success,
              isLoading: busy,
              onPressed: busy
                  ? null
                  : () => unawaited(
                      _perform(
                        context,
                        cubit,
                        current,
                        ExternalParcelAction.deliver,
                      ),
                    ),
            ),
          if (arrived)
            DonyButton(
              key: const Key('external-parcel-owner-notify'),
              label: l.externalParcelNotify,
              variant: DonyButtonVariant.secondary,
              onPressed: busy
                  ? null
                  : () => unawaited(
                      openExternalParcelShare(context, current, arrival: true),
                    ),
            ),
          if (canReturn)
            DonyButton(
              key: const Key('external-parcel-owner-return'),
              label: l.externalParcelReturnAction,
              variant: DonyButtonVariant.secondary,
              onPressed: busy
                  ? null
                  : () => unawaited(
                      _perform(
                        context,
                        cubit,
                        current,
                        ExternalParcelAction.returnToSender,
                      ),
                    ),
            ),
          if (canCancel)
            DonyButton(
              key: const Key('external-parcel-owner-cancel'),
              label: l.externalParcelCancelAction,
              variant: DonyButtonVariant.destructiveGhost,
              onPressed: busy
                  ? null
                  : () => unawaited(
                      _perform(
                        context,
                        cubit,
                        current,
                        ExternalParcelAction.cancel,
                      ),
                    ),
            ),
        ];
        return DonyBottomSheetFooter(
          child: buttons.isEmpty
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, b) in buttons.indexed) ...[
                      if (i > 0) const SizedBox(height: DonySpacing.sm),
                      b,
                    ],
                  ],
                ),
        );
      },
    );
  }
}
