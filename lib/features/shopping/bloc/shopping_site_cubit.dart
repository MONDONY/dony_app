import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_product_page.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Repli du rappel de paiement du site marchand, gardé le temps de la
/// session : replié une fois, il le reste d'une page à l'autre et d'une
/// boutique à l'autre, jusqu'au prochain lancement de l'app ou à la
/// déconnexion ([reset], `resetShoppingSessionMemory`).
class ShoppingSiteBannerMemory {
  bool collapsed = false;

  /// Rappel de nouveau déplié : le compte suivant le voit en entier.
  void reset() => collapsed = false;
}

/// État de l'écran du site marchand (`/shopping/site`).
class ShoppingSiteState extends Equatable {
  const ShoppingSiteState({
    this.host = '',
    this.loading = true,
    this.failed = false,
    this.reminderCollapsed = false,
    this.productPage = false,
    this.pageSerial = 0,
  });

  /// Hôte de la page affichée (ou en cours de chargement). Jamais le chemin
  /// ni les paramètres : une adresse peut porter un jeton de session.
  final String host;

  /// Une page principale est en cours de chargement.
  final bool loading;

  /// La page principale n'a pas pu se charger : la vue d'erreur s'affiche.
  final bool failed;

  /// Rappel « Vous payez … directement » replié sur une ligne.
  final bool reminderCollapsed;

  /// La page affichée peut être lue par « Ajouter à ma sélection »
  /// ([isShoppingProductPageReadable] : ni panier, ni caisse, ni paiement,
  /// ni connexion, ni compte). Faux : le bouton est grisé, avec l'indice ;
  /// son appui relit quand même la page (cet état peut avoir un temps de
  /// retard sur la WebView).
  final bool productPage;

  /// Numéro de la page affichée, augmenté à chaque [ShoppingSiteCubit.pageShown]
  /// (et à l'ouverture) : la barre de sélection relit alors
  /// [ShoppingSiteCubit.shownPage]. Jamais l'adresse elle-même dans l'état.
  final int pageSerial;

  ShoppingSiteState copyWith({
    String? host,
    bool? loading,
    bool? failed,
    bool? reminderCollapsed,
    bool? productPage,
    int? pageSerial,
  }) => ShoppingSiteState(
    host: host ?? this.host,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
    reminderCollapsed: reminderCollapsed ?? this.reminderCollapsed,
    productPage: productPage ?? this.productPage,
    pageSerial: pageSerial ?? this.pageSerial,
  );

  @override
  List<Object?> get props => [
    host,
    loading,
    failed,
    reminderCollapsed,
    productPage,
    pageSerial,
  ];
}

/// Pilote l'écran du site marchand et ses mesures.
///
/// Les rappels de la WebView (début et fin de page, erreur) arrivent ici par
/// `ShoppingSiteController`. Ils peuvent survenir après la fermeture de
/// l'écran (la WebView native vit encore un instant) : ils sont alors
/// ignorés.
///
/// Mesures : `shopping_site_opened`, `shopping_site_help_opened`,
/// `shopping_site_load_failed`, `shopping_find_traveler_tapped`. Seul le
/// code d'une boutique de la vitrine ([shoppingVitrineAnalyticsCode]) y
/// figure, jamais une adresse ni un hôte.
class ShoppingSiteCubit extends Cubit<ShoppingSiteState> {
  ShoppingSiteCubit(this._analytics, ShoppingSiteBannerMemory memory)
    : _memory = memory,
      super(ShoppingSiteState(reminderCollapsed: memory.collapsed));

  final AnalyticsService _analytics;
  final ShoppingSiteBannerMemory _memory;

  bool _openedLogged = false;

  /// Code de la boutique à mesurer, `null` pour un autre site.
  String? _merchant;

  /// Adresse complète de la page affichée : champ privé, jamais dans l'état
  /// (`Equatable`, journaux) ni dans `toString`. Sert seulement à
  /// reconnaître une page déjà dans la sélection
  /// (`ShoppingSelectionStore.linesForPage`).
  Uri? _shownPage;

  /// Adresse de la page affichée (départ, puis chaque [pageShown]), nulle
  /// avant l'ouverture. Ne jamais la mesurer ni la journaliser.
  Uri? get shownPage => _shownPage;

