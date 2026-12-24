import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart'
    show shoppingVisibilityListenable, shoppingVisible;
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/confirm_bid_payment.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/models/bid_negotiation_pricing.dart';
import 'package:dony/features/matching/presentation/activity_refresh.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/matching/presentation/negotiation_thread_navigation.dart';
import 'package:dony/features/matching/presentation/widgets/bid_negotiation_parcel_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/reject_reason_sheet.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/package_request/data/models/nego_entry.dart';
import 'package:dony/features/package_request/presentation/widgets/commission_settlement_sheet.dart';
import 'package:dony/features/package_request/presentation/widgets/nego_archive_actions.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/commission_countdown.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/thread_hero_card.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/bloc/payment_sheet_bloc.dart';
import 'package:dony/features/payments/presentation/payment_auth.dart';
import 'package:dony/features/payments/presentation/widgets/dony_payment_sheet.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_actions.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_view.dart';
import 'package:dony/features/shopping/presentation/shopping_cash_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/features/shopping/presentation/shopping_decision_facts.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/features/shopping/presentation/shopping_return_watcher.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Quitte le fil une fois le transport payé : il n'a plus rien à montrer.
///
/// Commande en ligne : l'adresse du voyageur prend sa place, avant tout accès
/// au site du marchand. Colis ordinaire : l'appelant recharge sa liste et y
/// voit le colis payé.
void _leaveAfterPayment(
  BuildContext context, {
  required String bidId,
  required bool shopping,
}) {
  if (shopping) {
    context.pushReplacement(shoppingAddressLocation(bidId));
  } else {
    context.pop(true);
  }
}

/// Moments de « Votre demande » dont le bas porte déjà « Écrire à… » :
/// l'icône de la barre du haut ferait double emploi.
const _writesFromBar = {
  ShoppingRequestStage.waiting,
  ShoppingRequestStage.overdue,
  ShoppingRequestStage.cashToConfirm,
  ShoppingRequestStage.paidToConfirm,
};

/// Fil de négociation du prix d'un trajet.
///
/// Achat en ligne vu par le client : « Votre demande » ([ShoppingRequestView])
/// remplace le fil, même bloc, mêmes relectures, mêmes paiements. Le voyageur
/// garde la discussion.
///
/// Les deux parties voient le même colis mais pas le même montant : le backend
/// n'envoie `netEur` qu'au voyageur. La vue rendue ici suit le champ `role`
/// qu'il expose, et non la présence de ce montant — un fil sans proposition tait
/// les deux montants, ce qui faisait passer un voyageur pour un expéditeur.
class BidNegotiationThreadScreen extends StatefulWidget {
  const BidNegotiationThreadScreen({
    super.key,
    required this.bidId,
    this.archived = false,
    this.viewerUserId,
  });

  final String bidId;

  /// Utilisateur courant, pour poser chaque bulle du bon côté. Absent, le fil
  /// le déduit du rôle et de l'auteur de la première proposition.
  final String? viewerUserId;

  /// Ouvert depuis le filtre « Archivées » : le détail de trajet ne porte pas
  /// toujours `archived`, la route le transmet pour proposer « Désarchiver ».
  final bool archived;

  /// Délai entre deux relectures du fil quand il attend l'autre partie.
  static const pollInterval = Duration(seconds: 20);

  @override
  State<BidNegotiationThreadScreen> createState() =>
      _BidNegotiationThreadScreenState();
}

