import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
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
    this.collapsed = false,
    this.ordering = false,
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

  /// Carte réduite à son titre, pour laisser voir le site.
  final bool collapsed;

  /// Feuille de commande ouverte (ou son résultat en cours de traitement) :
  /// un second appui sur « J'ai passé commande » n'ouvre rien.
  final bool ordering;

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
  }) => ShoppingSiteCardState(
    view: view ?? this.view,
    parcels: parcels ?? this.parcels,
    selectedId: selectedId == null ? this.selectedId : selectedId(),
    selected: selected == null ? this.selected : selected(),
    expectParcel: expectParcel,
    collapsed: collapsed ?? this.collapsed,
    ordering: ordering ?? this.ordering,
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
/// (aucun : « Trouver un voyageur »), état 2 (un seul : son adresse de
/// livraison et « J'ai passé commande ») ou état 3 (plusieurs : choix du
/// colis).
///
/// La liste (`GET /bids/me`, colis acceptés) ne sert qu'à savoir quels colis
/// attendent : l'adresse du voyageur n'est lue que sur la fiche du colis
/// choisi (`GET /bids/{id}`), jamais gardée au-delà de l'écran, jamais
/// mesurée ni journalisée. Un colis ordinaire n'est jamais proposé. Toute
/// erreur ramène à l'état 1, sans message. Drapeau `shopping-enabled`
/// éteint : état 1, rien n'est lu.
///
/// Mesures : `shopping_site_card_state` (état affiché),
/// `shopping_order_tapped_from_site` (feuille de commande ouverte).
class ShoppingSiteCardCubit extends Cubit<ShoppingSiteCardState> {
  ShoppingSiteCardCubit(this._bids, this._analytics)
    : super(const ShoppingSiteCardState());

  final BidRepository _bids;
  final AnalyticsService _analytics;

  bool _loadStarted = false;

  /// Dernier état mesuré : un même état n'est pas mesuré deux fois de suite.
  int? _loggedNumber;

  /// Lit les colis qui attendent leur commande. [bidId] : colis pour lequel
  /// le site a été ouvert (« Commander chez »), choisi d'office s'il attend
  /// encore sa commande. Une seule lecture par carte.
  Future<void> load({String? bidId}) async {
    if (_loadStarted || isClosed) return;
    _loadStarted = true;
    if (!shoppingEnabled()) {
      _settle(const ShoppingSiteCardState(view: ShoppingSiteCardView.none));
      return;
    }
    emit(ShoppingSiteCardState(expectParcel: bidId != null));
    final List<BidModel> listed;
    try {
      listed = await _bids.getMyBidsFiltered(statuses: const {'ACCEPTED'});
    } catch (_) {
      if (isClosed) return;
      _settle(state.copyWith(view: ShoppingSiteCardView.none, parcels: []));
      return;
    }
    if (isClosed) return;
    await _show(listed.where(shoppingAwaitsOrder).toList(), preferred: bidId);
  }

  /// État 3 : le colis [bidId] est choisi, sa fiche est relue pour son
  /// adresse. Un colis dont la fiche ne se lit pas, ou qui n'attend plus sa
  /// commande, sort du choix.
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
    await _show(_without(bidId));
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
    if (updated == null || shoppingAwaitsOrder(updated)) {
      emit(
        state.copyWith(
          ordering: false,
          selected: updated != null && updated.id == state.selectedId
              ? () => updated
              : null,
        ),
      );
      return;
    }
    await _show(_without(updated.id));
  }

  /// Réduit la carte à son titre, ou la déplie.
  void toggleCollapsed() {
    if (isClosed) return;
    emit(state.copyWith(collapsed: !state.collapsed));
  }

  List<BidModel> _without(String bidId) =>
      state.parcels.where((b) => b.id != bidId).toList();

  /// Affiche [parcels] : état 1, 2 ou 3. Un colis dont la fiche ne se lit
  /// pas (ou n'attend plus sa commande) est écarté. L'état courant reste
  /// affiché pendant la lecture d'une fiche.
  Future<void> _show(List<BidModel> parcels, {String? preferred}) async {
    var remaining = parcels;
    var wanted = preferred;
    while (!isClosed) {
      if (remaining.isEmpty) {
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
      final String? pick;
      if (remaining.length == 1) {
        pick = remaining.single.id;
      } else if (wanted != null && remaining.any((b) => b.id == wanted)) {
        pick = wanted;
      } else {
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
      }
      final detail = await _readDetail(pick);
      if (isClosed) return;
      if (detail == null) {
        remaining = remaining.where((b) => b.id != pick).toList();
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
  /// en échec, autre colis, colis qui n'attend plus sa commande, ou sans
  /// adresse à recopier.
  Future<BidModel?> _readDetail(String bidId) async {
    try {
      final bid = await _bids.getBidById(bidId);
      final address = bid.shopping?.receptionAddress;
      if (bid.id != bidId || !shoppingAwaitsOrder(bid) || address == null) {
        return null;
      }
      return bid;
    } catch (_) {
      return null;
    }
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
