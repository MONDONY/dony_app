import 'dart:async';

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
/// pourquoi rien ne se passe. Un cadre intérieur, lui, se refuse sans bruit :
/// une publicité qui tente d'ouvrir une appli ne doit pas afficher de
/// message. `javascript:` n'est jamais annoncé (bouton d'une page qui ne
/// navigue pas). La page vide (`about:blank`, `about:srcdoc`) reste permise
/// dans un cadre intérieur : des widgets de paiement en ont besoin ; sur la
/// page principale, elle remplacerait le site par une page blanche.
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
    final page = uri?.path.toLowerCase();
    return !isMainFrame && (page == 'blank' || page == 'srcdoc')
        ? ShoppingSiteNavigation.allow
        : ShoppingSiteNavigation.blockSilently;
  }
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
/// page en cours quand une autre la remplace (`NSURLErrorCancelled`, -999)
/// ou quand une réponse n'est pas affichable dans la page (« Frame load
/// interrupted », 102). Les afficher comme une panne serait faux.
const _abandonedNavigationCodes = {-999, 102};

/// L'erreur [error] empêche-t-elle d'afficher la page ?
///
/// Une sous-ressource en échec (image, vidéo, script d'un tiers) est sans
/// conséquence : la page reste. `isForMainFrame` peut être nul selon la
/// plateforme : dans le doute, l'erreur est retenue, pour ne jamais taire
/// une vraie panne.
bool isShoppingSiteMainFrameError(WebResourceError error) =>
    error.isForMainFrame != false &&
    !_abandonedNavigationCodes.contains(error.errorCode);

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
/// [isShoppingSiteMainFrameError]).
///
/// La page n'est jamais lue ni modifiée : JavaScript actif pour que le site
/// fonctionne, mais aucun script injecté (`runJavaScript`), aucun canal
/// JavaScript. L'app ne lit que l'adresse de la page ([currentUrl]), une
/// lecture du navigateur, pas de la page.
///
/// Cookies : magasin par défaut de la WebView, conservé entre les visites
/// (rien n'est effacé : le panier et la connexion au site restent). Sur
/// Android, les cookies tiers sont acceptés pour cette WebView seulement
/// (3-D Secure de la banque dans un cadre intérieur). Caméra, micro : refusés
/// à la page.
class ShoppingSiteController {
  ShoppingSiteController({
    required this.startUrl,
    this.onPageStarted,
    this.onPageFinished,
    this.onMainFrameError,
    this.onBlockedLink,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Écart minimal entre deux avis « Ce lien ne peut pas s'ouvrir ici » :
  /// une page qui enchaîne les liens refusés n'en affiche qu'un.
  static const blockedLinkNoticeGap = Duration(seconds: 3);

  /// Adresse `https` de départ, déjà validée (boutique ou lien vérifié).
  final Uri startUrl;

  /// Une page principale commence : son adresse si elle est en `https`,
  /// sinon `null`.
  final void Function(Uri? page)? onPageStarted;

  final VoidCallback? onPageFinished;

  /// La page principale ne se charge pas ([isShoppingSiteMainFrameError]).
  final void Function(WebResourceError error)? onMainFrameError;

  /// Un lien de la page principale a été refusé : au plus un appel par
  /// [blockedLinkNoticeGap].
  final VoidCallback? onBlockedLink;

  final DateTime Function() _clock;
  DateTime? _lastBlockedNotice;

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
              onPageStarted: (url) => onPageStarted?.call(_httpsUri(url)),
              onPageFinished: (_) => onPageFinished?.call(),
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
  /// principale compte.
  void handleError(WebResourceError error) {
    if (isShoppingSiteMainFrameError(error)) onMainFrameError?.call(error);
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
  Future<void> retry() async {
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

  /// Jamais l'adresse : elle peut porter un jeton de session.
  @override
  String toString() => 'ShoppingSiteController';
}
