import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ce que montre la carte du bas du site marchand.
enum ShoppingSiteCardView {
  /// Lecture des colis en cours.
  loading,

  /// État 1 : aucun colis n'attend de commande, « Avant de payer, trouvez un
  /// voyageur ».
  none,

  /// État 2 : un seul colis attend sa commande, « Livrer chez [prénom] ».
  single,

  /// État 3 : plusieurs colis attendent leur commande, choix du colis.
  many,
}

/// État de la carte du bas du site marchand.
///
/// [parcels] vient de la liste des colis : jamais son adresse n'est lue. Seul
/// [selected], relu par `GET /bids/{id}` pour le colis choisi, porte
/// l'adresse de réception ; il n'est gardé qu'en mémoire, le temps de
/// l'écran.
class ShoppingSiteCardState extends Equatable {
  const ShoppingSiteCardState({
    this.view = ShoppingSiteCardView.loading,
    this.parcels = const [],
    this.selectedId,
    this.selected,
    this.expectParcel = false,
    this.collapsed = true,
    this.ordering = false,
    this.noParcelToOrder = false,
  });

  final ShoppingSiteCardView view;

  /// Colis qui attendent leur commande, lus dans la liste.
  final List<BidModel> parcels;

  /// Colis choisi (état 2, ou état 3 après un choix), `null` sans choix.
  final String? selectedId;

  /// Fiche du colis choisi relue par `GET /bids/{id}`, seule source de
  /// l'adresse ; `null` tant qu'elle n'est pas lue.
  final BidModel? selected;

  /// La carte a été ouverte pour un colis (« Commander chez ») : pendant la
  /// lecture, une attente plutôt que l'état 1.
  final bool expectParcel;

  /// Carte réduite à son titre (une ligne), pour laisser voir le site :
  /// repliée par défaut, l'adresse s'affiche au tap.
  final bool collapsed;

  /// Feuille de commande ouverte (ou son résultat en cours de traitement) :
  /// un second appui sur « J'ai passé commande » n'ouvre rien.
  final bool ordering;

  /// Les colis ont bien été lus et aucun ne peut recevoir une commande de
  /// cette boutique : aucun voyageur n'a donné son adresse pour elle. Faux
  /// quand on ne sait pas (lecture en échec), et quand un colis déjà commandé
  /// accepte encore une commande (l'adresse est alors connue) : l'alerte
  /// « Attendez avant de payer » ne s'ouvre jamais sur un doute.
  final bool noParcelToOrder;

  /// Numéro de l'état (1, 2, 3), `null` pendant la lecture.
  int? get number => switch (view) {
    ShoppingSiteCardView.loading => null,
    ShoppingSiteCardView.none => 1,
    ShoppingSiteCardView.single => 2,
    ShoppingSiteCardView.many => 3,
  };

  /// État 3 : la fiche du colis choisi est en cours de lecture.
  bool get readingSelection =>
      view == ShoppingSiteCardView.many &&
      selectedId != null &&
      selected == null;

  ShoppingSiteCardState copyWith({
    ShoppingSiteCardView? view,
    List<BidModel>? parcels,
    String? Function()? selectedId,
    BidModel? Function()? selected,
    bool? collapsed,
    bool? ordering,
    bool? noParcelToOrder,
  }) => ShoppingSiteCardState(
    view: view ?? this.view,
    parcels: parcels ?? this.parcels,
    selectedId: selectedId == null ? this.selectedId : selectedId(),
    selected: selected == null ? this.selected : selected(),
    expectParcel: expectParcel,
    collapsed: collapsed ?? this.collapsed,
    ordering: ordering ?? this.ordering,
    noParcelToOrder: noParcelToOrder ?? this.noParcelToOrder,
  );

  @override
  List<Object?> get props => [
    view,
    parcels,
    selectedId,
    selected,
    expectParcel,
    collapsed,
    ordering,
    noParcelToOrder,
  ];

  /// Jamais la fiche : elle porte l'adresse et le nom sur le colis.
  @override
  String toString() =>
      'ShoppingSiteCardState(${view.name}, parcels: ${parcels.length}, '
      'selected: ${selectedId != null}, read: ${selected != null}, '
      'collapsed: $collapsed, ordering: $ordering)';
}

