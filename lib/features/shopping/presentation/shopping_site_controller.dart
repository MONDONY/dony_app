import 'dart:async';

import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show isValidShoppingItemUrl;
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// Ce que le site du marchand peut faire d'une demande de navigation.
enum ShoppingSiteNavigation {
  /// Page `https` : elle s'ouvre dans la WebView.
  allow,

  /// Refusée sans rien dire : un cadre intérieur (publicité, widget) ou un
  /// lien `javascript:` ne sont pas des gestes de l'utilisateur.
  blockSilently,

  /// Refusée, avec l'avis « Ce lien ne peut pas s'ouvrir ici ».
  blockAndNotify,
}

/// Règle de navigation du site marchand affiché dans l'app.
///
/// Seul `https` (avec un hôte, sans identifiant avant l'hôte) s'ouvre. Tout
/// autre schéma est refusé (`NavigationDecision.prevent`), sans planter et
/// sans sortir de l'app : `intent:`, `mailto:`, `tel:`, `sms:`, `data:`,
/// `blob:`, `file:`, `http:`, et les schémas d'autres applis (`market:`,
/// `whatsapp:`, `itms-apps:`…).
///
/// Sur la page principale, le refus s'annonce ([ShoppingSiteNavigation
/// .blockAndNotify]) : l'utilisateur a touché un lien, il doit savoir
/// pourquoi rien ne se passe. `javascript:` n'est jamais annoncé (bouton
/// d'une page qui ne navigue pas). Sur la page principale, la page vide
/// (`about:blank`) est ignorée : elle remplacerait le site par une page
/// blanche.
///
/// Cadres intérieurs (`isMainFrame` faux) : seul iOS transmet leurs
/// navigations ; `webview_flutter_android` 4.13.0 ne passe à
/// `onNavigationRequest` que celles de la page principale, ces règles-là ne
/// jouent donc que sur iOS. Un cadre se refuse sans bruit (une publicité qui
/// tente d'ouvrir une appli ne doit pas afficher de message), et la page
/// vide (`about:blank`, `about:srcdoc`) y reste permise : des widgets de
/// paiement en ont besoin.
ShoppingSiteNavigation shoppingSiteNavigationFor(
  String url, {
  required bool isMainFrame,
}) {
  final uri = Uri.tryParse(url);
  final scheme = (uri?.scheme ?? _rawScheme(url)).toLowerCase();
  if (scheme == 'https' &&
      uri != null &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty) {
    return ShoppingSiteNavigation.allow;
  }
  if (scheme == 'about') {
    // Page vide permise dans un cadre intérieur seulement (iOS).
    final page = uri?.path.toLowerCase();
    return !isMainFrame && (page == 'blank' || page == 'srcdoc')
        ? ShoppingSiteNavigation.allow
        : ShoppingSiteNavigation.blockSilently;
  }
  // Un cadre intérieur (iOS seulement) se refuse sans avis.
  if (scheme.isEmpty || scheme == 'javascript' || !isMainFrame) {
    return ShoppingSiteNavigation.blockSilently;
  }
  return ShoppingSiteNavigation.blockAndNotify;
}

/// Schéma d'une adresse que `Uri` ne sait pas lire (`http://[::1`).
String _rawScheme(String url) {
  final colon = url.indexOf(':');
  return colon <= 0 ? '' : url.substring(0, colon);
}

/// Codes d'erreur d'une navigation abandonnée, pas en échec : iOS annule la
/// page en cours quand une autre la remplace (`NSURLErrorCancelled`, -999 :
/// lien ouvert par une autre appli, `window.stop()`, nouveau lien touché)
/// ou quand une réponse n'est pas affichable dans la page (« Frame load
/// interrupted », 102 : `.pkpass`, `.ics`, téléchargement). Les afficher
/// comme une panne serait faux.
const _abandonedNavigationCodes = {-999, 102};

/// L'erreur [error] empêche-t-elle d'afficher la page ?
///
/// Une sous-ressource en échec (image, vidéo, script d'un tiers) est sans
/// conséquence : la page reste. `isForMainFrame` peut être nul selon la
/// plateforme : dans le doute, l'erreur est retenue, pour ne jamais taire
/// une vraie panne. Une navigation abandonnée
/// ([isShoppingSiteAbandonedNavigation]) n'en est pas une.
bool isShoppingSiteMainFrameError(WebResourceError error) =>
    error.isForMainFrame != false &&
    !_abandonedNavigationCodes.contains(error.errorCode);

