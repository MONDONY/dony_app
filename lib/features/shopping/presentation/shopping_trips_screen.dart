import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/corridor_alerts/presentation/widgets/corridor_alert_form_sheet.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_check_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingDefaultDeliveryCountry, kShoppingOtherMerchantCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_date_card.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart'
    show shoppingEstimatedDayLabel;
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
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

/// « Choisir un voyageur » (`/shopping/voyageurs`), ouvert par
/// « Trouver un voyageur » de « Ma liste » avec le brouillon d'UNE
/// boutique ([ShoppingTripsArgs]).
///
/// En tête, la date de livraison estimée chez le voyageur
/// ([ShoppingDeliveryDateCard]) : toujours la fin du délai de la boutique,
/// sans choix de date. Puis les trajets en avion compatibles, triés
/// par départ, sur la carte de la recherche ([TravelerCard] compacte : prix
/// au kilo, kilos, note, vérification d'identité ; jamais d'adresse ni de
/// téléphone), page suivante lue en arrivant en bas. Sans trajet : « Aucun
/// voyageur ne part assez tard pour cette commande » et « Créer une
/// alerte ». Un tap sur un trajet ouvre la proposition
/// ([kShoppingProposalRoute], « Proposer ma commande »), qui relit la vue
/// s'il revient avec [ShoppingProposalResult.reloadTrips].
///
/// Voyageur déjà choisi sur l'accueil Shopping ([ShoppingTripsArgs.choice]) :
/// il est revérifié d'abord ([ShoppingTripCheckCubit]) et la proposition
/// s'ouvre avec lui, sans montrer la liste ; elle est derrière, pour en
/// changer. S'il n'est plus disponible, ou si la boutique livre après son
/// départ, un bandeau le dit au-dessus des autres voyageurs.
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
    final choice = args.choice;
    return MultiBlocProvider(
      providers: [
        BlocProvider<ShoppingTripsCubit>(
          create: (_) {
            final cubit = getIt<ShoppingTripsCubit>();
            // Avec un voyageur choisi, la liste ne se lit que si elle sert.
            if (choice == null) {
              unawaited(
                cubit.load(
                  args.draft,
                  readerCountry: country,
                  destination: args.destination,
                ),
              );
            }
            return cubit;
          },
        ),
        if (choice != null)
          BlocProvider<ShoppingTripCheckCubit>(
            lazy: false,
            create: (_) {
              final cubit = getIt<ShoppingTripCheckCubit>();
              unawaited(
                cubit.check(choice, merchantCodes: args.draft.merchantCodes),
              );
              return cubit;
            },
          ),
      ],
      child: _ShoppingTripsView(
        draft: args.draft,
        choice: choice,
        onTripChosen: onTripChosen,
        openAlert: openAlert,
      ),
    );
  }
}

class _ShoppingTripsView extends StatelessWidget {
  const _ShoppingTripsView({
    required this.draft,
    required this.choice,
    required this.onTripChosen,
    required this.openAlert,
  });

  final ShoppingCartDraft draft;
  final ShoppingTripChoice? choice;
  final ShoppingTripChosenHandler? onTripChosen;
  final ShoppingTripsAlertOpener? openAlert;

  @override
  Widget build(BuildContext context) => choice == null
      ? _list(context, gone: null)
      : BlocConsumer<ShoppingTripCheckCubit, ShoppingTripCheckState>(
          listener: _onChecked,
          builder: (context, check) =>
              _list(context, gone: check is ShoppingTripGone ? check : null),
        );

  /// Voyageur revérifié : la proposition avec lui, ou les autres voyageurs.
  void _onChecked(BuildContext context, ShoppingTripCheckState check) {
    switch (check) {
      case ShoppingTripReady(:final trip, :final deliveryDate, :final maxKg):
        // Retour touché pendant la vérification : l'écran s'en va, rien ne
        // s'ouvre par-dessus.
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
        final args = ShoppingProposalArgs(
          draft: draft,
          trip: trip,
          deliveryDate: deliveryDate,
          maxKg: maxKg,
        );
        final handler = onTripChosen;
        if (handler != null) {
          handler(context, args);
        } else {
          unawaited(_openProposal(context, args));
        }
      case ShoppingTripGone() || ShoppingTripCheckNone():
        _loadList(context);
      case ShoppingTripChecking():
        break;
    }
  }