class _BidNegotiationThreadScreenState
    extends State<BidNegotiationThreadScreen> {
  /// Le paiement d'un accord carte emprunte EXACTEMENT le parcours du checkout
  /// direct : `PaymentBloc` transforme le `clientSecret` en feuille prête, la
  /// `DonyPaymentSheet` encaisse, puis `confirmBidPaymentSafely` confirme côté
  /// serveur. La confirmation ne passe volontairement PAS par un BLoC détenu
  /// par l'écran : celui-ci se ferme dans `dispose()` au moment même où l'on
  /// quitte l'écran après paiement, et emportait la requête avec lui.
  late final PaymentBloc _paymentBloc;

  /// Dernier fil connu : un rechargement (`BidNegotiationLoading`) ne doit
  /// pas démonter « Discuter » pendant qu'il ouvre la conversation, sans quoi
  /// son bloc se fermait et la conversation ne s'ouvrait pas. Simple mémoire
  /// de rendu, jamais source d'un nouveau rendu.
  BidNegotiation? _lastThread;

  /// Recette du 15/12 (E2) : le fil restait sur « En attente de la réponse »
  /// après l'accord de l'autre partie (et sur « Paiement » après le
  /// paiement) tant qu'on ne quittait pas l'écran. Il se relit désormais en
  /// silence (`BidNegotiationRefreshRequested` : ni squelette ni erreur, une
  /// lecture à la fois) au retour au premier plan, à chaque push reçue
  /// application ouverte qui concerne ce colis, et quand l'écran redevient
  /// celui du dessus (conversation, fiche du colis, paiement mobile money
  /// refermés).
  ///
  /// Recette du 17/12 (F1) : la push ne suffit pas. Le serveur la garde dans
  /// le fil des notifications sans l'envoyer la nuit (22 h à 8 h, heure du
  /// pays), moins de 5 min après une autre push du même trajet, ou au-delà
  /// de 10 push dans la journée : l'expéditeur restait sur « En attente de
  /// la réponse » après l'accord du voyageur. Le fil se relit donc aussi
  /// toutes les [BidNegotiationThreadScreen.pollInterval], seulement s'il
  /// attend un geste de l'autre partie (`awaitsOtherParty` : jamais pendant
  /// une saisie ni un paiement du lecteur), écran du dessus sans feuille ni
  /// dialogue par-dessus, application au premier plan.
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Map<String, dynamic>>? _pushSub;
  Timer? _pollTimer;
  late final ShoppingReturnWatcher _returns = ShoppingReturnWatcher(
    onReturn: _refreshSilently,
  );

  @override
  void initState() {
    super.initState();
    _paymentBloc = getIt<PaymentBloc>();
    // L'accusé de lecture éteint la pastille de non-lus. Il ne dépend pas du
    // chargement du fil : arriver sur l'écran suffit.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<BidNegotiationBloc>()
        ..add(BidNegotiationReadRequested(widget.bidId));
      _loadShoppingOption(bloc.state);
    });
    // Vrai retour d'arrière-plan seulement (`onShow` : l'app redevient
    // visible), jamais Face ID, la feuille Stripe ni le centre de
    // notifications (`inactive` puis `resumed`). Sous un autre écran, rien à
    // relire : le retour sur le fil s'en charge.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_returns.onTop) _refreshSilently();
      },
    );
    if (getIt.isRegistered<NotificationService>()) {
      // Le filtre sur le colis vit dans le bloc.
      _pushSub = getIt<NotificationService>().foregroundPushStream.listen(
        (data) => _refreshSilently(push: data),
      );
    }
    _pollTimer = Timer.periodic(
      BidNegotiationThreadScreen.pollInterval,
      (_) => _pollThread(),
    );
  }

  /// Commande en ligne à laquelle le voyageur doit répondre : l'adresse et le
  /// nom réglés sur son trajet, pour accepter sans autre feuille.
  late final ShoppingTripOptionCubit? _shoppingOption =
      getItSafe<ShoppingTripOptionCubit>();

  void _loadShoppingOption(BidNegotiationState state) {
    final thread = _threadOf(state);
    if (thread == null || !ShoppingDecisionFacts.shows(thread)) return;
    unawaited(_shoppingOption?.load(thread.announcementId));
  }

  /// Relecture périodique : seulement si personne ne peut être en train
  /// d'écrire ou de payer, et si le fil est vraiment sous les yeux.
  void _pollThread() {
    if (!mounted || !_returns.onTop) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    final thread = _threadOf(context.read<BidNegotiationBloc>().state);
    if (thread == null || !thread.awaitsOtherParty) return;
    _refreshSilently();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _returns.attach(context);
  }

  void _refreshSilently({Map<String, dynamic>? push}) {
    if (!mounted) return;
    context.read<BidNegotiationBloc>().add(
      BidNegotiationRefreshRequested(widget.bidId, push: push),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pollTimer?.cancel();
    unawaited(_pushSub?.cancel());
    _returns.dispose();
    unawaited(_paymentBloc.close());
    unawaited(_shoppingOption?.close());
    super.dispose();
  }

  void _onState(BuildContext context, BidNegotiationState state) {
    _loadShoppingOption(state);
    if (state is BidNegotiationCheckoutReady) {
      _paymentBloc.add(
        BidCheckoutPaymentRequested(
          clientSecret: state.checkout.clientSecret,
          publishableKey: state.checkout.publishableKey,
          bidId: state.checkout.bidId,
          // Le montant affiché à l'expéditeur est le total brut figé à
          // l'acceptation : le client n'en recalcule aucune part.
          amountEur: state.negotiation?.proposedGrossEur ?? 0,
          currencyCode: state.checkout.currency,
          paymentMethodTypes: state.checkout.paymentMethodTypes,
        ),
      );
      return;
    }
    if (state is BidNegotiationError) {
      // Achat en ligne : le back refuse la réponse du voyageur sans accord de
      // réception (course). La feuille d'accord se rouvre à la place du
      // message ; le fil est relu une fois l'accord enregistré.
      if (isShoppingConsentRequired(state.error) &&
          (state.negotiation?.isTravelerView ?? true)) {
        unawaited(_reopenShoppingConsent(context, state.negotiation));
        return;
      }
      // Commande en ligne : plus de 20 contre-offres par heure (429).
      if (shoppingProposalRefusalOf(state.error) ==
          ShoppingProposalRefusal.rateLimited) {
        DonySnackbar.show(
          context,
          message: context.l10n.shoppingProposalRateLimited,
          type: DonySnackbarType.warning,
        );
        return;
      }
      // Espèces à la livraison : le trajet ne les accepte plus au moment de
      // l'accord (422 `cash-not-accepted`, refusé avant tout changement
      // d'état). On dit quoi faire, pas seulement le refus.
      final thread = state.negotiation;
      if (thread != null &&
          thread.isCashOnDelivery &&
          isShoppingCashNotAcceptedError(state.error)) {
        DonySnackbar.show(
          context,
          message: thread.isTravelerView
              ? context.l10n.shoppingCashNotAcceptedTraveler
              : context.l10n.shoppingCashNotAcceptedSender,
          type: DonySnackbarType.warning,
        );
        return;
      }
      unawaited(ErrorPresenter.show(context, state.error));
      return;
    }
    if (state is! BidNegotiationLoaded) return;
    switch (state.action) {
      // L'appelant (liste des discussions, détail du colis) doit recharger :
      // le fil vient de changer d'état pour de bon. Deux exceptions, où le
      // fil reste ouvert parce qu'il porte le geste suivant : l'accord carte
      // côté expéditeur (payer) et l'accord en espèces côté voyageur (régler
      // la commission, FLUTTER-H7). Le refermer laissait le voyageur sans
      // aucun bouton, le règlement n'existant que sur le détail du colis.
      case BidNegotiationAction.accepted:
        if (state.negotiation.needsMyPayment) break;
        refreshActivityAfterBidChange(context);
        if (state.negotiation.needsMyCommissionSettlement) break;
        // Accord en espèces vu par l'expéditeur : rien à payer dans l'app,
        // le fil se refermait sans un mot et l'expéditeur ne savait pas si
        // l'accord avait abouti (FLUTTER-NG).
        final deal = state.negotiation;
        // « Votre demande » dit elle-même la suite : elle reste ouverte.
        if (_stageOf(deal) != null) break;
        if (deal.isAwaitingCashSettlement && !deal.isTravelerView) {
          // Même écriture que le fil, la fiche et le code (`formatPriceIn`).
          final amount = formatPriceIn(deal.proposedGrossEur, deal.currency);
          DonySnackbar.show(
            context,
            title: context.l10n.negotiationCashDealConfirmedTitle,
            message: context.l10n.negotiationCashDealConfirmedMessage(amount),
            type: DonySnackbarType.success,
          );
        }
        context.pop(true);
      case BidNegotiationAction.rejected:
      case BidNegotiationAction.cancelled:
        refreshActivityAfterBidChange(context);
        if (_stageOf(state.negotiation) != null) break;
        context.pop(true);
      case BidNegotiationAction.fetched:
      case BidNegotiationAction.proposed:
      case BidNegotiationAction.countered:
        break;
    }
  }

  Future<void> _reopenShoppingConsent(
    BuildContext context,
    BidNegotiation? negotiation,
  ) async {
    final bloc = context.read<BidNegotiationBloc>();
    final recorded = negotiation == null
        ? await ensureShoppingConsent(
            context,
            bidId: widget.bidId,
            isShopping: true,
            consentGiven: false,
            force: true,
          )
        : await ensureNegotiationShoppingConsent(
            context,
            negotiation,
            force: true,
          );
    if (recorded && mounted) {
      bloc.add(BidNegotiationFetchRequested(widget.bidId));
    }
  }

  Future<void> _onPaymentState(BuildContext context, PaymentState state) async {
    if (state is CheckoutPaymentSheetReady) {
      await _presentPaymentSheet(context, state);
    }
  }

  /// Motif repris tel quel de `CreateBidScreen._presentPaymentSheet` :
  /// `requirePaymentAuth` d'abord, la feuille ensuite. C'est lui qui décide si
  /// biométrie ou PIN s'appliquent, jamais l'appelant.
  Future<void> _presentPaymentSheet(
    BuildContext context,
    CheckoutPaymentSheetReady state,
  ) async {
    final authenticated = await requirePaymentAuth(
      context,
      authService: getIt<LocalAuthService>(),
      userPrefs: getIt<HiveService>().userPrefs,
    );
    if (!context.mounted) return;
    if (!authenticated) {
      DonySnackbar.show(
        context,
        message: context.l10n.negotiationThreadPaymentNotConfirmed,
        type: DonySnackbarType.error,
      );
      return;
    }

    await DonyPaymentSheet.show(
      context,
      config: PaymentSheetConfig(
        clientSecret: state.clientSecret,
        amountEur: state.amountEur,
        currencyCode: state.currencyCode,
        paymentMethodTypes: state.paymentMethodTypes,
        analyticsContext: 'trip_negotiation',
      ),
      contextLabel: context.l10n.negotiationThreadPaymentContextLabel,
      onSuccess: () async {
        // AUCUNE garde `context.mounted` avant la confirmation : elle ne
        // dépend d'aucun BuildContext, et la subordonner au montage de l'écran
        // rejouerait le bug corrigé ici (bid resté AWAITING_PAYMENT côté
        // serveur alors que l'escrow Stripe est actif, expéditeur bloqué sur
        // « à payer »). Seul le `pop` est conditionné au montage, plus bas.
        await confirmBidPaymentSafely(state.bidId);
        // Hors garde de montage, comme la confirmation : les listes doivent
        // voir le colis payé même si l'écran est déjà démonté.
        if (!context.mounted) {
          refreshActivityAfterBidChange();
          return;
        }
        refreshActivityAfterBidChange(context);
        _leaveAfterPayment(
          context,
          bidId: widget.bidId,
          shopping: _lastThread?.isShopping ?? false,
        );
      },
    );
  }

  /// Moment de la demande d'un achat en ligne vue par le client, nul pour
  /// tout autre fil, qui garde l'écran de la discussion.
  static ShoppingRequestStage? _stageOf(BidNegotiation negotiation) =>
      shoppingRequestStageOf(negotiation, now: DateTime.now());

  /// Fil connu de l'état courant, quel qu'il soit : une erreur ou un checkout
  /// en portent un, et c'est lui qui décide de tout le rendu (corps ET barre
  /// d'actions). Le lire une fois évite de réénumérer les états deux fois.
  static BidNegotiation? _threadOf(
    BidNegotiationState state,
  ) => switch (state) {
    BidNegotiationLoaded(:final negotiation) => negotiation,
    // Le checkout est parti : le fil reste affiché sous la feuille de paiement
    // qui s'ouvre par-dessus.
    BidNegotiationCheckoutReady(:final negotiation) => negotiation,
    BidNegotiationError(:final negotiation) => negotiation,
    BidNegotiationInitial() || BidNegotiationLoading() => null,
  };

  @override
  Widget build(BuildContext context) {
    final option = _shoppingOption;
    return MultiBlocProvider(
      providers: [
        BlocProvider<PaymentBloc>.value(value: _paymentBloc),
        if (option != null)
          BlocProvider<ShoppingTripOptionCubit>.value(value: option),
      ],
      child: NegoArchiveDetailListener(
        kind: NegoEntryKind.trip,
        id: widget.bidId,
        child: BlocListener<PaymentBloc, PaymentState>(
          listener: (ctx, state) => unawaited(_onPaymentState(ctx, state)),
          // Le `BlocConsumer` est AU-DESSUS du scaffold : la barre d'actions
          // change avec l'état du fil, et `stickyBottom` doit pouvoir en changer
          // avec lui.
          child: BlocConsumer<BidNegotiationBloc, BidNegotiationState>(
            listener: _onState,
            builder: (context, state) {
              final negotiation = _threadOf(state);
              if (negotiation != null) _lastThread = negotiation;
              final barThread = negotiation ?? _lastThread;
              final request = barThread == null ? null : _stageOf(barThread);
              // Le drapeau du Shopping peut répondre après l'ouverture : le bas
              // d'une demande fermée le suit.
              return ListenableBuilder(
                listenable: shoppingVisibilityListenable,
                builder: (context, _) => DonyPageScaffold(
                  title: request == null
                      ? context.l10n.negotiationThreadTitle
                      : context.l10n.shoppingRequestScreenTitle,
                  onBack: () => context.pop(),
                  // Fil terminé (FLUTTER-EJ) : on peut le ranger ou le retirer de
                  // sa liste, pour soi seulement.
                  // Commande en ligne (lot 3) : « Discuter » ouvre la conversation
                  // du colis, pendant la discussion comme après l'accord. Un fil
                  // ordinaire n'a pas ce bouton.
                  appBarActions: barThread == null
                      ? null
                      : [
                          if (barThread.isShopping &&
                              !_writesFromBar.contains(request))
                            _ShoppingChatButton(
                              bidId: widget.bidId,
                              negotiation: barThread,
                            ),
                          if (negotiation != null && negotiation.isFinished)
                            NegoArchiveMenuButton(
                              kind: NegoEntryKind.trip,
                              id: widget.bidId,
                              archived: widget.archived || negotiation.archived,
                            ),
                        ],
                  // Le fil défile et garde l'inset clavier ; un chargement ou une
                  // erreur, eux, doivent occuper toute la hauteur pour rester
                  // centrés.
                  scrollable: negotiation != null,
                  stickyBottom:
                      negotiation == null ||
                          // Demande fermée, Shopping plus visible pour ce
                          // compte : aucun geste, donc aucune barre.
                          (request == ShoppingRequestStage.closed &&
                              !shoppingVisible())
                      ? null
                      : _ThreadActions(
                          negotiation: negotiation,
                          bidId: widget.bidId,
                        ),
                  body: negotiation != null
                      ? _ThreadBody(
                          negotiation: negotiation,
                          viewerUserId: widget.viewerUserId,
                        )
                      : switch (state) {
                          BidNegotiationError(:final error) => DonyEmptyState(
                            key: const Key('nego-error'),
                            title: context.l10n.negotiationThreadErrorTitle,
                            description: ErrorPresenter.resolve(
                              error,
                              l10n: context.l10n,
                            ).message,
                            type: DonyEmptyStateType.error,
                            actionLabel: context.l10n.commonRetry,
                            onAction: () =>
                                context.read<BidNegotiationBloc>().add(
                                  BidNegotiationFetchRequested(widget.bidId),
                                ),
                          ),
                          _ => const DonyChatSkeleton(key: Key('nego-loading')),
                        },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ThreadBody extends StatelessWidget {
  const _ThreadBody({required this.negotiation, this.viewerUserId});

  final BidNegotiation negotiation;
  final String? viewerUserId;

  @override
  Widget build(BuildContext context) {
    // Entrée en cascade, par blocs de sens (héros, contexte, colis, échanges),
    // jouée une seule fois au chargement du fil.
    Widget enter(Widget child, int step) => child
        .animate()
        .fadeIn(duration: 220.ms, delay: (60 * step).ms)
        .slideY(begin: 0.04, curve: Curves.easeOutCubic);

    final now = DateTime.now();
    final request = shoppingRequestStageOf(negotiation, now: now);
    if (request != null) {
      ShoppingReachedLog.log(
        context,
        bidId: negotiation.bidId,
        step: shoppingReachedStepAt(request),
        merchantName: negotiation.shoppingMerchantName,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShoppingStepsHeader(
            step: request == ShoppingRequestStage.booked
                ? ShoppingJourneyStep.order
                : ShoppingJourneyStep.reserve,
          ),
          const SizedBox(height: DonySpacing.base),
          ShoppingRequestView(
            negotiation: negotiation,
            stage: request,
            now: now,
            details: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ParcelSummary(negotiation: negotiation),
                // Un seul prix échangé : il est déjà dit au-dessus.
                if (negotiation.messages.length > 1) ...[
                  const SizedBox(height: DonySpacing.xl),
                  _MessagesTimeline(
                    negotiation: negotiation,
                    viewerUserId: viewerUserId,
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        enter(_TripNegoHero(negotiation: negotiation), 0),
        const SizedBox(height: DonySpacing.base),
        enter(_TripContextCard(negotiation: negotiation), 1),
        // Espèces à la livraison : dit avant tout bouton, au voyageur comme
        // à l'expéditeur.
        if (ShoppingCashNotice.shows(negotiation)) ...[
          const SizedBox(height: DonySpacing.md),
          enter(ShoppingCashNotice(negotiation: negotiation), 1),
        ],
        const SizedBox(height: DonySpacing.md),
        enter(_ParcelSummary(negotiation: negotiation), 2),
        const SizedBox(height: DonySpacing.xl),
        _MessagesTimeline(negotiation: negotiation, viewerUserId: viewerUserId),
      ],
    );
  }
}

/// Variante visuelle (fond, icône, pastille) du fil de trajet, reprise du
/// fil « demande de colis » pour que les deux discussions de prix se lisent de
/// la même façon.
@visibleForTesting
ThreadStatusVariant tripNegoVariant(BidNegotiation n) {
  if (n.isAwaitingMobileMoneyPayment) {
    return ThreadStatusVariant.awaitingDeposit;
  }
  if (n.isAwaitingCardPayment) return ThreadStatusVariant.awaitingPayment;
  if (n.isAwaitingCashSettlement) {
    return ThreadStatusVariant.awaitingCommission;
  }
  if (n.isDealConcluded) return ThreadStatusVariant.accepted;
  return switch (n.status) {
    'NEGOTIATING' => ThreadStatusVariant.open,
    _ => ThreadStatusVariant.terminal,
  };
}

/// Montant en tête. Le voyageur lit ce qu'il touchera, l'expéditeur ce qu'il
/// paiera : deux nombres différents, jamais affichés ensemble.
class _TripNegoHero extends StatelessWidget {
  const _TripNegoHero({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isTraveler = negotiation.isTravelerView;
    final amount = isTraveler
        ? (negotiation.netEur ?? 0)
        : negotiation.proposedGrossEur;
    final variant = tripNegoVariant(negotiation);
    final negotiating = negotiation.status == 'NEGOTIATING';

    return DonyNegoHeroCard(
      key: const Key('nego-hero'),
      margin: EdgeInsets.zero,
      background: variant.background,
      shadowColor: variant.shadowColor,
      iconAsset: variant.iconAsset,
      caption: isTraveler
          ? l.negotiationThreadYouWouldReceive
          : l.negotiationThreadYouWouldPay,
      amount: formatPriceIn(amount, negotiation.currency),
      amountKey: Key(isTraveler ? 'nego-net-amount' : 'nego-total-amount'),
      // Sous grille, les lignes du colis sont au prix du voyageur : le brut
      // payé par l'expéditeur, lui, comprend les frais de service.
      amountNote: negotiation.senderSeesNetGridLines
          ? l.bidNegotiationHeroServiceFeeIncluded
          : null,
      badgeLabel: variant.badge(l),
      roundLabel: l.negotiationThreadRoundLabel(
        negotiation.round,
        negotiation.maxRounds,
      ),
      roundsCount: negotiation.round,
      maxRounds: negotiation.maxRounds,
      // Commande en ligne (lot 3) : tours illimités, ni jauge ni compte.
      roundsLimited: negotiation.roundsLimited,
      // Au plafond, seuls l'acceptation et le refus restent possibles : on le
      // dit avant que le bouton grisé ne le fasse deviner.
      warning:
          negotiating &&
              negotiation.roundsLimited &&
              negotiation.myTurn &&
              !negotiation.canCounter
          ? l.negotiationLastRoundWarning
          : null,
      turnLabel: !negotiating
          ? null
          : negotiation.myTurn
          ? l.negotiationThreadYourTurn
          : l.negotiationThreadTheirTurn(
              negotiation.counterpartyName ??
                  l.negotiationTripCardCounterpartyFallback,
            ),
      myTurn: negotiation.myTurn,
    );
  }
}

/// Avec qui l'on négocie, et sur quel trajet.
class _TripContextCard extends StatelessWidget {
  const _TripContextCard({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final name =
        negotiation.counterpartyName ??
        l.negotiationTripCardCounterpartyFallback;
    final dep = negotiation.departureCity;
    final arr = negotiation.arrivalCity;
    final route = dep != null && arr != null
        ? '$dep → $arr'
        : l.requestCreateRecapTrip;
    final date = negotiation.departureDate;

    final card = _Surface(
      key: const Key('nego-trip-context'),
      child: Row(
        children: [
          DonyAvatar(name: name),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleLarge?.copyWith(color: cs.onSurface),
                      ),
                    ),
                    if (negotiation.counterpartyGpPro) ...[
                      const SizedBox(width: DonySpacing.xs),
                      GpProBadge(
                        size: GpProBadgeSize.compact,
                        surface: 'bid_negotiation',
                        // Carte cliquable vers le profil quand l'id est connu.
                        interactive: (negotiation.counterpartyId ?? '').isEmpty,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  date == null
                      ? route
                      : '$route · ${DateFormat.MMMd(l.localeName).format(date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          Container(
            padding: const EdgeInsets.all(DonySpacing.sm),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(DonyRadius.md),
            ),
            child: DonyIcon('plane', color: cs.primary, size: 18),
          ),
        ],
      ),
    );

    // FLUTTER-G8 : la carte ouvre le profil public de l'autre partie, comme
    // l'en-tête des autres fils. Le blocage et le masquage restent tranchés
    // par ProfilePublicBloc. Sans identifiant (serveur antérieur), rien à
    // ouvrir : la carte reste inerte.
    final counterpartyId = negotiation.counterpartyId;
    if (counterpartyId == null || counterpartyId.isEmpty) return card;
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label: l.negotiationOpenPartnerProfileSemantics(name),
      child: DonyPressable(
        key: const Key('nego-trip-context-open-profile'),
        onTap: () => context.push(
          '/profile/public',
          extra: ProfilePublicArgs(userId: counterpartyId),
        ),
        child: card,
      ),
    );
  }
}

/// Fond de carte commun aux blocs du fil : surface, ombre douce plutôt
/// qu'un trait dur, rayon des cartes.
class _Surface extends StatelessWidget {
  const _Surface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: const [
          BoxShadow(
            color: DonyColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ParcelSummary extends StatelessWidget {
  const _ParcelSummary({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final weight = negotiation.weightKg;

    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DonyIcon('package', color: cs.onSurfaceVariant, size: 16),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                // Commande en ligne : le contenu porte le nom des articles.
                child: DonyReplayMask(
                  enabled: negotiation.isShopping,
                  child: Text(
                    negotiation.contentCategory?.isNotEmpty ?? false
                        ? '${context.l10n.negotiationThreadParcelSectionTitle} · ${negotiation.contentCategory}'
                        : context.l10n.negotiationThreadParcelSectionTitle,
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (weight != null && weight > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(DonyRadius.full),
                  ),
                  child: Text(
                    '${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg',
                    style: tt.labelMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          if (negotiation.gridItems.isNotEmpty ||
              negotiation.customItems.isNotEmpty)
            const SizedBox(height: DonySpacing.md),
          for (final line in negotiation.gridItems)
            _SummaryLine(
              icon: Icons.category_rounded,
              label: line.label,
              trailing: bidNegotiationGridLineLabel(
                context.l10n,
                negotiation,
                line,
              ),
            ),
          for (final item in negotiation.customItems)
            _SummaryLine(
              icon: Icons.add_box_rounded,
              label: item.label,
              trailing:
                  '${item.quantity} × ${formatPriceIn(item.amountEur, negotiation.currency)}',
            ),
          if (negotiation.photoUrls.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.sm),
            // FLUTTER-G9 : chaque vignette s'ouvre en plein écran.
            NegotiationParcelPhotoStrip(urls: negotiation.photoUrls),
          ],
          if (negotiation.description != null &&
              negotiation.description!.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.md),
            DonyReplayMask(
              enabled: negotiation.isShopping,
              child: Text(
                negotiation.description!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ],
          if (negotiation.isShopping) ...[
            const SizedBox(height: DonySpacing.md),
            if (ShoppingDecisionFacts.shows(negotiation)) ...[
              ShoppingRequestBlock.ofNegotiation(negotiation, showFacts: false),
              const SizedBox(height: DonySpacing.base),
              ShoppingDecisionFacts(negotiation: negotiation),
            ] else
              ShoppingRequestBlock.ofNegotiation(negotiation),
            // Back du lot 3 seulement (tours illimités) : un ancien back garde
            // 72 h et 5 tours, l'échéance de 7 jours y serait fausse.
            if (negotiation.status == 'NEGOTIATING' &&
                !negotiation.roundsLimited) ...[
              const SizedBox(height: DonySpacing.sm),
              _ShoppingThreadNotes(negotiation: negotiation),
            ],
          ],
          const SizedBox(height: DonySpacing.sm),
          _ViewParcelRow(negotiation: negotiation),
        ],
      ),
    );
  }
}

/// Ignore un second appui tant que l'action du premier n'est pas finie (un
/// `push` attend le retour de l'écran ouvert). Simple verrou, sans rendu :
/// aucun `setState`.
class _OncePressGuard extends StatefulWidget {
  const _OncePressGuard({required this.builder});

  final Widget Function(void Function(Future<void> Function() action) guard)
  builder;

  @override
  State<_OncePressGuard> createState() => _OncePressGuardState();
}

class _OncePressGuardState extends State<_OncePressGuard> {
  bool _running = false;

  void _guard(Future<void> Function() action) {
    if (_running) return;
    _running = true;
    unawaited(action().whenComplete(() => _running = false));
  }

  @override
  Widget build(BuildContext context) => widget.builder(_guard);
}

/// Commande en ligne en discussion : qui achète chez le marchand après
/// l'accord (`shoppingPurchaser` du back) et l'échéance du fil (fermé par le
/// back après 168 h sans nouvelle proposition ; la conversation ne compte pas).
class _ShoppingThreadNotes extends StatelessWidget {
  const _ShoppingThreadNotes({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Valeur inconnue : repli sur l'expéditeur, acheteur du contrat actuel.
    final purchaser = switch (negotiation.shoppingPurchaser) {
      'TRAVELER' => 'TRAVELER',
      _ => 'SENDER',
    };
    final viewer = negotiation.isTravelerView ? 'TRAVELER' : 'SENDER';
    final who = purchaser == viewer
        ? 'you'
        : purchaser == 'SENDER'
        ? 'sender'
        : 'other';
    return Column(
      key: const Key('nego-shopping-notes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DonySpacing.xs,
      children: [
        _NoteLine(
          key: const Key('nego-shopping-purchase-step'),
          icon: 'shopping-bag',
          text: l.shoppingThreadPurchaseStep(who),
        ),
        _NoteLine(
          key: const Key('nego-shopping-expiry'),
          icon: 'clock',
          text: l.shoppingThreadExpiry,
        ),
      ],
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({super.key, required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DonyIcon(icon, size: 16, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// « Discuter » d'un fil de commande en ligne : ouvre la conversation du colis
/// (`GET /conversations/bid/{bidId}`, puis `/conversations/:id`). Le bloc
/// d'ouverture vit ici, et non sur l'écran : un fil ordinaire ne le crée
/// jamais. Libellé par le rôle de l'autre partie, jamais par son nom.
class _ShoppingChatButton extends StatelessWidget {
  const _ShoppingChatButton({
    required this.bidId,
    required this.negotiation,
    this.button,
  });

  final String bidId;
  final BidNegotiation negotiation;

  /// Bouton à la place de l'icône (« Écrire à Moussa »), grisé pendant
  /// l'ouverture.
  final Widget Function(BuildContext context, VoidCallback? onPressed)? button;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ConversationOpenBloc>(
      create: (_) => getIt<ConversationOpenBloc>(),
      child: BlocConsumer<ConversationOpenBloc, ConversationOpenState>(
        listener: (context, state) {
          if (state is ConversationOpenSuccess) {
            final location = '/conversations/${state.conversation.id}';
            // Fil ouvert depuis ce chat (« Voir les propositions ») : on y
            // revient plutôt que d'empiler un second chat (recette du 15/12,
            // E3).
            if (popBackTo(context, location)) return;
            unawaited(context.push(location, extra: state.conversation));
          } else if (state is ConversationOpenError) {
            unawaited(ErrorPresenter.show(context, state.error));
          }
        },
        builder: (context, state) {
          final busy = state is ConversationOpenLoading;
          final onPressed = busy
              ? null
              : () => context.read<ConversationOpenBloc>().add(
                  ShoppingThreadChatOpenRequested(
                    bidId,
                    role: negotiation.viewerRole,
                  ),
                );
          final custom = button;
          if (custom != null) return custom(context, onPressed);
          return IconButton(
            key: const Key('nego-shopping-chat-btn'),
            tooltip: context.l10n.shoppingThreadChatTooltip(
              negotiation.isTravelerView ? 'sender' : 'traveler',
            ),
            onPressed: onPressed,
            icon: DonyIcon(
              'message-circle',
              size: 22,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          );
        },
      ),
    );
  }
}

/// « Voir le colis » : ouvre la fiche détaillée (FLUTTER-G9). Le récapitulatif
/// reste court ; la fiche montre tout, photos en grand comprises.
class _ViewParcelRow extends StatelessWidget {
  const _ViewParcelRow({required this.negotiation});

  final BidNegotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: DonyPressable(
        key: const Key('nego-view-parcel'),
        onTap: () =>
            BidNegotiationParcelSheet.show(context, negotiation: negotiation),
        child: Container(
          // Cible tactile ≥ 44 pt (HIG), sur toute la largeur de la carte.
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(DonyRadius.md),
          ),
          child: Row(
            children: [
              DonyIcon('package', color: cs.primary, size: 18),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  context.l10n.negotiationThreadViewParcel,
                  style: tt.labelLarge?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              DonyIcon('chevron-right', color: cs.primary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.icon, required this.label, this.trailing});

  final IconData icon;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: DonySpacing.sm),
          Expanded(child: Text(label, style: tt.bodyMedium)),
          if (trailing != null)
            Text(
              trailing!,
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

/// Échanges en bulles de chat, comme le fil « demande de colis ».
///
/// Le montant de chaque message est le TOTAL proposé (brut) : c'est le seul
/// que porte un message de trajet, et c'est ce qu'affichait déjà la liste
/// d'échanges. Le net du voyageur reste en tête, dans la carte héros.
class _MessagesTimeline extends StatelessWidget {
  const _MessagesTimeline({required this.negotiation, this.viewerUserId});

  final BidNegotiation negotiation;
  final String? viewerUserId;

  /// Auteur côté expéditeur : seul l'expéditeur propose sur un trajet, le
  /// premier message PROPOSAL est donc le sien. Sert de repli quand l'écran
  /// ne connaît pas l'utilisateur courant.
  String? get _senderId {
    for (final m in negotiation.messages) {
      if (m.kind == BidNegotiationMessageKind.proposal) return m.authorId;
    }
    return null;
  }

  bool _isMine(BidNegotiationMessage m) {
    final me = viewerUserId;
    if (me != null && me.isNotEmpty) return m.authorId == me;
    final sender = _senderId;
    if (sender == null) return false;
    return (m.authorId == sender) != negotiation.isTravelerView;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final messages = negotiation.messages;
    if (messages.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const Key('nego-timeline'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.negotiationThreadExchangesTitle,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: DonySpacing.md),
        for (var i = 0; i < messages.length; i++)
          Builder(
            builder: (context) {
              final m = messages[i];
              final mine = _isMine(m);
              final isLast = i == messages.length - 1;
              // Dernière offre reçue, à traiter : c'est à moi de jouer.
              // Le voyageur lit son net dans chaque bulle (FLUTTER-NS) ; repli
              // sur le brut avec un serveur antérieur ou côté expéditeur.
              final amount = negotiation.isTravelerView
                  ? (m.proposedNetEur ?? m.proposedGrossEur)
                  : m.proposedGrossEur;
              final highlight =
                  isLast &&
                  !mine &&
                  negotiation.myTurn &&
                  negotiation.status == 'NEGOTIATING' &&
                  (m.kind == BidNegotiationMessageKind.proposal ||
                      m.kind == BidNegotiationMessageKind.counter);
              return DonyNegoBubble(
                    key: Key('nego-bubble-${m.id}'),
                    kindLabel: _kindLabel(l, m.kind),
                    mine: mine,
                    highlight: highlight,
                    priceText: amount == null
                        ? null
                        : formatPriceIn(amount, negotiation.currency),
                    body: m.body,
                    sentAt: m.createdAt?.toLocal(),
                  )
                  .animate()
                  .fadeIn(duration: 200.ms, delay: (40 * i).ms)
                  .slideY(begin: 0.05);
            },
          ),
      ],
    );
  }

  /// Mêmes capitales que les bulles du fil « demande de colis ».
  static String _kindLabel(
    AppLocalizations l,
    BidNegotiationMessageKind kind,
  ) => switch (kind) {
    BidNegotiationMessageKind.proposal => l.negotiationMessageKindProposalBadge,
    BidNegotiationMessageKind.counter => l.negotiationMessageKindCounterBadge,
    BidNegotiationMessageKind.accept => l.negotiationStatusBadgeAccepted,
    BidNegotiationMessageKind.reject => l.negotiationMessageKindRejectedBadge,
  };
}

class _ThreadActions extends StatelessWidget {
  const _ThreadActions({required this.negotiation, required this.bidId});

  final BidNegotiation negotiation;
  final String bidId;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Le violet et l'orange foncés du fil ne se lisent pas sur le fond sombre :
    // teintes claires en thème sombre (texte du bandeau = teinte).
    final isLight = cs.brightness == Brightness.light;
    final violetTint = isLight
        ? DonyColors.threadStatusViolet
        : DonyColors.violetLight;
    final orangeTint = isLight ? DonyColors.threadStatusOrange : cs.secondary;

    // Même bandeau d'état que le fil « demande de colis » : icône et teinte
    // disent l'étape d'un coup d'œil, la phrase la détaille.
    Widget hint(
      String message,
      String key, {
      required String icon,
      required Color tint,
    }) => DonyNegoStateBanner(
      key: Key(key),
      message: message,
      iconAsset: icon,
      tint: tint,
    );

    // ── Après accord ────────────────────────────────────────────────────────
    // `AWAITING_PAYMENT` pour un accord réglé en ligne (carte ou mobile money,
    // départagés par le mode figé à la proposition), `PENDING` pour un accord
    // en espèces où c'est le voyageur qui règle la commission Yadony.
    final l = context.l10n;

    final request = shoppingRequestStageOf(negotiation, now: DateTime.now());
    if (request != null) return _requestActions(context, request);

    if (negotiation.isAwaitingMobileMoneyPayment) {
      if (negotiation.needsMyPayment) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            hint(
              l.negotiationThreadPayHint,
              'nego-pay-hint',
              icon: 'smartphone',
              tint: violetTint,
            ),
            const SizedBox(height: DonySpacing.md),
            _OncePressGuard(
              builder: (guard) => DonyButton(
                key: const Key('nego-pay-mobile-money-btn'),
                label: l.bidDetailPayByMobileMoney,
                iconAsset: 'smartphone',
                // Deux taps rapides empilaient deux écrans d'attente.
                onPressed: () => guard(() => _payByMobileMoney(context)),
              ),
            ),
          ],
        );
      }
      return hint(
        l.negotiationThreadAwaitingSenderPaymentHint,
        'nego-awaiting-payment-hint',
        icon: 'clock',
        tint: cs.warning,
      );
    }

    if (negotiation.isAwaitingCardPayment) {
      if (negotiation.needsMyPayment) {
        final bloc = context.read<BidNegotiationBloc>();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            hint(
              l.negotiationThreadPayHint,
              'nego-pay-hint',
              icon: 'credit-card',
              tint: violetTint,
            ),
            const SizedBox(height: DonySpacing.md),
            DonyButton(
              key: const Key('nego-pay-btn'),
              label: l.negotiationThreadPayButton,
              onPressed: () => bloc.add(BidNegotiationCheckoutRequested(bidId)),
            ),
          ],
        );
      }
      return hint(
        l.negotiationThreadAwaitingSenderPaymentHint,
        'nego-awaiting-payment-hint',
        icon: 'clock',
        tint: cs.warning,
      );
    }

    if (negotiation.needsMyCommissionSettlement) {
      return _TravelerCashCommissionActions(
        negotiation: negotiation,
        bidId: bidId,
      );
    }

    if (negotiation.isAwaitingCashSettlement) {
      return hint(
        negotiation.isTravelerView
            ? _cashTravelerHint(l, negotiation)
            : l.negotiationThreadCashSenderHint,
        'nego-awaiting-traveler-hint',
        icon: 'banknote',
        tint: negotiation.isTravelerView ? orangeTint : cs.success,
      );
    }

    if (negotiation.isDealConcluded) {
      // « Rendez-vous sur votre colis » sans aucun bouton pour y aller
      // (FLUTTER-P4, FLUTTER-MM).
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          hint(
            l.negotiationThreadClosedAccepted,
            'nego-closed-hint',
            icon: 'circle-check',
            tint: cs.success,
          ),
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: const Key('nego-see-parcel-btn'),
            label: l.negotiationThreadSeeParcelButton,
            onPressed: () => context.push('/bids/$bidId'),
          ),
        ],
      );
    }

    if (negotiation.isClosed) {
      return hint(
        _closedLabel(l, negotiation),
        'nego-closed-hint',
        icon: 'circle-x',
        tint: cs.onSurfaceVariant,
      );
    }

    if (!negotiation.myTurn) {
      // FLUTTER-EQ : sans ce bouton, l'auteur d'une proposition restait
      // bloqué jusqu'à la réponse ou l'expiration. L'endpoint d'annulation
      // clôt tout le fil (pour les deux parties), d'où « Annuler la
      // négociation » plutôt que « Retirer ma proposition ».
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          hint(
            l.negotiationThreadWaitingForReply(
              negotiation.counterpartyName ??
                  l.negotiationThreadCounterpartyFallback,
            ),
            'nego-waiting-hint',
            icon: 'hourglass',
            tint: cs.primary,
          ),
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            key: const Key('nego-cancel-btn'),
            label: l.negotiationThreadCancelButton,
            variant: DonyButtonVariant.secondary,
            onPressed: () => unawaited(
              CancelNegotiationSheet.show(
                context,
                bloc: context.read<BidNegotiationBloc>(),
                bidId: bidId,
                // Seul l'expéditeur propose sur un trajet ; un fil clos ne
                // bloque plus sa nouvelle offre côté serveur (seul un fil
                // NEGOTIATING compte comme « demande existante »).
                canReoffer: !negotiation.isTravelerView,
              ),
            ),
          ),
        ],
      );
    }

    return ValueListenableBuilder<Set<String>>(
      valueListenable: shoppingConsentRecording,
      builder: (context, recording, _) =>
          _answers(context, busy: recording.contains(bidId)),
    );
  }

  /// Même écran que le détail du colis (choix de l'opérateur puis confirmation
  /// sur le téléphone). Payé : le fil n'a plus rien à montrer. Sinon il est
  /// relu, le serveur a pu annuler l'accord à l'échéance du dépôt.
  Future<void> _payByMobileMoney(BuildContext context) async {
    final bloc = context.read<BidNegotiationBloc>();
    final paid = await context.push<bool>('/bids/$bidId/mobile-money/awaiting');
    if (!context.mounted) return;
    if (paid ?? false) {
      refreshActivityAfterBidChange(context);
      _leaveAfterPayment(
        context,
        bidId: bidId,
        shopping: negotiation.isShopping,
      );
    } else {
      // En silence : le fil reste affiché pendant la lecture.
      bloc.add(BidNegotiationRefreshRequested(bidId));
    }
  }

  /// Gestes de « Votre demande » : le même bloc et les mêmes écrans que la
  /// discussion.
  Widget _requestActions(BuildContext context, ShoppingRequestStage stage) {
    final bloc = context.read<BidNegotiationBloc>();
    return _OncePressGuard(
      builder: (guard) => ShoppingRequestActions(
        negotiation: negotiation,
        stage: stage,
        onPay: () => negotiation.isAwaitingMobileMoneyPayment
            ? guard(() => _payByMobileMoney(context))
            : bloc.add(BidNegotiationCheckoutRequested(bidId)),
        onAccept: () => bloc.add(BidNegotiationAcceptRequested(bidId)),
        onCounter: () => unawaited(
          CounterProposalSheet.show(
            context,
            bloc: bloc,
            bidId: bidId,
            negotiation: negotiation,
          ),
        ),
        onReject: () => bloc.add(BidNegotiationRejectRequested(bidId)),
        onCancel: () => guard(() async {
          if (await confirmShoppingRequestCancel(context, negotiation)) {
            bloc.add(BidNegotiationCancelRequested(bidId));
          }
        }),
        write: (button) => _ShoppingChatButton(
          bidId: bidId,
          negotiation: negotiation,
          button: button,
        ),
      ),
    );
  }

  /// « Accepter », « Contre-proposer », « Refuser ». [busy] : l'accord de
  /// réception part, sans feuille ; les trois attendent.
  Widget _answers(BuildContext context, {required bool busy}) {
    final l = context.l10n;
    final bloc = context.read<BidNegotiationBloc>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Adresse réglée sur le trajet : « Accepter » suffit, et voici à quoi
        // il engage. Sans elle, la feuille d'accord le dit.
        if (ShoppingDecisionFacts.shows(negotiation))
          const ShoppingDecisionCommitment(),
        DonyButton(
          key: const Key('nego-accept-btn'),
          label: l.negotiationThreadAcceptButton,
          isLoading: busy,
          // Achat en ligne : l'accord de réception du voyageur d'abord.
          onPressed: busy
              ? null
              : () async {
                  if (!await ensureNegotiationShoppingConsent(
                        context,
                        negotiation,
                        option: ShoppingDecisionFacts.readyOption(context),
                      ) ||
                      !context.mounted) {
                    return;
                  }
                  bloc.add(BidNegotiationAcceptRequested(bidId));
                },
        ),
        const SizedBox(height: DonySpacing.sm),
        DonyButton(
          key: const Key('nego-counter-btn'),
          label: l.negotiationThreadCounterButton,
          variant: DonyButtonVariant.secondary,
          // Au plafond de tours, seules l'acceptation et le refus restent
          // ouverts : le serveur refuserait toute nouvelle contre-offre.
          onPressed: negotiation.canCounter && !busy
              ? () async {
                  if (!await ensureNegotiationShoppingConsent(
                        context,
                        negotiation,
                        option: ShoppingDecisionFacts.readyOption(context),
                      ) ||
                      !context.mounted) {
                    return;
                  }
                  await CounterProposalSheet.show(
                    context,
                    bloc: bloc,
                    bidId: bidId,
                    negotiation: negotiation,
                  );
                }
              : null,
        ),
        const SizedBox(height: DonySpacing.sm),
        DonyButton(
          key: const Key('nego-reject-btn'),
          label: l.negotiationThreadRejectButton,
          variant: DonyButtonVariant.ghost,
          onPressed: busy
              ? null
              : () => bloc.add(BidNegotiationRejectRequested(bidId)),
        ),
      ],
    );
  }

  /// Un fil éteint porte toujours le même statut, `NEGOTIATION_CLOSED` : le
  /// serveur ne recycle plus les statuts de colis (REJECTED, CANCELLED,
  /// EXPIRED), qui faisaient réapparaître la discussion en demande refusée.
  ///
  /// La nuance perdue par le statut se relit sur le fil : un message REJECT
  /// n'est posé que lorsqu'une des deux parties ferme, jamais par le balayage
  /// d'expiration. Son absence signe donc une péremption. On teste sa présence
  /// plutôt que le dernier message, pour ne dépendre d'aucun ordre de tri.
  static String _closedLabel(AppLocalizations l, BidNegotiation negotiation) =>
      switch (negotiation.status) {
        _ when negotiation.isDealConcluded => l.negotiationThreadClosedAccepted,
        'NEGOTIATION_CLOSED' =>
          negotiation.messages.any(
                (m) => m.kind == BidNegotiationMessageKind.reject,
              )
              ? l.negotiationThreadClosedRejected
              : l.negotiationThreadClosedExpired,
        _ => l.negotiationThreadClosedDefault,
      };
}

/// Bandeau du voyageur d'un accord en espèces : régler les frais de service.
/// Commande en ligne en espèces à la livraison : ils sont compris dans le
/// brut qu'il recevra à la livraison (jamais « l'expéditeur vous les
/// rembourse », il ne le verra pas).
String _cashTravelerHint(AppLocalizations l, BidNegotiation negotiation) =>
    negotiation.isCashOnDelivery
    ? l.shoppingCashTravelerHint(
        formatPriceIn(negotiation.proposedGrossEur, negotiation.currency),
      )
    : l.negotiationThreadCashTravelerHint;

/// Accord en espèces, vue voyageur (FLUTTER-H7) : le prix est acquis, il
/// reste au voyageur à régler la commission Yadony avant l'échéance du
/// serveur, faute de quoi l'accord est annulé (`BidTimeoutScheduler`).
///
/// Même parcours que le détail du colis (`TravelerPendingBar` →
/// `dispatchBidAccept`, branche espèces) : `BidAcceptanceBloc`, fourni par la
/// route, prélève le portefeuille, gère le 3DS et signale un solde
/// insuffisant, auquel répond la feuille de recharge partagée avec le fil de
/// demande de colis. `requirePaymentAuth` passe avant chaque prélèvement.
///
/// Le refus du colis reprend l'action de refus du bid (`BidRejectRequested`)
/// sur un `BidBloc` propre à cette barre : fourni plus haut, il masquerait le
/// `BidBloc` global que `refreshActivityAfterBidChange` rafraîchit.
class _TravelerCashCommissionActions extends StatelessWidget {
  const _TravelerCashCommissionActions({
    required this.negotiation,
    required this.bidId,
  });

  final BidNegotiation negotiation;
  final String bidId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BidBloc>(
      create: (_) => getIt<BidBloc>(),
      child: _TravelerCashCommissionBar(
        negotiation: negotiation,
        bidId: bidId,
        screenContext: context,
      ),
    );
  }
}

class _TravelerCashCommissionBar extends StatelessWidget {
  const _TravelerCashCommissionBar({
    required this.negotiation,
    required this.bidId,
    required this.screenContext,
  });

  final BidNegotiation negotiation;
  final String bidId;

  /// Contexte au-dessus du `BidBloc` local : c'est lui qui atteint le
  /// `BidBloc` global des listes et la route du fil.
  final BuildContext screenContext;

  /// Biométrie ou PIN d'abord (règle des paiements), le prélèvement ensuite.
  /// `useCard` force la carte de commission, `fundingCurrency` le
  /// portefeuille d'appoint choisi après un solde insuffisant.
  Future<void> _settle(
    BuildContext context, {
    bool useCard = false,
    String? fundingCurrency,
  }) async {
    final acceptance = context.read<BidAcceptanceBloc>();
    final authenticated = await requirePaymentAuth(
      context,
      authService: getIt<LocalAuthService>(),
      userPrefs: getIt<HiveService>().userPrefs,
    );
    if (!context.mounted) return;
    if (!authenticated) {
      DonySnackbar.show(
        context,
        message: context.l10n.negotiationThreadPaymentNotConfirmed,
        type: DonySnackbarType.error,
      );
      return;
    }
    acceptance.add(
      useCard
          ? ace.BidAcceptWithCardRequested(bidId)
          : ace.BidAcceptRequested(bidId, fundingCurrency: fundingCurrency),
    );
  }

  Future<void> _decline(BuildContext context) async {
    final bidBloc = context.read<BidBloc>();
    final reason = await RejectReasonSheet.show(context);
    if (reason == null || !context.mounted) return;
    bidBloc.add(BidRejectRequested(bidId, reason: reason.code));
  }

  void _onAcceptance(BuildContext context, acs.BidAcceptanceState state) {
    if (state is acs.BidAccepted) {
      // Commission réglée, colis confirmé : les listes et le fil sont relus,
      // et l'écran de succès le dit (même écran que « À traiter »).
      refreshActivityAfterBidChange(screenContext);
      context.read<BidNegotiationBloc>().add(
        BidNegotiationFetchRequested(bidId),
      );
      unawaited(context.push('/bids/$bidId/accepted'));
    } else if (state is acs.BidWalletInsufficient) {
      unawaited(
        showCommissionSettlementSheet(
          context,
          requiredCommission: state.requiredCommission,
          availableBalance: state.availableBalance,
          hasCard: state.hasCard,
          currency: state.currency ?? negotiation.currency,
          breakdown: state.breakdown,
          bidCurrency: state.bidCurrency,
          alternatives: state.alternatives,
          fundingDetail: state.fundingDetail,
          onRetry: ({required useCard, fundingCurrency}) => unawaited(
            _settle(
              context,
              useCard: useCard,
              fundingCurrency: fundingCurrency,
            ),
          ),
        ),
      );
    } else if (state is acs.BidFailed) {
      DonySnackbar.show(
        context,
        message: state.displayMessage(context.l10n),
        type: DonySnackbarType.error,
      );
    }
  }

  void _onBid(BuildContext context, BidState state) {
    if (state is BidRejected) {
      DonySnackbar.show(context, message: context.l10n.bidListRejectedSnackbar);
      refreshActivityAfterBidChange(screenContext);
      screenContext.pop(true);
    } else if (state is BidError) {
      unawaited(ErrorPresenter.show(context, state.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final commission = negotiation.travelerCommission;
    final deadline = negotiation.commissionDueBy;

    return MultiBlocListener(
      listeners: [
        BlocListener<BidAcceptanceBloc, acs.BidAcceptanceState>(
          listener: _onAcceptance,
        ),
        BlocListener<BidBloc, BidState>(listener: _onBid),
      ],
      child: BlocBuilder<BidAcceptanceBloc, acs.BidAcceptanceState>(
        builder: (context, acceptance) => BlocBuilder<BidBloc, BidState>(
          builder: (context, bidState) {
            final settling = acceptance is acs.BidAccepting;
            final busy = settling || bidState is BidLoading;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DonyNegoStateBanner(
                  key: const Key('nego-awaiting-traveler-hint'),
                  message: _cashTravelerHint(l, negotiation),
                  iconAsset: 'banknote',
                  // Orange foncé illisible sur fond sombre (texte = teinte).
                  tint: cs.brightness == Brightness.light
                      ? DonyColors.threadStatusOrange
                      : cs.secondary,
                ),
                if (commission != null) ...[
                  const SizedBox(height: DonySpacing.sm),
                  Text(
                    l.negotiationThreadCashCommissionAmount(
                      formatPriceIn(commission, negotiation.currency),
                    ),
                    key: const Key('nego-cash-commission-amount'),
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (deadline != null) ...[
                  const SizedBox(height: DonySpacing.xs),
                  Center(
                    child: CommissionCountdown(
                      key: const Key('nego-cash-commission-countdown'),
                      deadline: deadline,
                    ),
                  ),
                ],
                const SizedBox(height: DonySpacing.md),
                DonyButton(
                  key: const Key('nego-settle-commission-btn'),
                  label: l.negotiationPayCommissionButton,
                  iconAsset: 'wallet',
                  isLoading: settling,
                  onPressed: busy ? null : () => unawaited(_settle(context)),
                ),
                const SizedBox(height: DonySpacing.xs),
                Center(
                  child: TextButton(
                    key: const Key('nego-decline-parcel-btn'),
                    onPressed: busy ? null : () => unawaited(_decline(context)),
                    child: Text(
                      l.negotiationThreadDeclineParcelButton,
                      style: tt.bodySmall?.copyWith(
                        color: cs.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Confirmation de l'annulation du fil (FLUTTER-EQ). Les deux boutons vivent
/// dans `stickyBottom` ; aucun état local, rien à disposer. Le bloc est passé
/// explicitement : la feuille s'ouvre sur le navigateur racine, hors de portée
/// du `BlocProvider` de l'écran.
abstract final class CancelNegotiationSheet {
  static Future<void> show(
    BuildContext context, {
    required BidNegotiationBloc bloc,
    required String bidId,
    required bool canReoffer,
  }) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    void close(BuildContext ctx) =>
        Navigator.of(ctx, rootNavigator: true).pop();

    return DonyBottomSheet.show<void>(
      context,
      title: l.negotiationThreadCancelSheetTitle,
      isDanger: true,
      stickyBottom: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyButton(
              key: const Key('nego-cancel-confirm'),
              label: l.negotiationThreadCancelSheetConfirm,
              variant: DonyButtonVariant.destructive,
              onPressed: () {
                bloc.add(BidNegotiationCancelRequested(bidId));
                close(sheetContext);
              },
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('nego-cancel-keep'),
              label: l.negotiationThreadCancelSheetKeep,
              variant: DonyButtonVariant.ghost,
              onPressed: () => close(sheetContext),
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.negotiationThreadCancelSheetBody,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (canReoffer) ...[
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.negotiationThreadCancelSheetReofferNote,
              key: const Key('nego-cancel-reoffer-note'),
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// Feuille de contre-offre. Le `DonyButton` vit dans `stickyBottom`, les
/// contrôleurs appartiennent au contenu (les champs survivent à l'animation
/// de fermeture), seul le notifier du bouton se dispose en `whenComplete`.
abstract final class CounterProposalSheet {
  static Future<void> show(
    BuildContext context, {
    required BidNegotiationBloc bloc,
    required String bidId,
    required BidNegotiation negotiation,
  }) {
    final l = context.l10n;
    final submitNotifier = ValueNotifier<VoidCallback?>(null);

    return DonyBottomSheet.show<void>(
      context,
      title: l.negotiationThreadCounterButton,
      // Jamais « en euros » : la devise est celle du trajet, figée à sa
      // publication, et le champ la porte déjà dans son libellé.
      subtitle: l.negotiationThreadCounterSubtitle,
      stickyBottom: ValueListenableBuilder<VoidCallback?>(
        valueListenable: submitNotifier,
        builder: (_, submit, _) => DonyButton(
          key: const Key('nego-counter-submit'),
          label: l.negotiationThreadCounterSubmitButton,
          onPressed: submit,
        ),
      ),
      child: _CounterProposalForm(
        bloc: bloc,
        bidId: bidId,
        // Voyageur et grille figée ou taux connus : saisie du NET qu'il
        // touchera, avec un aperçu du brut payé par l'expéditeur (FLUTTER-NS),
        // calculé sur la grille et les réductions figées du fil. Sinon,
        // saisie du brut comme avant (expéditeur, serveur antérieur).
        grossOfNet: negotiation.counterInNet
            ? (net) => grossForNegotiationNet(negotiation, net)
            : null,
        initialAmount: negotiation.counterInNet
            ? (negotiation.netEur ?? negotiation.proposedGrossEur)
            : negotiation.proposedGrossEur,
        currentGross: negotiation.proposedGrossEur,
        currencyCode: negotiation.currency,
        cashOnDelivery: negotiation.isCashOnDelivery,
        onSubmitReady: (fn) => WidgetsBinding.instance.addPostFrameCallback(
          (_) => submitNotifier.value = fn,
        ),
      ),
    ).whenComplete(submitNotifier.dispose);
  }
}

class _CounterProposalForm extends StatefulWidget {
  const _CounterProposalForm({
    required this.bloc,
    required this.bidId,
    required this.initialAmount,
    required this.currentGross,
    required this.currencyCode,
    required this.onSubmitReady,
    this.grossOfNet,
    this.cashOnDelivery = false,
  });

  final BidNegotiationBloc bloc;
  final String bidId;
  final double initialAmount;

  /// Brut actuellement sur la table : le serveur refuse une contre-offre dont
  /// le brut ne change pas (`counter-same-amount`), même saisie en net.
  final double currentGross;

  /// Brut payé par l'expéditeur pour un net saisi par le voyageur ; nul pour
  /// une saisie brute.
  final double Function(double net)? grossOfNet;
  final String currencyCode;
  final void Function(VoidCallback?) onSubmitReady;

  /// Espèces à la livraison : c'est le destinataire qui remet le brut, pas
  /// l'expéditeur.
  final bool cashOnDelivery;

  @override
  State<_CounterProposalForm> createState() => _CounterProposalFormState();
}

class _CounterProposalFormState extends State<_CounterProposalForm> {
  late final TextEditingController _amountCtrl;
  final _bodyCtrl = TextEditingController();
  bool _valid = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: widget.initialAmount.toStringAsFixed(2),
    );
    _amountCtrl.addListener(_validate);
    WidgetsBinding.instance.addPostFrameCallback((_) => _validate());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  double? _read() => parsePriceInput(_amountCtrl.text);

  bool get _inNet => widget.grossOfNet != null;

  /// Brut qui partira pour la saisie courante : la saisie elle-même en mode
  /// brut, l'aperçu calculé depuis le net sinon.
  double? _grossOf(double? amount) {
    if (amount == null) return null;
    final grossOf = widget.grossOfNet;
    return grossOf == null ? amount : grossOf(amount);
  }

  /// Montant inchangé : la contre-offre partait au prix d'en face pendant que
  /// le vrai prix était tapé dans le message (FLUTTER-MK). Jugé sur le brut,
  /// comme le serveur, et sur la saisie : un net retapé à l'identique aussi.
  bool get _unchanged {
    final amount = _read();
    if (amount == null) return false;
    if ((amount - widget.initialAmount).abs() < 0.01) return true;
    final gross = _grossOf(amount);
    return gross != null && (gross - widget.currentGross).abs() < 0.005;
  }

  void _validate() {
    final isValid = _read() != null && !_unchanged;
    if (isValid == _valid) return;
    _valid = isValid;
    widget.onSubmitReady(isValid ? _submit : null);
  }

  void _submit() {
    final amount = _read();
    if (amount == null) return;
    final body = _bodyCtrl.text.trim();
    widget.bloc.add(
      BidNegotiationCounterRequested(
        widget.bidId,
        proposedTotalEur: _inNet ? null : amount,
        proposedNetEur: _inNet ? amount : null,
        body: body.isEmpty ? null : body,
      ),
    );
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyTextField(
          key: const Key('nego-counter-amount'),
          controller: _amountCtrl,
          label: _inNet
              ? l.negotiationThreadCounterNetAmountLabel(
                  SupportedCurrency.symbolOf(widget.currencyCode),
                )
              : l.negotiationThreadCounterAmountLabel(
                  SupportedCurrency.symbolOf(widget.currencyCode),
                ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          requiredLabel: true,
        ),
        if (_inNet)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _amountCtrl,
            builder: (context, _, _) {
              final gross = _grossOf(_read());
              if (gross == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: DonySpacing.xs),
                child: Text(
                  widget.cashOnDelivery
                      ? l.shoppingCashCounterRecipientPays(
                          formatPriceIn(gross, widget.currencyCode),
                        )
                      : l.negotiationThreadCounterSenderWillPay(
                          formatPriceIn(gross, widget.currencyCode),
                        ),
                  key: const Key('nego-counter-gross-preview'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _amountCtrl,
          builder: (context, _, _) => _unchanged
              ? Padding(
                  padding: const EdgeInsets.only(top: DonySpacing.xs),
                  child: Text(
                    l.negotiationThreadCounterSameAmountHint,
                    key: const Key('nego-counter-same-amount'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: DonySpacing.base),
        DonyTextField(
          key: const Key('nego-counter-body'),
          controller: _bodyCtrl,
          label: l.negotiationThreadCounterMessageLabel,
          hint: l.negotiationThreadCounterMessageHint,
          maxLines: 3,
          minLines: 2,
        ),
      ],
    );
  }
}
