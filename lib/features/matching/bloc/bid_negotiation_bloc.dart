import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/commission_grid_preload.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Fil de négociation du prix d'un trajet.
///
/// Style identique à [BidBloc] : le repository ne fait que passer, c'est ici
/// que les erreurs sont déballées (`unwrapDioError`) et que les events
/// analytics sont tirés, toujours en `unawaited`.
///
/// Avant d'émettre un fil encore en négociation vu par le voyageur, sa grille
/// de commission figée (`commissionGridId`) est chargée dans le magasin des
/// grilles : l'aperçu de sa contre-offre en net se calcule sur la grille du
/// bid, pas sur celle du jour. L'expéditeur, lui, ne calcule rien localement
/// (il saisit un brut et lit les frais servis) : son fil n'attend pas.
class BidNegotiationBloc
    extends Bloc<BidNegotiationEvent, BidNegotiationState> {
  final BidNegotiationRepository _repository;
  final AnalyticsService _analytics;
  final IConfigRepository _config;
  final Duration _gridTimeout;

  BidNegotiationBloc(
    this._repository,
    this._analytics,
    this._config, {
    Duration gridTimeout = kCommissionGridPreloadTimeout,
  }) : _gridTimeout = gridTimeout,
       super(const BidNegotiationInitial()) {
    on<BidNegotiationFetchRequested>(_onFetch);
    on<BidNegotiationOpenRequested>(_onOpen);
    on<BidNegotiationProposeRequested>(_onPropose);
    on<BidNegotiationCounterRequested>(_onCounter);
    on<BidNegotiationAcceptRequested>(_onAccept);
    on<BidNegotiationRejectRequested>(_onReject);
    on<BidNegotiationCancelRequested>(_onCancel);
    on<BidNegotiationReadRequested>(_onRead);
    on<BidNegotiationCheckoutRequested>(_onCheckout);
    on<BidNegotiationRefreshRequested>(_onRefresh);
  }

  /// Dernier fil connu : sert à garder l'écran affichable derrière une erreur.
  ///
  /// Champ dédié et non lecture de `state` : chaque action émet d'abord
  /// [BidNegotiationLoading], donc au moment du `catch` le state a déjà oublié
  /// le fil.
  BidNegotiation? _cachedThread;

  /// Numéro du dernier chargement ou de la dernière action : une relecture
  /// silencieuse partie avant eux n'a plus le droit d'émettre, sinon le fil
  /// d'avant un accord pouvait remplacer le fil accepté.
  int _loadSeq = 0;

  /// Relecture silencieuse en cours : une seule à la fois.
  bool _refreshing = false;

  /// Relecture demandée pendant celle en cours (push d'accord arrivée
  /// pendant la relecture du premier plan) : rejouée une fois à la fin,
  /// jamais jetée, sinon le fil gardait l'état d'avant l'accord.
  bool _refreshAgain = false;

  void _startLoading(Emitter<BidNegotiationState> emit) {
    _loadSeq++;
    emit(const BidNegotiationLoading());
  }

  void _emitLoaded(
    BidNegotiation thread,
    BidNegotiationAction action,
    Emitter<BidNegotiationState> emit,
  ) {
    _cachedThread = thread;
    emit(BidNegotiationLoaded(thread, action: action));
  }

  /// `parcel_kind: shopping` pour une commande en ligne, rien pour un colis
  /// ordinaire (ses mesures restent celles d'avant).
  static Map<String, Object> _parcelKind(BidNegotiation? thread) =>
      (thread?.isShopping ?? false)
      ? const {'parcel_kind': 'shopping'}
      : const {};

  /// Charge la grille figée de [thread] si l'app ne la connaît pas encore,
  /// seulement quand elle sert : fil vu par le voyageur et encore ouvert à la
  /// contre-offre. Ne lève jamais et rend la main au plus tard après
  /// [_gridTimeout] : un échec ou une lenteur laisse la grille en vigueur
  /// servir de repli.
  Future<BidNegotiation> _withGrid(BidNegotiation thread) async {
    if (thread.isTravelerView && !thread.isClosed) {
      await preloadCommissionGrids(
        [thread.commissionGridId],
        _config.getCommissionGridById,
        timeout: _gridTimeout,
      );
    }
    return thread;
  }

  /// [refreshBidId] : action sur un fil déjà affiché, refusée ou ratée. Le
  /// fil est relu en silence derrière le message : un refus vient souvent
  /// d'un fil changé entre-temps (l'autre partie a accepté, le fil a
  /// expiré), et ses boutons ne doivent pas rester ceux d'un état dépassé.
  void _emitError(
    Object e,
    Emitter<BidNegotiationState> emit, {
    String? refreshBidId,
  }) {
    emit(BidNegotiationError(unwrapDioError(e), negotiation: _cachedThread));
    // Écran quitté pendant l'appel : le bloc est fermé, `add` lèverait
    // « Cannot add new events after calling close » (erreur non rattrapée).
    if (refreshBidId != null && _cachedThread != null && !isClosed) {
      add(BidNegotiationRefreshRequested(refreshBidId));
    }
  }

  /// Voir [BidNegotiationRefreshRequested].
  Future<void> _onRefresh(
    BidNegotiationRefreshRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    final push = event.push;
    if (push != null &&
        (push['bidId']?.toString() != event.bidId ||
            push['type'] == 'NEW_MESSAGE')) {
      return;
    }
    if (state is BidNegotiationInitial || state is BidNegotiationLoading) {
      return;
    }
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    _refreshAgain = false;
    final seq = _loadSeq;
    try {
      final thread = await _withGrid(await _repository.thread(event.bidId));
      if (seq != _loadSeq || state is BidNegotiationLoading) return;
      _emitLoaded(thread, BidNegotiationAction.fetched, emit);
    } catch (_) {
      // Silence intentionnel : le fil affiché reste lisible.
    } finally {
      _refreshing = false;
      // Une seule relecture de plus pour toutes les demandes arrivées
      // pendant celle-ci. Inutile si une action a relu le fil entre-temps.
      final again = _refreshAgain;
      _refreshAgain = false;
      if (again && !isClosed && seq == _loadSeq) {
        add(BidNegotiationRefreshRequested(event.bidId));
      }
    }
  }

  Future<void> _onFetch(
    BidNegotiationFetchRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final thread = await _withGrid(await _repository.thread(event.bidId));
      _emitLoaded(thread, BidNegotiationAction.fetched, emit);
    } catch (e) {
      _emitError(e, emit);
    }
  }

  /// Ouverture du mode négociation. Aucun appel réseau : seul l'entonnoir
  /// est mesuré, la proposition elle-même viendra plus tard (ou jamais).
  void _onOpen(
    BidNegotiationOpenRequested event,
    Emitter<BidNegotiationState> emit,
  ) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripNegotiationOpened,
        properties: {'announcement_id': event.announcementId},
      ),
    );
  }

  Future<void> _onPropose(
    BidNegotiationProposeRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      // La réponse d'une proposition est toujours en vue expéditeur : aucune
      // grille figée à précharger (voir `_withGrid`).
      final thread = await _repository.propose(
        announcementId: event.announcementId,
        weightKg: event.weightKg,
        description: event.description,
        contentCategory: event.contentCategory,
        recipientName: event.recipientName,
        recipientPhone: event.recipientPhone,
        recipientUsername: event.recipientUsername,
        proposedTotalEur: event.proposedTotalEur,
        paymentMethod: event.paymentMethod,
        countryCode: event.countryCode,
        photoKeys: event.photoKeys,
        customItems: event.customItems,
        gridItems: event.gridItems,
        parcelValue: event.parcelValue,
        customsRiskAcknowledged: event.customsRiskAcknowledged,
      );
      _emitLoaded(thread, BidNegotiationAction.proposed, emit);
      // Ni description, ni destinataire, ni téléphone : on mesure si la
      // proposition portait des articles hors grille (le motif de négociation)
      // et le mode de paiement choisi à l'étape « Comment veux-tu payer ? ».
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationProposed,
          properties: {
            'announcement_id': event.announcementId,
            'has_custom_items': (event.customItems ?? const []).isNotEmpty,
            'custom_item_count': (event.customItems ?? const []).length,
            'payment_method': event.paymentMethod.apiValue,
          },
        ),
      );
    } catch (e) {
      _emitError(e, emit);
    }
  }

  Future<void> _onCounter(
    BidNegotiationCounterRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final thread = await _withGrid(
        await _repository.counter(
          event.bidId,
          proposedTotalEur: event.proposedTotalEur,
          proposedNetEur: event.proposedNetEur,
          body: event.body,
        ),
      );
      _emitLoaded(thread, BidNegotiationAction.countered, emit);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationCountered,
          properties: {
            'bid_id': thread.bidId,
            'round': thread.round,
            'actor': thread.viewerRole,
            ..._parcelKind(thread),
          },
        ),
      );
    } catch (e) {
      _emitError(e, emit, refreshBidId: event.bidId);
    }
  }

  Future<void> _onAccept(
    BidNegotiationAcceptRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final thread = await _withGrid(await _repository.accept(event.bidId));
      _emitLoaded(thread, BidNegotiationAction.accepted, emit);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationAccepted,
          properties: {
            'bid_id': thread.bidId,
            'round': thread.round,
            'actor': thread.viewerRole,
            ..._parcelKind(thread),
          },
        ),
      );
    } catch (e) {
      _emitError(e, emit, refreshBidId: event.bidId);
    }
  }

  Future<void> _onReject(
    BidNegotiationRejectRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final thread = await _withGrid(await _repository.reject(event.bidId));
      _emitLoaded(thread, BidNegotiationAction.rejected, emit);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationRejected,
          properties: {
            'bid_id': thread.bidId,
            'round': thread.round,
            'actor': thread.viewerRole,
            ..._parcelKind(thread),
          },
        ),
      );
    } catch (e) {
      _emitError(e, emit, refreshBidId: event.bidId);
    }
  }

  Future<void> _onCancel(
    BidNegotiationCancelRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final thread = await _withGrid(await _repository.cancel(event.bidId));
      _emitLoaded(thread, BidNegotiationAction.cancelled, emit);
      // Le retrait de l'offre côté trajet n'était pas tracé, contrairement au
      // refus : la fin du fil restait invisible.
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationCancelled,
          properties: {
            'bid_id': thread.bidId,
            'round': thread.round,
            'actor': thread.viewerRole,
            ..._parcelKind(thread),
          },
        ),
      );
    } catch (e) {
      _emitError(e, emit, refreshBidId: event.bidId);
    }
  }

  /// Paiement d'un accord scellé côté carte.
  ///
  /// Aucune garde d'appel concurrent ici, contrairement à [BidBloc] : le
  /// serveur est idempotent, un double tap renvoie le même `clientSecret`. Le
  /// [BidNegotiationLoading] émis d'abord garantit malgré tout la transition,
  /// sans quoi un second état Equatable-égal serait avalé en silence.
  Future<void> _onCheckout(
    BidNegotiationCheckoutRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    _startLoading(emit);
    try {
      final checkout = await _repository.negotiationCheckout(event.bidId);
      emit(BidNegotiationCheckoutReady(checkout, negotiation: _cachedThread));
      // Ni montant ni destinataire : seule l'entrée dans le tunnel de paiement
      // d'un accord négocié est mesurée.
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripNegotiationPaymentStarted,
          properties: {'bid_id': event.bidId, ..._parcelKind(_cachedThread)},
        ),
      );
    } catch (e) {
      _emitError(e, emit, refreshBidId: event.bidId);
    }
  }

  /// Accusé de lecture : purement cosmétique (badge de non-lus). Un échec ne
  /// doit jamais faire clignoter une erreur sur un fil parfaitement lisible.
  Future<void> _onRead(
    BidNegotiationReadRequested event,
    Emitter<BidNegotiationState> emit,
  ) async {
    try {
      await _repository.markRead(event.bidId);
    } catch (_) {
      // Silence intentionnel.
    }
  }
}
