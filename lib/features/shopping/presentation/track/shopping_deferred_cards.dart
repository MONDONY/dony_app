import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart'
    show showSenderCancelBidDialog;
import 'package:dony/features/shopping/bloc/shopping_next_trip_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// La fiche servie par le back après un geste remplace celle de l'écran.
void _replace(BuildContext context, BidModel bid) =>
    context.read<BidBloc?>()?.add(BidDetailReplaced(bid));

/// Achat arrivé après le départ du voyageur, côté client : ce qui s'est passé,
/// puis « Que voulez-vous faire ? » : attendre le prochain voyage du même
/// voyageur, au même prix, ou annuler sans frais. Une fois le choix d'attendre
/// fait, l'annulation reste possible tant que le colis n'est ajouté à aucun
/// voyage.
///
/// Rien avec un back antérieur (`nextTrip` absent) : aucun des deux choix ne
/// pourrait aboutir.
class ShoppingDeferredChoiceCard extends StatelessWidget {
  const ShoppingDeferredChoiceCard({super.key, required this.bid});

  final BidModel bid;

  static bool shows(BidModel bid) =>
      shoppingIsDeferred(bid) && bid.shopping?.nextTrip != null;

  @override
  Widget build(BuildContext context) => BlocProvider<ShoppingNextTripCubit>(
    create: (_) => getIt<ShoppingNextTripCubit>(),
    child: BlocConsumer<ShoppingNextTripCubit, ShoppingNextTripState>(
      listener: (context, state) {
        final updated = state.updated;
        if (updated != null) {
          _replace(context, updated);
          DonySnackbar.show(
            context,
            message: context.l10n.shoppingDeferredWaitSaved(
              shoppingTravelerMid(context.l10n, bid),
            ),
            type: DonySnackbarType.success,
          );
        } else if (state.error case final error?) {
          ErrorPresenter.show(context, error);
        }
      },
      builder: (context, state) => _card(context, busy: state.busy),
    ),
  );

