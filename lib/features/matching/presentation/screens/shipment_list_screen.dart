import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/external_shipments.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_detail_sheet.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/search_form_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/matching/presentation/widgets/shipment_period_filter_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Liste des envois de l'expéditeur — toujours montée comme corps d'un écran
/// qui porte son propre header (« Mes colis », « Envoyer »). Elle n'en a donc
/// pas : le drapeau `embedded` d'antan n'avait plus qu'une seule valeur.
class ShipmentListScreen extends StatelessWidget {
  const ShipmentListScreen({super.key, this.initialStatuses = const {}});

  /// Statuts sélectionnés à l'arrivée (ex. `{'COMPLETED'}` depuis la tuile
  /// « Envois » du hub). Vide : « Tous », comme avant.
  final Set<String> initialStatuses;

  /// Le `BidBloc` vient du contexte parent — c'est ce qui permet aux tests
  /// d'en injecter un mock. L'écran déclenche lui-même son chargement dans
  /// `initState`, donc l'appelant ne doit pas le faire une seconde fois.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ShipmentFilterCubit>()..seedStatuses(initialStatuses),
    child: const _ShipmentListContent(),
  );
}

class _ShipmentListContent extends StatefulWidget {
  const _ShipmentListContent();
  @override
  State<_ShipmentListContent> createState() => _ShipmentListContentState();
}

