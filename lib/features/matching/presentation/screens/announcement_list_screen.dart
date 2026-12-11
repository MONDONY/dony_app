import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/pinned_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_filter_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/utils/trip_group_list.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/trip_card.dart';
import 'package:dony/features/matching/presentation/widgets/trip_group_header.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// ── Status sort priority ──────────────────────────────────────────────────────

int _statusPriority(String status) => switch (status) {
  'DRAFT' => 0,
  'IN_PROGRESS' => 1,
  'ACTIVE' => 2,
  'FULL' => 3,
  'COMPLETED' => 4,
  'CANCELLED' => 5,
  _ => 6,
};

// ── Chip counts ───────────────────────────────────────────────────────────────

({int all, int draft, int active, int completed, int cancelled}) _counts(
  List<AnnouncementModel> list,
) {
  int d = 0, a = 0, c = 0, x = 0;
  for (final item in list) {
    if (item.status == 'DRAFT') {
      d++;
    } else if (item.status == 'ACTIVE' ||
        item.status == 'FULL' ||
        item.status == 'IN_PROGRESS') {
      a++;
    } else if (item.status == 'COMPLETED') {
      c++;
    } else if (item.status == 'CANCELLED') {
      x++;
    }
  }
  return (all: list.length, draft: d, active: a, completed: c, cancelled: x);
}

// ── Screen ────────────────────────────────────────────────────────────────────

class AnnouncementListScreen extends StatefulWidget {
  const AnnouncementListScreen({
    super.key,
    this.onSendParcel,
    this.showBackButton = false,
  });

  /// Si non nul, un bouton secondaire « Envoyer » apparaît dans l'en-tête,
  /// permettant au voyageur PRO d'accéder au flux expéditeur depuis Mes Trajets
  /// (modèle additif Phase 1).
  final VoidCallback? onSendParcel;

  /// Affiche un bouton retour dans l'en-tête quand l'écran est ouvert via
  /// `context.push` (depuis le hub Envoyer), et non comme racine d'onglet.
  final bool showBackButton;

  @override
  State<AnnouncementListScreen> createState() => _AnnouncementListScreenState();
}

