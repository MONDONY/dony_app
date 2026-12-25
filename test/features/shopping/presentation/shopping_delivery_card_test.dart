import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockBidRepository bids;
  late List<String> clipboard;

  setUpAll(loadAppFonts);

  setUp(() async {
    bids = _MockBidRepository();
    DonySnackbar.clearDedup();
    await getIt.reset();
    getIt.registerFactory<ContactRevealBloc>(() => ContactRevealBloc(bids));
  });

  tearDown(() => getIt.reset());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    clipboard = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pump();
  }

  Widget card(BidModelBuilder build) =>
      ShoppingDeliveryCard(bid: build(), travelerFirstName: 'Moussa');

  group('affichage', () {
    testWidgets('colis ordinaire : rien, aucune erreur', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
      );
      expect(find.byKey(const Key('shopping-delivery-card')), findsNothing);
      expect(find.textContaining('Livrer chez'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('adresse pas encore servie (avant l’accord) : rien', (
      tester,
    ) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            status: 'PENDING',
            shopping: shoppingTestView(receptionAddress: null),
          ),
        ),
      );
      expect(find.byKey(const Key('shopping-delivery-card')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('achat en ligne sans bloc shopping : rien', (tester) async {
      await pump(tester, card(() => shoppingTestBid(withShopping: false)));
      expect(find.byKey(const Key('shopping-delivery-card')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('accepté : titre, 4 lignes à copier, pays lisible', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      for (final key in ['name', 'street', 'extra', 'city']) {
        expect(
          find.byKey(Key('shopping-copy-$key')),
          findsOneWidget,
          reason: key,
        );
      }
      expect(find.text('Moussa Koné'), findsOneWidget);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(find.text('Bât. B, 3e étage'), findsOneWidget);
      expect(find.text('75020 Paris'), findsOneWidget);
      expect(find.text('France'), findsOneWidget);
      expect(find.text('Tout copier'), findsOneWidget);
    });

    testWidgets('sans complément : 3 lignes à copier', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            shopping: shoppingTestView(
              receptionAddress: const ShoppingReceptionAddress(
                street: '3 rue Oberkampf',
                postalCode: '75011',
                city: 'Paris',
                country: 'XK',
                recipientName: 'Moussa Koné',
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('shopping-copy-extra')), findsNothing);
      // Code de pays inconnu de l'app : affiché tel quel.
      expect(find.text('XK'), findsOneWidget);
    });
  });

  group('copie', () {
    testWidgets('« Tout copier » met l’adresse complète au presse-papiers', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      expect(clipboard, [
        shoppingTestAddress.copyAllTextWith(country: 'France'),
      ]);
      expect(
        clipboard.single,
        'Moussa Koné\n24 rue des Pyrénées\nBât. B, 3e étage\n75020 Paris\n'
        'France',
      );
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('« Copier » d’une ligne copie cette ligne seule', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-copy-city')));
      await tester.pump();
      expect(clipboard, ['75020 Paris']);
      expect(find.text('Copié'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Copié'), findsNothing);
    });
  });

  group('mesure de la copie', () {
    late _MockAnalytics analytics;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<AnalyticsService>(analytics);
    });

    Map<String, Object?> logged() =>
        verify(
              () => analytics.logEvent(
                AnalyticsEvents.shoppingAddressCopied,
                properties: captureAny(named: 'properties'),
              ),
            ).captured.single
            as Map<String, Object?>;

    testWidgets('« Tout copier » : merchant et field all, jamais l’adresse', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      final props = logged();
      expect(props, {'merchant': 'zara', 'field': 'all', 'surface': 'card'});
      final flat = props.values.join('|');
      expect(flat, isNot(contains('Pyrénées')));
      expect(flat, isNot(contains('Moussa')));
      expect(flat, isNot(contains('75020')));
    });

    testWidgets('« Copier » d’une ligne : le champ, jamais sa valeur', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-copy-street')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(logged(), {
        'merchant': 'zara',
        'field': 'street',
        'surface': 'card',
      });
    });

    testWidgets('boutique libre : aucun merchant', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            shopping: shoppingTestView(
              merchantCode: null,
              merchantName: 'Chez Awa Diop',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(logged(), {'field': 'all', 'surface': 'card'});
    });

    testWidgets('boutique de la vitrine servie par le back : son code, comme '
        'les mesures de sélection et de colis', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            shopping: shoppingTestView(
              merchantCode: 'sephora',
              merchantName: 'Sephora',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(logged(), {
        'merchant': 'sephora',
        'field': 'all',
        'surface': 'card',
      });
    });

    testWidgets('sans code, une boutique embarquée reconnue par son nom : son '
        'code, comme shopping_item_link_opened', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            shopping: shoppingTestView(merchantCode: null, merchantName: 'H&M'),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(logged(), {'merchant': 'hm', 'field': 'all', 'surface': 'card'});
    });

    testWidgets('copier le téléphone : le champ phone, jamais le numéro', (
      tester,
    ) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-phone-reveal')));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(const Key('shopping-copy-phone')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      final props = logged();
      expect(props, {'merchant': 'zara', 'field': 'phone', 'surface': 'card'});
      expect(props.values.join('|'), isNot(contains('612345678')));
    });

    testWidgets('sans service de mesure : la copie marche, aucune erreur', (
      tester,
    ) async {
      await getIt.unregister<AnalyticsService>();
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(clipboard, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  });

  group('téléphone', () {
    testWidgets('numéro donné pour la livraison : affiché avec l’adresse, '
        'copié d’un geste, sans rien demander au serveur', (tester) async {
      await pump(
        tester,
        card(
          () => shoppingTestBid(
            // Il a pu masquer celui de son compte : celui-ci est choisi exprès.
            travelerPhoneAvailable: false,
            shopping: shoppingTestView(
              receptionAddress: shoppingTestAddressWithPhone,
            ),
          ),
        ),
      );
      for (final text in ['Téléphone', '+33700000000']) {
        expect(
          find.descendant(
            of: find.byKey(const Key('shopping-delivery-row-phone')),
            matching: find.text(text),
          ),
          findsOneWidget,
          reason: text,
        );
      }
      expect(find.byKey(const Key('shopping-phone-reveal')), findsNothing);
      expect(find.byKey(const Key('shopping-phone-hidden')), findsNothing);
      // Avec les lignes de l'adresse, donc au-dessus de « Tout copier ».
      expect(
        tester.getTopLeft(find.byKey(const Key('shopping-copy-phone'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('shopping-copy-all'))).dy,
        ),
      );

      await tester.tap(find.byKey(const Key('shopping-copy-phone')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('shopping-copy-all')));
      await tester.pump();
      expect(clipboard.first, '+33700000000');
      expect(clipboard.last.split('\n').last, '+33700000000');
      verifyNever(() => bids.getCounterpartyContact(any()));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('jamais demandé à l’affichage : aucun appel sans tap', (
      tester,
    ) async {
      await pump(tester, card(shoppingTestBid));
      expect(find.byKey(const Key('shopping-phone-reveal')), findsOneWidget);
      expect(find.text('Afficher le numéro'), findsOneWidget);
      verifyNever(() => bids.getCounterpartyContact(any()));
    });

    testWidgets('« Afficher le numéro » : demandé au tap, une fois', (
      tester,
    ) async {
      when(() => bids.getCounterpartyContact(any())).thenAnswer(
        (_) async => const ContactPhoneModel(phoneNumber: '+33612345678'),
      );
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-phone-reveal')));
      await tester.pump();
      await tester.pump();
      verify(() => bids.getCounterpartyContact('bid-shop-1')).called(1);
      expect(find.text('+33612345678'), findsOneWidget);
      expect(find.byKey(const Key('shopping-copy-phone')), findsOneWidget);
    });

    testWidgets('numéro masqué par le voyageur (403) : texte, pas d’erreur', (
      tester,
    ) async {
      when(
        () => bids.getCounterpartyContact(any()),
      ).thenThrow(const ForbiddenException('hidden', 'phone-hidden-by-user'));
      await pump(tester, card(shoppingTestBid));
      await tester.tap(find.byKey(const Key('shopping-phone-reveal')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('shopping-phone-hidden')), findsOneWidget);
      expect(
        find.text(
          'Le voyageur ne partage pas son numéro. Indiquez le vôtre dans la '
          'commande si le transporteur le demande.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('shopping-phone-reveal')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('numéro non communicable : texte d’office, aucun appel', (
      tester,
    ) async {
      await pump(
        tester,
        card(() => shoppingTestBid(travelerPhoneAvailable: false)),
      );
      expect(find.byKey(const Key('shopping-phone-hidden')), findsOneWidget);
      expect(find.byKey(const Key('shopping-phone-reveal')), findsNothing);
      verifyNever(() => bids.getCounterpartyContact(any()));
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : aucun débordement', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingDeliveryCard(
          bid: shoppingTestBid(
            travelerName: 'Mamadou-Abdoulaye Traoré',
            shopping: shoppingTestView(
              receptionAddress: const ShoppingReceptionAddress(
                street: '128 boulevard de la Villette, escalier C',
                extra: 'Bâtiment B, 3e étage, porte gauche, code 1234A',
                postalCode: '75019',
                city: 'Paris',
                country: 'FR',
                recipientName: 'Mamadou-Abdoulaye Traoré Diakité',
                phone: '+33700000000',
              ),
            ),
          ),
          travelerFirstName: 'Mamadou-Abdoulaye',
        ),
        locale: locale,
        size: const Size(360, 780),
      );
      expect(tester.takeException(), isNull);
      final copyAll = find.byKey(const Key('shopping-copy-all'));
      expect(tester.getSize(copyAll).height, greaterThanOrEqualTo(44));
    });
  }
}

typedef BidModelBuilder = BidModel Function();
