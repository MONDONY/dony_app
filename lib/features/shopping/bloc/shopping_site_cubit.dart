import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_product_page.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Rappel de paiement du site marchand déjà montré : il ne s'affiche qu'à
/// la première visite d'un site sur ce téléphone, ensuite seulement dans
/// l'aide « ? ». Gardé dans Hive (`user_prefs`,
/// [HiveService.kShoppingPaymentReminderSeen]) et en mémoire (sans Hive, ou
/// Hive en panne : pour la session), effacé à la déconnexion ([reset],
/// `resetShoppingSessionMemory`) : le compte suivant le revoit une fois.
class ShoppingSiteBannerMemory {
  ShoppingSiteBannerMemory({HiveService? hive}) : _hive = hive;

  final HiveService? _hive;

  /// Vu pendant cette session (repli quand Hive ne répond pas).
  bool _seenInSession = false;

  /// Le rappel a déjà été montré.
  bool get seen {
    if (_seenInSession) return true;
    try {
      return _hive?.userPrefs.get(HiveService.kShoppingPaymentReminderSeen) ==
          true;
    } catch (_) {
      return false;
    }
  }

  /// Le rappel vient d'être montré.
  void markSeen() {
    _seenInSession = true;
    try {
      unawaited(
        _hive?.userPrefs
            .put(HiveService.kShoppingPaymentReminderSeen, true)
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Stockage en panne : la mémoire de session suffit.
    }
  }

  /// Oublie le rappel (déconnexion) : le site suivant le montre de nouveau.
  void reset() {
    _seenInSession = false;
    try {
      unawaited(
        _hive?.userPrefs
            .delete(HiveService.kShoppingPaymentReminderSeen)
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Rien à effacer.
    }
  }
}

/// Réponse à la feuille « Attendez avant de payer ».
enum ShoppingPayGuardChoice {
  /// « Trouver un voyageur ».
  findTraveler('find_traveler'),

  /// « Faire ma liste » (aucun article de cette boutique).
  makeList('make_list'),

  /// « Payer sans Yadony ».
  payAnyway('pay_anyway');

  const ShoppingPayGuardChoice(this.wire);

  /// Valeur mesurée.
  final String wire;
}

/// État de l'écran du site marchand (`/shopping/site`).
class ShoppingSiteState extends Equatable {
  const ShoppingSiteState({
    this.host = '',
    this.loading = true,
    this.failed = false,
    this.reminderVisible = false,
    this.productPage = false,
    this.paymentPage = false,
    this.pageSerial = 0,
  });

  /// Hôte de la page affichée (ou en cours de chargement). Jamais le chemin
  /// ni les paramètres : une adresse peut porter un jeton de session.
  final String host;

  /// Une page principale est en cours de chargement.
  final bool loading;

  /// La page principale n'a pas pu se charger : la vue d'erreur s'affiche.
  final bool failed;

  /// Rappel « Vous payez … directement » affiché sous la barre du haut :
  /// première visite seulement ([ShoppingSiteBannerMemory]), jusqu'à sa
  /// fermeture.
  final bool reminderVisible;

  /// La page affichée peut être lue par « Ajouter à ma sélection »
  /// ([isShoppingProductPageReadable] : ni panier, ni caisse, ni paiement,
  /// ni connexion, ni compte). Faux : le bouton est grisé, avec l'indice ;
  /// son appui relit quand même la page (cet état peut avoir un temps de
  /// retard sur la WebView).
  final bool productPage;

  /// La page affichée est la caisse du marchand ([isShoppingPaymentPage]) :
  /// sans l'adresse d'un voyageur, l'écran prévient avant le paiement.
  final bool paymentPage;

  /// Numéro de la page affichée, augmenté à chaque [ShoppingSiteCubit.pageShown]
  /// (et à l'ouverture) : la barre de sélection relit alors
  /// [ShoppingSiteCubit.shownPage]. Jamais l'adresse elle-même dans l'état.
  final int pageSerial;

  ShoppingSiteState copyWith({
    String? host,
    bool? loading,
    bool? failed,
    bool? reminderVisible,
    bool? productPage,
    bool? paymentPage,
    int? pageSerial,
  }) => ShoppingSiteState(
    host: host ?? this.host,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
    reminderVisible: reminderVisible ?? this.reminderVisible,
    productPage: productPage ?? this.productPage,
    paymentPage: paymentPage ?? this.paymentPage,
    pageSerial: pageSerial ?? this.pageSerial,
  );

  @override
  List<Object?> get props => [
    host,
    loading,
    failed,
    reminderVisible,
    productPage,
    paymentPage,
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
/// `shopping_site_browser_opened`, `shopping_site_load_failed`,
/// `shopping_pay_guard_shown`, `shopping_pay_guard_choice`. Seul le
/// code d'une boutique de la vitrine ([shoppingVitrineAnalyticsCode]) y
/// figure, jamais une adresse ni un hôte.
class ShoppingSiteCubit extends Cubit<ShoppingSiteState> {
  ShoppingSiteCubit(this._analytics, ShoppingSiteBannerMemory memory)
    : _memory = memory,
      super(const ShoppingSiteState());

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

  /// Écran ouvert sur [startUrl] : l'hôte de départ s'affiche, le rappel de
  /// paiement aussi s'il n'a jamais été montré (puis il est retenu comme vu),
  /// et l'ouverture est mesurée une fois par écran. [withParcel] : ouvert
  /// pour un colis déjà demandé (« Commander chez »).
  void opened({
    required String? merchantCode,
    required Uri startUrl,
    required bool withParcel,
  }) {
    if (isClosed || _openedLogged) return;
    _openedLogged = true;
    _merchant = shoppingVitrineAnalyticsCode(merchantCode);
    _shownPage = startUrl;
    final showReminder = !_memory.seen;
    if (showReminder) _memory.markSeen();
    emit(
      state.copyWith(
        host: startUrl.host,
        reminderVisible: showReminder,
        productPage: isShoppingProductPageReadable(startUrl),
        paymentPage: isShoppingPaymentPage(startUrl),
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
        paymentPage: isShoppingPaymentPage(page),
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

  /// Croix du rappel de paiement : il se ferme (il reste dans l'aide).
  void dismissReminder() {
    if (isClosed || !state.reminderVisible) return;
    emit(state.copyWith(reminderVisible: false));
  }

  bool _payGuardTaken = false;

  /// Vrai une seule fois par ouverture du site : l'écran ouvre alors la
  /// feuille « Attendez avant de payer », mesurée ici.
  bool takePayGuard() {
    if (isClosed || _payGuardTaken) return false;
    _payGuardTaken = true;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingPayGuardShown,
        properties: {'merchant': ?_merchant},
      ),
    );
    return true;
  }

  /// Réponse à la feuille, nulle si elle a été fermée au geste.
  void payGuardAnswered(ShoppingPayGuardChoice? choice) {
    if (isClosed) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingPayGuardChoice,
        properties: {
          'merchant': ?_merchant,
          'choice': choice?.wire ?? 'dismissed',
        },
      ),
    );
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

  /// Page ouverte dans le navigateur du téléphone, depuis la feuille d'aide
  /// ([surface] `help`) ou la vue d'erreur (`error`). Jamais son adresse.
  void browserOpened({required String surface}) {
    if (isClosed) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSiteBrowserOpened,
        properties: {'merchant': ?_merchant, 'surface': surface},
      ),
    );
  }
}
