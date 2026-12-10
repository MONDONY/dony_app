import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/external_parcel_search.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_owner_sheet.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_share_sheet.dart';
import 'package:dony/features/external_parcels/presentation/widgets/trip_external_parcels_scope.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_list_filter_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/open_trip_validation.dart';
import 'package:dony/features/matching/presentation/widgets/bid_list/bid_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_list/bid_list_chrome.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

// ── Status constants (demandes « à traiter ») ─────────────────────────────────
const _kPending = 'PENDING';
const _kPaymentEscrowed = 'PAYMENT_ESCROWED';

// ─────────────────────────────────────────────────────────────────────────────
// BidListScreen — liste des demandes reçues sur une annonce (vue voyageur).
// Un seul écran : les demandes acceptées / en cours / clôturées, avec recherche
// et filtres. Les demandes « à traiter » (en attente) sont accessibles via le
// bouton de l'app bar → PendingBidsScreen.
// ─────────────────────────────────────────────────────────────────────────────

class BidListScreen extends StatelessWidget {
  final String announcementId;
  final String? departureCityCode;
  final String? arrivalCityCode;
  final DateTime? departureDate;

  /// Conservé pour compatibilité de route. Ignoré depuis la suppression des
  /// onglets (un seul écran désormais).
  final int initialTabIndex;

  /// Titre de l'app bar. « Demandes » par défaut ; « Colis » quand l'écran est
  /// ouvert depuis le bouton « Colis » du détail trajet.
  final String title;

  /// La fonction « colis hors Yadony » est allumée pour ce trajet
  /// (`tripExternalParcelsOn` sur sa fiche, posé par l'appelant qui la tient) :
  /// l'écran lit alors ses colis hors Yadony et les montre avec les autres.
  /// Faux (défaut, route sans la fiche) : liste inchangée, rien n'est lu.
  final bool externalParcels;

  /// Statut du trajet (`ACTIVE`, `FULL`, `IN_PROGRESS`…), posé par l'appelant
  /// avec [externalParcels] : le détail d'un colis hors Yadony n'y propose
  /// « Annuler le colis » que tant que le trajet n'est pas parti. Absent :
  /// l'annulation n'est pas proposée.
  final String? tripStatus;

  const BidListScreen({
    super.key,
    required this.announcementId,
    this.departureCityCode,
    this.arrivalCityCode,
    this.departureDate,
    this.externalParcels = false,
    this.tripStatus,
    this.initialTabIndex = 0,
    this.title =
        'Demandes', // i18n-ignore: repli const, le router fournit toujours un titre traduit
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              getIt<BidBloc>()..add(BidListRequested(announcementId)),
        ),
        BlocProvider(create: (_) => getIt<BidListFilterCubit>()),
        if (externalParcels)
          BlocProvider(
            create: (_) =>
                getIt<TripExternalParcelsCubit>()..load(announcementId),
          ),
      ],
      child: _BidListView(
        announcementId: announcementId,
        departureCityCode: departureCityCode,
        arrivalCityCode: arrivalCityCode,
        departureDate: departureDate,
        title: title,
        tripStatus: tripStatus,
      ),
    );
  }
}

/// Variante de test : `BidBloc` doit être fourni par le contexte parent.
/// `BidListFilterCubit` est créé ici (Cubit déterministe). Utilisé en tests.
@visibleForTesting
class BidListScreenTesting extends StatelessWidget {
  final String announcementId;
  final String? departureCityCode;
  final String? arrivalCityCode;
  final DateTime? departureDate;
  final String title;