/// Carte du bas du site marchand (`/shopping/site`) : selon les colis
/// « achat en ligne » de l'expéditeur qui attendent leur commande, état 1
/// (aucun : rien sous la page, « Trouver un voyageur » est dans « Ma
/// sélection »), état 2 (un seul : son adresse de
/// livraison et « J'ai passé commande ») ou état 3 (plusieurs : choix du
/// colis).
///
/// Sur le site d'une boutique de la vitrine, seuls les colis de cette
/// boutique sont proposés (même code, casse et espaces ignorés), plus le
/// colis pour lequel le site a été ouvert (« Commander chez ») ; sur un autre
/// site, tous les colis qui attendent leur commande. Un colis demandé (ouvert
/// pour lui, ou touché dans le choix) dont la fiche ne se lit pas n'est
/// jamais remplacé d'office par un autre : état 3 sans choix s'il en reste
/// plusieurs, état 1 sinon.
///
/// La liste (`GET /bids/me`, colis acceptés) ne sert qu'à savoir quels colis
/// attendent : l'adresse du voyageur n'est lue que sur la fiche du colis
/// choisi (`GET /bids/{id}`), jamais gardée au-delà de l'écran, jamais
/// mesurée ni journalisée. Un colis ordinaire n'est jamais proposé. Toute
/// erreur ramène à l'état 1, sans message, et se mesure
/// (`shopping_site_card_failed`, sauf la fiche en 404 : colis disparu). Un
/// colis écarté parce qu'il n'attend plus sa commande ou n'a pas d'adresse
/// n'est pas une erreur : rien n'est mesuré. Drapeau `shopping-enabled`
/// éteint, ou visiteur sans compte (session anonyme, qui n'a aucun colis) :
/// état 1, rien n'est lu, aucun échec mesuré.
///
/// Mesures : `shopping_site_card_state` (état affiché),
/// `shopping_order_tapped_from_site` (feuille de commande ouverte),
/// `shopping_site_card_failed` (lecture en échec).
class ShoppingSiteCardCubit extends Cubit<ShoppingSiteCardState> {
  ShoppingSiteCardCubit(
    this._bids,
    this._analytics, {
    required bool Function() hasRealSession,
    DateTime Function()? clock,
  }) : _hasRealSession = hasRealSession,
       _clock = clock ?? DateTime.now,
       super(const ShoppingSiteCardState());

  final BidRepository _bids;
  final AnalyticsService _analytics;

  /// Session Firebase d'un vrai compte (pas un visiteur anonyme), lue au
  /// chargement (`FirebaseSessionProbe.hasRealSession`).
  final bool Function() _hasRealSession;

  final DateTime Function() _clock;

  bool _loadStarted = false;

  /// Colis demandé et boutique du site, donnés à [load].
  String? _bidId;
  String? _site;

  /// Heure de la dernière liste lue.
  DateTime? _listedAt;

  /// Une liste plus vieille se relit avant d'affirmer qu'aucun voyageur n'a
  /// donné son adresse.
  static const _listFreshFor = Duration(seconds: 20);

  /// Dernier état mesuré : un même état n'est pas mesuré deux fois de suite.
  int? _loggedNumber;

  /// Lit les colis qui attendent leur commande. [merchantCode] : boutique de
  /// la vitrine du site ouvert, `null` pour un autre site. [bidId] : colis
  /// pour lequel le site a été ouvert (« Commander chez »), toujours proposé
  /// et choisi d'office s'il attend encore sa commande. Une seule lecture par
  /// carte.
  Future<void> load({String? bidId, String? merchantCode}) async {
    if (_loadStarted || isClosed) return;
    _loadStarted = true;
    // Un visiteur n'a aucun colis : `GET /bids/me` lui serait refusé et
    // chaque site ouvert mesurerait un faux échec.
    if (!shoppingEnabled() || !_hasRealSession()) {
      _settle(const ShoppingSiteCardState(view: ShoppingSiteCardView.none));
      return;
    }
    _bidId = bidId;
    _site = _merchantKey(merchantCode);
    emit(ShoppingSiteCardState(expectParcel: bidId != null));
    final listed = await _readList();
    if (isClosed) return;
    if (listed == null) {
      _settle(state.copyWith(view: ShoppingSiteCardView.none, parcels: []));
      return;
    }
    final parcels = _awaiting(listed);
    if (!_hasOpenParcel(listed)) emit(state.copyWith(noParcelToOrder: true));
    await _show(
      parcels,
      preferred: bidId,
      // Ouvert pour un colis qui n'attend plus sa commande : jamais un
      // autre colis à sa place d'office.
      autoSingle: bidId == null || parcels.any((b) => b.id == bidId),
    );
  }