  /// La boutique livre trop tard, ou le voyageur n'est plus disponible.
  String _goneMessage(AppLocalizations l, ShoppingTripGone gone) {
    final name = firstNameOf(gone.traveler);
    final date = gone.tooLateFor;
    return date == null
        ? l.shoppingTravelerGoneForOrder(
            name.isEmpty ? l.shoppingTravelerFallback : name,
          )
        : l.shoppingShopLateForOrder(
            draft.merchantName ?? l.shoppingThisSite,
            name.isEmpty ? l.shoppingTravelerFallbackMid : name,
            shoppingEstimatedDayLabel(l, date),
          );
  }

  void _loadList(BuildContext context) => unawaited(
    context.read<ShoppingTripsCubit>().load(
      draft,
      destination: choice?.destination,
    ),
  );

  Widget _list(BuildContext context, {required ShoppingTripGone? gone}) {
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
      if (gone != null)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(h, DonySpacing.base, h, 0),
          sliver: SliverToBoxAdapter(
            child: DonyReplayMask(
              child: DonyStatusBanner(
                key: const Key('shopping-trips-gone'),
                type: DonyStatusBannerType.warning,
                message: _goneMessage(l, gone),
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(h, DonySpacing.base, h, 0),
        sliver: SliverToBoxAdapter(
          child: view == null
              ? (loading ? const _HeaderSkeleton() : const SizedBox.shrink())
              : ShoppingDeliveryDateCard(
                  deliveryDate: view.selectedDate,
                  merchantName: draft.merchantName,
                  minDays: view.minDays,
                  maxDays: view.maxDays,
                  slow: view.page.slowDelivery,
                  earliestDeparture: view.page.earliestDeparture,
                  departureCountry: kShoppingDefaultDeliveryCountry,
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ShoppingStepsBar(step: ShoppingJourneyStep.reserve),
          Expanded(
            child: CustomScrollView(
              key: const Key('shopping-trips-list'),
              slivers: slivers,
            ),
          ),
        ],
      ),
    );
  }

  void _choose(
    BuildContext context,
    ShoppingTripsLoaded view,
    AnnouncementModel trip,
    int rank,
  ) {
    context.read<ShoppingTripsCubit>().chooseTrip(trip, rank);
    if (choice != null) _remember(view, trip);
    final args = ShoppingProposalArgs(
      draft: draft,
      trip: trip,
      deliveryDate: view.selectedDate,
      maxKg: view.page.maxKgByTrip[trip.id],
    );
    final handler = onTripChosen;
    if (handler != null) {
      handler(context, args);
      return;
    }
    unawaited(_openProposal(context, args));
  }

  /// Le voyageur touché remplace celui de l'accueil Shopping : le site de la
  /// boutique le rappelle, avec le dernier jour de cette boutique (les autres
  /// se lisent au retour sur l'accueil). Ce jour garde la marge du back :
  /// autant de jours après celui de la lecture que son départ en a après le
  /// premier départ accepté.
  void _remember(ShoppingTripsLoaded view, AnnouncementModel trip) {
    DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final spare = utc(
      trip.departureDate,
    ).difference(utc(view.page.earliestDeparture)).inDays;
    final end = view.page.deliveryDateMax;
    ShoppingTripChoiceStore.choose(
      ShoppingTripChoice(
        tripId: trip.id,
        travelerName: trip.traveler?.displayName?.trim() ?? '',
        departureDate: trip.departureDate,
        // La liste a été demandée pour cette ville.
        destination: choice!.destination,
        orderBefore: {
          draft.merchantCode ?? kShoppingOtherMerchantCode: DateTime(
            end.year,
            end.month,
            end.day - view.maxDays + spare,
          ),
        },
      ),
    );
  }

  /// Ouvre « Proposer ma commande » ; au retour d'une date refusée, la vue
  /// se relit (le back recalcule la fenêtre). Ouverte sans passer par la liste
  /// (voyageur déjà choisi), la liste se lit au retour.
  Future<void> _openProposal(
    BuildContext context,
    ShoppingProposalArgs args,
  ) async {
    final cubit = context.read<ShoppingTripsCubit>();
    final result = await context.push<ShoppingProposalResult>(
      kShoppingProposalRoute,
      extra: args,
    );
    if (cubit.isClosed || !context.mounted) return;
    if (cubit.neverLoaded) {
      _loadList(context);
    } else if (result == ShoppingProposalResult.reloadTrips) {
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
      arrivalCity: cubit.arrivalCity ?? '',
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
