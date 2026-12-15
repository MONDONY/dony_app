import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingDefaultDeliveryCountry;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_date_card.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ouvre la proposition pour un trajet choisi (`kShoppingProposalRoute`).
typedef ShoppingTripChosenHandler =
    void Function(BuildContext context, ShoppingProposalArgs args);

/// Ouvre le formulaire d'alerte prérempli de l'état vide.
typedef ShoppingTripsAlertOpener =
    Future<void> Function(BuildContext context, CorridorAlertDraft prefill);

/// « Voyageurs pour votre commande » (`/shopping/voyageurs`), ouvert par
/// « Trouver un voyageur » de « Ma sélection » avec le brouillon d'UNE
/// boutique ([ShoppingTripsArgs]).
///
/// En tête, la date de livraison chez le voyageur ([ShoppingDeliveryDateCard] :
/// fourchette de la boutique, « Changer » et son calendrier borné, ou date
/// figée d'une boutique lente). Puis les trajets en avion compatibles, triés
/// par départ, sur la carte de la recherche ([TravelerCard] compacte : prix
/// au kilo, kilos, note, vérification d'identité ; jamais d'adresse ni de
/// téléphone), page suivante lue en arrivant en bas. Sans trajet : « Aucun
/// voyageur ne part assez tard pour cette commande » et « Créer une
/// alerte ». Un tap sur un trajet ouvre la proposition
/// ([kShoppingProposalRoute], « Proposer ma commande »), qui relit la vue
/// s'il revient avec [ShoppingProposalResult.reloadTrips].
///
/// [onTripChosen] et [openAlert] remplacent la navigation dans les tests.
class ShoppingTripsScreen extends StatelessWidget {
  const ShoppingTripsScreen({
    super.key,
    required this.args,
    this.onTripChosen,
    this.openAlert,
  });

  final ShoppingTripsArgs args;
  final ShoppingTripChosenHandler? onTripChosen;
  final ShoppingTripsAlertOpener? openAlert;

  @override
  Widget build(BuildContext context) {
    // Pays du lecteur déjà connu de la session : pas de lecture du profil.
    final country = maybeRead<AuthBloc>(context)?.state.currentUser?.country;
    return BlocProvider<ShoppingTripsCubit>(
      create: (_) =>
          getIt<ShoppingTripsCubit>()..load(args.draft, readerCountry: country),
      child: _ShoppingTripsView(
        draft: args.draft,
        onTripChosen: onTripChosen,
        openAlert: openAlert,
      ),
    );
  }
}

class _ShoppingTripsView extends StatelessWidget {
  const _ShoppingTripsView({
    required this.draft,
    required this.onTripChosen,
    required this.openAlert,
  });

  final ShoppingCartDraft draft;
  final ShoppingTripChosenHandler? onTripChosen;
  final ShoppingTripsAlertOpener? openAlert;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final h = DonyLayout.hPadding(context);
    final state = context.watch<ShoppingTripsCubit>().state;
    final cubit = context.read<ShoppingTripsCubit>();
    final bottom = DonySpacing.huge + MediaQuery.paddingOf(context).bottom;

    final ShoppingTripsLoaded? view = switch (state) {
      final ShoppingTripsLoaded s => s,
      final ShoppingTripsEmpty s => s.view,
      final ShoppingTripsLoading s => s.previous,
      ShoppingTripsError() => null,
    };
    final loading = state is ShoppingTripsLoading;