  const BidListScreenTesting({
    super.key,
    required this.announcementId,
    this.departureCityCode,
    this.arrivalCityCode,
    this.departureDate,
    this.title =
        'Demandes', // i18n-ignore: repli const, le router fournit toujours un titre traduit
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BidListFilterCubit(),
    child: _BidListView(
      announcementId: announcementId,
      departureCityCode: departureCityCode,
      arrivalCityCode: arrivalCityCode,
      departureDate: departureDate,
      title: title,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// _BidListView — app bar (titre + bouton À traiter + Scanner) + liste
// ─────────────────────────────────────────────────────────────────────────────

class _BidListView extends StatelessWidget {
  final String announcementId;
  final String? departureCityCode;
  final String? arrivalCityCode;
  final DateTime? departureDate;
  final String title;
  final String? tripStatus;

  const _BidListView({
    required this.announcementId,
    this.departureCityCode,
    this.arrivalCityCode,
    this.departureDate,
    this.tripStatus,
    this.title =
        'Demandes', // i18n-ignore: repli const, le router fournit toujours un titre traduit
  });

  String _buildSubtitle(BuildContext context) {
    final parts = <String>[];
    if (departureCityCode != null && arrivalCityCode != null) {
      parts.add('$departureCityCode → $arrivalCityCode');
    }
    if (departureDate != null) {
      parts.add(_formatDepartureDate(context, departureDate!));
    }
    return parts.join(' · ');
  }

  // fr : garde le motif fixe d'origine (« mar. 6 octobre »). en : aucun
  // squelette intl ne rend « jour abrégé + jour + mois complet, sans année » ;
  // MMMMEEEEd (jour de semaine en toutes lettres) donne « Tuesday, October 6 »,
  // rendu naturel en anglais même s'il diffère de l'abréviation française.
  // Locale lue depuis le contexte (jamais AppL10n.localeName dans un widget).
  String _formatDepartureDate(BuildContext context, DateTime date) {
    final locale = context.l10n.localeName;
    if (locale == 'fr') {
      return DateFormat('EEE d MMMM', locale).format(date);
    }
    return DateFormat.MMMMEEEEd(locale).format(date);
  }

  /// « Lire le QR » : Suivi › Valider sur ce trajet, poussé par-dessus la
  /// liste (YADONY-FLUTTER-PROD-1S). Le retour ramène ici, liste rechargée :
  /// un colis validé a pu changer de statut.
  Future<void> _openTripValidation(BuildContext context) async {
    await pushTripValidation(context, announcementId);
    if (context.mounted) {
      context.read<BidBloc>().add(BidListRequested(announcementId));
    }
  }

  Future<void> _openPending(BuildContext context) async {
    await context.push('/announcements/$announcementId/bids/pending');
    if (context.mounted) {
      context.read<BidBloc>().add(BidListRequested(announcementId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final subtitle = _buildSubtitle(context);

    return BlocConsumer<BidBloc, BidState>(
      listener: (context, state) {
        if (state is BidNotFound) {
          DonySnackbar.show(
            context,
            message: context.l10n.listingAnnouncementGoneMessage,
            type: DonySnackbarType.warning,
          );
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        }
      },
      builder: (context, state) {
        final allBids = state is BidListLoaded ? state.bids : <BidModel>[];
        final pendingCount = allBids
            .where(
              (b) => b.status == _kPending || b.status == _kPaymentEscrowed,
            )
            .length;
        final acceptedBids = allBids.where(isAcceptedTabBid).toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: cs.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
            leading: const DonyAppBarBackButton(),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: tt.headlineLarge),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: DonySpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pendingCount > 0) ...[
                      _PendingTodoButton(
                        count: pendingCount,
                        onTap: () => _openPending(context),
                      ),
                      const SizedBox(width: DonySpacing.sm),
                    ],
                    _ScannerChipButton(
                      onTap: () => _openTripValidation(context),
                    ),
                  ],
                ),
              ),
              const DonyFeedbackButton(),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: cs.outline, height: 1),
            ),
          ),
          body: _buildBody(context, state, acceptedBids),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    BidState state,
    List<BidModel> acceptedBids,
  ) {
    if (state is BidLoading) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.lg,
          DonySpacing.lg,
          DonySpacing.huge,
        ),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: DonySpacing.md),
        itemBuilder: (_, _) => const DonyUserCardSkeleton(),
      );
    }

    if (state is BidError) {
      return BidListErrorView(
        message: ErrorPresenter.resolve(
          state.error,
          l10n: context.l10n,
        ).message,
        onRetry: () =>
            context.read<BidBloc>().add(BidListRequested(announcementId)),
      );
    }

    if (state is BidListLoaded) {
      return _AcceptedList(
        acceptedBids: acceptedBids,
        announcementId: announcementId,
        tripStatus: tripStatus,
      );
    }

    return const SizedBox.shrink();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PendingTodoButton — pill « À traiter » + badge compteur (app bar)
// ─────────────────────────────────────────────────────────────────────────────

