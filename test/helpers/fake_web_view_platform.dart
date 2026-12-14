import 'package:flutter/material.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// Plateforme WebView minimale pour les tests widget.
///
/// Les écrans qui hébergent une WebView ne sont testables qu'en neutralisant
/// le canal natif : sans cela, `WebViewWidget` cherche une implémentation de
/// plateforme absente du binaire de test. On ne teste jamais les entrailles de
/// la WebView elle-même, seulement ce que l'écran construit autour.
///
/// Elle enregistre ce que l'écran demande à la WebView (scripts, canaux,
/// pages chargées, retours, rechargements, vidage des cookies) et garde les
/// rappels posés par l'écran, pour qu'un test joue la page : début et fin de
/// chargement, erreur, demande de navigation.
class FakeWebViewPlatform extends WebViewPlatform
    with MockPlatformInterfaceMixin {
  /// Canaux JavaScript déclarés par l'écran, par nom : un test peut simuler
  /// un message de la page via `onMessageReceived`.
  static final channels = <String, JavaScriptChannelParams>{};

  /// Nombre d'appels à `reload()` depuis le dernier [reset].
  static int reloads = 0;

  /// Scripts envoyés à la page (`runJavaScript` et
  /// `runJavaScriptReturningResult`), dans l'ordre.
  static final scripts = <String>[];

  /// Réponse de `runJavaScriptReturningResult` (lecteur de fiche produit).
  static Object scriptResult = '';

  /// Réponse de `getTitle()`.
  static String? title;

  /// Adresses chargées par `loadRequest`, dans l'ordre.
  static final loadedUrls = <Uri>[];

  /// Dernier mode JavaScript demandé.
  static JavaScriptMode? javaScriptMode;

  /// Réponse de `canGoBack()`.
  static bool canGoBack = false;

  /// Nombre d'appels à `goBack()`.
  static int goBacks = 0;

  /// Réponse de `currentUrl()`.
  static String? currentUrl;

  /// `currentUrl()` lève au lieu de répondre.
  static bool currentUrlThrows = false;

  /// Rappels posés par l'écran sur son `NavigationDelegate` (`onUrlChange` :
  /// adresse de la page qui change, redirection comprise).
  static NavigationRequestCallback? onNavigationRequest;
  static PageEventCallback? onPageStarted;
  static PageEventCallback? onPageFinished;
  static WebResourceErrorCallback? onWebResourceError;
  static UrlChangeCallback? onUrlChange;

  /// Rappel des demandes de permission de la page (caméra, micro).
  static void Function(PlatformWebViewPermissionRequest request)?
  onPermissionRequest;

  /// Nombre d'appels à `WebViewCookieManager().clearCookies()`.
  static int cookieClears = 0;

  /// `clearCookies()` échoue (refus du système).
  static bool clearCookiesThrows = false;

  /// La plateforme n'a pas de gestionnaire de cookies : sa création lève.
  static bool cookieManagerUnavailable = false;

  static void reset() {
    channels.clear();
    reloads = 0;
    scripts.clear();
    scriptResult = '';
    title = null;
    loadedUrls.clear();
    javaScriptMode = null;
    canGoBack = false;
    goBacks = 0;
    currentUrl = null;
    currentUrlThrows = false;
    onNavigationRequest = null;
    onPageStarted = null;
    onPageFinished = null;
    onWebResourceError = null;
    onUrlChange = null;
    onPermissionRequest = null;
    cookieClears = 0;
    clearCookiesThrows = false;
    cookieManagerUnavailable = false;
  }

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _FakePlatformWebViewController(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _FakePlatformNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakePlatformWebViewWidget(params);

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) {
    if (cookieManagerUnavailable) {
      throw UnimplementedError('Pas de gestionnaire de cookies');
    }
    return _FakePlatformCookieManager(params);
  }
}

class _FakePlatformCookieManager extends PlatformWebViewCookieManager
    with MockPlatformInterfaceMixin {
  _FakePlatformCookieManager(super.params) : super.implementation();

  @override
  Future<bool> clearCookies() async {
    FakeWebViewPlatform.cookieClears++;
    if (FakeWebViewPlatform.clearCookiesThrows) {
      throw StateError('Cookies indisponibles');
    }
    return true;
  }
}

class _FakePlatformWebViewController extends PlatformWebViewController
    with MockPlatformInterfaceMixin {
  _FakePlatformWebViewController(super.params) : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async =>
      FakeWebViewPlatform.javaScriptMode = javaScriptMode;

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> setOnPlatformPermissionRequest(
    void Function(PlatformWebViewPermissionRequest request) onPermissionRequest,
  ) async => FakeWebViewPlatform.onPermissionRequest = onPermissionRequest;

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      FakeWebViewPlatform.loadedUrls.add(params.uri);

  @override
  Future<void> reload() async => FakeWebViewPlatform.reloads++;

  @override
  Future<bool> canGoBack() async => FakeWebViewPlatform.canGoBack;

  @override
  Future<void> goBack() async => FakeWebViewPlatform.goBacks++;

  @override
  Future<String?> currentUrl() async {
    if (FakeWebViewPlatform.currentUrlThrows) {
      throw StateError('WebView détruite');
    }
    return FakeWebViewPlatform.currentUrl;
  }

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {
    FakeWebViewPlatform.channels[javaScriptChannelParams.name] =
        javaScriptChannelParams;
  }

  @override
  Future<void> runJavaScript(String javaScript) async =>
      FakeWebViewPlatform.scripts.add(javaScript);

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    FakeWebViewPlatform.scripts.add(javaScript);
    return FakeWebViewPlatform.scriptResult;
  }

  @override
  Future<String?> getTitle() async => FakeWebViewPlatform.title;
}

class _FakePlatformNavigationDelegate extends PlatformNavigationDelegate
    with MockPlatformInterfaceMixin {
  _FakePlatformNavigationDelegate(super.params) : super.implementation();

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async =>
      FakeWebViewPlatform.onPageStarted = onPageStarted;

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async =>
      FakeWebViewPlatform.onPageFinished = onPageFinished;

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async => FakeWebViewPlatform.onWebResourceError = onWebResourceError;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async => FakeWebViewPlatform.onNavigationRequest = onNavigationRequest;

  @override
  Future<void> setOnUrlChange(UrlChangeCallback onUrlChange) async =>
      FakeWebViewPlatform.onUrlChange = onUrlChange;
}

class _FakePlatformWebViewWidget extends PlatformWebViewWidget
    with MockPlatformInterfaceMixin {
  _FakePlatformWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
