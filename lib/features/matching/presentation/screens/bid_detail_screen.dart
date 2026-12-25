import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/rating_events_service.dart';
import 'package:dony/core/services/trip_arrival_events_service.dart';
import 'package:dony/core/utils/share_position.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/cancellation/data/cancellation_fee_coverage.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_errors_shown_above.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_fee_config_builder.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/bid_labels.dart';
import 'package:dony/features/matching/presentation/widgets/action_bars/bid_detail_action_bars.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/paiement_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_step_moment.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_sticky_bar.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/tracking_actions.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_options_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_sticky_bar.dart';
import 'package:dony/features/matching/presentation/widgets/billet/pickup_code_renewal_sheet.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:dony/features/payments/wallet/presentation/commission_funding_options.dart';
import 'package:dony/features/payments/wallet/presentation/commission_shortfall_text.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_entry_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/ratings/presentation/open_rating.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_app_bar.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_body.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_discussion.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_tab_view.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/features/shopping/presentation/shopping_sender_footer.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/presentation/tracking_consent_prompt.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class BidDetailScreen extends StatelessWidget {
  final BidModel bid;

  /// When true, the back arrow goes to /home (the sender's "mes envois") instead
  /// of popping the navigation stack. Used after a fresh payment so the user
  /// doesn't go back to the create-bid form.
  final bool fromPayment;

  /// Ouvert depuis la notification `CONFIRMATION_CODE_REQUESTED`
  /// (`?action=new-code`, FLUTTER-G2) : si l'expéditeur doit générer un
  /// nouveau code, la feuille de régénération s'ouvre dès le chargement.
  final bool openCodeRenewal;

  /// Ouvert depuis une notification de supplément (`?action=supplement`) :
  /// la vue expéditeur comme la vue voyageur amènent l'encart du supplément à
  /// l'écran.
  final bool focusSupplement;

  /// Ouvert depuis une notification de modification de colis
  /// (`?action=amendment`, envoyée aussi au voyageur pour
  /// `BID_AMENDMENT_REQUESTED|REMINDER|ACCEPTED`) : les deux vues amènent la
  /// carte à l'écran.
  final bool focusAmendment;

  /// Ouvert depuis `DELIVERY_CONFIRMED` ou `RATING_REQUESTED`
  /// (`?action=rate`) : après le premier rendu, la file des avis passe par-
  /// dessus la fiche, une seule fois (`/ratings/pending?focus=<colis>`).
  final bool openRatingQueue;

  /// Ouvert depuis la notification d'acceptation d'un achat en ligne
  /// (`?action=shopping-order`) : « Commander chez [marchand] » du pied est
  /// mis en avant une seule fois.
  final bool focusShoppingOrder;

  /// Onglet ouvert d'abord (`?tab=discussion`), pour le colis d'un achat en
  /// ligne seulement.
  final ShoppingParcelTab initialTab;

  const BidDetailScreen({
    super.key,
    required this.bid,
    this.fromPayment = false,
    this.openCodeRenewal = false,
    this.focusSupplement = false,
    this.focusAmendment = false,
    this.openRatingQueue = false,
    this.focusShoppingOrder = false,
    this.initialTab = ShoppingParcelTab.parcel,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<BidBloc>()),
        BlocProvider(create: (_) => getIt<BidAcceptanceBloc>()),
        BlocProvider(create: (_) => getIt<TrackingBloc>()),
        BlocProvider(create: (_) => getIt<ConversationOpenBloc>()),
        BlocProvider(create: (_) => getIt<RatingBloc>()),
        BlocProvider(create: (_) => getIt<CancellationBloc>()),
        // Créé à la première lecture : jamais pour un colis sans onglets.
        BlocProvider(
          create: (_) => getIt<ShoppingParcelTabCubit>(param1: initialTab),
        ),
      ],
      child: _BidDetailView(
        initialBid: bid,
        fromPayment: fromPayment,
        openCodeRenewal: openCodeRenewal,
        focusSupplement: focusSupplement,
        focusAmendment: focusAmendment,
        openRatingQueue: openRatingQueue,
        focusShoppingOrder: focusShoppingOrder,
      ),
    );
  }
}

class _BidDetailView extends StatefulWidget {
  final BidModel initialBid;
  final bool fromPayment;
  final bool openCodeRenewal;
  final bool focusSupplement;
  final bool focusAmendment;
  final bool openRatingQueue;
  final bool focusShoppingOrder;
  const _BidDetailView({
    required this.initialBid,
    this.fromPayment = false,
    this.openCodeRenewal = false,
    this.focusSupplement = false,
    this.focusAmendment = false,
    this.openRatingQueue = false,
    this.focusShoppingOrder = false,
  });

  @override
  State<_BidDetailView> createState() => _BidDetailViewState();
}