  /// Écran ouvert sur [startUrl] : l'hôte de départ s'affiche, et
  /// l'ouverture est mesurée une fois par écran. [withParcel] : ouvert pour
  /// un colis déjà demandé (« Commander chez »).
  void opened({
    required String? merchantCode,
    required Uri startUrl,
    required bool withParcel,
  }) {
    if (isClosed || _openedLogged) return;
    _openedLogged = true;
    _merchant = shoppingVitrineAnalyticsCode(merchantCode);
    _shownPage = startUrl;
    emit(
      state.copyWith(
        host: startUrl.host,
        productPage: isShoppingProductPageReadable(startUrl),
        pageSerial: state.pageSerial + 1,
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteOpened,
        properties: {'merchant': ?_merchant, 'with_parcel': withParcel},
      ),
    );
  }

  /// Une page principale commence à charger. L'hôte affiché ne change pas
  /// ici : sur iOS, ce début est provisoire et ne suit pas les redirections
  /// du serveur ; c'est [pageShown] qui le met à jour.
  void pageStarted() {
    if (isClosed) return;
    emit(state.copyWith(loading: true, failed: false));
  }

  /// Adresse `https` de la page affichée (changement d'adresse de la
  /// WebView, fin de chargement) : l'hôte de la ligne au cadenas la suit, et
  /// le bouton « Ajouter à ma sélection » se grise hors d'une page lisible
  /// ([ShoppingSiteState.productPage]) ; l'adresse est gardée en privé
  /// ([shownPage]) et [ShoppingSiteState.pageSerial] avance.
  void pageShown(Uri page) {
    if (isClosed || page.host.isEmpty) return;
    _shownPage = page;
    emit(
      state.copyWith(
        host: page.host,
        productPage: isShoppingProductPageReadable(page),
        pageSerial: state.pageSerial + 1,
      ),
    );
  }

  /// Fin du chargement (page chargée, ou navigation abandonnée alors qu'une
  /// page reste affichée). Une erreur déjà affichée reste : Android signale
  /// la fin de la page après son erreur.
  void pageFinished() {
    if (isClosed) return;
    emit(state.copyWith(loading: false));
  }

  /// La page principale n'a pas pu se charger.
  void mainFrameFailed(WebResourceError error) {
    if (isClosed) return;
    emit(state.copyWith(loading: false, failed: true));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteLoadFailed,
        properties: {
          'merchant': ?_merchant,
          'error_code': error.errorCode,
          'error_type': ?error.errorType?.name,
        },
      ),
    );
  }

  /// « Réessayer » : la vue d'erreur s'efface, le chargement reprend.
  void retry() {
    if (isClosed) return;
    emit(state.copyWith(loading: true, failed: false));
  }

  /// Replie ou déplie le rappel de paiement, pour la session.
  void toggleReminder() {
    if (isClosed) return;
    final collapsed = !state.reminderCollapsed;
    _memory.collapsed = collapsed;
    emit(state.copyWith(reminderCollapsed: collapsed));
  }

  /// « Aide » touché : la feuille « carte refusée » s'ouvre.
  void helpOpened() {
    if (isClosed) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteHelpOpened,
        properties: {'merchant': ?_merchant},
      ),
    );
  }

  /// « Trouver un voyageur » de la carte du bas : l'achat est gardé en
  /// brouillon pour la demande à venir ([ShoppingCartDraftStore], à la place
  /// d'un brouillon précédent), avec les articles de la boutique du site
  /// dans la sélection ([ShoppingSelectionStore.forMerchant] de
  /// [merchantKey]), même s'il n'y en a aucun (la capture du panier reste la
  /// preuve), puis le geste est mesuré. [merchantName] : nom de la boutique
  /// de la vitrine, nul pour un autre site.
  ///
  /// La page affichée n'est jamais lue : un lien de panier menait le
  /// voyageur à l'accueil du site (lot 2b).
  ///
  /// Le brouillon et la mesure prennent le même code de boutique que
  /// `shopping_site_opened` ([shoppingVitrineAnalyticsCode]) ; la mesure ne
  /// porte que ce code et le nombre d'articles (`items`).
  void findTraveler({required String merchantKey, String? merchantName}) {
    if (isClosed) return;
    final merchant = _merchant;
    final items = ShoppingSelectionStore.forMerchant(merchantKey);
    ShoppingCartDraftStore.set(
      ShoppingCartDraft(
        merchantKey: merchantKey,
        merchantCode: merchant,
        merchantName: merchant == null ? null : merchantName,
        items: items,
        createdAt: DateTime.now(),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingFindTravelerTapped,
        properties: {'merchant': ?merchant, 'items': items.length},
      ),
    );
  }
}
