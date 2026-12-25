import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_ongoing.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Geste de la section « En cours » ; le nom est la valeur de la propriété
/// `action` de `shopping_ongoing_tapped`. « Réserver » n'y est pas :
/// `shopping_find_traveler_tapped` le mesure déjà.
enum ShoppingOngoingAction {
  /// « Commander » d'un colis accepté.
  order,

  /// « Voir l'article » : plus émis, les articles ont quitté la section.
  item,

  /// Ligne d'un colis à commander.
  parcel,

  /// « Payer ».
  pay,

  /// Ligne d'une discussion ou d'un transport à payer.
  thread,

  /// « Reprendre chez » de « Ma liste », ouverte d'ici.
  resume,

  /// Ligne d'une liste, qui ouvre « Ma liste ».
  edit,
}

/// Achats en ligne en cours de l'expéditeur, montrés en tête de la vitrine.
///
/// Les colis viennent tous de la liste (`GET /bids/me`), où l'adresse du
/// voyageur n'est jamais servie : la fiche relue d'un colis, qui la porte,
/// n'entre jamais ici. Leur bloc `shopping` n'est jamais nul
/// ([splitShoppingOngoing]).
class ShoppingOngoingState extends Equatable {
  const ShoppingOngoingState({
    this.loaded = false,
    this.toOrder = const [],
    this.toPay = const [],
    this.inDiscussion = const [],
  });

  /// Une première lecture a abouti. Avant elle (ou si elle échoue), rien à
  /// montrer : ni squelette, ni message.
  final bool loaded;

  /// Acceptés, à commander chez le marchand.
  final List<BidModel> toOrder;

  /// Prix accordé, transport à payer.
  final List<BidModel> toPay;

  /// Propositions en discussion, ou accord en espèces à confirmer.
  final List<BidModel> inDiscussion;

  /// Aucun colis en cours.
  bool get isEmpty => toOrder.isEmpty && toPay.isEmpty && inDiscussion.isEmpty;

  @override
  List<Object?> get props => [loaded, toOrder, toPay, inDiscussion];

  /// Des compteurs seulement : un colis porte des noms, des articles et des
  /// montants.
  @override
  String toString() =>
      'ShoppingOngoingState(loaded: $loaded, toOrder: ${toOrder.length}, '
      'toPay: ${toPay.length}, inDiscussion: ${inDiscussion.length})';
}

/// Lit ce qui est en cours chez l'expéditeur pour la vitrine Shopping.
///
/// Un seul appel (`GET /bids/me`, deux pages au plus) rend les trois listes ;
/// la sélection, elle, vient de `ShoppingSelectionStore`, sans réseau. Une
/// seule lecture à la fois : les demandes reçues pendant une lecture (signal
/// `EnvoisRefreshNotifier`, retours d'écran) en relancent une seule à la fin.
///
/// Échec : la dernière liste reste, sans message, `shopping_ongoing_failed`
/// est mesuré une fois. Visiteur sans compte, ou Shopping invisible pour ce
/// compte (interrupteur du back ou drapeau PostHog `shopping-achat-en-ligne`
/// éteint, [available]) : aucun appel, aucune mesure, et une liste déjà
/// affichée est vidée.
///
/// Le back garde sa liste 8 secondes et ne la vide pas quand une commande est
/// enregistrée : au retour du site ouvert pour un colis, [refresh] relit la
/// fiche de ce colis et le retire de la liste à commander sans attendre.
class ShoppingOngoingCubit extends Cubit<ShoppingOngoingState> {
  ShoppingOngoingCubit(
    this._bids,
    this._analytics, {
    required bool Function() hasRealSession,
    Listenable? refreshSignal,
  }) : _hasRealSession = hasRealSession,
       _refreshSignal = refreshSignal,
       super(const ShoppingOngoingState()) {
    _refreshSignal?.addListener(_onRefreshSignal);
  }

  static const _statuses = {'ACCEPTED', 'AWAITING_PAYMENT', 'PENDING'};

  /// Statuts d'avant l'accord : le colis n'attend pas ENCORE sa commande, sa
  /// fiche ne dit donc pas qu'elle est passée.
  static const _notAcceptedYet = {
    kNegotiatingBidStatus,
    'PENDING',
    'AWAITING_PAYMENT',
  };

  final BidRepository _bids;
  final AnalyticsService _analytics;

  /// Session Firebase d'un vrai compte (pas un visiteur anonyme), relue à
  /// chaque lecture (`FirebaseSessionProbe.hasRealSession`).
  final bool Function() _hasRealSession;
  final Listenable? _refreshSignal;

  /// Lecture en cours, reprise comprise ; `null` au repos.
  Future<void>? _reading;

  /// Une lecture a été demandée pendant celle en cours.
  bool _again = false;

  /// Colis à relire à la prochaine lecture.
  final Set<String> _changed = {};

  /// Colis dont la fiche a montré la commande passée (ou qui n'existent
  /// plus), retirés tant que la liste du back ne l'a pas rattrapée.
  final Set<String> _ordered = {};

  bool _shownLogged = false;

  /// Articles de la sélection montrés avant la première réponse : la mesure
  /// attend les colis.
  int? _shownItems;

  /// La section a quelque chose à faire ici : Shopping visible pour ce
  /// compte ([shoppingVisible] : back ET drapeau PostHog) et vrai compte.
  /// Faux : rien à montrer, sélection comprise.
  bool get available => shoppingVisible() && _hasRealSession();

  /// Lecture à l'ouverture de la vitrine.
  Future<void> load() => _request();

