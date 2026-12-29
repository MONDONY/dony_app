import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/data/models/nego_entry.dart';
import 'package:dony/features/package_request/data/models/negotiation_message.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/thread_pricing.dart';
import 'package:dony/features/package_request/presentation/widgets/commission_settlement_sheet.dart';
import 'package:dony/features/package_request/presentation/widgets/nego_archive_actions.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/linked_trip_card.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_hero_card.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_message_bubble.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_state_cta_bar.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/trip_detail_bottom_sheet.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_gap_notice.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class NegotiationThreadScreen extends StatelessWidget {
  const NegotiationThreadScreen({
    required this.threadId,
    required this.viewerUserId,
    super.key,
  });
  final String threadId;
  final String viewerUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<NegotiationBloc>()..add(NegotiationFetchRequested(threadId)),
      // Archiver / supprimer un fil terminé passe par la liste partagée ;
      // l'issue est commentée ici, puis on revient à la liste.
      child: NegoArchiveDetailListener(
        kind: NegoEntryKind.request,
        id: threadId,
        child: _ThreadView(threadId: threadId, viewerUserId: viewerUserId),
      ),
    );
  }
}

class _ThreadView extends StatefulWidget {
  const _ThreadView({required this.threadId, required this.viewerUserId});
  final String threadId;
  final String viewerUserId;

  @override
  State<_ThreadView> createState() => _ThreadViewState();
}

class _ThreadViewState extends State<_ThreadView> {
  String get threadId => widget.threadId;
  String get viewerUserId => widget.viewerUserId;

