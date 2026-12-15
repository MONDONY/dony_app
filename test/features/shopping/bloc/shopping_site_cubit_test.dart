import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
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
    tearDown(() {
      ShoppingCartDraftStore.clear();
      ShoppingSelectionStore.clear();
    });

    ShoppingSelectionItem item(
      String id, {
      String key = 'zara',
      String? code = 'zara',
      String url = 'https://www.zara.com/fr/fr/robe-p1.html',
    }) => ShoppingSelectionItem(
      localId: id,
      merchantKey: key,
      merchantCode: code,
      merchantName: code == null ? key : 'Zara',
      name: 'Robe midi',
      priceAmount: null,
      priceCurrency: null,
      productUrl: Uri.parse(url),
      imageSourceUrl: null,
      source: ShoppingItemSource.page,
      addedAt: DateTime(2026, 12, 14, 10),
    );

    test('boutique connue : brouillon avec les articles de cette boutique '
        'seulement, mesure avec le code et le nombre d articles', () {
      ShoppingSelectionStore.add(item('a'));
      ShoppingSelectionStore.add(
        item('b', url: 'https://www.zara.com/fr/fr/jupe-p2.html'),
      );
      ShoppingSelectionStore.add(
        item(
          'c',
          key: 'amazon',
          code: 'amazon',
          url: 'https://www.amazon.fr/dp/B0C1ABCD23',
        ),
      );
      final before = DateTime.now();
      cubit()
        ..opened(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          withParcel: false,
        )
        ..pageShown(_zara)
        ..findTraveler(merchantKey: 'zara', merchantName: 'Zara');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items.map((i) => i.localId), ['a', 'b']);
      expect(draft.createdAt.isBefore(before), isFalse);
      // La page affichée (un panier, avec son jeton) n'entre jamais dans le
      // brouillon.
      expect('$draft', isNot(contains('panier')));

      final props = emitted(AnalyticsEvents.shoppingFindTravelerTapped).single;
      expect(props, {'merchant': 'zara', 'items': 2});
      expectNoUrl(props);
    });

    test('sans article : brouillon quand même (la capture reste la '
        'preuve), items 0', () {
      cubit()
        ..opened(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          withParcel: false,
        )
        ..findTraveler(merchantKey: 'zara', merchantName: 'Zara');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantCode, 'zara');
      expect(draft.items, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
        'items': 0,
      });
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
          ..findTraveler(merchantKey: 'decathlon', merchantName: 'Decathlon');

        expect(ShoppingCartDraftStore.current!.merchantCode, 'decathlon');
        expect(
          emitted(
            AnalyticsEvents.shoppingFindTravelerTapped,
          ).single['merchant'],
          emitted(AnalyticsEvents.shoppingSiteOpened).single['merchant'],
        );
      },
    );

    test('autre site : brouillon sans boutique ni nom, mesure sans l hôte', () {
      ShoppingSelectionStore.add(
        item(
          'x',
          key: 'shop.example.com',
          code: null,
          url: 'https://shop.example.com/robe',
        ),
      );
      cubit()
        ..opened(merchantCode: null, startUrl: _other, withParcel: false)
        ..findTraveler(merchantKey: 'shop.example.com');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'shop.example.com');
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.items, hasLength(1));
      final props = emitted(AnalyticsEvents.shoppingFindTravelerTapped).single;
      expect(props, {'items': 1});
      expectNoUrl(props);
    });

    test('code qui n a pas la forme d un code : ni brouillon ni mesure ne '
        'le gardent', () {
      cubit()
        ..opened(
          merchantCode: 'https://shop.example.com',
          startUrl: _other,
          withParcel: false,
        )
        ..findTraveler(merchantKey: 'shop.example.com');

      expect(ShoppingCartDraftStore.current!.merchantCode, isNull);
      final props = emitted(AnalyticsEvents.shoppingFindTravelerTapped).single;
      expect(props.containsKey('merchant'), isFalse);
      expectNoUrl(props);
    });

    test('écran fermé : rien', () async {
      final c = cubit();
      await c.close();
      c.findTraveler(merchantKey: 'zara');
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
