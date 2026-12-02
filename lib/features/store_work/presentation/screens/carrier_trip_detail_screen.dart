import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/bloc/carrier_trip_detail_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/presentation/widgets/carrier_trip_widgets.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validate_content.dart';
import 'package:dony/features/tracking/presentation/widgets/suivi_validation_toast.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Mon trajet » (maquette 32) : un trajet confié au voyageur d'équipe.
///
/// Le trajet, ses colis (numéro, contenu, poids, quartier, statut), où les
/// prendre et où les déposer. Ni nom, ni téléphone, ni montant. En bas, les
/// deux gestes facultatifs : « J'ai pris les colis » (magasin de départ,
/// colis reçus) et « Je suis arrivé » (magasin d'arrivée SEULEMENT, colis en
/// route), empilés, le premier en principal. Chaque geste laisse 10 s pour
/// « Annuler », puis part, ou attend le réseau.
class CarrierTripDetailScreen extends StatelessWidget {
  const CarrierTripDetailScreen({super.key});

  void _onOutcome(BuildContext context, SuiviValidationOutcome outcome) {
    context.read<CarrierTripDetailCubit>().onOutcome(outcome);
    final l = context.l10n;
    switch (outcome) {
      case SuiviValidationSent():
        DonySnackbar.show(
          context,
          message: l.carrierTripActionSaved,
          type: DonySnackbarType.success,
        );
      case SuiviValidationQueued():
        // La note durable « Pas de réseau… » apparaît en haut : pas
        // de message passager du même texte.
        break;
      case SuiviValidationAlreadyQueued():
        DonySnackbar.show(context, message: l.suiviBatchAlreadyQueued);
      case SuiviValidationFailed(:final error):
        DonySnackbar.show(
          context,
          title: l.carrierTripActionFailed,
          message: ErrorPresenter.resolve(error, l10n: l).message,
          type: DonySnackbarType.error,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocListener<SuiviValidationCubit, SuiviValidationState>(
      listenWhen: (a, b) => a.outcomeId != b.outcomeId && b.outcome != null,
      listener: (context, state) => _onOutcome(context, state.outcome!),
      child: BlocBuilder<CarrierTripDetailCubit, CarrierTripDetailState>(
        builder: (context, state) => DonyPageScaffold(
          title: l.carrierTripDetailTitle,
          scrollable: false,
          padding: EdgeInsets.zero,
          stickyBottom: state.status == CarrierTripDetailStatus.loaded
              ? _Actions(state: state)
              : null,
          body: _Body(state: state),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final CarrierTripDetailState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<CarrierTripDetailCubit>();
    final detail = state.detail;
    switch (state.status) {
      case CarrierTripDetailStatus.loading:
        return const DonyEmptyState(
          type: DonyEmptyStateType.loading,
          title: '',
        );
      case CarrierTripDetailStatus.notFound:
        return SingleChildScrollView(
          child: DonyEmptyState(
            mascotte: DonyMascotteType.assis,
            title: l.carrierTripNotFoundTitle,
            description: l.carrierTripNotFoundBody,
          ),
        );
      case CarrierTripDetailStatus.detailsPending:
        final trip = cubit.trip;
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.base,
            DonySpacing.lg,
            DonySpacing.xxl,
          ),
          children: [
            if (trip != null) DonyCard(child: CarrierTripHeading(trip: trip)),
            const SizedBox(height: DonySpacing.lg),
            CarrierNoScanNote(
              key: const Key('carrier-trip-details-pending'),
              text: l.carrierTripDetailsPending,
            ),
          ],
        );
      case CarrierTripDetailStatus.failure:
        return SingleChildScrollView(
          child: DonyEmptyState(
            mascotte: DonyMascotteType.erreurLegere,
            type: DonyEmptyStateType.error,
            iconAsset: 'circle-alert',
            title: l.commonLoadError,
            description: ErrorPresenter.resolve(state.error, l10n: l).message,
            actionLabel: l.commonRetry,
            onAction: cubit.load,
          ),
        );
      case CarrierTripDetailStatus.loaded:
        if (detail == null) return const SizedBox.shrink();
        return RefreshIndicator(
          onRefresh: () => cubit.load(silent: true),
          child: _Loaded(state: state, detail: detail),
        );
    }
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state, required this.detail});

  final CarrierTripDetailState state;
  final CarrierTripDetailModel detail;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final trip = detail.trip;
    final date = trip.departureDate;
    final dateText = date == null ? '' : carrierTripDate(context, date);
    final company = trip.companyName.isEmpty
        ? ''
        : l.carrierTripsForCompany(trip.companyName);
    final subtitle = [dateText, company].where((s) => s.isNotEmpty).join(' · ');
    final weight = detail.totalWeightKg;
    final departure = detail.departureStore;
    final arrival = detail.arrivalStore;
    final queued = state.queuedTake || state.queuedArrive;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.base,
        DonySpacing.lg,
        DonySpacing.xxl,
      ),
      children: [
        // Lot refusé au rejeu (retiré de la file) : sans ce bandeau, le
        // voyageur ne le verrait jamais. Il ouvre la file hors ligne.
        SuiviPendingScansBanner.refusedForTrip(trip.announcementId),
        // En tête de l'écran : visible sans défiler, même avec beaucoup de
        // colis (le geste attend le réseau).
        if (queued) ...[
          Text(
            l.carrierTripQueuedNote,
            key: const Key('carrier-trip-queued'),
            style: tt.bodyMedium?.copyWith(color: cs.warning),
          ),
          const SizedBox(height: DonySpacing.md),
        ],
        DonyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CarrierTripHeading(trip: trip, subtitle: subtitle),
              const SizedBox(height: DonySpacing.md),
              Wrap(
                spacing: DonySpacing.sm,
                runSpacing: DonySpacing.sm,
                children: [
                  CarrierChip(label: l.carrierTripParcels(detail.parcelCount)),
                  if (weight != null && weight > 0)
                    CarrierChip(
                      label: l.storeParcelWeight(
                        carrierWeight(context, weight),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.lg),
        Padding(
          padding: const EdgeInsets.only(
            left: DonySpacing.xs,
            bottom: DonySpacing.sm,
          ),
          child: Text(
            l.carrierTripParcelsHeader,
            style: tt.titleSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (detail.parcels.isEmpty)
          DonyCard(
            child: Text(
              l.carrierTripNoParcels,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          )
        else
          DonyCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, parcel) in detail.parcels.indexed) ...[
                  if (i > 0) Divider(height: 1, color: cs.outlineVariant),
                  _ParcelRow(parcel: parcel),
                ],
              ],
            ),
          ),
        if (departure != null || arrival != null) ...[
          const SizedBox(height: DonySpacing.lg),
          DonyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (departure != null)
                  _StoreLine(
                    icon: 'store',
                    text: l.carrierTripPickUpAt(departure.displayLabel),
                  ),
                if (departure != null && arrival != null)
                  const SizedBox(height: DonySpacing.sm),
                if (arrival != null)
                  _StoreLine(
                    icon: 'map-pin',
                    text: l.carrierTripDropAt(arrival.displayLabel),
                  ),
              ],
            ),
          ),
        ],
        // Les deux côtés tenus par un magasin : le voyageur ne scanne rien.
        if (departure != null && arrival != null) ...[
          const SizedBox(height: DonySpacing.lg),
          CarrierNoScanNote(text: l.carrierTripNoScan),
        ],
        if (state.showTake || state.showArrive) ...[
          const SizedBox(height: DonySpacing.md),
          Text(
            l.carrierTripButtonsNote,
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _StoreLine extends StatelessWidget {
  const _StoreLine({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DonyIcon(icon, size: 18, color: cs.primary),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _ParcelRow extends StatelessWidget {
  const _ParcelRow({required this.parcel});

  final CarrierParcelModel parcel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final weight = parcel.weightKg;
    final details = [
      parcel.content ?? '',
      if (weight != null && weight > 0)
        l.storeParcelWeight(carrierWeight(context, weight)),
      parcel.deliveryArea ?? '',
    ].where((s) => s.isNotEmpty).join(' · ');
    final (String label, Color bg, Color fg) = switch (parcel.status) {
      CarrierParcelStatus.expected => (
        l.carrierTripStatusExpected,
        cs.warningLight,
        cs.warning,
      ),
      CarrierParcelStatus.atStore => (
        l.carrierTripStatusAtStore,
        cs.successLight,
        cs.success,
      ),
      CarrierParcelStatus.withCarrier => (
        l.carrierTripStatusWithYou,
        cs.primaryContainer,
        cs.primary,
      ),
      CarrierParcelStatus.arrived => (
        l.carrierTripStatusArrived,
        cs.successLight,
        cs.success,
      ),
      CarrierParcelStatus.unknown => (
        l.carrierTripStatusOther,
        cs.surfaceContainerHighest,
        cs.onSurfaceVariant,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  parcel.trackingNumber,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          CarrierChip(label: label, background: bg, color: fg),
        ],
      ),
    );
  }
}

/// Boutons facultatifs du bas, et bandeau « Annuler » pendant 10 s.
class _Actions extends StatelessWidget {
  const _Actions({required this.state});

  final CarrierTripDetailState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<CarrierTripDetailCubit>();
    final validations = context.read<SuiviValidationCubit>();
    return BlocBuilder<SuiviValidationCubit, SuiviValidationState>(
      buildWhen: (a, b) => a.pending != b.pending,
      builder: (context, v) {
        bool pending(QueueEntryKind kind) => v.pending.any(
          (p) => p.kind == kind && p.announcementId == cubit.announcementId,
        );
        final take = state.showTake && !pending(QueueEntryKind.handoverBatch);
        final arrive =
            state.showArrive && !pending(QueueEntryKind.arrivedBatch);
        final label = l.storeBatchLabel(state.detail?.parcelCount ?? 0);
        final hasToast = v.pending.isNotEmpty;
        if (!take && !arrive && !hasToast) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasToast) const SuiviPendingValidations(),
            if (take)
              DonyButton(
                key: const Key('carrier-trip-took'),
                label: l.carrierTripTookButton,
                iconAsset: 'package',
                flat: true,
                onPressed: () => cubit.schedule(
                  validations,
                  QueueEntryKind.handoverBatch,
                  label: label,
                ),
              ),
            if (take && arrive) const SizedBox(height: DonySpacing.sm),
            if (arrive)
              DonyButton(
                key: const Key('carrier-trip-arrived'),
                label: l.carrierTripArrivedButton,
                iconAsset: 'map-pin',
                flat: true,
                variant: take
                    ? DonyButtonVariant.secondary
                    : DonyButtonVariant.primary,
                onPressed: () => cubit.schedule(
                  validations,
                  QueueEntryKind.arrivedBatch,
                  label: label,
                ),
              ),
          ],
        );
      },
    );
  }
}