  // Dernier thread chargé avec succès. Des états ponctuels comme
  // NegotiationCommissionInsufficientWallet / ...Settled / ...Declined ne
  // portent pas de thread rafraîchi (juste un id, des montants) : sans ce
  // repli, l'écran retombait sur `thread == null` → CircularProgressIndicator
  // (animation indéterminée qui ne se stabilise jamais) pile pendant qu'une
  // sheet s'ouvre par-dessus, ce qui est à la fois moche à l'écran et fait
  // boucler `pumpAndSettle()` à l'infini dans les tests. On garde donc le
  // dernier thread connu tant qu'aucun état plus récent n'en fournit un neuf.
  NegotiationThread? _lastThread;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NegotiationBloc, NegotiationState>(
      listener: (ctx, state) {
        final l = ctx.l10n;
        if (state is NegotiationLoaded) {
          getIt<NegotiationListBloc>().add(
            const NegotiationListRefreshRequested(),
          );
        }
        if (state is NegotiationError) {
          ErrorPresenter.show(ctx, state.error);
        }
        if (state is NegotiationRejected) {
          DonySnackbar.show(
            ctx,
            message: state.cancelled
                ? l.negotiationEndedSnackbar
                : l.negotiationRejectedSnackbar,
            type: DonySnackbarType.warning,
          );
          ctx.pop();
        }
        // Solde insuffisant pour régler la commission Yadony : la sheet gère
        // elle-même la recharge / le paiement par carte et rappelle
        // NegotiationSettleCommissionRequested via onRetry.
        if (state is NegotiationCommissionInsufficientWallet) {
          showCommissionSettlementSheet(
            ctx,
            requiredCommission: state.requiredCommission,
            availableBalance: state.availableBalance,
            hasCard: state.hasCard,
            currency: state.currency ?? 'EUR',
            breakdown: state.breakdown,
            bidCurrency: state.bidCurrency,
            alternatives: state.alternatives,
            fundingDetail: state.fundingDetail,
            onRetry: ({required useCard, fundingCurrency}) =>
                ctx.read<NegotiationBloc>().add(
                  NegotiationSettleCommissionRequested(
                    state.threadId,
                    useCard: useCard,
                    fundingCurrency: fundingCurrency,
                  ),
                ),
          );
        }
        // Commission réglée : l'accord est scellé. On recharge le fil pour
        // afficher l'état ACCEPTED réel (l'état émis par le bloc ne porte que
        // l'id, pas le thread rafraîchi), et on le confirme par un écran de
        // succès plutôt qu'une snackbar furtive que le voyageur, de retour
        // d'une recharge de portefeuille, n'avait pas le temps de lire
        // (FLUTTER-7N). Le fil se recharge dessous pendant ce temps.
        if (state is NegotiationCommissionSettled) {
          ctx.read<NegotiationBloc>().add(
            NegotiationFetchRequested(state.threadId),
          );
          unawaited(
            ctx.push('/negotiations/${state.threadId}/commission-settled'),
          );
        }
        // Renoncement confirmé : la demande est aussitôt libérée pour un
        // autre voyageur, rien à faire de plus ici.
        if (state is NegotiationCommissionDeclined) {
          DonySnackbar.show(
            ctx,
            message: l.negotiationGaveUpParcelSnackbar,
            type: DonySnackbarType.warning,
          );
          ctx.pop();
        }
      },
      builder: (context, state) {
        if (state is NegotiationLoaded) {
          _lastThread = state.thread;
        }
        if (state is NegotiationActionInProgress) {
          _lastThread = state.thread;
        }
        // Refreshed thread from a successful nudge (canNudge now false) — the
        // snackbar itself is shown locally by ThreadStateCtaBar.
        if (state is NegotiationNudgeSent) {
          _lastThread = state.thread;
        }
        // Tout autre état ponctuel (erreur, rejet, solde insuffisant,
        // commission réglée/déclinée…) ne porte pas de thread neuf : on garde
        // le dernier connu plutôt que de retomber sur un spinner.
        final thread = _lastThread;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          // L'écran n'a aucun champ texte : le clavier ne s'ouvre que pour la
          // sheet de contre-offre, posée par-dessus. Sans ce drapeau, le body
          // rétrécissait derrière elle et la colonne fixe (en-tête, tuto,
          // trajet, barre d'action) débordait de 77 px (FLUTTER-WK).
          resizeToAvoidBottomInset: false,
          appBar: _buildAppBar(context, thread),
          body: thread == null
              ? const DonyChatSkeleton()
              : _LoadedView(
                  thread: thread,
                  viewerUserId: viewerUserId,
                  actionInProgress: state is NegotiationActionInProgress,
                ),
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext context, NegotiationThread? thread) {
    final cs = Theme.of(context).colorScheme;
    return AppBar(
      backgroundColor: cs.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.base,
          0,
          DonySpacing.sm,
          0,
        ),
        child: Row(
          children: [
            DonyAppBarBackButton(
              // Arrivée possible via go() (écran de succès post-acceptation) :
              // la pile est alors vide, pop() lèverait "nothing to pop".
              onBack: () => context.canPop()
                  ? context.pop()
                  : context.go('/negotiations'),
            ),
            const SizedBox(width: DonySpacing.sm + 2),
            if (thread != null) ...[
              Expanded(
                child: _PartnerTitle(
                  thread: thread,
                  viewerUserId: viewerUserId,
                ),
              ),
            ] else ...[
              Text(
                context.l10n.negotiationFallbackTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (_canEndNegotiation(thread))
          Padding(
            padding: const EdgeInsets.only(right: DonySpacing.sm),
            child: PopupMenuButton<String>(
              icon: DonyIcon('ellipsis', color: cs.onSurface, size: 22),
              onSelected: (value) {
                if (value == 'end_negotiation') {
                  unawaited(
                    confirmEndNegotiation(context, threadId: thread!.id),
                  );
                }
              },
              itemBuilder: (menuContext) {
                final locked = _travelerWithdrawLocked(thread!);
                final menuCs = Theme.of(menuContext).colorScheme;
                return [
                  PopupMenuItem(
                    key: const Key('thread-menu-end-negotiation'),
                    value: 'end_negotiation',
                    // FLUTTER-F9 : offre acceptée, l'expéditeur paie. L'entrée
                    // reste lisible mais inactive, avec la raison.
                    enabled: !locked,
                    child: locked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.negotiationEndMenuItem,
                                style: TextStyle(
                                  color: menuCs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: DonySpacing.xs),
                              Text(
                                context
                                    .l10n
                                    .negotiationWithdrawOfferLockedExplanation,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: menuCs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            context.l10n.negotiationEndMenuItem,
                            style: TextStyle(color: menuCs.error),
                          ),
                  ),
                ];
              },
            ),
          ),
        // Fil terminé (FLUTTER-EJ) : on peut le ranger ou le retirer de sa
        // liste, pour soi seulement.
        if (thread != null && !thread.status.isActive)
          Padding(
            padding: const EdgeInsets.only(right: DonySpacing.sm),
            child: NegoArchiveMenuButton(
              kind: NegoEntryKind.request,
              id: thread.id,
              archived: thread.archived,
            ),
          ),
        const DonyFeedbackButton(),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: cs.outline),
      ),
    );
  }

  // « Mettre fin à la négociation » n'a de sens qu'avant tout paiement engagé
  // (open/awaitingTrip/awaitingPayment/awaitingDeposit, le dépôt mobile money
  // en cours est annulé côté serveur) — statuts terminaux ou déjà acceptés
  // (accepted, rejected, autoRejected, expired, cancelled) : item absent, on
  // masque alors l'ellipsis entier (menu vide sinon).
  /// Voyageur dont l'offre est acceptée et dont l'expéditeur paie (ou dont le
  /// dépôt mobile money est en vol) : il ne peut plus la retirer (FLUTTER-F9).
  bool _travelerWithdrawLocked(NegotiationThread thread) =>
      thread.travelerId == viewerUserId &&
      (thread.status == NegotiationThreadStatus.awaitingPayment ||
          thread.status == NegotiationThreadStatus.awaitingDeposit);

  bool _canEndNegotiation(NegotiationThread? thread) {
    if (thread == null) {
      return false;
    }
    return switch (thread.status) {
      NegotiationThreadStatus.open ||
      NegotiationThreadStatus.awaitingTrip ||
      NegotiationThreadStatus.awaitingPayment ||
      NegotiationThreadStatus.awaitingDeposit => true,
      _ => false,
    };
  }
}

// ── Partner title in AppBar ───────────────────────────────────────────────────
// Shows the OTHER party's name: if viewer is the traveler, show the sender;
// if viewer is the sender, show the traveler (with rating + trips count).
// Tappable towards the partner's public profile when their id is known
// (FLUTTER-7K/7M) : `travelerId` is always there, `senderId` only from the
// back version that exposes it (older payloads → plain, non-tappable title).

class _PartnerTitle extends StatelessWidget {
  const _PartnerTitle({required this.thread, required this.viewerUserId});
  final NegotiationThread thread;
  final String viewerUserId;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final bool iAmTraveler = viewerUserId == thread.travelerId;
    final String name = iAmTraveler
        ? (thread.senderName ?? l.bidSenderFallbackName)
        : (thread.travelerName ?? l.tripTravelerFallbackName);
    final double? rating = iAmTraveler ? null : thread.travelerRating;
    final int? trips = iAmTraveler ? null : thread.travelerTripsCount;
    final String? photoUrl = iAmTraveler
        ? thread.senderPhotoUrl
        : thread.travelerPhotoUrl;
    final String? partnerId = iAmTraveler ? thread.senderId : thread.travelerId;
    final bool partnerGpPro = iAmTraveler
        ? thread.senderGpPro
        : thread.travelerGpPro;

    String meta = '';
    if (rating != null) {
      meta = '★${rating.toStringAsFixed(1)}';
      if (trips != null && trips > 0) {
        meta += ' · ${travelerTripsCount(l, trips)}';
      }
    }

    final content = Row(
      children: [
        DonyAvatar(
          name: name,
          imageUrl: photoUrl,
          size: DonyAvatarSize.sm,
          verified: (trips ?? 0) > 0,
          gpPro: partnerGpPro,
        ),
        const SizedBox(width: DonySpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  if (partnerGpPro) ...[
                    const SizedBox(width: DonySpacing.xs),
                    // En-tête déjà cliquable vers le profil : repère seul.
                    const GpProBadge(
                      size: GpProBadgeSize.compact,
                      surface: 'negotiation_thread',
                      interactive: false,
                    ),
                  ],
                ],
              ),
              if (meta.isNotEmpty)
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    // Tabular figures: prevents layout shift as rating numbers update
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    if (partnerId == null || partnerId.isEmpty) return content;
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label: l.negotiationOpenPartnerProfileSemantics(name),
      child: InkWell(
        key: const Key('negotiation-partner-header'),
        onTap: () => context.push(
          '/profile/public',
          extra: ProfilePublicArgs(userId: partnerId),
        ),
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
          child: content,
        ),
      ),
    );
  }
}