    final slivers = <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(h, DonySpacing.base, h, 0),
        sliver: SliverToBoxAdapter(
          child: view == null
              ? (loading ? const _HeaderSkeleton() : const SizedBox.shrink())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ShoppingDeliveryDateCard(
                      deliveryDate: view.selectedDate,
                      merchantName: draft.merchantName,
                      minDays: view.minDays,
                      maxDays: view.maxDays,
                      slow: view.page.slowDelivery,
                      earliestDeparture: view.page.earliestDeparture,
                      departureCountry: kShoppingDefaultDeliveryCountry,
                      canChangeDate: view.canChangeDate,
                      // Grisé, jamais masqué, pendant une relecture.
                      onChangeDate: loading
                          ? null
                          : () => unawaited(_pickDate(context, view)),
                    ),
                    if (view.dateRecalculated && !loading) ...[
                      const SizedBox(height: DonySpacing.sm),
                      DonyStatusBanner(
                        key: const Key('shopping-trips-date-recalculated'),
                        type: DonyStatusBannerType.info,
                        message: l.shoppingTripsDateRecalculated,
                      ),
                    ],
                  ],
                ),
        ),
      ),
      ...switch (state) {
        ShoppingTripsLoading() => [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(h, DonySpacing.base, h, bottom),
            sliver: SliverList.separated(
              itemCount: 3,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: DonySpacing.md),
              itemBuilder: (_, _) => const DonyTripCardSkeleton(),
            ),
          ),
        ],
        final ShoppingTripsLoaded s => [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(h, DonySpacing.base, h, bottom),
            sliver: SliverList.separated(
              itemCount: s.page.trips.length + (s.page.hasMore ? 1 : 0),
              separatorBuilder: (_, _) =>
                  const SizedBox(height: DonySpacing.md),
              itemBuilder: (context, i) {
                if (i >= s.page.trips.length) {
                  if (s.loadMoreFailed) {
                    return _LoadMoreFailed(
                      onRetry: () => unawaited(cubit.loadMore()),
                    );
                  }
                  if (s.loadingMore) return const _LoadMoreSpinner();
                  // Demande la page suivante dès qu'il est construit (bas de
                  // l'écran proche, ou liste trop courte pour défiler) ; une
                  // clé par page lue, donc une demande par page.
                  return _LoadMoreTrigger(
                    key: ValueKey('shopping-trips-more-${s.page.page}'),
                    onVisible: cubit.loadMore,
                  );
                }
                final trip = s.page.trips[i];
                return TravelerCard(
                  key: ValueKey('shopping-trip-${trip.id}'),
                  announcement: trip,
                  index: i,
                  compact: true,
                  isOwnAnnouncement: false,
                  onTap: () => _choose(context, s, trip, i + 1),
                );
              },
            ),
          ),
        ],
        ShoppingTripsEmpty() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(h, 0, h, bottom),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DonyEmptyState(
                    key: const Key('shopping-trips-empty'),
                    iconAsset: 'plane',
                    title: l.shoppingTripsEmptyTitle,
                    description: l.shoppingTripsEmptyBody,
                    padding: const EdgeInsets.symmetric(
                      vertical: DonySpacing.xl,
                    ),
                  ),
                  DonyButton(
                    key: const Key('shopping-trips-create-alert'),
                    label: l.shoppingTripsCreateAlert,
                    iconAsset: 'bell',
                    onPressed: () => unawaited(_createAlert(context)),
                  ),
                ],
              ),
            ),
          ),
        ],
        ShoppingTripsError() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: DonyEmptyState(
              key: const Key('shopping-trips-error'),
              type: DonyEmptyStateType.error,
              title: l.shoppingTripsErrorTitle,
              description: l.shoppingTripsErrorBody,
              actionLabel: l.commonRetry,
              onAction: () => unawaited(cubit.retry()),
            ),
          ),
        ],
      },
    ];

    return Scaffold(
      appBar: DonyAppBar(title: l.shoppingTripsTitle),
      body: CustomScrollView(
        key: const Key('shopping-trips-list'),
        slivers: slivers,
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, ShoppingTripsLoaded view) async {
    final cubit = context.read<ShoppingTripsCubit>();
    final picked = await showDatePicker(
      context: context,
      initialDate: view.selectedDate,
      firstDate: view.page.deliveryDateMin,
      lastDate: view.page.deliveryDateMax,
      helpText: context.l10n.shoppingTripsDatePickerHelp,
    );
    if (picked == null) return;
    await cubit.changeDate(picked);
  }

  void _choose(
    BuildContext context,
    ShoppingTripsLoaded view,
    AnnouncementModel trip,
    int rank,
  ) {
    context.read<ShoppingTripsCubit>().chooseTrip(trip, rank);
    final args = ShoppingProposalArgs(
      draft: draft,
      trip: trip,
      deliveryDate: view.selectedDate,
    );
    final handler = onTripChosen;
    if (handler != null) {
      handler(context, args);
      return;
    }
    unawaited(_openProposal(context, args));
  }

  /// Ouvre « Proposer ma commande » ; au retour d'une date refusée, la vue
  /// se relit (le back recalcule la fenêtre).
  Future<void> _openProposal(
    BuildContext context,
    ShoppingProposalArgs args,
  ) async {
    final cubit = context.read<ShoppingTripsCubit>();
    final result = await context.push<ShoppingProposalResult>(
      kShoppingProposalRoute,
      extra: args,
    );
    if (result == ShoppingProposalResult.reloadTrips && !cubit.isClosed) {
      await cubit.retry();
    }
  }

  Future<void> _createAlert(BuildContext context) async {
    final cubit = context.read<ShoppingTripsCubit>();
    final state = cubit.state;
    if (state is! ShoppingTripsEmpty) return;
    cubit.alertTapped();
    final prefill = CorridorAlertDraft(
      departureCity: '',
      arrivalCity: '',
      departureCountryCode: kShoppingDefaultDeliveryCountry,
      arrivalCountryCode: cubit.arrivalCountry,
      dateFrom: state.page.earliestDeparture,
      direction: AlertDirection.senderWantsTrips,
    );
    final opener = openAlert;
    if (opener != null) {
      await opener(context, prefill);
      return;
    }
    await CorridorAlertFormSheet.show(
      context,
      prefill: prefill,
      isSender: true,
    );
  }
}

/// Fin de liste au repos : demande la page suivante à sa première image.
class _LoadMoreTrigger extends StatefulWidget {
  const _LoadMoreTrigger({super.key, required this.onVisible});

  final Future<void> Function() onVisible;

  @override
  State<_LoadMoreTrigger> createState() => _LoadMoreTriggerState();
}

class _LoadMoreTriggerState extends State<_LoadMoreTrigger> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.onVisible());
    });
  }

  @override
  Widget build(BuildContext context) => const _LoadMoreSpinner();
}

/// Page suivante en cours de lecture.
class _LoadMoreSpinner extends StatelessWidget {
  const _LoadMoreSpinner();

  @override
  Widget build(BuildContext context) => const Padding(
    key: Key('shopping-trips-more-loading'),
    padding: EdgeInsets.symmetric(vertical: DonySpacing.base),
    child: Center(
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );
}

/// Page suivante illisible : la liste reste, « Réessayer » la redemande.
class _LoadMoreFailed extends StatelessWidget {
  const _LoadMoreFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      key: const Key('shopping-trips-more-failed'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.shoppingTripsLoadMoreFailed,
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('shopping-trips-more-retry'),
            label: l.commonRetry,
            variant: DonyButtonVariant.secondary,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// Place de l'en-tête pendant la première lecture : même hauteur que la
/// carte de la date, pour que rien ne saute à l'arrivée.
class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) => const DonyShimmer(
    child: DonyCard(
      padding: EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonySkeletonBox(width: 220, height: 20),
          SizedBox(height: DonySpacing.sm),
          DonySkeletonBox(width: 180, height: 14),
          SizedBox(height: DonySpacing.xl),
          DonySkeletonBox(width: double.infinity, height: 14),
        ],
      ),
    ),
  );
}
