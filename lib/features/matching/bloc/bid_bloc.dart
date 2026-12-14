import 'dart:async';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/trip_bids_events_service.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BidBloc extends Bloc<BidEvent, BidState> {
  final BidRepository _repository;
  final AnalyticsService _analytics;
  bool _checkoutInProgress = false;

  static const _myBidsTtl = Duration(minutes: 3);

  /// Statuts chargés par « mes colis » ([BidMyListRequested] et son
  /// rafraîchissement). Null = la liste complète, historique compris, dont ont
  /// besoin Mes colis et l'historique des livraisons. L'instance globale (accueil,
  /// feuilles de trajet) et le hub Activités ne regardent que les colis en cours :
  /// ils fixent ici leur ensemble pour ne plus recharger tout l'historique.
  Set<String>? myListStatuses;

  /// Charge aussi les offres de prix ouvertes, rangées dans
  /// [BidListLoaded.openNegotiations] et jamais dans les colis : l'instance
  /// globale (accueil, feuilles de trajet) marque « Offre envoyée » sur la carte
  /// du trajet (FLUTTER-GC). N'a d'effet qu'avec [myListStatuses].
  bool includeOpenNegotiations = false;

  Future<List<BidModel>> _loadMyBids() {
    final statuses = myListStatuses;
    return statuses == null
        ? _repository.getMyBids()
        : _repository.getMyBidsFiltered(
            statuses: statuses,
            includeNegotiating: includeOpenNegotiations,
          );
  }

  /// Sépare les offres ouvertes des colis : un écran qui lit [BidListLoaded.bids]
  /// ne voit jamais une discussion de prix.
  BidListLoaded _myList(List<BidModel> all) => BidListLoaded(
    [
      for (final b in all)
        if (b.status != kNegotiatingBidStatus) b,
    ],
    openNegotiations: [
      for (final b in all)
        if (b.status == kNegotiatingBidStatus) b,
    ],
  );

  /// Prévient l'écran du trajet qu'une demande a été acceptée, refusée ou un
  /// colis annulé. Facultatif : absent dans les tests unitaires.
  final TripBidsEventsService? _tripBidsEvents;

  BidBloc(
    this._repository,
    this._analytics, {
    TripBidsEventsService? tripBidsEvents,
  }) : _tripBidsEvents = tripBidsEvents,
       super(BidInitial()) {
    on<BidCheckoutRequested>(_onCheckoutRequested);
    on<BidCreateRequested>(_onCreateRequested);
    on<BidListRequested>(_onListRequested);
    on<BidDetailRequested>(_onDetailRequested);
    on<BidDetailReplaced>((e, emit) => emit(BidDetailLoaded(e.bid)));
    on<BidDetailExternalChangeDetected>(_onExternalChangeDetected);
    on<BidAcceptRequested>(_onAcceptRequested);
    on<BidAcceptMobileMoneyRequested>(_onAcceptMobileMoneyRequested);
    on<BidRejectRequested>(_onRejectRequested);
    on<BidConfirmPresenceRequested>(_onConfirmPresenceRequested);
    on<BidMyListRequested>(_onMyListRequested);
    on<BidMyListAutoRefreshRequested>(_onMyListAutoRefreshRequested);
    on<BidCancelRequested>(_onCancelRequested);
    on<BidHideRequested>(_onHideRequested);
    on<BidCancelBeforePaymentRequested>(_onCancelBeforePaymentRequested);
    on<BidDeleteRequested>(_onDeleteRequested);
    on<BidTravelerDismissRequested>(_onTravelerDismissRequested);
    on<BidQuoteRequested>(_onQuoteRequested);
    on<BidSessionReset>((_, emit) => emit(BidInitial()));
  }

  Future<void> _onCheckoutRequested(
    BidCheckoutRequested event,
    Emitter<BidState> emit,
  ) async {
    if (_checkoutInProgress) return;
    _checkoutInProgress = true;
    emit(BidLoading());
    try {
      final response = await _repository.checkoutBid(
        announcementId: event.announcementId,
        weightKg: event.weightKg,
        description: event.description,
        contentCategory: event.contentCategory,
        recipientName: event.recipientName,
        recipientPhone: event.recipientPhone,
        recipientUsername: event.recipientUsername,
        photoKeys: event.photoKeys,
        gridItems: event.gridItems,
        parcelValue: event.parcelValue,
        customsRiskAcknowledged: event.customsRiskAcknowledged,
        shopping: event.shopping,
      );
      emit(BidCheckoutReady(response));
      // Offre carte créée en attente de paiement : sans cet événement, une
      // offre carte abandonnée avant de payer n'apparaissait nulle part
      // (`bid_submitted` ne couvrait que les autres moyens).
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidCheckoutStarted,
          properties: {
            'announcement_id': event.announcementId,
            'bid_id': response.bidId,
            'weight_kg': event.weightKg,
            'currency': response.currency,
            'payment_method': 'card',
            if (event.shopping != null) 'parcel_kind': 'shopping',
          },
        ),
      );
      _logShoppingCreated(event.shopping, event.weightKg);
    } catch (e) {
      final error = unwrapDioError(e);
      _logSubmitFailed('card', error, shopping: event.shopping != null);
      emit(BidError(error));
    } finally {
      _checkoutInProgress = false;
    }
  }

  Future<void> _onCreateRequested(
    BidCreateRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.createBid(
        announcementId: event.announcementId,
        weightKg: event.weightKg,
        description: event.description,
        contentCategory: event.contentCategory,
        recipientName: event.recipientName,
        recipientPhone: event.recipientPhone,
        recipientUsername: event.recipientUsername,
        paymentMethod: event.paymentMethod,
        countryCode: event.countryCode,
        promoCode: event.promoCode,
        photoKeys: event.photoKeys,
        gridItems: event.gridItems,
        parcelValue: event.parcelValue,
        customsRiskAcknowledged: event.customsRiskAcknowledged,
        shopping: event.shopping,
      );
      emit(BidCreated(bid));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidSubmitted,
          properties: {
            'announcement_id': bid.announcementId,
            'weight_kg': bid.weightKg ?? 0.0,
            'price_per_kg': bid.pricePerKg ?? 0.0,
            'payment_method': event.paymentMethod.name,
            if (event.shopping != null) 'parcel_kind': 'shopping',
          },
        ),
      );
      _logShoppingCreated(event.shopping, event.weightKg);
    } catch (e) {
      final error = unwrapDioError(e);
      _logSubmitFailed(
        event.paymentMethod.name,
        error,
        shopping: event.shopping != null,
      );
      emit(BidError(error));
    }
  }

  /// Demande de colis achat en ligne créée : `merchant` (code d'une boutique
  /// de la vitrine, le même que `shopping_merchant_opened` ; absent pour
  /// « Autre ») et `weight`, rien d'autre. Un colis ordinaire n'émet rien.
  void _logShoppingCreated(ShoppingDetails? shopping, double? weightKg) {
    if (shopping == null) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingParcelCreated,
        properties: shoppingEventProperties(
          merchant: shoppingVitrineAnalyticsCode(shopping.merchantCode),
          weight: weightKg,
        ),
      ),
    );
  }

  /// Envoi d'offre refusé (prix sous le minimum, limite, réseau…). Propriétés
  /// `payment_method` et `error_code` (`unknown` sans code métier), plus
  /// `parcel_kind: shopping` pour un achat en ligne.
  void _logSubmitFailed(
    String paymentMethod,
    AppException error, {
    bool shopping = false,
  }) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.bidSubmitFailed,
        properties: {
          'payment_method': paymentMethod,
          'error_code': error.code ?? 'unknown',
          if (shopping) 'parcel_kind': 'shopping',
        },
      ),
    );
  }

  Future<void> _onListRequested(
    BidListRequested event,
    Emitter<BidState> emit,
  ) async {
    if (!event.silent) emit(BidLoading());
    try {
      final bids = await _repository.getBidsForAnnouncement(
        event.announcementId,
      );
      emit(BidListLoaded(bids));
    } catch (e) {
      final wrapped = unwrapDioError(e);
      if (wrapped is NotFoundException) {
        emit(BidNotFound());
      } else if (!event.silent) {
        emit(BidError(wrapped));
      }
      // Relecture silencieuse en échec : la dernière liste reste affichée.
    }
  }

  Future<void> _onDetailRequested(
    BidDetailRequested event,
    Emitter<BidState> emit,
  ) async {
    // Pas de BidLoading : refresh silencieux — ne pas désactiver les boutons.
    try {
      final bid = await _repository.getBidById(event.bidId);
      emit(BidDetailLoaded(bid));
    } catch (e) {
      final wrapped = unwrapDioError(e);
      // 403 : le colis n'appartient pas au compte courant (ni expéditeur ni
      // voyageur). Même traitement qu'un 404 : l'écran ne garde jamais un
      // colis reçu en `extra` avec ses actions (FLUTTER-XF).
      if (wrapped is NotFoundException || wrapped is ForbiddenException) {
        emit(BidNotFound());
      }
      // Autres erreurs réseau : silence intentionnel
    }
  }

  Future<void> _onExternalChangeDetected(
    BidDetailExternalChangeDetected event,
    Emitter<BidState> emit,
  ) async {
    final push = event.push;
    if (push != null && push['bidId']?.toString() != event.bidId) return;
    await _onDetailRequested(BidDetailRequested(event.bidId), emit);
  }

  Future<void> _onAcceptRequested(
    BidAcceptRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.acceptBid(event.bidId);
      emit(BidAccepted(bid));
      _tripBidsEvents?.notifyChanged(bid.announcementId);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidAccepted,
          properties: {'bid_id': bid.id},
        ),
      );
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  /// Acceptation d'un bid mobile money (pawaPay) : le voyageur n'a aucune
  /// interaction Stripe à effectuer, contrairement au cash (BidAcceptanceBloc)
  /// ou à la carte. Même gestion d'états/erreurs que [_onAcceptRequested].
  Future<void> _onAcceptMobileMoneyRequested(
    BidAcceptMobileMoneyRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.acceptMobileMoneyBid(event.bidId);
      emit(BidAccepted(bid));
      _tripBidsEvents?.notifyChanged(bid.announcementId);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidAccepted,
          properties: {'bid_id': bid.id, 'payment_method': 'mobile_money'},
        ),
      );
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onRejectRequested(
    BidRejectRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.rejectBid(
        event.bidId,
        reason: event.reason,
      );
      emit(BidRejected(bid));
      _tripBidsEvents?.notifyChanged(bid.announcementId);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidRejected,
          properties: {
            'bid_id': bid.id,
            // Code de la liste fermée (FLUTTER-AF), jamais un texte saisi.
            if (event.reason != null) 'reason': event.reason!,
          },
        ),
      );
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onConfirmPresenceRequested(
    BidConfirmPresenceRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.confirmPresence(event.bidId);
      emit(BidPresenceConfirmed(bid));
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onMyListRequested(
    BidMyListRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bids = await _loadMyBids();
      emit(_myList(bids));
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onMyListAutoRefreshRequested(
    BidMyListAutoRefreshRequested event,
    Emitter<BidState> emit,
  ) async {
    final current = state;

    if (current is BidListLoaded) {
      final stale = DateTime.now().difference(current.fetchedAt) > _myBidsTtl;
      // Données fraîches et pas de force → rien à faire
      if (!stale && !event.force) {
        return;
      }

      // Données périmées → refresh silencieux (pas de BidLoading, l'UI reste visible)
      emit(
        BidListLoaded(
          current.bids,
          fetchedAt: current.fetchedAt,
          isRefreshing: true,
          openNegotiations: current.openNegotiations,
        ),
      );
      try {
        final bids = await _loadMyBids();
        emit(_myList(bids));
      } on DioException catch (_) {
        // On garde les anciennes données en cas d'erreur réseau
        emit(
          BidListLoaded(
            current.bids,
            fetchedAt: current.fetchedAt,
            openNegotiations: current.openNegotiations,
          ),
        );
      } catch (_) {
        emit(
          BidListLoaded(
            current.bids,
            fetchedAt: current.fetchedAt,
            openNegotiations: current.openNegotiations,
          ),
        );
      }
    } else {
      // Pas encore de données → chargement initial normal
      emit(BidLoading());
      try {
        final bids = await _loadMyBids();
        emit(_myList(bids));
      } catch (e) {
        emit(BidError(unwrapDioError(e)));
      }
    }
  }

  Future<void> _onCancelRequested(
    BidCancelRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final bid = await _repository.cancelBid(
        event.bidId,
        reason: event.reason,
      );
      emit(BidCancelled(bid));
      _tripBidsEvents?.notifyChanged(bid.announcementId);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidCancelled,
          properties: {'actor': event.actor, 'status': bid.status},
        ),
      );
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onHideRequested(
    BidHideRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      await _repository.hideBid(event.bidId);
      emit(BidHidden());
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  /// Vraie annulation avant paiement. Trois issues :
  /// - succès → [BidCancelledBeforePayment] ;
  /// - back antérieur (404 sans code métier, route inconnue, ou 405) → repli
  ///   sur le masquage d'avant, [BidDeleted] (PR jumelle, l'app peut précéder
  ///   le déploiement du back) ;
  /// - refus (409 : paiement déjà validé ou en cours) → [BidError] puis la
  ///   fiche relue, pour que l'écran montre l'état réel du colis.
  Future<void> _onCancelBeforePaymentRequested(
    BidCancelBeforePaymentRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      final already = await _repository.cancelBeforePayment(event.bidId);
      emit(BidCancelledBeforePayment(alreadyCancelled: already));
      _tripBidsEvents?.notifyChanged();
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.bidCancelledBeforePayment,
          properties: {
            'payment_method': event.paymentMethod,
            'already_cancelled': already,
            'fallback': false,
          },
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      if (_isLegacyBackend(error)) {
        try {
          await _repository.hideBid(event.bidId);
          emit(BidDeleted());
          unawaited(
            _analytics.logEvent(
              AnalyticsEvents.bidCancelledBeforePayment,
              properties: {
                'payment_method': event.paymentMethod,
                'fallback': true,
              },
            ),
          );
        } catch (e2) {
          emit(BidError(unwrapDioError(e2)));
        }
        return;
      }
      emit(BidError(error));
      if (error is ConflictException) {
        try {
          emit(BidDetailLoaded(await _repository.getBidById(event.bidId)));
        } catch (_) {
          // Fiche illisible : l'erreur est déjà affichée, le polling relira.
        }
      }
    }
  }

  /// Back sans l'endpoint : 404 « No endpoint matches this path » (aucun
  /// code métier, d'où le code synthétique `NOT_FOUND`) ou 405. Un 404
  /// `bid-not-found` vient du nouveau back : la demande n'existe plus.
  static bool _isLegacyBackend(AppException error) {
    if (error is NotFoundException) return error.code == 'NOT_FOUND';
    return error.code == '405';
  }

  Future<void> _onDeleteRequested(
    BidDeleteRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      await _repository.hideBid(event.bidId);
      emit(BidDeleted());
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  Future<void> _onTravelerDismissRequested(
    BidTravelerDismissRequested event,
    Emitter<BidState> emit,
  ) async {
    emit(BidLoading());
    try {
      await _repository.dismissBidAsTraveler(event.bidId);
      emit(BidDeleted());
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  /// Calcule le devis (net/commission/total) avec promo éventuel.
  /// Émet [BidQuoteLoaded] si OK, [BidPromoError] si le promo est invalide.
  Future<void> _onQuoteRequested(
    BidQuoteRequested event,
    Emitter<BidState> emit,
  ) async {
    final backgroundKey = event.backgroundKey;
    if (backgroundKey != null) {
      await _backgroundQuote(event, backgroundKey, emit);
      return;
    }
    emit(BidQuoteLoading());
    try {
      final quote = await _repository.quoteBid(
        announcementId: event.announcementId,
        weightKg: event.weightKg,
        promoCode: event.promoCode,
        gridItems: event.gridItems,
      );
      emit(BidQuoteLoaded(quote));
    } on DioException catch (e) {
      final wrapped = unwrapDioError(e);
      // Erreurs promo → BidPromoError (ne polluent pas les autres états du BLoC).
      if (_promoErrorCodes.contains(wrapped.code)) {
        emit(BidPromoError(wrapped));
      } else {
        emit(BidError(wrapped));
      }
    } catch (e) {
      emit(BidError(unwrapDioError(e)));
    }
  }

  static const _promoErrorCodes = {
    'promo-not-found',
    'promo-expired',
    'promo-limit-reached',
    'promo-not-eligible',
  };

  /// Devis d'arrière-plan (grille de commission) : jamais d'erreur affichée.
  /// Avec un code appliqué qui n'est plus valide, le refus est signalé
  /// ([BidQuoteBackgroundPromoRejected]) puis le devis repart sans code, pour
  /// que le total montré reste celui qui sera prélevé.
  Future<void> _backgroundQuote(
    BidQuoteRequested event,
    String backgroundKey,
    Emitter<BidState> rawEmit,
  ) async {
    // Une offre en cours d'envoi (BidLoading) ne doit jamais être recouverte
    // par un devis de fond : son résultat est alors abandonné.
    void emit(BidState next) {
      if (state is! BidLoading) rawEmit(next);
    }

    Future<BidQuoteResponse> quote(String? promoCode) => _repository.quoteBid(
      announcementId: event.announcementId,
      weightKg: event.weightKg,
      promoCode: promoCode,
      gridItems: event.gridItems,
    );
    try {
      emit(
        BidQuoteLoaded(
          await quote(event.promoCode),
          backgroundKey: backgroundKey,
        ),
      );
      return;
    } on DioException catch (e) {
      final wrapped = unwrapDioError(e);
      if (event.promoCode == null || !_promoErrorCodes.contains(wrapped.code)) {
        emit(BidQuoteBackgroundFailed(backgroundKey));
        return;
      }
      emit(BidQuoteBackgroundPromoRejected(wrapped, backgroundKey));
    } catch (_) {
      emit(BidQuoteBackgroundFailed(backgroundKey));
      return;
    }
    try {
      emit(BidQuoteLoaded(await quote(null), backgroundKey: backgroundKey));
    } catch (_) {
      emit(BidQuoteBackgroundFailed(backgroundKey));
    }
  }
}
