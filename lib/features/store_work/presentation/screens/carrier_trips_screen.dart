import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/bloc/carrier_trips_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/presentation/widgets/carrier_trip_widgets.dart';
import 'package:dony/features/store_work/presentation/widgets/work_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// « Mes trajets à faire » (maquette 12) : les trajets que la société confie
/// au voyageur de son équipe, groupés par société. Toucher un trajet ouvre
/// « Mon trajet », où se trouvent les deux boutons facultatifs.
///
/// Back sans la fonction : l'écran se referme sans erreur.
class CarrierTripsScreen extends StatelessWidget {
  const CarrierTripsScreen({super.key});

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/activities');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocConsumer<CarrierTripsCubit, CarrierTripsState>(
      listenWhen: (p, c) =>
          c.status == CarrierTripsStatus.unavailable &&
          p.status != CarrierTripsStatus.unavailable,
      listener: (context, _) => _leave(context),
      builder: (context, state) => DonyPageScaffold(
        title: l.carrierTripsTitle,
        scrollable: false,
        padding: EdgeInsets.zero,
        body: RefreshIndicator(
          onRefresh: context.read<CarrierTripsCubit>().load,
          child: _Body(state: state),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final CarrierTripsState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    switch (state.status) {
      case CarrierTripsStatus.loading || CarrierTripsStatus.unavailable:
        return const DonyEmptyState(
          type: DonyEmptyStateType.loading,
          title: '',
        );
      case CarrierTripsStatus.failure:
        return ListView(
          children: [
            DonyEmptyState(
              mascotte: DonyMascotteType.erreurLegere,
              type: DonyEmptyStateType.error,
              iconAsset: 'circle-alert',
              title: l.commonLoadError,
              description: ErrorPresenter.resolve(state.error, l10n: l).message,
              actionLabel: l.commonRetry,
              onAction: context.read<CarrierTripsCubit>().load,
            ),
          ],
        );
      case CarrierTripsStatus.loaded when state.trips.isEmpty:
        return ListView(
          children: [
            DonyEmptyState(
              mascotte: DonyMascotteType.assis,
              title: l.carrierTripsEmptyTitle,
              description: l.carrierTripsEmptyBody,
            ),
          ],
        );
      case CarrierTripsStatus.loaded:
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.lg,
            DonySpacing.base,
            DonySpacing.lg,
            DonySpacing.xxl,
          ),
          children: [
            for (final group in state.byCompany) ...[
              if (group.companyName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(
                    left: DonySpacing.xs,
                    bottom: DonySpacing.sm,
                  ),
                  child: Text(
                    l.carrierTripsForCompany(group.companyName),
                    style: tt.titleSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              for (final trip in group.trips)
                Padding(
                  padding: const EdgeInsets.only(bottom: DonySpacing.md),
                  child: _TripCard(trip: trip),
                ),
              const SizedBox(height: DonySpacing.sm),
            ],
          ],
        );
    }
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final CarrierTripModel trip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DonyCard(
      key: Key('carrier-trip-${trip.announcementId}'),
      onTap: () =>
          context.push(carrierTripRoute(trip.announcementId), extra: trip),
      child: Row(
        children: [
          Expanded(child: CarrierTripHeading(trip: trip)),
          const SizedBox(width: DonySpacing.md),
          DonyIcon('chevron-right', size: 20, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