/// La page principale a-t-elle abandonné une navigation (iOS -999, 102) ?
///
/// iOS le signale par une erreur, sans fin de page : sans traitement, le
/// chargement ne finirait jamais (barre sans fin, hôte provisoire).
bool isShoppingSiteAbandonedNavigation(WebResourceError error) =>
    error.isForMainFrame != false &&
    _abandonedNavigationCodes.contains(error.errorCode);

/// Hôte affiché à l'utilisateur : en minuscules, sans `www.` en tête. Jamais
/// le chemin ni les paramètres.
String shoppingSiteDisplayHost(String host) {
  final lower = host.toLowerCase();
  return lower.startsWith('www.') ? lower.substring(4) : lower;
}

/// Adresse `https` lisible de [url], `null` sinon.
Uri? _httpsUri(String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return uri;
}

/// WebView du site d'un marchand, sous le bandeau Yadony.
///
/// Construit le [WebViewController] et porte les règles de navigation,
/// testables sans plateforme ([decide], [shoppingSiteNavigationFor],
/// [isShoppingSiteMainFrameError], [isShoppingSiteAbandonedNavigation]).
///
/// La page n'est jamais modifiée et presque jamais lue : JavaScript actif
/// pour que le site fonctionne, aucun canal JavaScript, aucun script chargé
/// à distance. Le lot 2 disait « aucun script » ; depuis le lot 2b
/// (décision D1 du propriétaire, écart assumé), c'est « un seul script
/// constant, lu au tap, structure fermée » : [runReaderScript] lance
/// `kShoppingProductReaderScript` et rien d'autre, seulement quand
/// l'utilisateur touche « Ajouter », jamais sur un panier,
/// une caisse, un paiement, une connexion ou un compte
/// (`ShoppingProductReader` contrôle l'adresse avant), et ne rend qu'une
/// enveloppe fermée (nom, prix, lien et image de l'article tirés des
/// métadonnées publiques). Aucune autre méthode ne lance de script. L'app
/// lit aussi l'adresse de la page ([currentUrl]) et son titre ([title]),
/// des lectures du navigateur, pas de la page.
///
/// Cookies : magasin par défaut de la WebView, conservé entre les visites
/// (le panier et la connexion au site restent), vidé à la déconnexion ou au
/// changement de compte Yadony (`resetShoppingSessionMemory`) : un autre
/// compte sur le même téléphone n'hérite pas des sessions des marchands. Sur
/// Android, les cookies tiers sont acceptés pour cette WebView seulement
/// (3-D Secure de la banque dans un cadre intérieur). Caméra, micro : refusés
/// à la page.
class ShoppingSiteController {
  ShoppingSiteController({
    required this.startUrl,
    this.onPageStarted,
    this.onPageFinished,
    this.onPageShown,
    this.onMainFrameError,
    this.onBlockedLink,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Écart minimal entre deux avis « Ce lien ne peut pas s'ouvrir ici » :
  /// une page qui enchaîne les liens refusés n'en affiche qu'un.
  static const blockedLinkNoticeGap = Duration(seconds: 3);

  /// Adresse `https` de départ, déjà validée (boutique ou lien vérifié).
  final Uri startUrl;

  /// Une page principale commence à charger. Sans adresse : sur iOS, le
  /// début est provisoire et ne suit pas les redirections du serveur.
  final VoidCallback? onPageStarted;

  /// Le chargement est fini : page chargée, ou navigation abandonnée (iOS)
  /// alors qu'une page reste affichée.
  final VoidCallback? onPageFinished;

  /// Adresse `https` de la page affichée : à chaque changement d'adresse de
  /// la WebView (`onUrlChange`, redirections comprises), et relue par
  /// [currentUrl] à la fin du chargement ou d'une navigation abandonnée.
  /// Jamais une adresse d'un autre schéma.
  final void Function(Uri page)? onPageShown;

  /// La page principale ne se charge pas ([isShoppingSiteMainFrameError]),
  /// ou une navigation abandonnée ne laisse aucune page affichée (premier
  /// chargement).
  final void Function(WebResourceError error)? onMainFrameError;

  /// Un lien de la page principale a été refusé : au plus un appel par
  /// [blockedLinkNoticeGap].
  final VoidCallback? onBlockedLink;

  final DateTime Function() _clock;
  DateTime? _lastBlockedNotice;

  /// Compte les débuts de page : une navigation abandonnée dont une autre
  /// page a pris le relais pendant la relecture de l'adresse est ignorée.
  int _pageStarts = 0;

  /// Navigations de la page principale en cours : +1 au début, -1 à la
  /// fin, à l'erreur ou à l'abandon, jamais sous zéro (Android signale la
  /// fin d'une page après son erreur). iOS peut signaler le début de la page
  /// suivante AVANT l'abandon de la précédente : s'il reste une navigation
  /// en cours après cet abandon, la page a été remplacée, pas abandonnée.
  int _inFlight = 0;

  /// Compte tout ce qui renseigne la page affichée (début de page,
  /// changement d'adresse) : une relecture de l'adresse dépassée par l'un
  /// d'eux pendant qu'elle attend sa réponse est ignorée.
  int _pageEvents = 0;

  void _navigationEnded() {
    if (_inFlight > 0) _inFlight--;
  }

  /// WebView du site, créée au premier accès et chargée sur [startUrl].
  late final WebViewController webView = _create();

  WebViewController _create() {
    final controller =
        WebViewController.fromPlatformCreationParams(
            _creationParams(),
            // Le site n'a besoin ni de la caméra ni du micro pour un panier.
            onPermissionRequest: (request) => unawaited(request.deny()),
          )
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onNavigationRequest: decide,
              onPageStarted: (_) {
                _pageStarts++;
                _pageEvents++;
                _inFlight++;
                onPageStarted?.call();
              },
              onPageFinished: (_) {
                _navigationEnded();
                onPageFinished?.call();
                unawaited(_reportShownPage());
              },
              onUrlChange: (change) {
                _pageEvents++;
                final page = _httpsUri(change.url);
                if (page != null) onPageShown?.call(page);
              },
              onWebResourceError: handleError,
            ),
          );
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      // Paiement 3-D Secure dans un cadre intérieur de la banque : sans
      // cookies tiers, le contrôle échoue en silence. Pour cette WebView
      // seulement, avant le premier chargement.
      unawaited(
        AndroidWebViewCookieManager(
          const PlatformWebViewCookieManagerCreationParams(),
        ).setAcceptThirdPartyCookies(platform, true),
      );
    }
    if (platform is WebKitWebViewController) {
      // iOS n'a pas de bouton retour : le glissement depuis le bord recule
      // dans le site, comme dans Safari.
      unawaited(platform.setAllowsBackForwardNavigationGestures(true));
    }
    unawaited(controller.loadRequest(startUrl));
    return controller;
  }

  /// Paramètres de création propres à la plateforme : les vidéos des
  /// fiches produit jouent dans la page sur iOS, sans passer en plein écran.
  static PlatformWebViewControllerCreationParams _creationParams() {
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      return WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    }
    if (WebViewPlatform.instance is AndroidWebViewPlatform) {
      return AndroidWebViewControllerCreationParams();
    }
    return const PlatformWebViewControllerCreationParams();
  }

  /// Décision pour une demande de navigation de la page.
  NavigationDecision decide(NavigationRequest request) {
    switch (shoppingSiteNavigationFor(
      request.url,
      isMainFrame: request.isMainFrame,
    )) {
      case ShoppingSiteNavigation.allow:
        return NavigationDecision.navigate;
      case ShoppingSiteNavigation.blockSilently:
        return NavigationDecision.prevent;
      case ShoppingSiteNavigation.blockAndNotify:
        _notifyBlocked();
        return NavigationDecision.prevent;
    }
  }

  void _notifyBlocked() {
    final now = _clock();
    final last = _lastBlockedNotice;
    if (last != null && now.difference(last) < blockedLinkNoticeGap) return;
    _lastBlockedNotice = now;
    onBlockedLink?.call();
  }

  /// Erreur de chargement signalée par la WebView : seule la page
  /// principale compte. Une navigation abandonnée (iOS) se traite comme une
  /// fin de page ([_settleAbandoned]).
  void handleError(WebResourceError error) {
    if (isShoppingSiteAbandonedNavigation(error)) {
      _navigationEnded();
      // Une autre navigation est encore en cours : la page abandonnée a été
      // remplacée. La suivante finira ou échouera d'elle-même ; rien ici
      // (ni vue d'erreur, ni fin de page qui couperait la barre).
      if (_inFlight > 0) return;
      unawaited(_settleAbandoned(error));
      return;
    }
    if (isShoppingSiteMainFrameError(error)) {
      _navigationEnded();
      onMainFrameError?.call(error);
    }
  }

  /// Relit l'adresse de la page affichée et la signale si elle est en
  /// `https`. Une réponse dépassée par un début de page ou un changement
  /// d'adresse arrivé entre-temps est ignorée : elle remettrait l'hôte de la
  /// page précédente.
  Future<void> _reportShownPage() async {
    final events = _pageEvents;
    final page = await currentUrl();
    if (events != _pageEvents) return;
    if (page != null) onPageShown?.call(page);
  }

  /// Navigation abandonnée (iOS), aucune autre navigation en cours : aucune
  /// fin de page ne viendra. Si une page reste affichée, c'est une fin de
  /// page (chargement terminé, hôte relu) ; si aucune page n'a jamais été
  /// affichée (premier chargement), c'est une erreur de la page, pour offrir
  /// « Réessayer ». Une autre page qui commence pendant la relecture prend
  /// le relais : rien.
  Future<void> _settleAbandoned(WebResourceError error) async {
    final starts = _pageStarts;
    final page = await currentUrl();
    if (starts != _pageStarts) return;
    if (page == null) {
      onMainFrameError?.call(error);
      return;
    }
    onPageFinished?.call();
    onPageShown?.call(page);
  }

  /// Adresse de la page affichée, seulement si elle est en `https` ; `null`
  /// sinon, ou si la WebView ne répond pas.
  Future<Uri?> currentUrl() async {
    try {
      return _httpsUri(await webView.currentUrl());
    } catch (_) {
      return null;
    }
  }

  /// Lance le lecteur de fiche produit, `kShoppingProductReaderScript`, et
  /// rend sa réponse brute (`parseShoppingProductEnvelope` la lit). Seul
  /// script de l'écran : à n'appeler que par `ShoppingProductReader`, au
  /// tap, une fois l'adresse contrôlée. Peut lever (WebView détruite, erreur
  /// JavaScript) : le lecteur en fait une lecture ratée.
  Future<Object> runReaderScript() =>
      webView.runJavaScriptReturningResult(kShoppingProductReaderScript);

  /// Titre de la page affichée (article au titre de la page), `null` s'il
  /// manque ou si la WebView ne répond pas. Jamais mesuré ni journalisé.
  Future<String?> title() async {
    try {
      return await webView.getTitle();
    } catch (_) {
      return null;
    }
  }

  /// Recule d'une page dans le site si c'est possible. `false` : aucune page
  /// précédente (ou WebView indisponible), l'écran peut se fermer.
  Future<bool> goBack() async {
    try {
      if (!await webView.canGoBack()) return false;
      await webView.goBack();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// « Réessayer » après une erreur de la page principale. Sans page
  /// affichée (premier chargement raté : iOS n'a alors aucune adresse à
  /// recharger), la page de départ est redemandée.
  ///
  /// Limite connue (iOS) : après l'échec d'un lien touché sur une page déjà
  /// affichée, la WebView garde l'adresse de la page précédente ; `reload()`
  /// recharge donc cette page-là, pas le lien en échec. Android recharge le
  /// lien en échec.
  ///
  /// Le compte des navigations en cours repart de zéro : un début de page
  /// resté sans fin avant l'erreur ferait prendre l'abandon (iOS) de la
  /// page rechargée pour un remplacement, et le chargement ne finirait
  /// jamais. Les compteurs de débuts de page et d'événements, eux, ne font
  /// que croître : ils invalident toujours une relecture d'adresse dépassée.
  Future<void> retry() async {
    _inFlight = 0;
    try {
      if (await currentUrl() == null) {
        await webView.loadRequest(startUrl);
      } else {
        await webView.reload();
      }
    } catch (_) {
      // WebView détruite pendant l'appel : rien à recharger.
    }
  }

  /// Revient à l'entrée de la boutique ([startUrl]).
  Future<void> goToStart() async {
    try {
      await webView.loadRequest(startUrl);
    } catch (_) {
      // WebView détruite pendant l'appel : rien à charger.
    }
  }

  /// Charge la page d'un article de la liste dans le même écran (« Ouvrir »).
  /// Mêmes règles que toute navigation du site : une adresse qui n'est pas un
  /// `https` sûr n'est pas chargée, et compte comme un lien refusé.
  Future<void> openItem(Uri url) async {
    if (!isValidShoppingItemUrl(url.toString())) {
      onBlockedLink?.call();
      return;
    }
    try {
      await webView.loadRequest(url);
    } catch (_) {
      // WebView détruite pendant l'appel : rien à charger.
    }
  }

  /// Jamais l'adresse : elle peut porter un jeton de session.
  @override
  String toString() => 'ShoppingSiteController';
}