class _BidDetailViewState extends State<_BidDetailView>
    with WidgetsBindingObserver {
  // Statuts vivants : le colis peut encore transitionner vers COMPLETED
  // à tout moment → le polling doit rester actif. PENDING et
  // PAYMENT_ESCROWED attendent la réponse du voyageur : sans relevé,
  // l'expéditeur ne voyait jamais l'acceptation (FLUTTER-CH). AWAITING_PAYMENT
  // attend le séquestre de l'expéditeur (30 min, mobile money) : le voyageur
  // voit le colis passer à ACCEPTED sans rien faire.
  static const _kPollingStatuses = {
    'PENDING',
    'PAYMENT_ESCROWED',
    'AWAITING_PAYMENT',
    'ACCEPTED',
    'HANDED_OVER',
    'IN_TRANSIT',
    'ARRIVED',
  };

  /// Relecture d'un colis en cours. 10 s auparavant : un colis reste dans ces
  /// statuts des jours entiers, et les pushs signalent déjà les changements.
  static const Duration _kPollingInterval = Duration(seconds: 30);

  late BidModel _bid;
  bool _skeletonLoading = false;

  /// Colis introuvable (404) : annulé puis supprimé, typiquement une demande
  /// carte jamais payée ouverte depuis une ancienne notification. L'écran
  /// affiche « Cette demande n'existe plus » et un accès à Mes envois au lieu
  /// de se refermer sur un simple message. Posé par le listener du BidBloc,
  /// lu par son builder (pas de setState).
  bool _notFound = false;

  /// Dernier identifiant d'utilisateur connecté vu par cet écran
  /// (FLUTTER-E5). L'AuthBloc passe par des états transitoires sans profil
  /// (`AuthLoading` d'un rafraîchissement, `AuthError` d'une action annexe,
  /// `AuthOtpSent` d'un ajout d'e-mail…) pendant lesquels l'utilisateur reste
  /// connecté : sans ce relais, l'expéditeur basculait sur la vue voyageur
  /// avec un bouton « Accepter ». Même mécanisme que `_lastUser` de
  /// `ProfileScreen`. Effacé seulement par un état de déconnexion franche.
  String? _lastUserId;
  Timer? _refreshTimer;
  StreamSubscription<Map<String, dynamic>>? _pushSub;
  StreamSubscription<String>? _arrivalSub;
  StreamSubscription<String>? _ratedSub;

  /// `?action=rate` : la file des avis s'ouvre par-dessus la fiche, une seule
  /// fois par ouverture de l'écran, après le premier chargement du colis (et
  /// non sur le squelette : un colis introuvable n'ouvre rien). Le drapeau
  /// tient lieu de garde : ni un relevé, ni un rebuild, ni le retour sur la
  /// fiche ne la rouvrent.
  bool _ratingQueuePrompted = false;

  void _maybeOpenRatingQueue(BidModel bid) {
    if (!widget.openRatingQueue || _ratingQueuePrompted) return;
    _ratingQueuePrompted = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_openRatingQueue(bid.id)),
    );
  }

  /// La file ne passe par-dessus la fiche que si elle contient ce colis : sur
  /// un back sans la file (404) ou un colis déjà noté, on reste sur la fiche
  /// plutôt que d'afficher « rien à noter » par-dessus.
  Future<void> _openRatingQueue(String bidId) async {
    if (!mounted || !getIt.isRegistered<RatingEntryCubit>()) return;
    final entry = await getIt<RatingEntryCubit>().resolve(bidId);
    if (!mounted || entry != RatingEntry.queue) return;
    unawaited(
      context.push(ratingQueueLocation(focusBidId: bidId, source: 'push')),
    );
  }

  /// `?action=shopping-order` : mise en avant de « Commander chez
  /// [marchand] », consommée par le premier pied qui la montre, abandonnée si
  /// le premier colis chargé n'a pas ce bouton.
  late final _shoppingOrderFocus = ShoppingOrderFocus(
    pending: widget.focusShoppingOrder,
  );

  /// La feuille de régénération (`?action=new-code`) ne s'ouvre qu'une fois,
  /// au premier chargement où l'expéditeur a un code à renouveler.
  bool _codeRenewalPrompted = false;

  /// Le moment d'étape du colis (modals programmés depuis l'admin) a été
  /// évalué pour cette ouverture de la fiche : une fois, au premier
  /// chargement du colis où le rôle du lecteur est connu ; ni un rebuild ni
  /// un relevé ne le réémettent.
  bool _parcelStepEvaluated = false;

  final _existingPaymentNotifier = ValueNotifier<PaymentModel?>(null);
  final _paymentLoadedNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bid = widget.initialBid;
    _skeletonLoading = _bid.isSkeleton;
    _lastUserId = context.read<AuthBloc>().state.currentUserId;
    context.read<BidBloc>().add(BidDetailRequested(_bid.id));
    _maybeWarmUpFeeConfig(context);
    // Colis squelette (notification, lien profond) : le rôle n'est connu qu'au
    // chargement, la lecture du paiement attend `BidDetailLoaded`.
    if (!_bid.isSkeleton) _loadPaymentStatus();
    if (_kPollingStatuses.contains(_bid.status)) {
      _refreshTimer = Timer.periodic(_kPollingInterval, (_) => _pollDetail());
    }
    if (getIt.isRegistered<NotificationService>()) {
      _pushSub = getIt<NotificationService>().foregroundPushStream.listen(
        _onForegroundPush,
      );
    }
    // Trajet marqué arrivé (depuis la barre de remise ou la fiche trajet) :
    // le colis passe en ARRIVED. Relu aussitôt, sinon la barre proposait
    // encore le scan Transit, refusé en 422 par le serveur (FLUTTER-D6).
    if (getIt.isRegistered<TripArrivalEventsService>()) {
      _arrivalSub = getIt<TripArrivalEventsService>().arrivals.listen((id) {
        if (mounted && id == _bid.announcementId) {
          context.read<BidBloc>().add(BidDetailRequested(_bid.id));
        }
      });
    }
    // Note envoyée pour ce colis, quelle que soit l'instance de RatingBloc
    // (invite automatique racine, feuille de cet écran, scan) — ou 409
    // « Déjà noté » : relu pour retirer « Noter le voyageur » côté
    // expéditeur et afficher le badge « Évaluation envoyée » côté voyageur
    // (FLUTTER-HQ).
    if (getIt.isRegistered<RatingEventsService>()) {
      _ratedSub = getIt<RatingEventsService>().rated.listen((id) {
        if (mounted && id == _bid.id) {
          context.read<BidBloc>().add(BidDetailRequested(_bid.id));
        }
      });
    }
  }

  /// Une push reçue application ouverte qui concerne ce colis (acceptation,
  /// refus, remise, restitution…) le relit aussitôt, sans attendre le
  /// prochain relevé. Le filtre sur le `bidId` vit dans le BidBloc.
  void _onForegroundPush(Map<String, dynamic> data) {
    if (!mounted) return;
    context.read<BidBloc>().add(
      BidDetailExternalChangeDetected(_bid.id, push: data),
    );
  }

  /// Retour au premier plan : une push reçue en arrière-plan (ex.
  /// `PARCEL_RETURNED`) n'atteint pas [_onForegroundPush], et le relevé
  /// périodique ne couvre pas un colis annulé en attente de retour — sans
  /// cette relecture, la fiche restait figée (Sentry FLUTTER-FN).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    context.read<BidBloc>().add(BidDetailExternalChangeDetected(_bid.id));
  }

  /// Relit le colis, sauf si personne ne le regarde : un autre écran ouvert
  /// par-dessus (conversation, suivi) ou l'application en arrière-plan. Le
  /// statut se met aussi à jour par les pushs, ce relevé n'est qu'un filet.
  void _pollDetail() {
    if (!mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    context.read<BidBloc>().add(BidDetailRequested(_bid.id));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    unawaited(_pushSub?.cancel());
    unawaited(_arrivalSub?.cancel());
    unawaited(_ratedSub?.cancel());
    _existingPaymentNotifier.dispose();
    _paymentLoadedNotifier.dispose();
    super.dispose();
  }

  /// Lecture du paiement en cours : l'ouverture de la fiche et son premier
  /// chargement la lançaient chacun, d'où deux GET identiques à chaque fois.
  bool _paymentRequestInFlight = false;

  Future<void> _loadPaymentStatus() async {
    // Refusé par le voyageur : remboursé en entier, rien à relire. Un colis
    // annulé est relu : la carte Paiement y prend le montant réellement
    // remboursé (`refundedAmount`, frais d'annulation retenus), absent d'un
    // back antérieur (la carte reste alors celle d'avant).
    if (_bid.status == 'REJECTED') {
      return;
    }
    // Cette lecture ne nourrit que la vue expéditeur (carte Paiement, barre
    // collante) : le voyageur, rôle résolu, ne la déclenche pas. Rôle non
    // résolu (aucun utilisateur connu, colis squelette sans expéditeur) :
    // comportement d'avant, on lit.
    if (_viewerIsTraveler(context)) return;
    // Colis en espèces : aucun paiement en ligne n'existe, la lecture rendait
    // 404 à chaque ouverture (staging 10/10). Rien à attendre.
    if (_bid.paymentMethod == BidPaymentMethod.cash) {
      _existingPaymentNotifier.value = null;
      _paymentLoadedNotifier.value = true;
      return;
    }
    if (_paymentRequestInFlight) return;
    _paymentRequestInFlight = true;
    try {
      final payment = await getIt<PaymentRepository>().getPaymentForBid(
        _bid.id,
      );
      if (mounted) {
        _existingPaymentNotifier.value = payment;
        _paymentLoadedNotifier.value = true;
      }
    } catch (_) {
      if (mounted) _paymentLoadedNotifier.value = true;
    } finally {
      _paymentRequestInFlight = false;
    }
  }

  void _showCardDeclinedSheet(BuildContext context, String message) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    DonyBottomSheet.show<void>(
      context,
      title: l.bidDetailCardDeclinedTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: cs.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            l.bidDetailCardDeclinedHint,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
      stickyBottom: DonyButton(
        label: l.bidDetailChangeCommissionCard,
        onPressed: () {
          context.pop();
          context.push('/payments/commission-method');
        },
      ),
    );
  }

  void _showWalletInsufficientSheet(
    BuildContext context,
    acs.BidWalletInsufficient state,
  ) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    DonyBottomSheet.show<void>(
      context,
      title: l.bidDetailInsufficientBalanceTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, line) in commissionShortfallLines(
            l,
            breakdown: state.breakdown,
            requiredCommission: state.requiredCommission,
            availableBalance: state.availableBalance,
            currency: state.currency,
            fundingDetail: state.fundingDetail,
          ).indexed) ...[
            if (i > 0) const SizedBox(height: 4),
            Text(
              line,
              style: i == 0
                  ? Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: cs.onSurface)
                  : Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            l.bidDetailInsufficientBalanceHint,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          CommissionFundingOptions(
            alternatives: state.alternatives,
            onSelected: (currency) {
              context.pop();
              context.read<BidAcceptanceBloc>().add(
                ace.BidAcceptRequested(state.bidId, fundingCurrency: currency),
              );
            },
          ),
        ],
      ),
      stickyBottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            label: commissionTopupLabel(
              l,
              tripCurrency: commissionTripCurrency(
                bidCurrency: state.bidCurrency,
                breakdown: state.breakdown,
                currency: state.currency,
              ),
              fallback: l.bidDetailTopupWallet,
            ),
            onPressed: () async {
              context.pop();
              // /topup/method est le point d'entrée correct : il compose le
              // WalletTopupMethodSelection attendu en extra par
              // /topup/amount, qui crasherait sans lui.
              final recharged = await context.push<bool>(
                '/payments/wallet/topup/method',
              );
              if ((recharged ?? false) && context.mounted) {
                context.read<BidAcceptanceBloc>().add(
                  ace.BidAcceptRequested(state.bidId),
                );
              }
            },
          ),
          if (state.hasCard) ...[
            const SizedBox(height: 8),
            DonyButton(
              label: l.bidDetailPayByCard,
              variant: DonyButtonVariant.secondary,
              onPressed: () {
                context.pop();
                context.read<BidAcceptanceBloc>().add(
                  ace.BidAcceptWithCardRequested(state.bidId),
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 8),
            DonyButton(
              label: l.bidDetailAddCard,
              variant: DonyButtonVariant.secondary,
              onPressed: () async {
                context.pop();
                await context.push('/payments/commission-method');
              },
            ),
          ],
        ],
      ),
    );
  }

  /// Identifiant de l'utilisateur courant, robuste aux états transitoires de
  /// l'AuthBloc (voir [_lastUserId]). `null` uniquement si aucun utilisateur
  /// n'a jamais été vu ou après une déconnexion.
  /// Notification « Le voyageur demande un nouveau code » (FLUTTER-G2) :
  /// ouvre la régénération si l'expéditeur a bien un code à renouveler. Sinon
  /// (déjà régénéré, vue voyageur), la fiche s'affiche normalement.
  void _maybeOpenCodeRenewal(BuildContext context, BidModel bid) {
    if (!widget.openCodeRenewal || _codeRenewalPrompted) return;
    final viewerId = _resolveViewerId(context.read<AuthBloc>().state);
    if (viewerId == null || viewerId != bid.senderId) return;
    _codeRenewalPrompted = true;
    if (!bid.needsNewPickupCode) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPickupCodeRenewalSheet(this.context, bidId: bid.id);
    });
  }

  /// Modal d'étape du colis : au premier chargement de cette ouverture où le
  /// rôle du lecteur est connu, le moment de l'étape (ACCEPTED, HANDED_OVER,
  /// IN_TRANSIT, ARRIVED, COMPLETED) part avec ce rôle ; rien hors des rails.
  /// Lecteur pas encore connu (état transitoire de l'AuthBloc) : l'ouverture
  /// n'est pas consommée, le chargement suivant réessaie. Le modal s'ouvre sur
  /// cette fiche ([context], qui voit les BLoCs de l'écran).
  void _maybeNotifyParcelStep(BuildContext context, BidModel bid) {
    if (_parcelStepEvaluated) return;
    final viewerId = _resolveViewerId(context.read<AuthBloc>().state);
    if (bidViewerRoles(bid, viewerId).isEmpty) return;
    _parcelStepEvaluated = true;
    final moment = bidParcelStepMoment(bid, viewerId: viewerId);
    if (moment != null) {
      VideoModalMoments.notifyParcelStep(moment, origin: context);
    }
  }

  /// La configuration des frais d'annulation a été demandée pour cet écran.
  bool _feeConfigWarmedUp = false;

  /// Textes des annulations de l'expéditeur (frais d'annulation allumés ou
  /// non) : configuration lue dès que le lecteur est connu comme
  /// l'expéditeur, pour qu'elle soit là quand la snackbar de l'absence
  /// confirmée la lit sans attendre. Le voyageur ne la lit jamais ; rôle
  /// inconnu (colis squelette, lecteur pas encore connu) : rien, relancé au
  /// chargement du colis. Une fois par écran.
  void _maybeWarmUpFeeConfig(BuildContext context) {
    if (_feeConfigWarmedUp || _bid.isSkeleton) return;
    final viewerId = _resolveViewerId(context.read<AuthBloc>().state);
    if (viewerId == null || viewerId != _bid.senderId) return;
    _feeConfigWarmedUp = true;
    warmUpCancellationFeeConfig();
  }

  /// `true` seulement quand le lecteur est connu ET n'est pas l'expéditeur du
  /// colis. Un colis squelette n'a pas encore d'expéditeur : rôle non résolu.
  bool _viewerIsTraveler(BuildContext context) {
    if (_bid.isSkeleton) return false;
    final viewerId = _resolveViewerId(context.read<AuthBloc>().state);
    return viewerId != null && viewerId != _bid.senderId;
  }

  String? _resolveViewerId(AuthState authState) {
    final id = authState.currentUserId;
    if (id != null) {
      return _lastUserId = id;
    }
    if (_isSignedOut(authState)) {
      return _lastUserId = null;
    }
    return _lastUserId;
  }

  static bool _isSignedOut(AuthState state) =>
      state is AuthInitial ||
      state is AuthAccountDeleted ||
      state is AuthGuestSessionReady;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    return BlocListener<BidAcceptanceBloc, acs.BidAcceptanceState>(
      listener: (context, state) {
        if (state is acs.BidAccepted) {
          DonySnackbar.show(
            context,
            message: l.bidDetailAcceptedSetHandoverWindow,
            type: DonySnackbarType.success,
          );
          askTrackingConsentAfterAccept(context);
          context.read<BidBloc>().add(BidDetailRequested(_bid.id));
        } else if (state is acs.BidWalletInsufficient) {
          _showWalletInsufficientSheet(context, state);
        } else if (state is acs.BidFailed) {
          // Achat en ligne sans accord de réception : la feuille d'accord se
          // rouvre seule (`dispatchBidAccept`), sans message.
          if (isShoppingConsentRequired(state.error)) return;
          final message = state.displayMessage(context.l10n);
          if (state.cardDeclined) {
            _showCardDeclinedSheet(context, message);
          } else {
            DonySnackbar.show(
              context,
              message: message,
              type: DonySnackbarType.error,
            );
          }
        }
      },
      child: BlocListener<CancellationBloc, CancellationState>(
        listener: (context, state) {
          if (state is NoShowReported) {
            DonySnackbar.show(
              context,
              // Signalement par l'expéditeur : annulation immédiate, pas de
              // délai de contestation à annoncer (FLUTTER-E3).
              message: state is TravelerNoShowReported
                  ? l.bidDetailTravelerNoShowReportedSnackbar
                  : l.bidDetailNoShowReportedSnackbar,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is DeliveryNoShowReported) {
            DonySnackbar.show(
              context,
              message: l.bidDetailDeliveryNoShowReportedSnackbar,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is DeliveryNoShowContested) {
            DonySnackbar.show(
              context,
              message: l.bidDetailContestSentSnackbar,
              type: DonySnackbarType.success,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is NoShowContested) {
            DonySnackbar.show(
              context,
              message: l.bidDetailContestSentSnackbar,
              type: DonySnackbarType.success,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is NoShowConfirmed) {
            DonySnackbar.show(
              context,
              // Colis couvert par les frais d'annulation : le serveur peut
              // retenir des frais sur l'absence confirmée, plus de promesse
              // « vous ne serez pas débité ».
              message:
                  isCoveredByCancellationFee(
                    _bid,
                    currentCancellationFeeConfig(),
                  )
                  ? l.bidDetailNoShowConfirmedSnackbarWithFee
                  : l.bidDetailNoShowConfirmedSnackbar,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is CancelledAfterHandover) {
            DonySnackbar.show(
              context,
              message: l.bidDetailCancelledAfterHandoverSnackbar,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is RescheduleKept) {
            DonySnackbar.show(
              context,
              message: l.bidRescheduleKeptSnackbar,
              type: DonySnackbarType.success,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is RescheduleWithdrawn) {
            DonySnackbar.show(
              context,
              message: l.bidRescheduleWithdrawnSnackbar,
              type: DonySnackbarType.success,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is ReturnConfirmed) {
            DonySnackbar.show(
              context,
              message: l.bidDetailReturnConfirmedSnackbar,
              type: DonySnackbarType.success,
            );
            context.read<BidBloc>().add(BidDetailRequested(_bid.id));
          } else if (state is CancellationError) {
            // Une feuille ouverte par-dessus la fiche qui DÉCLARE afficher
            // elle-même l'erreur (report de la tuile « À traiter », code de
            // retour) la montre au-dessus d'elle : le snackbar de l'écran
            // resterait caché dessous, et doublé il éteindrait le sien
            // (déduplication de DonySnackbar). Sinon, l'écran affiche.
            final shownAbove =
                !(ModalRoute.of(context)?.isCurrent ?? true) &&
                CancellationErrorsShownAbove.isClaimed(
                  context.read<CancellationBloc>(),
                );
            if (!shownAbove) ErrorPresenter.show(context, state.error);
            // Déclaration d'absence déjà levée, tranchée ou signalée, heure
            // limite ou délai de contestation vus autrement par le serveur :
            // la fiche affichée est périmée.
            if (state.noShowOutOfDate) {
              context.read<BidBloc>().add(BidDetailRequested(_bid.id));
            }
          }
        },
        child: BlocListener<RatingBloc, RatingState>(
          // Repli si le signal global n'est pas enregistré : en production,
          // la note de cette instance passe aussi par RatingEventsService
          // (voir initState), qui suffit à relire le colis.
          listenWhen: (_, _) => !getIt.isRegistered<RatingEventsService>(),
          listener: (context, state) {
            if (state is RatingSuccess) {
              context.read<BidBloc>().add(BidDetailRequested(_bid.id));
            }
          },
          child: BlocListener<ConversationOpenBloc, ConversationOpenState>(
            listener: (context, state) {
              if (state is ConversationOpenSuccess) {
                context.push(
                  '/conversations/${state.conversation.id}',
                  extra: state.conversation,
                );
              } else if (state is ConversationOpenError) {
                ErrorPresenter.show(context, state.error);
              }
            },
            child: BlocConsumer<BidBloc, BidState>(
              listener: (context, state) {
                if (state is BidAccepted) {
                  _bid = state.bid;
                  DonySnackbar.show(
                    context,
                    message: l.bidDetailAcceptedSnackbar,
                    type: DonySnackbarType.success,
                  );
                  askTrackingConsentAfterAccept(context);
                } else if (state is BidRejected) {
                  _bid = state.bid;
                  DonySnackbar.show(
                    context,
                    message: l.bidDetailRejectedSnackbar,
                  );
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                } else if (state is BidPresenceConfirmed) {
                  _bid = state.bid;
                  DonySnackbar.show(
                    context,
                    message: l.bidDetailPresenceConfirmedSnackbar,
                    type: DonySnackbarType.success,
                  );
                } else if (state is BidCancelled) {
                  _refreshTimer?.cancel();
                  _bid = state.bid;
                  DonySnackbar.show(
                    context,
                    message: l.bidDetailCancelledSnackbar,
                  );
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                } else if (state is BidCancelledBeforePayment) {
                  // Annulée côté back (rien de débité, voyageur prévenu) :
                  // retour à la liste, qui se recharge au retour de l'écran.
                  _refreshTimer?.cancel();
                  DonySnackbar.show(
                    context,
                    message: l.bidCancelBeforePaymentSuccessSnackbar,
                    type: DonySnackbarType.success,
                  );
                  if (context.canPop()) {
                    context.pop(true);
                  } else {
                    context.go('/home');
                  }
                } else if (state is BidDeleted) {
                  DonySnackbar.show(
                    context,
                    message: l.bidDetailDeletedSnackbar,
                  );
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                } else if (state is BidNotFound) {
                  _refreshTimer?.cancel();
                  _refreshTimer = null;
                  _notFound = true;
                  _skeletonLoading = false;
                } else if (state is BidDetailLoaded) {
                  final previousBidId = _bid.id;
                  final previousStatus = _bid.status;
                  final wasSkeleton = _bid.isSkeleton;
                  _bid = state.bid;
                  _skeletonLoading = false;
                  _maybeOpenCodeRenewal(context, state.bid);
                  _maybeOpenRatingQueue(state.bid);
                  _shoppingOrderFocus.settle(state.bid);
                  _maybeWarmUpFeeConfig(context);
                  _maybeNotifyParcelStep(context, state.bid);
                  if (state.bid.id != previousBidId) {
                    _existingPaymentNotifier.value = null;
                    _paymentLoadedNotifier.value = false;
                  }
                  // Premier chargement d'un colis squelette : la lecture du
                  // paiement (expéditeur seulement) n'a pas eu lieu à
                  // l'ouverture, quel que soit le statut.
                  if ((wasSkeleton ||
                          state.bid.status == 'PENDING' ||
                          state.bid.status == 'ACCEPTED') &&
                      !_paymentLoadedNotifier.value) {
                    _loadPaymentStatus();
                  } else if (previousStatus != state.bid.status &&
                      PaiementCard.cancelledStatuses.contains(
                        state.bid.status,
                      )) {
                    // Colis annulé sous les yeux de l'expéditeur (absence
                    // confirmée) : le paiement est relu pour le montant
                    // réellement remboursé.
                    _loadPaymentStatus();
                  }
                  // Restart timer if bid transitioned to a still-live status
                  // (statut vivant : passe à COMPLETED dès le retrait par le
                  // destinataire).
                  if (_kPollingStatuses.contains(state.bid.status) &&
                      _refreshTimer == null) {
                    _refreshTimer = Timer.periodic(
                      _kPollingInterval,
                      (_) => _pollDetail(),
                    );
                  } else if (!_kPollingStatuses.contains(state.bid.status)) {
                    _refreshTimer?.cancel();
                    _refreshTimer = null;
                  }
                } else if (state is BidError) {
                  if (_skeletonLoading) {
                    _skeletonLoading = false;
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  }
                  // Achat en ligne sans accord de réception : la feuille
                  // d'accord se rouvre seule (`dispatchBidAccept`).
                  if (!isShoppingConsentRequired(state.error)) {
                    ErrorPresenter.show(context, state.error);
                  }
                  // Le voyageur vient d'ajouter l'achat à un autre voyage :
                  // rien n'est annulé, la fiche montre la nouvelle date.
                  if (state.error.code == kShoppingMovedToNextTripCode) {
                    context.read<BidBloc>().add(BidDetailRequested(_bid.id));
                  }
                }
              },
              builder: (context, state) {
                if (_notFound) return const _BidGoneView();
                final isLoading = state is BidLoading;
                // Utilisateur courant résolu quel que soit l'état de
                // l'AuthBloc (AuthProfileUpdated, puis états transitoires,
                // FLUTTER-E5) : sinon l'expéditeur voyait la vue voyageur
                // (mauvais body, sticky bar « Accepter », menu options).
                final viewerId = _resolveViewerId(
                  context.watch<AuthBloc>().state,
                );
                final isSender = viewerId != null && viewerId == _bid.senderId;
                // Ni l'expéditeur ni le voyageur connu : jamais la vue
                // voyageur et ses boutons Accepter / Refuser (FLUTTER-XF,
                // colis d'un ancien compte resté en cache). Voyageur inconnu
                // (`travelerId` absent du colis en `extra`) : la lecture du
                // détail tranche, un 403 bascule sur la même vue.
                final travelerId = _bid.travelerId;
                if (!isSender &&
                    viewerId != null &&
                    travelerId != null &&
                    viewerId != travelerId) {
                  return const _BidGoneView();
                }

                // Code du titre : numéro de suivi quand le lecteur peut le voir
                // (le voyageur, à partir de la remise seulement), sinon début
                // de l'identifiant (ce n'est pas le numéro de suivi).
                final bidCode =
                    (isSender
                        ? _bid.trackingNumber
                        : travelerVisibleTrackingNumber(_bid)) ??
                    _bid.id.substring(0, 6).toUpperCase();

                return _page(
                  context,
                  title: '#$bidCode',
                  isSender: isSender,
                  actions: [
                    if (isSender && _bid.trackingToken != null)
                      IconButton(
                        icon: DonyIcon('share-curved', color: cs.onSurface),
                        tooltip: l.bidDetailShareTracking,
                        onPressed: () => shareTrackingLink(
                          _bid,
                          sharePositionOrigin: sharePositionOriginFor(context),
                        ),
                      ),
                    if (isSender)
                      IconButton(
                        icon: DonyIcon(
                          'ellipsis-vertical',
                          color: cs.onSurface,
                        ),
                        tooltip: l.bidDetailOptionsTitle,
                        onPressed: () => showSenderOptionsSheet(context, _bid),
                      ),
                    if (!isSender)
                      IconButton(
                        icon: DonyIcon(
                          'ellipsis-vertical',
                          color: cs.onSurface,
                        ),
                        tooltip: l.bidDetailOptionsTitle,
                        onPressed: () =>
                            showTravelerOptionsSheet(context, _bid),
                      ),
                  ],
                  body: _skeletonLoading
                      ? const DonyDetailSkeleton()
                      : isSender
                      // Seule la lecture du paiement reconstruit le corps : la
                      // carte Paiement dit « échoué » plutôt que « séquestré »,
                      // et le talon garde le QR quand le footer ne le propose
                      // pas (paiement carte introuvable).
                      ? ListenableBuilder(
                          listenable: Listenable.merge([
                            _existingPaymentNotifier,
                            _paymentLoadedNotifier,
                          ]),
                          // Achat en ligne réservé : la fiche tient sur un
                          // seul écran.
                          builder: (context, _) =>
                              ShoppingParcelBody.shows(_bid)
                              ? ShoppingParcelBody(
                                  bid: _bid,
                                  focusSupplement: widget.focusSupplement,
                                  focusAmendment: widget.focusAmendment,
                                  existingPayment:
                                      _existingPaymentNotifier.value,
                                  paymentLoaded: _paymentLoadedNotifier.value,
                                )
                              : SenderDetailBody(
                                  bid: _bid,
                                  focusSupplement: widget.focusSupplement,
                                  focusAmendment: widget.focusAmendment,
                                  existingPayment:
                                      _existingPaymentNotifier.value,
                                  paymentLoaded: _paymentLoadedNotifier.value,
                                ),
                        )
                      : TravelerDetailBody(
                          bid: _bid,
                          focusSupplement: widget.focusSupplement,
                          focusAmendment: widget.focusAmendment,
                        ),
                  bottomNavigationBar: isSender
                      ? (SenderStickyBar.hasAction(_bid)
                            ? ListenableBuilder(
                                listenable: Listenable.merge([
                                  _existingPaymentNotifier,
                                  _paymentLoadedNotifier,
                                ]),
                                builder: (context, _) => SenderStickyBar(
                                  bid: _bid,
                                  isLoading: isLoading,
                                  existingPayment:
                                      _existingPaymentNotifier.value,
                                  paymentLoaded: _paymentLoadedNotifier.value,
                                  shoppingOrderFocus: _shoppingOrderFocus,
                                  onPaymentReturned: () {
                                    context.read<BidBloc>().add(
                                      BidDetailRequested(_bid.id),
                                    );
                                    _loadPaymentStatus();
                                  },
                                ),
                              )
                            : null)
                      : (TravelerStickyBar.hasAction(_bid)
                            ? TravelerStickyBar(bid: _bid, isLoading: isLoading)
                            : null),
                );
              },
            ), // BlocConsumer<BidBloc>
          ), // BlocListener<ConversationOpenBloc>
        ), // BlocListener<RatingBloc>
      ), // BlocListener<CancellationBloc>
    ); // BlocListener<BidAcceptanceBloc>
  }

  void _leave() {
    if (widget.fromPayment) {
      context.go('/home');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  /// La fiche, ou ses deux onglets pour un achat en ligne accepté.
  Widget _page(
    BuildContext context, {
    required String title,
    required bool isSender,
    required List<Widget> actions,
    required Widget body,
    required Widget? bottomNavigationBar,
  }) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    if (_skeletonLoading || !shoppingParcelHasTabs(_bid)) {
      return Scaffold(
        backgroundColor: background,
        appBar: DonyAppBar(title: title, onBack: _leave, actions: actions),
        body: body,
        bottomNavigationBar: bottomNavigationBar,
      );
    }
    final tabs = context.watch<ShoppingParcelTabCubit>();
    void showParcel() => tabs.show(ShoppingParcelTab.parcel);
    final onParcel = tabs.state == ShoppingParcelTab.parcel;
    final returns = tabs.returnsToParcel;
    return PopScope(
      // Android : le retour ramène de la discussion au colis. Ailleurs, il
      // couperait le geste de retour au bord de l'écran.
      canPop: !returns || Theme.of(context).platform != TargetPlatform.android,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) showParcel();
      },
      child: Scaffold(
        backgroundColor: background,
        // La discussion s'occupe elle-même du clavier.
        resizeToAvoidBottomInset: onParcel,
        appBar: ShoppingParcelAppBar(
          bid: _bid,
          isSender: isSender,
          onBack: returns ? showParcel : _leave,
          actions: actions,
        ),
        body: ShoppingParcelTabView(
          tab: tabs.state,
          parcel: body,
          discussion: (_) => ShoppingParcelDiscussion(
            bid: _bid,
            isSender: isSender,
            onOpenParcel: showParcel,
          ),
        ),
        bottomNavigationBar: onParcel ? bottomNavigationBar : null,
      ),
    );
  }
}

/// Colis introuvable : un état clair plutôt qu'une erreur, avec un accès à
/// Mes envois (onglet Suivi).
class _BidGoneView extends StatelessWidget {
  const _BidGoneView();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: DonyAppBar(
        title: '',
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      body: Center(
        child: SingleChildScrollView(
          child: DonyEmptyState(
            key: const Key('bid-detail-gone'),
            iconAsset: 'package',
            title: l.bidDetailGoneTitle,
            description: l.bidDetailGoneBody,
            actionLabel: l.bidDetailGoneAction,
            onAction: () => context.go('/tracking'),
          ),
        ),
      ),
    );
  }
}