  /// Avant l'alerte « Attendez avant de payer » : aucun voyageur n'a-t-il
  /// vraiment donné son adresse pour cette boutique ? Une liste de plus de
  /// 20 secondes est relue, un voyageur a pu accepter pendant la visite : son
  /// colis s'affiche alors dans la carte. Faux aussi quand la relecture
  /// échoue.
  Future<bool> confirmNoParcelToOrder() async {
    if (isClosed || !state.noParcelToOrder) return false;
    final readAt = _listedAt;
    if (readAt != null && _clock().difference(readAt) < _listFreshFor) {
      return true;
    }
    final listed = await _readList();
    if (isClosed || listed == null) return false;
    if (!_hasOpenParcel(listed)) return true;
    emit(state.copyWith(noParcelToOrder: false));
    await _show(_awaiting(listed));
    return false;
  }

  /// Colis acceptés de l'expéditeur, `null` si la lecture échoue (mesurée).
  Future<List<BidModel>?> _readList() async {
    try {
      final listed = await _bids.getMyBidsFiltered(
        statuses: const {'ACCEPTED'},
      );
      _listedAt = _clock();
      return listed;
    } catch (e) {
      _logFailure('list', e);
      return null;
    }
  }

  /// Colis qui attendent leur commande sur ce site, plus celui demandé.
  List<BidModel> _awaiting(List<BidModel> listed) => [
    for (final b in listed)
      if (shoppingAwaitsOrder(b) && (b.id == _bidId || _isOfSite(b))) b,
  ];

  /// Un colis de ce site accepte encore une commande, déjà commandé ou non :
  /// le voyageur a donné son adresse.
  bool _hasOpenParcel(List<BidModel> listed) =>
      listed.any((b) => shoppingOrdersEditable(b) && _isOfSite(b));

  bool _isOfSite(BidModel bid) =>
      _site == null || _merchantKey(bid.shopping?.merchantCode) == _site;

  /// État 3 : le colis [bidId] est choisi, sa fiche est relue pour son
  /// adresse. Un colis dont la fiche ne se lit pas, ou qui n'attend plus sa
  /// commande, sort du choix ; aucun autre n'est choisi à sa place.
  Future<void> select(String bidId) async {
    if (isClosed ||
        state.view != ShoppingSiteCardView.many ||
        state.ordering ||
        state.selectedId == bidId ||
        !state.parcels.any((b) => b.id == bidId)) {
      return;
    }
    emit(state.copyWith(selectedId: () => bidId, selected: () => null));
    final detail = await _readDetail(bidId);
    if (isClosed || state.selectedId != bidId) return;
    if (detail != null) {
      emit(state.copyWith(selected: () => detail));
      return;
    }
    await _show(_without(bidId), autoSingle: false);
  }