  Widget _card(BuildContext context, {required bool busy}) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final next = bid.shopping?.nextTrip;
    final waiting = next?.waiting ?? false;
    final received = bid.shopping?.state == ShoppingState.receivedDeferred;
    final travelerMid = shoppingTravelerMid(l, bid);
    final left = bid.departureDate;
    final date = next?.departureDate;
    final muted = tt.bodyMedium?.copyWith(
      color: cs.onSurfaceVariant,
      height: 1.45,
    );
    return DonyCard(
      key: const Key('shopping-deferred-choice'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            waiting
                ? l.shoppingDeferredWaiting(travelerMid)
                : l.shoppingDeferredQuestion,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: DonySpacing.sm),
          if (!waiting) ...[
            Text(
              left == null
                  ? l.shoppingDeferredLeftBare(travelerMid)
                  : l.shoppingDeferredLeft(
                      travelerMid,
                      shoppingEstimatedDayLabel(l, left),
                    ),
              style: muted,
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: DonyIcon('plane', size: 18, color: cs.primary),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  date == null
                      ? l.shoppingDeferredNoDate
                      : l.shoppingDeferredNextDate(
                          shoppingEstimatedDayLabel(l, date),
                        ),
                  key: const Key('shopping-deferred-date'),
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.base),
          if (!waiting) ...[
            DonyButton(
              key: const Key('shopping-deferred-wait'),
              label: l.shoppingDeferredWait,
              isLoading: busy,
              onPressed: busy
                  ? null
                  : () => unawaited(
                      context.read<ShoppingNextTripCubit>().waitForNextTrip(
                        bid,
                      ),
                    ),
            ),
            const SizedBox(height: DonySpacing.md),
          ],
          DonyButton(
            key: const Key('shopping-deferred-cancel'),
            label: l.bidRescheduleWithdraw,
            variant: DonyButtonVariant.secondary,
            onPressed: busy
                ? null
                : () => showSenderCancelBidDialog(context, bid),
          ),
          const SizedBox(height: DonySpacing.md),
          Text(
            [
              if (waiting) l.shoppingDeferredCancelLine,
              if (received) l.shoppingDeferredPickup(travelerMid),
              l.shoppingDeferredLimit,
            ].join(' '),
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Achat arrivé après le départ du voyageur, côté voyageur : le client attend,
/// et voici ses trajets à venir où l'emporter. Tant que le client n'a rien
/// choisi, ou sans trajet publié vers la même ville, la carte le dit.
class ShoppingNextTripCard extends StatefulWidget {
  const ShoppingNextTripCard({super.key, required this.bid});

  final BidModel bid;

  static bool shows(BidModel bid) =>
      shoppingIsDeferred(bid) && bid.shopping?.nextTrip != null;

  @override
  State<ShoppingNextTripCard> createState() => _ShoppingNextTripCardState();
}

/// Refus qui disent que la liste des trajets a changé : elle est relue.
const _staleTrips = {
  'capacity-insufficient',
  'shopping-next-trip-not-possible',
};

/// Refus qui disent que le colis a changé : la fiche est relue.
const _staleParcel = {
  'shopping-not-deferred',
  'shopping-next-trip-client-choice',
  'shopping-next-trip-problem',
};

class _ShoppingNextTripCardState extends State<ShoppingNextTripCard> {
  late final ShoppingNextTripCubit _cubit = getIt<ShoppingNextTripCubit>();

  bool get _waiting => widget.bid.shopping?.nextTrip?.waiting ?? false;

  @override
  void initState() {
    super.initState();
    if (_waiting) unawaited(_cubit.load(widget.bid));
  }

  @override
  void didUpdateWidget(ShoppingNextTripCard old) {
    super.didUpdateWidget(old);
    // Le client vient de choisir d'attendre, fiche ouverte.
    final waited = old.bid.shopping?.nextTrip?.waiting ?? false;
    if (_waiting && !waited) unawaited(_cubit.load(widget.bid));
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  void _onState(BuildContext context, ShoppingNextTripState state) {
    final updated = state.updated;
    if (updated != null) {
      _replace(context, updated);
      final date = state.selected?.departureDate;
      if (date == null) return;
      DonySnackbar.show(
        context,
        message: context.l10n.shoppingNextTripAdded(
          shoppingEstimatedDayLabel(context.l10n, date),
        ),
        type: DonySnackbarType.success,
      );
      return;
    }
    // La lecture ratée se dit dans la carte, avec « Réessayer ».
    final error = state.error;
    if (error == null || state.trips == null) return;
    if (error.code == 'capacity-insufficient') {
      // Le message du catalogue parle d'une demande à accepter ou refuser.
      DonySnackbar.show(
        context,
        message: context.l10n.shoppingNextTripFull,
        type: DonySnackbarType.warning,
      );
    } else {
      ErrorPresenter.show(context, error);
    }
    if (_staleTrips.contains(error.code)) {
      unawaited(_cubit.load(widget.bid));
    } else if (_staleParcel.contains(error.code)) {
      context.read<BidBloc>().add(BidDetailRequested(widget.bid.id));
    }
  }

  /// « Publier un trajet », puis ses trajets relus au retour.
  Future<void> _publish() async {
    await context.push<void>('/trips/publish-intro');
    if (mounted) await _cubit.load(widget.bid);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sender = shoppingSenderStart(l, widget.bid);
    return DonyCard(
      key: const Key('shopping-next-trip'),
      child: BlocConsumer<ShoppingNextTripCubit, ShoppingNextTripState>(
        bloc: _cubit,
        listener: _onState,
        builder: (context, state) {
          final trips = state.trips?.trips;
          final none = trips != null && trips.isEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.shoppingNextTripTitle,
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: DonySpacing.sm),
              Text(
                !_waiting
                    ? l.shoppingNextTripNotChosen(sender)
                    : none
                    ? l.shoppingNextTripNone(
                        sender,
                        widget.bid.arrivalCity ?? '',
                      )
                    : l.shoppingNextTripWaiting(sender),
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (_waiting) ..._choices(context, state, none: none),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _choices(
    BuildContext context,
    ShoppingNextTripState state, {
    required bool none,
  }) {
    final l = context.l10n;
    final trips = state.trips?.trips;
    if (trips == null) {
      if (state.error == null) {
        return const [
          Padding(
            padding: EdgeInsets.only(top: DonySpacing.base),
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ];
      }
      return [
        const SizedBox(height: DonySpacing.md),
        Text(
          l.shoppingNextTripLoadFailed,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: DonySpacing.sm),
        DonyButton(
          key: const Key('shopping-next-trip-retry'),
          label: l.commonRetry,
          variant: DonyButtonVariant.secondary,
          onPressed: () => unawaited(_cubit.load(widget.bid)),
        ),
      ];
    }
    if (none) {
      return [
        const SizedBox(height: DonySpacing.base),
        DonyButton(
          key: const Key('shopping-next-trip-publish'),
          label: l.homePublishTrip,
          variant: DonyButtonVariant.secondary,
          onPressed: () => unawaited(_publish()),
        ),
      ];
    }
    return [
      const SizedBox(height: DonySpacing.sm),
      for (final trip in trips)
        _TripOption(
          trip: trip,
          selected: trip.announcementId == state.selectedId,
          onTap: state.busy || !trip.fits
              ? null
              : () => _cubit.select(trip.announcementId),
        ),
      const SizedBox(height: DonySpacing.md),
      DonyButton(
        key: const Key('shopping-next-trip-add'),
        label: l.shoppingNextTripAdd,
        isLoading: state.busy,
        onPressed: state.busy || state.selected == null
            ? null
            : () => unawaited(_cubit.add(widget.bid)),
      ),
    ];
  }
}

/// Un trajet à venir : ses villes, sa date et la place qui reste.
class _TripOption extends StatelessWidget {
  const _TripOption({
    required this.trip,
    required this.selected,
    required this.onTap,
  });

  final ShoppingNextTripOption trip;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = shoppingDayLabel(l, trip.departureDate);
    final kg = trip.remainingKg;
    final color = trip.fits ? cs.onSurface : cs.onSurfaceVariant;
    return Semantics(
      key: Key('shopping-next-trip-${trip.announcementId}'),
      container: true,
      button: true,
      enabled: onTap != null,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
            child: Row(
              children: [
                DonyIcon(
                  selected ? 'circle-dot' : 'circle',
                  size: 20,
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.shoppingNextTripRoute(
                          trip.departureCity,
                          trip.arrivalCity,
                        ),
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      Text(
                        !trip.fits
                            ? l.shoppingNextTripNoRoom(date)
                            : kg == null
                            ? l.shoppingNextTripFree(date)
                            : l.shoppingNextTripRoom(date, shoppingKg(l, kg)),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
