import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../helpers/fake_web_view_platform.dart';

/// Règles du site marchand affiché dans l'app : navigations permises,
/// erreurs retenues, adresse lue, sans jamais toucher à la page.
void main() {
  group('shoppingSiteNavigationFor', () {
    ShoppingSiteNavigation main(String url) =>
        shoppingSiteNavigationFor(url, isMainFrame: true);
    // Navigation d'un cadre intérieur : seul iOS la transmet à
    // `onNavigationRequest` (webview_flutter_android 4.13.0 ne passe que les
    // navigations de la page principale). Ces règles ne jouent que sur iOS.
    ShoppingSiteNavigation frame(String url) =>
        shoppingSiteNavigationFor(url, isMainFrame: false);

    test('https : la page s ouvre, page principale comme cadre', () {
      for (final url in [
        'https://www.zara.com/fr/',
        'https://www.zara.com/fr/panier?session=abc',
        'HTTPS://WWW.ZARA.COM/fr/',
        'https://pay.banque.fr/3ds/challenge',
      ]) {
        expect(main(url), ShoppingSiteNavigation.allow, reason: url);
        expect(frame(url), ShoppingSiteNavigation.allow, reason: url);
      }
    });

    test('autres schémas : refusés, avec un avis sur la page principale', () {
      for (final url in [
        'intent://scan/#Intent;scheme=zxing;package=com.x;end',
        'mailto:service@zara.com',
        'tel:+33612345678',
        'sms:+33612345678',
        'data:text/html,<h1>Payer ici</h1>',
        'http://www.zara.com/fr/',
        'whatsapp://send?text=bonjour',
        'market://details?id=com.inditex.zara',
        'itms-apps://apps.apple.com/app/id123',
        'zara://panier',
        'file:///etc/passwd',
        'blob:https://www.zara.com/1234',
        'http://[::1',
      ]) {
        expect(main(url), ShoppingSiteNavigation.blockAndNotify, reason: url);
      }
    });

    test('javascript: refusé sans avis, même sur la page principale', () {
      expect(main('javascript:alert(1)'), ShoppingSiteNavigation.blockSilently);
      expect(main('JavaScript:void(0)'), ShoppingSiteNavigation.blockSilently);
      expect(
        frame('javascript:alert(1)'),
        ShoppingSiteNavigation.blockSilently,
      );
    });

    test('cadres intérieurs : refusés sans avis (publicités, widgets)', () {
      for (final url in [
        'intent://x#Intent;end',
        'http://ads.example.com/frame',
        'data:text/html,x',
        'market://details?id=x',
      ]) {
        expect(frame(url), ShoppingSiteNavigation.blockSilently, reason: url);
      }
    });

    test('page vide : permise dans un cadre intérieur, ignorée sinon', () {
      expect(frame('about:blank'), ShoppingSiteNavigation.allow);
      expect(frame('about:srcdoc'), ShoppingSiteNavigation.allow);
      expect(main('about:blank'), ShoppingSiteNavigation.blockSilently);
      expect(frame('about:config'), ShoppingSiteNavigation.blockSilently);
    });

    test('https avec identifiant avant le nom du site : refusé', () {
      expect(
        main('https://www.zara.com@pirate.example/'),
        ShoppingSiteNavigation.blockAndNotify,
      );
      expect(
        main('https://user:pass@www.zara.com/'),
        ShoppingSiteNavigation.blockAndNotify,
      );
    });

    test('adresse vide ou sans hôte : refusée sans planter', () {
      expect(main(''), ShoppingSiteNavigation.blockSilently);
      expect(main('https:///panier'), ShoppingSiteNavigation.blockAndNotify);
    });
  });

  group('isShoppingSiteMainFrameError', () {
    WebResourceError error({bool? mainFrame = true, int code = -2}) =>
        WebResourceError(
          errorCode: code,
          description: 'net::ERR_INTERNET_DISCONNECTED',
          isForMainFrame: mainFrame,
        );

    test('page principale en échec : retenue', () {
      expect(isShoppingSiteMainFrameError(error()), isTrue);
    });

    test('sous-ressource en échec : ignorée', () {
      expect(isShoppingSiteMainFrameError(error(mainFrame: false)), isFalse);
    });

    test('cadre inconnu : retenue, pour ne jamais taire une vraie panne', () {
      expect(isShoppingSiteMainFrameError(error(mainFrame: null)), isTrue);
    });

    test('navigation remplacée par une autre (iOS) : pas une panne', () {
      expect(isShoppingSiteMainFrameError(error(code: -999)), isFalse);
      expect(isShoppingSiteMainFrameError(error(code: 102)), isFalse);
    });
  });

  group('isShoppingSiteAbandonedNavigation', () {
    WebResourceError error({bool? mainFrame = true, int code = -999}) =>
        WebResourceError(
          errorCode: code,
          description: 'cancelled',
          isForMainFrame: mainFrame,
        );

    test('page principale abandonnée (iOS -999, 102) : retenue', () {
      expect(isShoppingSiteAbandonedNavigation(error()), isTrue);
      expect(isShoppingSiteAbandonedNavigation(error(code: 102)), isTrue);
      expect(isShoppingSiteAbandonedNavigation(error(mainFrame: null)), isTrue);
    });

    test('vraie panne ou sous-ressource : non', () {
      expect(isShoppingSiteAbandonedNavigation(error(code: -2)), isFalse);
      expect(
        isShoppingSiteAbandonedNavigation(error(mainFrame: false)),
        isFalse,
      );
    });
  });

  test('shoppingSiteDisplayHost : hôte seul, sans www', () {
    expect(shoppingSiteDisplayHost('www.zara.com'), 'zara.com');
    expect(shoppingSiteDisplayHost('WWW.Zara.com'), 'zara.com');
    expect(shoppingSiteDisplayHost('fr.shein.com'), 'fr.shein.com');
    expect(shoppingSiteDisplayHost('www2.hm.com'), 'www2.hm.com');
  });

  group('ShoppingSiteController', () {
    final start = Uri.parse('https://www.zara.com/fr/');
    late DateTime now;
    late int blocked;
    late int started;
    late int finished;
    late List<Uri> shown;
    late List<WebResourceError> failures;

    setUpAll(() => WebViewPlatform.instance = FakeWebViewPlatform());

    setUp(() {
      FakeWebViewPlatform.reset();
      now = DateTime(2026, 12, 14, 10);
      blocked = 0;
      started = 0;
      finished = 0;
      shown = [];
      failures = [];
    });

    ShoppingSiteController controller() => ShoppingSiteController(
      startUrl: start,
      clock: () => now,
      onBlockedLink: () => blocked++,
      onPageStarted: () => started++,
      onPageFinished: () => finished++,
      onPageShown: shown.add,
      onMainFrameError: failures.add,
    );

    NavigationDecision navigate(String url, {bool mainFrame = true}) =>
        FakeWebViewPlatform.onNavigationRequest!(
              NavigationRequest(url: url, isMainFrame: mainFrame),
            )
            as NavigationDecision;

    test('WebView : JavaScript actif, page de départ chargée, aucun script '
        'ni canal', () async {
      controller().webView;
      await pumpEventQueue();

      expect(FakeWebViewPlatform.javaScriptMode, JavaScriptMode.unrestricted);
      expect(FakeWebViewPlatform.loadedUrls, [start]);
      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(FakeWebViewPlatform.channels, isEmpty);
    });

    test('runReaderScript : seul le script constant du lecteur, sa réponse '
        'brute, aucun canal', () async {
      final site = controller()..webView;
      await pumpEventQueue();
      FakeWebViewPlatform.scriptResult = '{"v":1,"error":true}';

      expect(await site.runReaderScript(), '{"v":1,"error":true}');
      expect(FakeWebViewPlatform.scripts, [kShoppingProductReaderScript]);
      expect(FakeWebViewPlatform.channels, isEmpty);
    });

    test('title : titre de la page, nul si la WebView ne répond pas', () async {
      final site = controller()..webView;
      await pumpEventQueue();
      expect(await site.title(), isNull);

      FakeWebViewPlatform.title = 'Robe midi satinée | ZARA';
      expect(await site.title(), 'Robe midi satinée | ZARA');
      // Lire le titre ne lance aucun script.
      expect(FakeWebViewPlatform.scripts, isEmpty);
    });

    test('la page demande la caméra ou le micro : refusé', () async {
      controller().webView;
      await pumpEventQueue();
      final request = _Request(const {
        WebViewPermissionResourceType.camera,
        WebViewPermissionResourceType.microphone,
      });
      FakeWebViewPlatform.onPermissionRequest!(request);
      await pumpEventQueue();
      expect(request.decisions, ['deny']);
    });

    test('navigation branchée sur les règles : https passe, le reste non', () {
      controller().webView;
      expect(
        navigate('https://www.zara.com/fr/panier'),
        NavigationDecision.navigate,
      );
      expect(navigate('intent://x#Intent;end'), NavigationDecision.prevent);
      expect(navigate('mailto:a@b.fr'), NavigationDecision.prevent);
      expect(navigate('javascript:alert(1)'), NavigationDecision.prevent);
      expect(
        navigate('about:blank', mainFrame: false),
        NavigationDecision.navigate,
      );
    });

    test(
      'lien refusé : un seul avis par rafale, de nouveau après la pause',
      () {
        final site = controller()..webView;

        navigate('mailto:a@b.fr');
        navigate('tel:+33612345678');
        expect(blocked, 1);

        now = now.add(ShoppingSiteController.blockedLinkNoticeGap);
        navigate('intent://x#Intent;end');
        expect(blocked, 2);

        // Rien pour un cadre intérieur ni pour `javascript:`.
        now = now.add(const Duration(minutes: 1));
        navigate('intent://x#Intent;end', mainFrame: false);
        navigate('javascript:void(0)');
        expect(blocked, 2);

        // Appel direct, sans la plateforme : mêmes règles.
        expect(
          site.decide(
            const NavigationRequest(url: 'sms:+33', isMainFrame: true),
          ),
          NavigationDecision.prevent,
        );
        expect(blocked, 3);
      },
    );

    test('début de page signalé, sans adresse (provisoire sur iOS)', () {
      controller().webView;
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/panier?t=1');
      expect(started, 1);
      expect(shown, isEmpty);
    });

    test('adresse de la page qui change (redirection comprise) : https '
        'transmise, autre schéma ignoré', () {
      controller().webView;
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://autre-site.example/page?t=secret'),
      );
      FakeWebViewPlatform.onUrlChange!(const UrlChange(url: 'about:blank'));
      FakeWebViewPlatform.onUrlChange!(const UrlChange(url: null));
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'http://www.zara.com/'),
      );
      expect(shown, [Uri.parse('https://autre-site.example/page?t=secret')]);
    });

    test('fin de page : signalée aussitôt, puis adresse relue par '
        'currentUrl (https seulement)', () async {
      controller().webView;
      FakeWebViewPlatform.currentUrl = 'https://autre-site.example/fin';
      FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/');
      expect(finished, 1);
      await pumpEventQueue();
      expect(shown, [Uri.parse('https://autre-site.example/fin')]);

      FakeWebViewPlatform.currentUrl = 'http://www.zara.com/';
      FakeWebViewPlatform.onPageFinished!('http://www.zara.com/');
      await pumpEventQueue();
      expect(finished, 2);
      expect(shown, hasLength(1));
    });

    test('relecture de fin de page dépassée par un changement d adresse : '
        'ignorée', () async {
      controller().webView;
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/a';
      FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/a');
      // La page B est signalée avant que la relecture de A ne réponde.
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://autre-site.example/b'),
      );
      await pumpEventQueue();
      expect(shown, [Uri.parse('https://autre-site.example/b')]);
    });

    test('relecture de fin de page dépassée par un début de page : '
        'ignorée', () async {
      controller().webView;
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/a';
      FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/a');
      FakeWebViewPlatform.onPageStarted!('https://autre-site.example/b');
      await pumpEventQueue();
      expect(shown, isEmpty);
    });

    group('navigation abandonnée (iOS)', () {
      for (final code in [-999, 102]) {
        test('$code avec une page affichée : traitée comme une fin de page, '
            'adresse relue, aucune erreur', () async {
          controller().webView;
          FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
          FakeWebViewPlatform.onPageStarted!('https://autre.example/');
          FakeWebViewPlatform.onWebResourceError!(
            WebResourceError(
              errorCode: code,
              description: 'cancelled',
              isForMainFrame: true,
            ),
          );
          await pumpEventQueue();
          expect(finished, 1);
          expect(shown, [Uri.parse('https://www.zara.com/fr/panier')]);
          expect(failures, isEmpty);
        });

        test('$code sans aucune page affichée : erreur de la page', () async {
          controller().webView;
          FakeWebViewPlatform.currentUrl = null;
          // iOS : la page de départ commence, puis s'abandonne.
          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
          FakeWebViewPlatform.onWebResourceError!(
            WebResourceError(
              errorCode: code,
              description: 'cancelled',
              isForMainFrame: true,
            ),
          );
          await pumpEventQueue();
          expect(failures.single.errorCode, code);
          expect(finished, 0);
          expect(shown, isEmpty);
        });

        // iOS peut signaler le début de la page suivante AVANT l'abandon de
        // la précédente : celle-ci est remplacée, pas abandonnée. Ni erreur,
        // ni fin de page tant que la suivante charge.
        test('$code d une page remplacée par une autre déjà commencée, au '
            'premier chargement : ni erreur ni fin', () async {
          controller().webView;
          FakeWebViewPlatform.currentUrl = null;
          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/home');
          FakeWebViewPlatform.onWebResourceError!(
            WebResourceError(
              errorCode: code,
              description: 'cancelled',
              isForMainFrame: true,
            ),
          );
          await pumpEventQueue();
          expect(failures, isEmpty);
          expect(finished, 0);
          expect(shown, isEmpty);

          // La page suivante finit normalement.
          FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/home';
          FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/home');
          await pumpEventQueue();
          expect(finished, 1);
          expect(shown, [Uri.parse('https://www.zara.com/fr/home')]);
        });

        test('$code d une page remplacée par une autre déjà commencée, page '
            'affichée : ni erreur ni fin', () async {
          controller().webView;
          FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/';
          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
          FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/');
          await pumpEventQueue();
          shown.clear();

          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/b');
          FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/c');
          FakeWebViewPlatform.onWebResourceError!(
            WebResourceError(
              errorCode: code,
              description: 'cancelled',
              isForMainFrame: true,
            ),
          );
          await pumpEventQueue();
          expect(failures, isEmpty);
          expect(finished, 1, reason: 'seule la fin de la première page');
          expect(shown, isEmpty);
        });
      }

      test('Android : fin signalée après l erreur, le compte ne passe pas '
          'sous zéro ; une page remplacée ensuite reste reconnue', () async {
        controller().webView;
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
        FakeWebViewPlatform.onWebResourceError!(
          const WebResourceError(
            errorCode: -2,
            description: 'net::ERR_INTERNET_DISCONNECTED',
            isForMainFrame: true,
          ),
        );
        FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/');
        expect(failures, hasLength(1));
        expect(finished, 1);

        // Sous zéro, le compte prendrait cette page remplacée pour un abandon
        // et signalerait une fin pendant que la page suivante charge.
        FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/';
        FakeWebViewPlatform.onPageStarted!('https://autre.example/b');
        FakeWebViewPlatform.onPageStarted!('https://autre.example/c');
        FakeWebViewPlatform.onWebResourceError!(
          const WebResourceError(
            errorCode: -999,
            description: 'cancelled',
            isForMainFrame: true,
          ),
        );
        await pumpEventQueue();
        expect(failures, hasLength(1));
        expect(finished, 1);
      });

      test('une autre page commence entre-temps : rien, elle prend le '
          'relais', () async {
        controller().webView;
        FakeWebViewPlatform.currentUrl = null;
        FakeWebViewPlatform.onWebResourceError!(
          const WebResourceError(
            errorCode: -999,
            description: 'cancelled',
            isForMainFrame: true,
          ),
        );
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/autre');
        await pumpEventQueue();
        expect(failures, isEmpty);
        expect(finished, 0);
      });

      test('sous-ressource abandonnée : ignorée', () async {
        controller().webView;
        FakeWebViewPlatform.onWebResourceError!(
          const WebResourceError(
            errorCode: -999,
            description: 'cancelled',
            isForMainFrame: false,
          ),
        );
        await pumpEventQueue();
        expect(failures, isEmpty);
        expect(finished, 0);
      });
    });

    test('erreur de la page principale transmise, sous-ressource ignorée', () {
      controller().webView;
      FakeWebViewPlatform.onWebResourceError!(
        const WebResourceError(
          errorCode: -1,
          description: 'net::ERR_FAILED',
          isForMainFrame: false,
        ),
      );
      expect(failures, isEmpty);
      FakeWebViewPlatform.onWebResourceError!(
        const WebResourceError(
          errorCode: -2,
          description: 'net::ERR_INTERNET_DISCONNECTED',
          isForMainFrame: true,
        ),
      );
      expect(failures.single.errorCode, -2);
    });

    group('currentUrl', () {
      test('https : adresse de la page', () async {
        final site = controller()..webView;
        FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/caisse?s=1';
        expect(
          await site.currentUrl(),
          Uri.parse('https://www.zara.com/fr/caisse?s=1'),
        );
      });

      test('autre schéma, adresse absente ou illisible : nulle', () async {
        final site = controller()..webView;
        for (final url in [
          'http://www.zara.com/',
          'about:blank',
          'data:text/html,x',
          'https:///sans-hote',
          'http://[::1',
          null,
        ]) {
          FakeWebViewPlatform.currentUrl = url;
          expect(await site.currentUrl(), isNull, reason: url);
        }
      });

      test('WebView qui lève : nulle, sans planter', () async {
        final site = controller()..webView;
        FakeWebViewPlatform.currentUrlThrows = true;
        expect(await site.currentUrl(), isNull);
      });
    });

    test('goBack : page précédente si possible, sinon rien', () async {
      final site = controller()..webView;
      FakeWebViewPlatform.canGoBack = true;
      expect(await site.goBack(), isTrue);
      expect(FakeWebViewPlatform.goBacks, 1);

      FakeWebViewPlatform.canGoBack = false;
      expect(await site.goBack(), isFalse);
      expect(FakeWebViewPlatform.goBacks, 1);
    });

    test('retry : recharge la page affichée', () async {
      final site = controller()..webView;
      await pumpEventQueue();
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
      await site.retry();
      expect(FakeWebViewPlatform.reloads, 1);
      expect(FakeWebViewPlatform.loadedUrls, [start]);
    });

    test('retry sans page affichée (premier chargement raté) : la page de '
        'départ est redemandée', () async {
      final site = controller()..webView;
      await pumpEventQueue();
      FakeWebViewPlatform.currentUrl = null;
      await site.retry();
      expect(FakeWebViewPlatform.reloads, 0);
      expect(FakeWebViewPlatform.loadedUrls, [start, start]);
    });

    test('retry : le compte des navigations repart de zéro, l abandon (iOS) '
        'de la page rechargée finit le chargement', () async {
      final site = controller()..webView;
      await pumpEventQueue();
      // Un début de page resté sans fin, puis la page suivante en échec :
      // une navigation reste comptée en cours.
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/panier');
      FakeWebViewPlatform.onWebResourceError!(
        const WebResourceError(
          errorCode: -2,
          description: 'net::ERR_INTERNET_DISCONNECTED',
          isForMainFrame: true,
        ),
      );
      expect(failures, hasLength(1));

      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
      await site.retry();
      expect(FakeWebViewPlatform.reloads, 1);

      // La page rechargée commence puis s'abandonne (iOS) : sans remise à
      // zéro, l'ancien début la ferait prendre pour une page remplacée et
      // le chargement ne finirait jamais.
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/panier');
      FakeWebViewPlatform.onWebResourceError!(
        const WebResourceError(
          errorCode: -999,
          description: 'cancelled',
          isForMainFrame: true,
        ),
      );
      await pumpEventQueue();
      expect(finished, 1);
      expect(shown, [Uri.parse('https://www.zara.com/fr/panier')]);
      expect(failures, hasLength(1));
    });

    test('toString ne porte jamais l adresse', () {
      final site = ShoppingSiteController(
        startUrl: Uri.parse('https://shop.example.com/robe?token=secret'),
      );
      expect(site.toString(), isNot(contains('secret')));
      expect(site.toString(), isNot(contains('example')));
    });
  });
}

/// Demande de permission de la page, qui garde la décision de l'écran.
class _Request extends PlatformWebViewPermissionRequest {
  _Request(Set<WebViewPermissionResourceType> types) : super(types: types);

  final decisions = <String>[];

  @override
  Future<void> grant() async => decisions.add('grant');

  @override
  Future<void> deny() async => decisions.add('deny');
}