// ── Loaded view ───────────────────────────────────────────────────────────────

class _LoadedView extends StatefulWidget {
  const _LoadedView({
    required this.thread,
    required this.viewerUserId,
    required this.actionInProgress,
  });

  final NegotiationThread thread;
  final String viewerUserId;
  final bool actionInProgress;

  @override
  State<_LoadedView> createState() => _LoadedViewState();
}

class _LoadedViewState extends State<_LoadedView> {
  final _scrollController = ScrollController();
  int _lastMessageCount = 0;

  /// La carte héros se réduit dès que le chat défile (FLUTTER-Q6).
  final _heroCompact = ValueNotifier<bool>(false);

  void _syncHeroCompact() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    // Hystérésis : réduite après 48 px de défilement, et seulement si le fil
    // déborde nettement (sinon le gain de place ramène le défilement à 0 et
    // la carte clignote) ; ne revient en grand qu'une fois tout en haut.
    if (_heroCompact.value) {
      if (position.pixels < 4) _heroCompact.value = false;
    } else if (position.pixels > 48 && position.maxScrollExtent > 160) {
      _heroCompact.value = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncHeroCompact);
    _lastMessageCount = widget.thread.messages.length;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void didUpdateWidget(_LoadedView old) {
    super.didUpdateWidget(old);
    if (widget.thread.messages.length != _lastMessageCount) {
      _lastMessageCount = widget.thread.messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _heroCompact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final thread = widget.thread;
    final viewerUserId = widget.viewerUserId;
    final actionInProgress = widget.actionInProgress;
    final gap = thread.tripCityGap;

    final variant = ThreadStatusVariant.fromThread(thread.status);
    final isLastFromOther =
        thread.messages.isNotEmpty &&
        thread.messages.last.fromUserId != viewerUserId;

    return Column(
      children: [
        ValueListenableBuilder<bool>(
              valueListenable: _heroCompact,
              builder: (_, compact, _) => AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: ThreadHeroCard(
                  thread: thread,
                  statusVariant: variant,
                  isTraveler: viewerUserId == thread.travelerId,
                  compact: compact,
                ),
              ),
            )
            .animate()
            .fadeIn(duration: 220.ms)
            .slideY(begin: -0.04, curve: Curves.easeOutCubic),
        Expanded(
          child: RefreshIndicator(
            color: DonyColors.primary,
            onRefresh: () async {
              context.read<NegotiationBloc>().add(
                NegotiationFetchRequested(thread.id),
              );
            },
            child: ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                DonySpacing.base,
                DonySpacing.sm,
                DonySpacing.base,
                MediaQuery.of(context).padding.bottom + DonySpacing.base,
              ),
              itemCount: thread.messages.length + (gap == null ? 0 : 1),
              itemBuilder: (context, i) {
                // En fin de fil, là où l'écran s'ouvre : dans la liste plutôt
                // qu'au-dessus de la barre d'action, il ne prend jamais la
                // place des boutons sur un petit téléphone.
                if (i == thread.messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: DonySpacing.sm),
                    child: TripGapNotice(
                      gap: gap!,
                      isTraveler: viewerUserId == thread.travelerId,
                    ),
                  );
                }
                final m = thread.messages[i];
                final mine = m.fromUserId == viewerUserId;
                final isLast = i == thread.messages.length - 1;
                final shouldHighlight =
                    isLast &&
                    isLastFromOther &&
                    thread.status == NegotiationThreadStatus.open &&
                    _isProposalOrCounter(m.kind);
                return ThreadMessageBubble(
                      message: m,
                      mine: mine,
                      highlight: shouldHighlight,
                      isTraveler: viewerUserId == thread.travelerId,
                      pricer: ThreadPricer.of(thread),
                    )
                    .animate()
                    .fadeIn(duration: 200.ms, delay: (40 * i).ms)
                    .slideY(begin: 0.05);
              },
            ),
          ),
        ),
        if (thread.linkedTrip != null)
          LinkedTripCard(
            trip: thread.linkedTrip!,
            parcelWeightKg: thread.weightKg,
            onTap: () => TripDetailBottomSheet.show(
              context,
              trip: thread.linkedTrip!,
              parcelWeightKg: thread.weightKg,
              isSender: viewerUserId != thread.travelerId,
              // Refus uniquement possible avant paiement
              onRefuse: thread.status == NegotiationThreadStatus.awaitingPayment
                  ? (reason) => context.read<NegotiationBloc>().add(
                      NegotiationRefuseTripRequested(
                        threadId: thread.id,
                        reason: reason,
                      ),
                    )
                  : null,
            ),
          ),
        ThreadStateCtaBar(
          thread: thread,
          viewerUserId: viewerUserId,
          actionInProgress: actionInProgress,
        ),
      ],
    );
  }

  bool _isProposalOrCounter(NegotiationMessageKind kind) =>
      kind == NegotiationMessageKind.proposal ||
      kind == NegotiationMessageKind.counter;
}