class _PendingTodoButton extends StatelessWidget {
  const _PendingTodoButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Semantics(
      button: true,
      label: l.bidListRequestsToReview(count),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md,
            vertical: DonySpacing.xs,
          ),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(DonyRadius.full),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DonyIcon('inbox', size: 16, color: cs.primary),
              const SizedBox(width: DonySpacing.xs),
              Text(
                l.bidListFilterToReview,
                style: tt.labelMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: DonySpacing.xs),
              Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.xs,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: tt.labelSmall?.copyWith(
                    color: cs.onPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _AcceptedList — recherche + filtre + liste des demandes acceptées / clôturées
// ─────────────────────────────────────────────────────────────────────────────

class _AcceptedList extends StatefulWidget {
  final List<BidModel> acceptedBids;
  final String announcementId;

  /// Statut du trajet, pour le détail d'un colis hors Yadony.
  final String? tripStatus;
  const _AcceptedList({
    required this.acceptedBids,
    required this.announcementId,
    this.tripStatus,
  });

  @override
  State<_AcceptedList> createState() => _AcceptedListState();
}

class _AcceptedListState extends State<_AcceptedList> {
  /// L'animation en cascade ne se joue qu'au premier affichage de la liste,
  /// jamais à chaque frappe de recherche (sinon scintillement).
  bool _hasAnimatedOnce = false;

  @override
  Widget build(BuildContext context) {
    // Colis hors Yadony du trajet (cubit fourni par la route quand la fonction
    // est allumée) : leurs cartes suivent celles des colis Yadony. Sans cubit,
    // ou sans colis, la liste est celle d'avant.
    return TripExternalParcelsBuilder(
      builder: (context, external, externalCubit) =>
          _buildList(context, external.parcels, external.busyId, externalCubit),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ExternalParcel> externalParcels,
    String? busyExternalId,
    TripExternalParcelsCubit? externalCubit,
  ) {
    if (widget.acceptedBids.isEmpty && externalParcels.isEmpty) {
      final l = context.l10n;
      return DonyEmptyState(
        mascotte: DonyMascotteType.assis,
        title: l.bidListEmptyAcceptedTitle,
        description: l.bidListEmptyAcceptedDescription,
      ).animate().fadeIn(duration: 300.ms);
    }

    return BlocBuilder<BidListFilterCubit, BidListFilterState>(
      builder: (context, filter) {
        final queryFiltered = widget.acceptedBids
            .where((b) => bidMatchesQuery(b, filter.query))
            .toList();
        final externalFiltered = externalParcelsMatching(
          externalParcels,
          filter.query,
        );
        final allCount = queryFiltered.length + externalFiltered.length;
        final activeCount =
            queryFiltered.where(isActiveBid).length +
            externalFiltered.where((p) => p.status.isOpen).length;
        final closedCount =
            queryFiltered.where(isClosedBid).length +
            externalFiltered.where((p) => p.status.isClosed).length;

        List<BidModel> displayed;
        List<ExternalParcel> displayedExternal;
        switch (filter.filter) {
          case AcceptedStatusFilter.all:
            displayed = queryFiltered;
            displayedExternal = externalFiltered;
          case AcceptedStatusFilter.active:
            displayed = queryFiltered.where(isActiveBid).toList();
            displayedExternal = externalFiltered
                .where((p) => p.status.isOpen)
                .toList();
          case AcceptedStatusFilter.closed:
            displayed = queryFiltered.where(isClosedBid).toList();
            displayedExternal = externalFiltered
                .where((p) => p.status.isClosed)
                .toList();
        }
        displayed.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        // Les plus récents d'abord, comme les colis Yadony.
        displayedExternal = [...displayedExternal]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final animate = !_hasAnimatedOnce;
        if (animate) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _hasAnimatedOnce = true;
          });
        }

        final hp = DonyLayout.hPadding(context);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            hp,
            DonySpacing.base,
            hp,
            DonySpacing.huge,
          ),
          children: [
            const _BidSearchField(),
            const SizedBox(height: DonySpacing.md),
            _StatusFilterChips(
              active: filter.filter,
              allCount: allCount,
              activeCount: activeCount,
              closedCount: closedCount,
            ),
            const SizedBox(height: DonySpacing.base),
            if (displayed.isEmpty && displayedExternal.isEmpty)
              _SearchEmptyState(query: filter.query)
            else ...[
              for (var i = 0; i < displayed.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom:
                        i == displayed.length - 1 && displayedExternal.isEmpty
                        ? 0
                        : DonySpacing.md,
                  ),
                  child: _maybeAnimate(
                    animate,
                    i,
                    BidCard(
                      bid: displayed[i],
                      isProcessing: false,
                      query: filter.query,
                      onTap: () => _openDetail(context, displayed[i]),
                    ),
                  ),
                ),
              for (var i = 0; i < displayedExternal.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == displayedExternal.length - 1
                        ? 0
                        : DonySpacing.md,
                  ),
                  child: _maybeAnimate(
                    animate,
                    displayed.length + i,
                    ExternalParcelCard(
                      key: Key('bid-list-external-${displayedExternal[i].id}'),
                      parcel: displayedExternal[i],
                      busy: busyExternalId == displayedExternal[i].id,
                      query: filter.query,
                      onDelivered: externalCubit == null
                          ? null
                          : () => externalCubit.act(
                              displayedExternal[i].id,
                              ExternalParcelAction.deliver,
                            ),
                      onNotify: () => openExternalParcelShare(
                        context,
                        displayedExternal[i],
                        arrival: true,
                      ),
                      // Détail : rendre, annuler, livrer, prévenir. Le trajet
                      // est relu par l'écran du trajet au retour de la liste
                      // (`openTripParcelsList`), les kilos y sont mis à jour.
                      onTap: externalCubit == null
                          ? null
                          : () => unawaited(
                              openExternalParcelOwnerDetail(
                                context,
                                parcel: displayedExternal[i],
                                cubit: externalCubit,
                                tripStatus: widget.tripStatus,
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _maybeAnimate(bool animate, int index, Widget card) {
    if (!animate) return card;
    return card
        .animate(delay: Duration(milliseconds: index * 60))
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
  }

  // Recharge la liste au retour du détail : le statut d'un bid accepté peut
  // évoluer (confirmation de présence, scan, annulation) et l'écran doit se
  // mettre à jour seul (règle CLAUDE.md — rafraîchissement après navigation).
  Future<void> _openDetail(BuildContext context, BidModel bid) async {
    await context.push('/bids/${bid.id}', extra: bid);
    if (context.mounted) {
      context.read<BidBloc>().add(BidListRequested(widget.announcementId));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _BidSearchField — barre de recherche (nom / n° de suivi)
// ─────────────────────────────────────────────────────────────────────────────

class _BidSearchField extends StatelessWidget {
  const _BidSearchField();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BidListFilterCubit>();
    return DonySearchField(
      hint: context.l10n.bidListSearchHint,
      onChanged: cubit.setQuery,
      onClear: () => cubit.setQuery(''),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _StatusFilterChips — chips Tous / Actifs / Clôturés
// ─────────────────────────────────────────────────────────────────────────────

class _StatusFilterChips extends StatelessWidget {
  final AcceptedStatusFilter active;
  final int allCount;
  final int activeCount;
  final int closedCount;

  const _StatusFilterChips({
    required this.active,
    required this.allCount,
    required this.activeCount,
    required this.closedCount,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BidListFilterCubit>();
    final l = context.l10n;
    return Wrap(
      spacing: DonySpacing.sm,
      runSpacing: DonySpacing.sm,
      children: [
        DonyChip(
          label: l.bidListChipAll(allCount),
          selected: active == AcceptedStatusFilter.all,
          onTap: () => cubit.setFilter(AcceptedStatusFilter.all),
        ),
        DonyChip(
          label: l.bidListChipActive(activeCount),
          selected: active == AcceptedStatusFilter.active,
          onTap: () => cubit.setFilter(AcceptedStatusFilter.active),
        ),
        DonyChip(
          label: l.bidListChipClosed(closedCount),
          selected: active == AcceptedStatusFilter.closed,
          onTap: () => cubit.setFilter(AcceptedStatusFilter.closed),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SearchEmptyState — état vide quand recherche/filtre sans résultat
// ─────────────────────────────────────────────────────────────────────────────

class _SearchEmptyState extends StatelessWidget {
  final String query;
  const _SearchEmptyState({required this.query});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final hasQuery = query.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xxl),
      child: Column(
        children: [
          hasQuery
              ? DonyIcon('search-x', size: 44, color: cs.outlineVariant)
              : const DonyEmoji.parcel(size: 44),
          const SizedBox(height: DonySpacing.md),
          Text(
            hasQuery ? l.bidListNoResultTitle : l.bidListEmptyShipmentsTitle,
            style: tt.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            hasQuery
                ? l.bidListNoResultDescription(query.trim())
                : l.bidListEmptyShipmentsDescription,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ScannerChipButton — chip QR scanner dans l'AppBar
// ─────────────────────────────────────────────────────────────────────────────

class _ScannerChipButton extends StatelessWidget {
  const _ScannerChipButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.md,
          vertical: DonySpacing.xs,
        ),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(DonyRadius.full),
          border: Border.all(color: cs.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('scan-line', size: 16, color: cs.onSurface),
            const SizedBox(width: DonySpacing.xs),
            Text(
              context.l10n.bidListScanChipLabel,
              style: tt.labelMedium?.copyWith(color: cs.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
