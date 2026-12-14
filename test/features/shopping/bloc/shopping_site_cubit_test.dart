import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter/webview_flutter.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _zara = Uri.parse('https://www.zara.com/fr/panier?session=secret');
final _other = Uri.parse('https://shop.example.com/robe?token=secret');

void main() {
  late _MockAnalytics analytics;
  late ShoppingSiteBannerMemory memory;

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    memory = ShoppingSiteBannerMemory();
  });

  ShoppingSiteCubit cubit() => ShoppingSiteCubit(analytics, memory);

  /// Propriétés des émissions de [event] ; vide si l'événement n'est pas parti.
  List<Map<String, Object>> emitted(String event) {
    final calls = verify(
      () => analytics.logEvent(
        event,
        properties: captureAny(named: 'properties'),
      ),
    );
    return calls.captured.cast<Map<String, Object>>();
  }

  /// Aucune valeur mesurée ne porte une adresse, un hôte ou un chemin.
  void expectNoUrl(Map<String, Object> properties) {
    for (final value in properties.values) {
      final text = '$value';
      for (final leak in ['http', 'zara.com', 'example', 'secret', '/']) {
        expect(text, isNot(contains(leak)), reason: '$properties');
      }
    }
  }

  test('état de départ : chargement, pas d erreur, rappel déplié', () {
    final c = cubit();
    expect(c.state.loading, isTrue);
    expect(c.state.failed, isFalse);
    expect(c.state.reminderCollapsed, isFalse);
    expect(c.state.host, isEmpty);
  });

  group('ouverture', () {
    test('boutique connue : code mesuré une fois, hôte de départ retenu', () {
      final c = cubit()
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false)
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false);

      expect(c.state.host, 'www.zara.com');
      final events = emitted(AnalyticsEvents.shoppingSiteOpened);
      expect(events, hasLength(1));
      expect(events.single, {'merchant': 'zara', 'with_parcel': false});
      expectNoUrl(events.single);
    });

    test('boutique servie par le back : son code, s il en a la forme', () {
      cubit().opened(
        merchantCode: 'decathlon',
        startUrl: Uri.parse('https://www.decathlon.fr/'),
        withParcel: true,
      );
      expect(emitted(AnalyticsEvents.shoppingSiteOpened).single, {
        'merchant': 'decathlon',
        'with_parcel': true,
      });
    });

    test('autre site : aucun code, jamais l hôte', () {
      cubit().opened(merchantCode: null, startUrl: _other, withParcel: false);
      final props = emitted(AnalyticsEvents.shoppingSiteOpened).single;
      expect(props.containsKey('merchant'), isFalse);
      expectNoUrl(props);
    });

    test('code qui n a pas la forme d un code : écarté', () {
      cubit().opened(
        merchantCode: 'https://shop.example.com',
        startUrl: _other,
        withParcel: false,
      );
      final props = emitted(AnalyticsEvents.shoppingSiteOpened).single;
      expect(props.containsKey('merchant'), isFalse);
      expectNoUrl(props);
    });
  });

  group('chargement', () {
    test('début de page : chargement, erreur effacée, hôte inchangé (le '
        'début est provisoire sur iOS)', () {
      final c = cubit()
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false)
        ..mainFrameFailed(
          const WebResourceError(errorCode: -2, description: 'x'),
        )
        ..pageStarted();

      expect(c.state.loading, isTrue);
      expect(c.state.failed, isFalse);
      expect(c.state.host, 'www.zara.com');
    });

    test('page affichée : l hôte suit (redirection, banque du 3-D Secure)', () {
      final c = cubit()
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false)
        ..pageStarted()
        ..pageShown(Uri.parse('https://pay.banque.fr/3ds?t=secret'));

      expect(c.state.host, 'pay.banque.fr');
      expect(c.state.loading, isTrue);
    });

    test('productPage : faux avant l ouverture, suit la page affichée (panier '
        'et caisse grisent « Ajouter à ma sélection »)', () {
      final c = cubit();
      expect(c.state.productPage, isFalse);

      c.opened(
        merchantCode: 'zara',
        startUrl: Uri.parse('https://www.zara.com/fr/'),
        withParcel: false,
      );
      expect(c.state.productPage, isTrue);

      c.pageShown(Uri.parse('https://www.zara.com/fr/fr/shop/cart'));
      expect(c.state.productPage, isFalse);

      c.pageShown(Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'));
      expect(c.state.productPage, isTrue);

      c.pageShown(Uri.parse('https://secure.zara.com/fr/login'));
      expect(c.state.productPage, isFalse);
    });

    test('productPage : ouvert directement sur un panier, grisé', () {
      final c = cubit()
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false);
      expect(c.state.productPage, isFalse);
    });

    test('fin de page : chargement terminé, une erreur reste affichée', () {
      final c = cubit()..pageFinished();
      expect(c.state.loading, isFalse);

      // Android appelle la fin de page après l'erreur : elle reste.
      c
        ..mainFrameFailed(
          const WebResourceError(errorCode: -2, description: 'x'),
        )
        ..pageFinished();
      expect(c.state.failed, isTrue);
    });

    test('page principale en échec : erreur, mesure sans adresse', () {
      final c = cubit()
        ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false)
        ..mainFrameFailed(
          const WebResourceError(
            errorCode: -2,
            description: 'net::ERR_NAME_NOT_RESOLVED https://www.zara.com/',
            errorType: WebResourceErrorType.hostLookup,
            url: 'https://www.zara.com/fr/panier?session=secret',
          ),
        );

      expect(c.state.failed, isTrue);
      expect(c.state.loading, isFalse);
      final props = emitted(AnalyticsEvents.shoppingSiteLoadFailed).single;
      expect(props, {
        'merchant': 'zara',
        'error_code': -2,
        'error_type': 'hostLookup',
      });
      expectNoUrl(props);
    });

    test('réessayer : erreur effacée, chargement repris', () {
      final c = cubit()
        ..mainFrameFailed(
          const WebResourceError(errorCode: -2, description: 'x'),
        )
        ..retry();
      expect(c.state.failed, isFalse);
      expect(c.state.loading, isTrue);
    });
  });

  group('rappel de paiement', () {
    test('replié puis déplié, gardé pour la session', () {
      final c = cubit()..toggleReminder();
      expect(c.state.reminderCollapsed, isTrue);
      expect(memory.collapsed, isTrue);

      // Un autre site ouvert pendant la session le retrouve replié.
      expect(cubit().state.reminderCollapsed, isTrue);

      c.toggleReminder();
      expect(c.state.reminderCollapsed, isFalse);
      expect(memory.collapsed, isFalse);
    });

    test('mémoire remise à zéro (déconnexion) : le site suivant montre le '
        'rappel déplié', () {
      cubit().toggleReminder();
      expect(memory.collapsed, isTrue);

      memory.reset();

      expect(memory.collapsed, isFalse);
      expect(cubit().state.reminderCollapsed, isFalse);
    });
  });

  test('aide ouverte : mesure avec le code seulement', () {
    cubit()
      ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false)
      ..helpOpened();
    final props = emitted(AnalyticsEvents.shoppingSiteHelpOpened).single;
    expect(props, {'merchant': 'zara'});
  });

  test('aide d un autre site : aucune propriété', () {
    cubit()
      ..opened(merchantCode: null, startUrl: _other, withParcel: false)
      ..helpOpened();
    expect(emitted(AnalyticsEvents.shoppingSiteHelpOpened).single, isEmpty);
  });

  group('trouver un voyageur', () {
    tearDown(ShoppingCartDraftStore.clear);

    test('boutique connue : brouillon (code, nom, lien de la page sans ses '
        'paramètres) et mesure avec le code seulement', () {
      final before = DateTime.now();
      cubit()
        ..opened(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          withParcel: false,
        )
        ..findTraveler(page: _zara, merchantName: 'Zara');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.cartUrl, Uri.parse('https://www.zara.com/fr/panier'));
      expect(draft.createdAt.isBefore(before), isFalse);

      final props = emitted(AnalyticsEvents.shoppingFindTravelerTapped).single;
      expect(props, {'merchant': 'zara'});
      expectNoUrl(props);
    });

    test(
      'boutique servie par le back : même code que shopping_site_opened',
      () {
        cubit()
          ..opened(
            merchantCode: 'decathlon',
            startUrl: Uri.parse('https://www.decathlon.fr/'),
            withParcel: false,
          )
          ..findTraveler(
            page: Uri.parse('https://www.decathlon.fr/panier'),
            merchantName: 'Decathlon',
          );

        expect(ShoppingCartDraftStore.current!.merchantCode, 'decathlon');
        expect(
          emitted(
            AnalyticsEvents.shoppingFindTravelerTapped,
          ).single['merchant'],
          emitted(AnalyticsEvents.shoppingSiteOpened).single['merchant'],
        );
      },
    );

    test('autre site : brouillon sans boutique, mesure sans propriété', () {
      cubit()
        ..opened(merchantCode: null, startUrl: _other, withParcel: false)
        ..findTraveler(
          page: Uri.parse('https://shop.example.com/panier?token=secret'),
        );

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.cartUrl, Uri.parse('https://shop.example.com/panier'));
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {});
    });

    test('page illisible : brouillon sans lien, jamais l adresse de départ '
        'à sa place ; le geste est mesuré quand même', () {
      cubit()
        ..opened(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          withParcel: false,
        )
        ..findTraveler(page: null, merchantName: 'Zara');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantCode, 'zara');
      expect(draft.cartUrl, isNull);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
      });
    });

    test('page de départ de la boutique (paramètres, fragment ou barre '
        'finale en plus) : brouillon sans lien', () {
      for (final page in [
        'https://www.zara.com/fr/',
        'https://www.zara.com/fr',
        'https://www.zara.com/fr/?utm_source=yadony',
        'https://www.zara.com/fr/#haut',
      ]) {
        final c = cubit()
          ..opened(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/?ref=app'),
            withParcel: false,
          )
          ..findTraveler(page: Uri.parse(page), merchantName: 'Zara');
        expect(ShoppingCartDraftStore.current!.cartUrl, isNull, reason: page);
        addTearDown(c.close);
      }
    });

    test('page en http : brouillon sans lien', () {
      cubit()
        ..opened(merchantCode: null, startUrl: _other, withParcel: false)
        ..findTraveler(page: Uri.parse('http://shop.example.com/panier'));
      expect(ShoppingCartDraftStore.current!.cartUrl, isNull);
    });

    test('code qui n a pas la forme d un code : ni brouillon ni mesure ne '
        'le gardent', () {
      cubit()
        ..opened(
          merchantCode: 'https://shop.example.com',
          startUrl: _other,
          withParcel: false,
        )
        ..findTraveler(page: _other);

      expect(ShoppingCartDraftStore.current!.merchantCode, isNull);
      final props = emitted(AnalyticsEvents.shoppingFindTravelerTapped).single;
      expect(props.containsKey('merchant'), isFalse);
      expectNoUrl(props);
    });

    test('écran fermé : rien', () async {
      final c = cubit();
      await c.close();
      c.findTraveler(page: _zara);
      expect(ShoppingCartDraftStore.current, isNull);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingFindTravelerTapped,
          properties: any(named: 'properties'),
        ),
      );
    });
  });

  test('rappels de la WebView après la fermeture : sans effet', () async {
    final c = cubit();
    await c.close();
    expect(
      () => c
        ..pageStarted()
        ..pageShown(_zara)
        ..pageFinished()
        ..mainFrameFailed(
          const WebResourceError(errorCode: -2, description: 'x'),
        )
        ..retry()
        ..toggleReminder()
        ..helpOpened(),
      returnsNormally,
    );
  });
}