  /// « J'ai passé commande » : rend la fiche du colis choisi à passer à la
  /// feuille de commande, ou `null` (feuille déjà ouverte, aucun colis
  /// choisi). La feuille ouverte est mesurée.
  BidModel? beginOrder() {
    final bid = state.selected;
    if (isClosed || state.ordering || bid == null) return null;
    emit(state.copyWith(ordering: true));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingOrderTappedFromSite,
        properties: {
          'merchant': ?shoppingMerchantAnalyticsCode(
            code: bid.shopping?.merchantCode,
            name: bid.shopping?.merchantName,
          ),
          'state': ?state.number,
        },
      ),
    );
    return bid;
  }

  /// Feuille de commande fermée. [updated] : fiche rendue par le back après
  /// l'enregistrement, `null` si rien n'a été enregistré.
  ///
  /// La liste n'est pas relue : le colis commandé sort de la carte, qui
  /// passe au colis suivant (sa fiche relue) ou à l'état 1. L'ancien état
  /// reste affiché jusqu'au nouveau, sans passage par un chargement.
  Future<void> orderFinished(BidModel? updated) async {
    if (isClosed) return;
    if (updated == null) {
      emit(state.copyWith(ordering: false));
      return;
    }
    if (!shoppingAwaitsOrder(updated)) {
      await _show(_without(updated.id));
      return;
    }
    if (updated.id != state.selectedId) {
      emit(state.copyWith(ordering: false));
      return;
    }
    if (updated.shopping?.receptionAddress != null) {
      emit(state.copyWith(ordering: false, selected: () => updated));
      return;
    }
    // Fiche rendue sans adresse : relue, ou le colis sort de la carte.
    await _show(state.parcels, preferred: updated.id);
  }

  /// Réduit la carte à son titre, ou la déplie.
  void toggleCollapsed() {
    if (isClosed) return;
    emit(state.copyWith(collapsed: !state.collapsed));
  }

  /// Code de boutique comparable (casse et espaces ignorés), `null` sans
  /// code.
  static String? _merchantKey(String? code) {
    final key = code?.trim().toLowerCase() ?? '';
    return key.isEmpty ? null : key;
  }

  List<BidModel> _without(String bidId) =>
      state.parcels.where((b) => b.id != bidId).toList();

  /// Affiche [parcels] : état 1, 2 ou 3. [preferred] est choisi s'il est
  /// dans la liste. Sans lui, un colis seul n'est montré d'office qu'avec
  /// [autoSingle] ; un colis demandé dont la fiche ne se lit pas coupe ce
  /// choix d'office (jamais l'état 2 d'un colis non demandé). Un colis dont
  /// la fiche ne se lit pas (ou n'attend plus sa commande) est écarté.
  /// L'état courant reste affiché pendant la lecture d'une fiche.
  Future<void> _show(
    List<BidModel> parcels, {
    String? preferred,
    bool autoSingle = true,
  }) async {
    var remaining = parcels;
    var wanted = preferred;
    var auto = autoSingle;
    while (!isClosed) {
      final String pick;
      if (wanted != null && remaining.any((b) => b.id == wanted)) {
        pick = wanted;
      } else if (remaining.length == 1 && auto) {
        pick = remaining.single.id;
      } else if (remaining.length >= 2) {
        _settle(
          state.copyWith(
            view: ShoppingSiteCardView.many,
            parcels: remaining,
            selectedId: () => null,
            selected: () => null,
            ordering: false,
          ),
        );
        return;
      } else {
        _settle(
          state.copyWith(
            view: ShoppingSiteCardView.none,
            parcels: const [],
            selectedId: () => null,
            selected: () => null,
            ordering: false,
          ),
        );
        return;
      }
      final detail = await _readDetail(pick);
      if (isClosed) return;
      if (detail == null) {
        remaining = remaining.where((b) => b.id != pick).toList();
        if (pick == wanted) auto = false;
        wanted = null;
        continue;
      }
      _settle(
        state.copyWith(
          view: remaining.length == 1
              ? ShoppingSiteCardView.single
              : ShoppingSiteCardView.many,
          parcels: remaining,
          selectedId: () => pick,
          selected: () => detail,
          ordering: false,
        ),
      );
      return;
    }
  }

  /// Fiche du colis [bidId] relue par `GET /bids/{id}`, ou `null` : lecture
  /// en échec (mesurée, sauf le 404 d'un colis disparu), autre colis, colis
  /// qui n'attend plus sa commande, ou sans adresse à recopier (écartés sans
  /// mesure : ce ne sont pas des erreurs).
  Future<BidModel?> _readDetail(String bidId) async {
    final BidModel bid;
    try {
      bid = await _bids.getBidById(bidId);
    } catch (e) {
      if (unwrapDioError(e) is! NotFoundException) _logFailure('detail', e);
      return null;
    }
    final address = bid.shopping?.receptionAddress;
    if (bid.id != bidId || !shoppingAwaitsOrder(bid) || address == null) {
      return null;
    }
    return bid;
  }

  /// Mesure une lecture en échec : l'étape et le code de l'erreur
  /// (`unknown` sans code), jamais son message ni une donnée du colis.
  void _logFailure(String stage, Object error) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteCardFailed,
        properties: {
          'stage': stage,
          'error_code': unwrapDioError(error).code ?? 'unknown',
        },
      ),
    );
  }

  /// Émet [next] et mesure l'état s'il change.
  void _settle(ShoppingSiteCardState next) {
    if (isClosed) return;
    emit(next);
    final number = next.number;
    if (number == null || number == _loggedNumber) return;
    _loggedNumber = number;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteCardState,
        properties: {'state': number, 'count': next.parcels.length},
      ),
    );
  }
}
