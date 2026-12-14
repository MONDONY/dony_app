import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Caractères ajoutés en un seul changement à partir desquels le texte de la
/// recherche est tenu pour collé, et non tapé.
const int kShoppingPasteJump = 8;

/// D'où part l'ouverture d'un site marchand depuis la vitrine.
enum ShoppingSiteSource {
  /// Tuile d'une boutique de la vitrine.
  merchant('merchant'),

  /// « Ouvrir ce site » sous un lien collé dans la recherche.
  searchLink('search_link'),

  /// Feuille « Autre site ».
  otherSite('other_site');

  const ShoppingSiteSource(this.wire);

  /// Valeur de la propriété `source` des mesures.
  final String wire;
}

/// Recherche et filtre de la vitrine Shopping.
class ShoppingHomeState extends Equatable {
  const ShoppingHomeState({
    this.query = '',
    this.category,
    this.linkIssueVisible = false,
  });

  /// Texte du champ « Chercher une boutique ou coller un lien ».
  final String query;

  /// Code de la catégorie choisie, `null` pour « Tout ».
  final String? category;

  /// La raison d'un lien refusé s'affiche : texte envoyé (touche
  /// « Rechercher ») ou arrivé d'un coup (collage). Jamais pendant la frappe
  /// caractère par caractère, un lien à moitié tapé n'est pas une erreur ;
  /// une ligne neutre invite alors à valider. Effacé à la frappe suivante.
  final bool linkIssueVisible;

  @override
  List<Object?> get props => [query, category, linkIssueVisible];
}

/// Pilote la vitrine Shopping (`/shopping`) et ses mesures.
///
/// `shopping_opened` à l'ouverture, `shopping_merchant_opened` à chaque site
/// ouvert. Les mesures ne prennent qu'un code de boutique et une source :
/// aucun paramètre ne peut porter une adresse, un hôte ou un nom saisi.
class ShoppingHomeCubit extends Cubit<ShoppingHomeState> {
  ShoppingHomeCubit(this._analytics) : super(const ShoppingHomeState());

  final AnalyticsService _analytics;

  bool _openedLogged = false;

  /// Vitrine affichée : mesurée une fois par écran.
  void opened() {
    if (_openedLogged) return;
    _openedLogged = true;
    unawaited(_analytics.logEvent(AnalyticsEvents.shoppingOpened));
  }

  /// Nouveau texte du champ. Un texte qui grandit d'au moins
  /// [kShoppingPasteJump] caractères d'un coup est un collage : la raison
  /// d'un lien refusé s'affiche aussitôt.
  void queryChanged(String query) {
    if (query == state.query) return;
    final pasted = query.length - state.query.length >= kShoppingPasteJump;
    emit(
      ShoppingHomeState(
        query: query,
        category: state.category,
        linkIssueVisible: pasted,
      ),
    );
  }

  /// Texte envoyé par la touche « Rechercher » sans ouvrir de site : la
  /// raison d'un lien refusé devient visible.
  void querySubmitted() {
    if (state.linkIssueVisible) return;
    emit(
      ShoppingHomeState(
        query: state.query,
        category: state.category,
        linkIssueVisible: true,
      ),
    );
  }

  /// Catégorie choisie, `null` pour « Tout ».
  void categorySelected(String? category) {
    if (category == state.category) return;
    emit(
      ShoppingHomeState(
        query: state.query,
        category: category,
        linkIssueVisible: state.linkIssueVisible,
      ),
    );
  }

  /// Un site marchand s'ouvre. [merchantCode] : code de la boutique de la
  /// vitrine (tuile, ou lien reconnu comme le sien), `null` pour un site
  /// inconnu ; il n'est mesuré que s'il a la forme d'un code
  /// ([shoppingVitrineAnalyticsCode]).
  void siteOpened({required ShoppingSiteSource source, String? merchantCode}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingMerchantOpened,
        properties: {
          'merchant': ?shoppingVitrineAnalyticsCode(merchantCode),
          'source': source.wire,
        },
      ),
    );
  }
}
