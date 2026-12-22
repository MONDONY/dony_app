import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter/webview_flutter.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockHive extends Mock implements HiveService {}

class _MockBox extends Mock implements Box<dynamic> {}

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

  test('état de départ : chargement, pas d erreur, rappel caché avant '
      'l ouverture', () {
    final c = cubit();
    expect(c.state.loading, isTrue);
    expect(c.state.failed, isFalse);
    expect(c.state.reminderVisible, isFalse);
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

    test(
      'productPage : faux avant l ouverture, suit la page affichée (accueil, '
      'panier et caisse grisent « Ajouter à ma sélection »)',
      () {
        final c = cubit();
        expect(c.state.productPage, isFalse);

        // Recette du 17/12 (FICHE-09) : l'accueil n'est jamais un article.
        c.opened(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          withParcel: false,
        );
        expect(c.state.productPage, isFalse);

        c.pageShown(Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'));
        expect(c.state.productPage, isTrue);

        c.pageShown(Uri.parse('https://www.zara.com/fr/fr/shop/cart'));
        expect(c.state.productPage, isFalse);

        c.pageShown(Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'));
        expect(c.state.productPage, isTrue);

        c.pageShown(Uri.parse('https://secure.zara.com/fr/login'));
        expect(c.state.productPage, isFalse);
      },
    );

    test('shownPage follows pageShown and never appears in state nor '
        'toString', () {
      final c = cubit();
      expect(c.shownPage, isNull);
      expect(c.state.pageSerial, 0);

      c.opened(merchantCode: 'zara', startUrl: _zara, withParcel: false);
      expect(c.shownPage, _zara);
      expect(c.state.pageSerial, 1);

      final robe = Uri.parse(
        'https://www.zara.com/fr/fr/robe-p1.html?v1=2&session=secret',
      );
      c.pageShown(robe);
      expect(c.shownPage, robe);
      expect(c.state.pageSerial, 2);
      // La même page de nouveau (fin de chargement) : la barre relit quand
      // même.
      c.pageShown(robe);
      expect(c.state.pageSerial, 3);

      // Une adresse sans hôte n'est pas une page affichée.
      c.pageShown(Uri.parse('about:blank'));
      expect(c.shownPage, robe);
      expect(c.state.pageSerial, 3);

      for (final text in ['${c.state}', '${c.state.props}', '$c']) {
        expect(text, isNot(contains('secret')));
        expect(text, isNot(contains('robe')));
        expect(text, isNot(contains('/fr/')));
      }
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
    ShoppingSiteCubit open() =>
        cubit()
          ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false);

    test('reminderVisible only when not seen, then seen is stored', () {
      expect(memory.seen, isFalse);
      final first = open();
      expect(first.state.reminderVisible, isTrue);
      expect(memory.seen, isTrue);

      // Second site, même téléphone : plus de rappel (il reste dans l'aide).
      expect(open().state.reminderVisible, isFalse);
    });

    test('dismissReminder hides it', () {
      final c = open()..dismissReminder();
      expect(c.state.reminderVisible, isFalse);
      expect(memory.seen, isTrue);
    });

    test('mémoire remise à zéro (déconnexion) : le site suivant le montre '
        'de nouveau', () {
      open();
      memory.reset();
      expect(memory.seen, isFalse);
      expect(open().state.reminderVisible, isTrue);
    });
  });

  group('mémoire du rappel dans Hive', () {
    late _MockHive hive;
    late _MockBox prefs;

    setUp(() {
      hive = _MockHive();
      prefs = _MockBox();
      when(() => hive.userPrefs).thenReturn(prefs);
      when(() => prefs.put(any(), any())).thenAnswer((_) async {});
      when(() => prefs.delete(any())).thenAnswer((_) async {});
    });

    test('seen is read from Hive and markSeen stores it', () {
      when(
        () => prefs.get(HiveService.kShoppingPaymentReminderSeen),
      ).thenReturn(true);
      expect(ShoppingSiteBannerMemory(hive: hive).seen, isTrue);

      when(
        () => prefs.get(HiveService.kShoppingPaymentReminderSeen),
      ).thenReturn(null);
      final m = ShoppingSiteBannerMemory(hive: hive);
      expect(m.seen, isFalse);
      m.markSeen();
      verify(
        () => prefs.put(HiveService.kShoppingPaymentReminderSeen, true),
      ).called(1);
      expect(m.seen, isTrue);
    });

    test('reset deletes the key', () {
      when(
        () => prefs.get(HiveService.kShoppingPaymentReminderSeen),
      ).thenReturn(true);
      final m = ShoppingSiteBannerMemory(hive: hive)..reset();
      verify(
        () => prefs.delete(HiveService.kShoppingPaymentReminderSeen),
      ).called(1);
      when(
        () => prefs.get(HiveService.kShoppingPaymentReminderSeen),
      ).thenReturn(null);
      expect(m.seen, isFalse);
    });

    test('Hive en panne : la mémoire tient en session, rien ne lève', () {
      when(() => prefs.get(any())).thenThrow(StateError('box closed'));
      when(() => prefs.put(any(), any())).thenThrow(StateError('box closed'));
      final m = ShoppingSiteBannerMemory(hive: hive);
      expect(m.seen, isFalse);
      m.markSeen();
      expect(m.seen, isTrue);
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

  test('navigateur ouvert : le code et la surface seulement', () {
    cubit()
      ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: true)
      ..browserOpened(surface: 'help');
    cubit()
      ..opened(merchantCode: null, startUrl: _other, withParcel: false)
      ..browserOpened(surface: 'error');
    expect(emitted(AnalyticsEvents.shoppingSiteBrowserOpened), [
      {'merchant': 'zara', 'surface': 'help'},
      {'surface': 'error'},
    ]);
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
        ..dismissReminder()
        ..helpOpened(),
      returnsNormally,
    );
  });

  group('page de paiement', () {
    final checkout = Uri.parse('https://www.zara.com/fr/checkout?s=secret');
    final article = Uri.parse('https://www.zara.com/fr/robe-p1.html');

    ShoppingSiteCubit opened() =>
        cubit()
          ..opened(merchantCode: 'zara', startUrl: _zara, withParcel: false);

    test('suit l’adresse affichée, même sans nouveau chargement', () {
      final c = opened();
      expect(c.state.paymentPage, isFalse);
      c.pageShown(checkout);
      expect(c.state.paymentPage, isTrue);
      c.pageShown(article);
      expect(c.state.paymentPage, isFalse);
    });

    test('alerte une seule fois par ouverture du site, mesurée', () {
      final c = opened()..pageShown(checkout);
      expect(c.takePayGuard(), isTrue);
      expect(c.takePayGuard(), isFalse);
      final events = emitted(AnalyticsEvents.shoppingPayGuardShown);
      expect(events, [
        {'merchant': 'zara'},
      ]);
      expectNoUrl(events.single);
    });

    test('le choix est mesuré, fermeture au geste comprise', () {
      opened()
        ..payGuardAnswered(ShoppingPayGuardChoice.findTraveler)
        ..payGuardAnswered(ShoppingPayGuardChoice.makeList)
        ..payGuardAnswered(ShoppingPayGuardChoice.payAnyway)
        ..payGuardAnswered(null);
      expect(
        emitted(AnalyticsEvents.shoppingPayGuardChoice).map((e) => e['choice']),
        ['find_traveler', 'make_list', 'pay_anyway', 'dismissed'],
      );
    });
  });
}