  /// Relit la liste. [changedBidId] : colis pour lequel un écran vient de se
  /// fermer (site du marchand, fiche) ; sa fiche est relue aussi, et il
  /// quitte la liste à commander s'il n'attend plus sa commande ou s'il
  /// n'existe plus.
  Future<void> refresh({String? changedBidId}) =>
      _request(changedBidId: changedBidId);

  /// La section est à l'écran avec [selectionItems] articles de la
  /// sélection. Mesurée une fois par écran, seulement si quelque chose est
  /// affiché ; appelée pendant la première lecture, elle attend sa fin pour
  /// compter aussi les colis.
  void shown({required int selectionItems}) {
    if (isClosed || _shownLogged || !available) return;
    if (_reading != null && !state.loaded) {
      _shownItems = selectionItems;
      return;
    }
    if (selectionItems <= 0 && state.isEmpty) return;
    _shownLogged = true;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingOngoingShown,
        properties: {
          'selection_items': selectionItems,
          'to_order': state.toOrder.length,
          'to_pay': state.toPay.length,
          'in_discussion': state.inDiscussion.length,
        },
      ),
    );
  }

  /// Geste dans la section. [merchantCode] n'est mesuré que s'il a la forme
  /// d'un code de boutique ([shoppingVitrineAnalyticsCode]).
  void tapped(ShoppingOngoingAction action, {String? merchantCode}) {
    if (isClosed) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingOngoingTapped,
        properties: {
          'action': action.name,
          'merchant': ?shoppingVitrineAnalyticsCode(merchantCode),
        },
      ),
    );
  }

  @override
  Future<void> close() {
    _refreshSignal?.removeListener(_onRefreshSignal);
    return super.close();
  }

  void _onRefreshSignal() => unawaited(_request());

  Future<void> _request({String? changedBidId}) {
    if (isClosed) return Future.value();
    if (!available) {
      _forget();
      return Future.value();
    }
    if (changedBidId != null) _changed.add(changedBidId);
    final reading = _reading;
    if (reading != null) {
      _again = true;
      return reading;
    }
    return _reading = _readUntilQuiet();
  }

  Future<void> _readUntilQuiet() async {
    try {
      do {
        _again = false;
        await _read();
        if (isClosed) return;
        if (!available) {
          _forget();
          return;
        }
      } while (_again);
    } finally {
      _again = false;
      _reading = null;
    }
    final items = _shownItems;
    _shownItems = null;
    if (items != null) shown(selectionItems: items);
  }

  /// Une lecture : la fiche de chaque colis changé, puis la liste, l'une
  /// après l'autre. Deux échecs d'une même lecture n'en font qu'un.
  Future<void> _read() async {
    final changed = _changed.toList();
    _changed.clear();
    Object? failure;
    for (final bidId in changed) {
      try {
        await _readChanged(bidId);
      } catch (e) {
        failure ??= e;
        // Commandé ou non, on ne le sait toujours pas : relu à la prochaine
        // lecture.
        _changed.add(bidId);
      }
      if (isClosed || !available) return;
    }
    if (state.toOrder.any((b) => _ordered.contains(b.id))) {
      emit(_withoutOrdered(state));
    }
    try {
      final listed = splitShoppingOngoing(
        await _bids.getMyBidsFiltered(
          statuses: _statuses,
          includeNegotiating: true,
          maxPages: 2,
        ),
      );
      if (isClosed || !available) return;
      // La liste a rattrapé la fiche pour les autres : elle est crue de
      // nouveau (une commande retirée ramène le colis).
      _ordered.retainAll([for (final b in listed.toOrder) b.id]);
      emit(
        _withoutOrdered(
          ShoppingOngoingState(
            loaded: true,
            toOrder: listed.toOrder,
            toPay: listed.toPay,
            inDiscussion: listed.inDiscussion,
          ),
        ),
      );
    } catch (e) {
      failure ??= e;
    }
    if (failure != null) _logFailure(failure);
  }

  /// Relit la fiche de [bidId] pour savoir s'il attend encore sa commande.
  /// Rien d'elle n'est gardé : elle porte l'adresse du voyageur.
  Future<void> _readChanged(String bidId) async {
    final BidModel bid;
    try {
      bid = await _bids.getBidById(bidId);
    } catch (e) {
      if (unwrapDioError(e) is! NotFoundException) rethrow;
      _ordered.add(bidId);
      return;
    }
    if (bid.id != bidId || _notAcceptedYet.contains(bid.status)) return;
    if (shoppingAwaitsOrder(bid)) {
      _ordered.remove(bidId);
    } else {
      _ordered.add(bidId);
    }
  }

  ShoppingOngoingState _withoutOrdered(ShoppingOngoingState from) =>
      ShoppingOngoingState(
        loaded: from.loaded,
        toOrder: [
          for (final b in from.toOrder)
            if (!_ordered.contains(b.id)) b,
        ],
        toPay: from.toPay,
        inDiscussion: from.inDiscussion,
      );

  /// Plus de compte (ou fonction éteinte) : rien d'un compte ne reste.
  void _forget() {
    _changed.clear();
    _ordered.clear();
    _shownItems = null;
    // Un cubit émet toujours son premier état, même égal au départ.
    if (isClosed || state == const ShoppingOngoingState()) return;
    emit(const ShoppingOngoingState());
  }

  /// Le code de l'erreur (`unknown` sans code), jamais son message.
  void _logFailure(Object error) {
    if (isClosed) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingOngoingFailed,
        properties: {'error_code': unwrapDioError(error).code ?? 'unknown'},
      ),
    );
  }
}