class _AnnouncementListScreenState extends State<AnnouncementListScreen>
    with WidgetsBindingObserver {
  List<AnnouncementModel> _lastList = [];
  bool _tickerWasActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Au retour au premier plan, rafraîchir si cet onglet est visible — pour
    // que les statuts de trajet (bascule automatique côté serveur) soient à
    // jour sans avoir à changer d'onglet ni tirer pour rafraîchir.
    if (state == AppLifecycleState.resumed &&
        mounted &&
        TickerMode.valuesOf(context).enabled) {
      context.read<AnnouncementBloc>().add(AnnouncementListRequested());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = TickerMode.valuesOf(context).enabled;
    if (isActive && !_tickerWasActive) {
      context.read<AnnouncementBloc>().add(AnnouncementListRequested());
      // Pré-charge les négos pour alimenter le badge du bouton "Envoyer".
      context.read<NegotiationListBloc>().add(
        const NegotiationListFetchRequested(),
      );
    }
    _tickerWasActive = isActive;
  }

  Future<bool?> _confirmDeleteDialog(BuildContext ctx) {
    final l = ctx.l10n;
    return DonyDialog.show(
      ctx,
      title: l.listingDeleteTripConfirmTitle,
      message: l.listingDeleteTripAssociatedRequestsMessage,
      confirmLabel: l.commonDelete,
      variant: DonyDialogVariant.destructive,
      iconAsset: 'trash-2',
    );
  }

  /// Returns the filtered + sorted list from _lastList.
  /// Les étapes d'un même voyage restent groupées (FLUTTER-4D).
  List<AnnouncementModel> _filtered(
    TripFilterState filter,
    PinnedTripsState? pins,
  ) {
    return groupTripLegs(_sortedFiltered(filter, pins));
  }

  /// Épinglés d'abord (FLUTTER-FS), puis l'ordre habituel par statut et date.
  List<AnnouncementModel> _sortedFiltered(
    TripFilterState filter,
    PinnedTripsState? pins,
  ) {
    int pinRank(AnnouncementModel a) => (pins?.isPinned(a.id) ?? false) ? 0 : 1;
    return _lastList
        .where(
          (a) =>
              filter.matchesStatus(a.status) &&
              filter.matchesQuery(a.departureCity, a.arrivalCity),
        )
        .toList()
      ..sort((a, b) {
        final pinCmp = pinRank(a).compareTo(pinRank(b));
        if (pinCmp != 0) {
          return pinCmp;
        }
        final pCmp = _statusPriority(
          a.status,
        ).compareTo(_statusPriority(b.status));
        if (pCmp != 0) {
          return pCmp;
        }
        return a.departureDate.compareTo(b.departureDate);
      });
  }

  void _togglePin(PinnedTripsCubit cubit, String id) {
    final willPin = !cubit.state.isPinned(id);
    cubit.toggle(id);
    final l = context.l10n;
    DonySnackbar.show(
      context,
      message: willPin ? l.tripPinnedSnackbar : l.tripUnpinnedSnackbar,
    );
  }

  Future<void> _createTrip() async {
    // Passe par l'écran d'intro (conditions + responsabilités) : c'est lui qui
    // ouvre le formulaire une fois l'identité vérifiée. Le modal vidéo de
    // l'admin posé devant ce formulaire passe d'abord, s'il y en a un.
    final proceed = await VideoModalGate.before(
      context,
      VideoModalTrigger.publishTrip,
    );
    if (!proceed || !mounted) return;
    await context.push('/trips/publish-intro');
    // Rafraîchit au retour : un trajet a pu être créé depuis le formulaire
    // ouvert par l'intro.
    if (mounted) {
      context.read<AnnouncementBloc>().add(AnnouncementListRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final hPad = DonyLayout.hPadding(context);

    return Scaffold(
      // ── Permanent header: title + action pills ──────────────────────────
      appBar: _HeaderBar(
        onSendParcel: widget.onSendParcel,
        onCreateTrip: _createTrip,
        showBackButton: widget.showBackButton,
        sendParcelBadge: widget.onSendParcel != null
            ? context.select<NegotiationListBloc, int>(
                (b) => b.state.activeCount,
              )
            : 0,
        hPad: hPad,
        tt: tt,
        cs: cs,
      ),
      // ── Content ─────────────────────────────────────────────────────────
      body: BlocConsumer<AnnouncementBloc, AnnouncementState>(
        listener: (context, state) {
          if (state is AnnouncementListLoaded) {
            // Un trajet terminé, annulé ou supprimé perd son épingle.
            context.read<PinnedTripsCubit?>()?.syncWith(state.announcements);
          }
          if (state is AnnouncementDeleted) {
            context.read<AnnouncementBloc>().add(AnnouncementListRequested());
          } else if (state is AnnouncementError && _lastList.isNotEmpty) {
            // Pas de re-fetch automatique ici : si le serveur reste en erreur,
            // relancer AnnouncementListRequested depuis ce listener boucle à
            // l'infini (error → fetch → error…). Le pull-to-refresh suffit.
            ErrorPresenter.show(context, state.error);
          }
        },
        builder: (context, state) {
          if (state is AnnouncementListLoaded) {
            _lastList = state.announcements;
          }

          // ── Full-screen loading / error ───────────────────────────────────
          if ((state is AnnouncementLoading || state is AnnouncementInitial) &&
              _lastList.isEmpty) {
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(
                hPad,
                DonySpacing.lg,
                hPad,
                DonySpacing.huge,
              ),
              itemCount: 4,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: DonySpacing.md),
              itemBuilder: (_, _) => const DonyTripCardSkeleton(),
            );
          }

          if (state is AnnouncementError && _lastList.isEmpty) {
            return _ErrorView(
              message: ErrorPresenter.resolve(
                state.error,
                l10n: context.l10n,
              ).message,
            );
          }

          final counts = _counts(_lastList);

          // Facultatif : sans cubit (hôte isolé), pas d'épingle, liste intacte.
          final pinCubit = context.watch<PinnedTripsCubit?>();
          final pins = pinCubit?.state;

          return BlocBuilder<TripFilterCubit, TripFilterState>(
            builder: (context, filterState) {
              final filtered = _filtered(filterState, pins);
              final chips = _buildChips(
                counts,
                cs,
                filterState.filter,
                context.l10n,
              );

              return RefreshIndicator(
                color: cs.primary,
                onRefresh: () async {
                  final bloc = context.read<AnnouncementBloc>();
                  bloc.add(AnnouncementListRequested());
                  // Garde le spinner actif jusqu'au rechargement réel de la
                  // liste (sinon il disparaît avant l'arrivée des données).
                  await bloc.stream.firstWhere(
                    (s) =>
                        s is AnnouncementListLoaded || s is AnnouncementError,
                  );
                },
                child: CustomScrollView(
                  slivers: [
                    // ── Search + Chips (masked when list is empty) ──────────
                    if (_lastList.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            hPad,
                            DonySpacing.lg,
                            hPad,
                            0,
                          ),
                          child: ActivitySearchField(
                            hint: context.l10n.listingSearchDestinationHint,
                            onChanged: (v) =>
                                context.read<TripFilterCubit>().setQuery(v),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            hPad,
                            DonySpacing.md,
                            hPad,
                            0,
                          ),
                          child: StatusChipsRow<TripStatusFilter>(
                            chips: chips,
                            selected: filterState.filter,
                            onSelected: (value) {
                              if (value != filterState.filter) {
                                context.read<TripFilterCubit>().setFilter(
                                  value,
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ],

                    // ── List or empty state ─────────────────────────────────
                    if (filtered.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyView(
                          rawListEmpty: _lastList.isEmpty,
                          activeFilter: filterState.filter,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          hPad,
                          DonySpacing.lg,
                          hPad,
                          100 + MediaQuery.paddingOf(context).bottom,
                        ),
                        sliver: SliverList.separated(
                          itemCount: filtered.length,
                          // Étapes d'un même voyage rapprochées (FLUTTER-4D).
                          separatorBuilder: (context, idx) => SizedBox(
                            height: continuesTripGroup(filtered, idx)
                                ? DonySpacing.sm
                                : DonySpacing.md,
                          ),
                          itemBuilder: (context, i) {
                            final item = filtered[i];
                            final isCancelled = item.status == 'CANCELLED';

                            return Dismissible(
                              key: ValueKey(item.id),
                              direction: isCancelled
                                  ? DismissDirection.endToStart
                                  : DismissDirection.none,
                              confirmDismiss: isCancelled
                                  ? (_) => _confirmDeleteDialog(context)
                                  : null,
                              onDismissed: (_) {
                                context.read<AnnouncementBloc>().add(
                                  AnnouncementDeleteRequested(item.id),
                                );
                              },
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(
                                  right: DonySpacing.xl,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.error,
                                  borderRadius: BorderRadius.circular(
                                    DonyRadius.tripCard,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    DonyIcon(
                                      'trash',
                                      color: cs.onError,
                                      size: 26,
                                    ),
                                    const SizedBox(height: DonySpacing.xs),
                                    Text(
                                      context.l10n.commonDelete,
                                      style: tt.labelMedium?.copyWith(
                                        color: cs.onError,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              child: _withTripGroup(
                                filtered,
                                i,
                                TripCard(
                                  key: ValueKey(item.id),
                                  announcement: item,
                                  index: i,
                                  pinned:
                                      pinCubit != null &&
                                          PinnedTripsCubit.canPin(item)
                                      ? pins!.isPinned(item.id)
                                      : null,
                                  onTogglePin: pinCubit == null
                                      ? null
                                      : () => _togglePin(pinCubit, item.id),
                                  onTap: () async {
                                    await context.push<bool>(
                                      '/announcements/${item.id}/trip',
                                      extra: item,
                                    );
                                    if (context.mounted) {
                                      context.read<AnnouncementBloc>().add(
                                        AnnouncementListRequested(),
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<StatusChipData<TripStatusFilter>> _buildChips(
    ({int all, int draft, int active, int completed, int cancelled}) counts,
    ColorScheme cs,
    TripStatusFilter currentFilter,
    AppLocalizations l,
  ) {
    return [
      StatusChipData(
        label: l.listingFilterAllChip,
        value: TripStatusFilter.all,
        count: counts.all,
      ),
      if (counts.draft > 0)
        StatusChipData(
          label: l.listingFilterDraftsChip,
          value: TripStatusFilter.draft,
          count: counts.draft,
          dotColor: cs.warning,
        ),
      StatusChipData(
        label: l.listingFilterActiveChip,
        value: TripStatusFilter.active,
        count: counts.active,
        dotColor: cs.success,
      ),
      StatusChipData(
        label: l.listingFilterCompletedChip,
        value: TripStatusFilter.completed,
        count: counts.completed,
        dotColor: DonyColors.neutral400,
      ),
      if (counts.cancelled > 0)
        StatusChipData(
          label: l.listingFilterCancelledChip,
          value: TripStatusFilter.cancelled,
          count: counts.cancelled,
          dotColor: cs.error,
        ),
    ];
  }
}

// ── Header AppBar (title + action pills) ──────────────────────────────────────

class _HeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const _HeaderBar({
    required this.onSendParcel,
    required this.onCreateTrip,
    required this.showBackButton,
    required this.hPad,
    required this.tt,
    required this.cs,
    this.sendParcelBadge = 0,
  });

  final VoidCallback? onSendParcel;
  final VoidCallback onCreateTrip;
  final bool showBackButton;
  final double hPad;
  final TextTheme tt;
  final ColorScheme cs;
  final int sendParcelBadge;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      color: cs.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: kToolbarHeight,
              child: Padding(
                // Même anatomie que l'en-tête de « Mes colis » : le retour
                // près du bord, le titre prend la place qui reste.
                padding: EdgeInsets.only(
                  left: showBackButton ? DonySpacing.xs : hPad,
                  right: DonySpacing.base,
                ),
                child: Row(
                  children: [
                    if (showBackButton) ...[
                      const DonyAppBarBackButton(key: Key('activites-back')),
                      const SizedBox(width: DonySpacing.xs),
                    ],
                    // Le grand titre rétrécit plutôt que de pousser les
                    // boutons hors de l'écran.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l.listingHeaderTitle,
                          maxLines: 1,
                          style: DonyTypography.tabTitle.copyWith(
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ),
                    // Header maison (pas de DonyAppBar) : le scarabée de
                    // signalement se pose à la main, à gauche des pastilles
                    // d'action.
                    const DonyFeedbackButton(),
                    const SizedBox(width: DonySpacing.xs),
                    if (onSendParcel != null) ...[
                      HeaderPill(
                        key: const Key('send-parcel-btn'),
                        label: l.commonSend,
                        iconAsset: 'package',
                        style: HeaderPillStyle.warm,
                        badge: sendParcelBadge,
                        onTap: onSendParcel!,
                      ),
                      const SizedBox(width: DonySpacing.xs),
                    ],
                    HeaderPill(
                      label: l.listingNewTripPill,
                      onTap: onCreateTrip,
                    ),
                  ],
                ),
              ),
            ),
            Container(height: 1, color: cs.outline),
          ],
        ),
      ),
    );
  }
}

// ── Empty / Error views ───────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DonyIcon('wifi-off', size: 56, color: cs.outline),
            const SizedBox(height: DonySpacing.base),
            Text(
              l.listingLoadErrorTitle,
              style: tt.titleLarge?.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              message,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DonySpacing.xl),
            OutlinedButton.icon(
              icon: const DonyIcon('refresh-cw'),
              label: Text(l.commonRetry),
              onPressed: () => context.read<AnnouncementBloc>().add(
                AnnouncementListRequested(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool rawListEmpty;
  final TripStatusFilter activeFilter;

  const _EmptyView({required this.rawListEmpty, required this.activeFilter});

  String _title(AppLocalizations l) => rawListEmpty
      ? l.listingEmptyNoTripsTitle
      : switch (activeFilter) {
          TripStatusFilter.draft => l.listingEmptyDraftTitle,
          TripStatusFilter.active => l.listingEmptyActiveTitle,
          TripStatusFilter.completed => l.listingEmptyCompletedTitle,
          TripStatusFilter.cancelled => l.listingEmptyCancelledTitle,
          TripStatusFilter.all => l.listingEmptyAllTitle,
        };

  String _description(AppLocalizations l) => rawListEmpty
      ? l.listingEmptyNoTripsDesc
      : switch (activeFilter) {
          TripStatusFilter.draft => l.listingEmptyDraftDesc,
          TripStatusFilter.active => l.listingEmptyActiveDesc,
          TripStatusFilter.completed => l.listingEmptyCompletedDesc,
          TripStatusFilter.cancelled => l.listingEmptyCancelledDesc,
          TripStatusFilter.all => l.listingEmptyAllDesc,
        };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyEmptyState(
      mascotte: DonyMascotteType.assis,
      title: _title(l),
      description: _description(l),
      iconAsset: 'plane-takeoff',
    );
  }
}

/// Habille la carte d'une étape (FLUTTER-4D) : en-tête du voyage sur la
/// première, pastille « Étape i/n » sur chacune.
Widget _withTripGroup(List<AnnouncementModel> items, int i, Widget card) {
  final item = items[i];
  if (!item.isTripLeg) return card;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (startsTripGroup(items, i))
        TripGroupHeader(route: tripGroupRoute(items, item.tripGroupId!)),
      if (item.tripLegIndex != null && item.tripLegCount != null)
        Padding(
          padding: const EdgeInsets.only(bottom: DonySpacing.xs),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TripLegBadge(
              index: item.tripLegIndex!,
              count: item.tripLegCount!,
            ),
          ),
        ),
      card,
    ],
  );
}