class _ShipmentListContentState extends State<_ShipmentListContent>
    with WidgetsBindingObserver {
  late final EnvoisRefreshNotifier _refreshNotifier;

  /// Colis hors Yadony rattachés au compte, fournis par Mes colis. `null` :
  /// écran monté sans lui, la liste reste celle des colis Yadony.
  MyExternalParcelsCubit? _external;
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _refreshNotifier = getIt<EnvoisRefreshNotifier>();
    _refreshNotifier.addListener(_onTabRefreshRequested);
    WidgetsBinding.instance.addObserver(this);
    // force: refetch silencieux à chaque ouverture de la liste pour refléter
    // un statut changé hors de l'app (ex. trajet annulé par le voyageur), que
    // le TTL d'auto-refresh masquerait sinon jusqu'à 3 min.
    context.read<BidBloc>().add(
      const BidMyListAutoRefreshRequested(force: true),
    );
    _external = maybeRead<MyExternalParcelsCubit>(context);
    unawaited(_external?.load());
  }

  void _onTabRefreshRequested() {
    if (mounted) {
      context.read<BidBloc>().add(
        const BidMyListAutoRefreshRequested(force: true),
      );
      unawaited(_external?.load());
    }
  }

  /// Retour au premier plan : un paiement (Wave, 3DS) ou une acceptation a pu
  /// changer la liste hors de l'app (FLUTTER-4Q, « la page ne se met pas à
  /// jour »).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onTabRefreshRequested();
  }

  Future<void> _pullToRefresh() async {
    context.read<BidBloc>().add(
      const BidMyListAutoRefreshRequested(force: true),
    );
    // Le geste volontaire relit aussi une fonction jugée indisponible.
    unawaited(_external?.load(force: true));
  }

  /// L'état des colis hors Yadony pour [builder] : `null` sans cubit (écran
  /// monté hors de Mes colis), sinon l'état courant du cubit.
  Widget _withExternal(
    Widget Function(BuildContext context, MyExternalParcelsState? external)
    builder,
  ) {
    final cubit = _external;
    if (cubit == null) return builder(context, null);
    return BlocBuilder<MyExternalParcelsCubit, MyExternalParcelsState>(
      bloc: cubit,
      // Le statut change aussi l'écran : « en lecture » n'est pas « vide », et
      // une lecture en échec n'est pas une absence de colis.
      buildWhen: (a, b) => a.parcels != b.parcels || a.status != b.status,
      builder: (context, state) => builder(context, state),
    );
  }

  void _openExternal(BuildContext context, MyExternalParcel parcel) {
    final cubit = _external;
    if (cubit == null) return;
    unawaited(openExternalParcelDetail(context, parcel, cubit: cubit));
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => context.read<ShipmentFilterCubit>().setQuery(q),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _refreshNotifier.removeListener(_onTabRefreshRequested);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onBidState(BuildContext context, BidState state) {
    if (state is BidDeleted) {
      DonySnackbar.show(
        context,
        message: context.l10n.shipmentDeletedSnackbar,
        type: DonySnackbarType.success,
      );
      context.read<BidBloc>().add(
        const BidMyListAutoRefreshRequested(force: true),
      );
    } else if (state is BidError) {
      ErrorPresenter.show(context, state.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [BlocListener<BidBloc, BidState>(listener: _onBidState)],
      child: _withExternal(
        (
          context,
          externalState,
        ) => BlocBuilder<ShipmentFilterCubit, ShipmentFilterState>(
          builder: (context, filter) => BlocBuilder<BidBloc, BidState>(
            builder: (context, bidState) {
              final externals =
                  externalState?.parcels ?? const <MyExternalParcel>[];
              final hasData = bidState is BidListLoaded;
              final rawBids = hasData ? bidState.bids : <BidModel>[];
              // Un colis hors Yadony suffit à ne pas montrer l'état vide.
              final rawEmpty = hasData && rawBids.isEmpty && externals.isEmpty;
              final now = DateTime.now();
              final filtered = hasData
                  ? applyShipmentFilters(rawBids, filter, now)
                  : <BidModel>[];
              // Sans colis hors Yadony (fonction éteinte, lecture en
              // cours ou en échec), la liste est celle des colis Yadony,
              // dans le même ordre.
              final entries = hasData
                  ? mergeShipmentEntries(
                      filtered,
                      applyExternalShipmentFilters(externals, filter, now),
                    )
                  : <ShipmentEntry>[];
              // Aucun colis Yadony et la lecture hors Yadony n'a encore rien
              // rendu : ce n'est pas « aucun colis », on charge.
              final externalPending =
                  hasData &&
                  rawBids.isEmpty &&
                  externalState?.status == MyExternalParcelsStatus.loading;
              // Lecture hors Yadony en échec après une liste déjà reçue, sans
              // aucun colis : l'état vide n'affirme pas que rien n'existe.
              // Sans liste reçue de la session (compte sans colis hors
              // Yadony, drapeau éteint, délai dépassé, 5xx), l'état vide est
              // celui d'avant, sans message ni « Réessayer ».
              final externalFailed =
                  externalState?.status == MyExternalParcelsStatus.failure &&
                  externalState!.hasLoaded &&
                  externals.isEmpty;
              final awaitingPaymentCount = rawBids
                  .where((b) => b.status == 'AWAITING_PAYMENT')
                  .length;

              Widget body;
              if (!hasData &&
                  (bidState is BidLoading || bidState is BidInitial)) {
                body = const _LoadingView();
              } else if (!hasData && bidState is BidError) {
                body = _RefreshableFill(
                  onRefresh: _pullToRefresh,
                  child: _ErrorView(
                    message: ErrorPresenter.resolve(
                      bidState.error,
                      l10n: context.l10n,
                    ).message,
                  ),
                );
              } else if (externalPending) {
                body = const _LoadingView();
              } else if (rawEmpty) {
                // Raw (unfiltered) list empty → full empty state with CTA
                // Déjà défilant : le geste de rafraîchissement suffit.
                body = RefreshIndicator(
                  onRefresh: _pullToRefresh,
                  child: _RawEmptyView(
                    externalLoadFailed: externalFailed,
                    onRetryExternal: () =>
                        unawaited(_external?.load(force: true)),
                    onSearchTrip: () async {
                      final params = await SearchFormBottomSheet.show(context);
                      if (params != null && context.mounted) {
                        getIt<PendingSearchNotifier>().setPending(params);
                        context.go('/home');
                      }
                    },
                  ),
                );
              } else if (entries.isEmpty) {
                body = _RefreshableFill(
                  onRefresh: _pullToRefresh,
                  child: _FilteredEmptyView(
                    onReset: () => context.read<ShipmentFilterCubit>().reset(),
                  ),
                );
              } else {
                body = _ShipmentListView(
                  entries: entries,
                  hPadding: DonyLayout.hPadding(context),
                  onRefresh: _pullToRefresh,
                  onDelete: (bid) =>
                      context.read<BidBloc>().add(BidDeleteRequested(bid.id)),
                  onOpenExternal: (parcel) => _openExternal(context, parcel),
                );
              }

              if (hasData && bidState.isRefreshing) {
                body = Stack(
                  children: [
                    body,
                    LinearProgressIndicator(
                      color: Theme.of(context).colorScheme.primary,
                      minHeight: 2,
                    ),
                  ],
                );
              }

              return Scaffold(
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                body: Column(
                  children: [
                    // Hide filter bar when RAW bid list is empty
                    if (!rawEmpty)
                      _ShipmentFilterBar(
                        controller: _searchController,
                        onQueryChanged: _onQueryChanged,
                        resultCount: entries.length,
                        hasData: hasData,
                        awaitingPaymentCount: awaitingPaymentCount,
                      ),
                    Expanded(child: body),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Filter bar ────────────────────────────────────────────────────────────────

/// Quick-preset chips for the shipment list. Libellés partagés avec
/// [ShipmentStatusFilterSheet] (mêmes groupes de statuts, préfixe `shipment…`).
List<StatusChipData<Set<String>>> _buildChips(
  ColorScheme cs,
  AppLocalizations l, {
  int awaitingPaymentCount = 0,
}) => [
  StatusChipData(label: l.listingFilterAllChip, value: const <String>{}),
  StatusChipData(
    label: l.shipmentGroupInProgress,
    value: kEnvoisEnCours,
    dotColor: cs.info,
  ),
  StatusChipData(
    label: l.shipmentGroupWaiting,
    value: kEnvoisAVenir,
    dotColor: cs.warning,
    hasNew: awaitingPaymentCount > 0,
  ),
  StatusChipData(
    label: l.shipmentGroupDelivered,
    value: const {'COMPLETED'},
    dotColor: cs.success,
  ),
  StatusChipData(label: l.shipmentGroupNotCompleted, value: kEnvoisNonAboutis),
];

class _ShipmentFilterBar extends StatelessWidget {
  const _ShipmentFilterBar({
    required this.controller,
    required this.onQueryChanged,
    required this.resultCount,
    required this.hasData,
    required this.awaitingPaymentCount,
  });
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final int resultCount;
  final bool hasData;
  final int awaitingPaymentCount;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShipmentFilterCubit>();
    final filter = context.watch<ShipmentFilterCubit>().state;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.sm,
        DonySpacing.base,
        DonySpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonySearchField(
            hint: l.shipmentSearchFieldHint,
            controller: controller,
            onChanged: onQueryChanged,
            onClear: () {
              controller.clear();
              cubit.setQuery('');
            },
          ),
          const SizedBox(height: DonySpacing.sm),
          // Status chips + period filter icon
          StatusChipsRow<Set<String>>(
            chips: _buildChips(
              cs,
              l,
              awaitingPaymentCount: awaitingPaymentCount,
            ),
            selected: filter.statuses,
            equals: setEquals,
            onSelected: (s) => cubit.applyQuickPreset(s),
            trailing: IconButton(
              icon: DonyIcon(
                'sliders-horizontal',
                size: 18,
                color: cs.onSurfaceVariant,
              ),
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
              constraints: const BoxConstraints(),
              tooltip: l.shipmentPeriodFilterTitle,
              onPressed: () async {
                final r = await ShipmentPeriodFilterSheet.show(
                  context,
                  basis: filter.periodBasis,
                  preset: filter.periodPreset,
                  range: filter.customRange,
                );
                if (r != null && context.mounted) {
                  cubit.setPeriod(
                    basis: r.basis,
                    preset: r.preset,
                    range: r.range,
                  );
                }
              },
            ),
          ),
          if (filter.hasActiveFilters) ...[
            const SizedBox(height: DonySpacing.xs),
            Row(
              children: [
                Text(
                  hasData ? l.shipmentResultCount(resultCount) : '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    controller.clear();
                    cubit.reset();
                  },
                  child: Text(
                    l.shipmentClearAllFiltersLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Dark Header ───────────────────────────────────────────────────────────────

// ── List view ─────────────────────────────────────────────────────────────────

class _ShipmentListView extends StatelessWidget {
  final List<ShipmentEntry> entries;
  final double hPadding;
  final Future<void> Function()? onRefresh;
  final void Function(BidModel)? onDelete;
  final void Function(MyExternalParcel)? onOpenExternal;

  const _ShipmentListView({
    required this.entries,
    required this.hPadding,
    this.onRefresh,
    this.onDelete,
    this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    final child = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        hPadding,
        DonySpacing.base,
        hPadding,
        100 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: entries.length,
      separatorBuilder: (context, index) {
        return const SizedBox(height: DonySpacing.md);
      },
      itemBuilder: (ctx, i) {
        final entry = entries[i];
        if (entry is ExternalShipmentEntry) {
          // Un colis hors Yadony ne se supprime pas d'un glissement : il n'y a
          // rien à effacer côté Yadony.
          return ExternalShipmentCard(
            key: ValueKey('external_${entry.key}'),
            parcel: entry.parcel,
            index: i,
            onTap: () => onOpenExternal?.call(entry.parcel),
          );
        }
        final bid = (entry as BidShipmentEntry).bid;
        final card = ShipmentCard(
          bid: bid,
          index: i,
          onTap: () async {
            await ctx.push('/bids/${bid.id}', extra: bid);
            if (ctx.mounted) {
              ctx.read<BidBloc>().add(BidMyListRequested());
            }
          },
        );
        if (onDelete == null || !kEnvoisPasses.contains(bid.status)) {
          return card;
        }
        return Dismissible(
          key: ValueKey('dismiss_${bid.id}'),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDelete(ctx),
          onDismissed: (_) => onDelete!(bid),
          background: _DeleteBackground(),
          child: card,
        );
      },
    );

    if (onRefresh == null) {
      return child;
    }
    return RefreshIndicator(
      onRefresh: onRefresh!,
      color: Theme.of(context).colorScheme.primary,
      child: child,
    );
  }
}

Future<bool> _confirmDelete(BuildContext context) async {
  final l = context.l10n;
  final confirmed = await DonyDialog.show(
    context,
    title: l.shipmentDeleteConfirmTitle,
    message: l.shipmentDeleteConfirmMessage,
    confirmLabel: l.commonDelete,
    variant: DonyDialogVariant.destructive,
    iconAsset: 'trash-2',
  );
  return confirmed == true;
}

class _DeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: DonySpacing.xl),
      decoration: BoxDecoration(
        color: cs.error,
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const DonyIcon('trash-2', color: DonyColors.white, size: 26),
          const SizedBox(height: DonySpacing.xs),
          Text(
            context.l10n.commonDelete,
            style: tt.labelSmall?.copyWith(color: DonyColors.white),
          ),
        ],
      ),
    );
  }
}

// ── Empty / Loading / Error ───────────────────────────────────────────────────

/// Empty state shown when the RAW (unfiltered) bid list is empty.
/// Shows mascotte and a primary CTA to search a trip.
/// Vue plein écran (vide filtré, erreur) qu'on peut tirer pour recharger :
/// sans elle, une liste vide ou en erreur ne se rafraîchissait qu'en
/// quittant l'onglet.
class _RefreshableFill extends StatelessWidget {
  const _RefreshableFill({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(height: constraints.maxHeight, child: child),
        ),
      ),
    );
  }
}

class _RawEmptyView extends StatelessWidget {
  const _RawEmptyView({
    required this.onSearchTrip,
    this.externalLoadFailed = false,
    this.onRetryExternal,
  });

  final VoidCallback onSearchTrip;

  /// La lecture des colis hors Yadony a échoué : un message discret et
  /// « Réessayer » s'ajoutent sous l'état vide.
  final bool externalLoadFailed;
  final VoidCallback? onRetryExternal;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final empty =
        DonyEmptyState(
              title: context.l10n.shipmentEmptyTitle,
              description: context.l10n.shipmentEmptyDescription,
              mascotte: DonyMascotteType.assis,
              actionLabel: context.l10n.shipmentEmptySearchTripAction,
              onAction: onSearchTrip,
            )
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.04, curve: Curves.easeOutCubic);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: constraints.maxHeight,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xxl),
              child: externalLoadFailed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        empty,
                        const SizedBox(height: DonySpacing.base),
                        Text(
                          context.l10n.externalShipmentLoadFailed,
                          key: const Key('external-shipment-load-failed'),
                          textAlign: TextAlign.center,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: DonySpacing.sm),
                        DonyButton(
                          key: const Key('external-shipment-load-retry'),
                          label: context.l10n.commonRetry,
                          variant: DonyButtonVariant.secondary,
                          fullWidth: false,
                          onPressed: onRetryExternal,
                        ),
                      ],
                    )
                  : empty,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilteredEmptyView extends StatelessWidget {
  const _FilteredEmptyView({required this.onReset});
  final VoidCallback onReset;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('filter-x', size: 40, color: cs.outline),
            const SizedBox(height: DonySpacing.base),
            Text(
              context.l10n.shipmentFilteredEmptyMessage,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            DonyButton(
              label: context.l10n.listingResetFiltersButton,
              variant: DonyButtonVariant.secondary,
              fullWidth: false,
              onPressed: onReset,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final hPadding = DonyLayout.hPadding(context);
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        hPadding,
        DonySpacing.base,
        hPadding,
        DonySpacing.huge,
      ),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: DonySpacing.md),
      itemBuilder: (_, _) => const DonyUserCardSkeleton(),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: DonyIcon('wifi-off', size: 32, color: cs.error),
            ),
            const SizedBox(height: DonySpacing.lg),
            Text(
              context.l10n.shipmentLoadErrorTitle,
              style: tt.titleLarge?.copyWith(color: cs.onSurface),
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              message,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DonySpacing.xl),
            GestureDetector(
              onTap: () => context.read<BidBloc>().add(BidMyListRequested()),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.lg,
                  vertical: DonySpacing.md,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  context.l10n.commonRetry,
                  style: tt.labelLarge?.copyWith(color: cs.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
