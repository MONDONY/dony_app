// « Faites livrer chez Moussa » : l'adresse du voyageur après le paiement ou
// la confirmation en espèces, avant tout accès au site du marchand.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_event.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_address_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/error_reporting_test_doubles.dart';
import '../../../helpers/reached_steps_recorder.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBids extends Mock implements BidRepository {}

class _MockLauncher extends Mock implements ExternalUrlLauncher {}

class _MockContact extends MockBloc<ContactRevealEvent, ContactRevealState>
    implements ContactRevealBloc {}

const _bid = 'bid-shop-1';

/// Dernier jour pour commander, encore à venir.
final _soon = DateTime.now().add(const Duration(days: 3));

ShoppingView _view({
  ShoppingReceptionAddress? address = shoppingTestAddress,
  List<ShoppingOrder> orders = const [],
  DateTime? orderBefore,
}) {
  final base = shoppingTestView(receptionAddress: address, orders: orders);
  return ShoppingView(
    state: base.state,
    merchantCode: base.merchantCode,
    merchantName: base.merchantName,
    expectedDeliveryDate: base.expectedDeliveryDate,
    consentGiven: true,
    receptionAddress: address,
    orders: orders,
    items: [shoppingTestItem()],
    orderBefore: orderBefore,
  );
}

void main() {
  late _MockBids bids;
  late _MockContact contact;
  late _MockLauncher launcher;
  late List<Object?> sites;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    registerFallbackValue(const ContactRevealRequested('fallback'));
    registerFallbackValue(Uri());
  });

  setUp(() async {
    await getIt.reset();
    registerNoopErrorReporting();
    // Comme pour un compte hors de la liste du drapeau : un achat déjà créé
    // ne le lit jamais.
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(false);
    bids = _MockBids();
    launcher = _MockLauncher();
    contact = _MockContact();
    sites = [];
    whenListen(
      contact,
      const Stream<ContactRevealState>.empty(),
      initialState: const ContactRevealInitial(),
    );
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    getIt
      ..registerFactory<ShoppingAddressCubit>(
        () => ShoppingAddressCubit(bids, retryDelay: Duration.zero),
      )
      ..registerFactory<ContactRevealBloc>(() => contact);
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  void answer(List<BidModel> Function() queue) {
    final list = queue();
    var i = 0;
    when(() => bids.getBidById(_bid)).thenAnswer(
      (_) async => list[i < list.length - 1 ? i++ : list.length - 1],
    );
  }

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 400,
    double textScale = 1,
    bool settle = true,
  }) async {
    tester.view.physicalSize = Size(width * 3, 1800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: shoppingAddressLocation(_bid),
      routes: [
        GoRoute(
          path: kShoppingAddressRoute,
          builder: (_, s) => ShoppingAddressScreen(
            bidId: s.pathParameters['bidId']!,
            launcher: launcher,
          ),
        ),
        GoRoute(
          path: '/bids/:id',
          builder: (_, _) => const Scaffold(body: Text('fiche')),
        ),
        GoRoute(
          path: kShoppingSiteRoute,
          builder: (context, s) {
            sites.add(s.extra);
            return Scaffold(
              body: TextButton(
                onPressed: () => context.pop(),
                child: const Text('fermer le site'),
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return router;
  }

  Finder k(String key) => find.byKey(Key(key));

  testWidgets('l adresse ligne par ligne, le dernier jour, la boutique', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    answer(() => [shoppingTestBid(shopping: _view(orderBefore: _soon))]);
    await pump(tester);
    expect(find.text('Transport payé'), findsOneWidget);
    expect(find.bySemanticsLabel('Étape 3 sur 3 : Commander'), findsOneWidget);
    expect(find.text('Faites livrer chez Moussa'), findsOneWidget);
    for (final line in [
      'Moussa Koné',
      '24 rue des Pyrénées',
      'Bât. B, 3e étage',
      '75020 Paris',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(k('shopping-copy-street'), findsOneWidget);
    expect(find.textContaining("À commander jusqu'au "), findsOneWidget);
    expect(find.text('Commander chez Zara'), findsOneWidget);
    // Le numéro n'est demandé au serveur qu'au toucher.
    verifyNever(() => contact.add(any()));
    await tester.ensureVisible(k('shopping-phone-reveal'));
    await tester.tap(k('shopping-phone-reveal'));
    verify(() => contact.add(any())).called(1);
    handle.dispose();
  });

  testWidgets('adresse affichée : la place réservée est mesurée', (
    tester,
  ) async {
    final steps = recordReachedSteps();
    answer(() => [shoppingTestBid(shopping: _view())]);
    await pump(tester);
    expect(steps, ['agreed', 'booked']);
  });

  testWidgets('copier une ligne ne copie qu elle', (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text']);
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
    answer(() => [shoppingTestBid(shopping: _view())]);
    await pump(tester);
    await tester.ensureVisible(k('shopping-copy-street'));
    await tester.tap(k('shopping-copy-street'));
    await tester.pump();
    expect(copied, ['24 rue des Pyrénées']);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('numéro masqué : dit, avec quoi écrire à la place', (
    tester,
  ) async {
    answer(
      () => [shoppingTestBid(shopping: _view(), travelerPhoneAvailable: false)],
    );
    await pump(tester);
    expect(k('shopping-phone-hidden'), findsOneWidget);
    expect(find.textContaining('Indiquez le vôtre'), findsOneWidget);
  });

  testWidgets('espèces confirmées, ancien back : titre propre, sans date', (
    tester,
  ) async {
    answer(
      () => [
        shoppingTestBid(
          shopping: _view(),
          paymentMethod: BidPaymentMethod.cash,
        ),
      ],
    );
    await pump(tester);
    expect(find.text('Colis confirmé'), findsOneWidget);
    expect(k('shopping-address-order-before'), findsNothing);
  });

  testWidgets('commande déjà enregistrée (vieille notification) : la fiche', (
    tester,
  ) async {
    answer(
      () => [
        shoppingTestBid(shopping: _view(orders: [shoppingTestOrder()])),
      ],
    );
    await pump(tester);
    expect(find.text('fiche'), findsOneWidget);
  });

  testWidgets('au retour du site, commande enregistrée : la fiche', (
    tester,
  ) async {
    answer(
      () => [
        shoppingTestBid(shopping: _view()),
        shoppingTestBid(shopping: _view(orders: [shoppingTestOrder()])),
      ],
    );
    await pump(tester);
    await tester.tap(k('shopping-footer-shop'));
    await tester.pumpAndSettle();
    expect(sites, hasLength(1));
    await tester.tap(find.text('fermer le site'));
    await tester.pumpAndSettle();
    expect(find.text('fiche'), findsOneWidget);
  });

  testWidgets('dernier jour dépassé : l écran prévient avant d acheter', (
    tester,
  ) async {
    answer(
      () => [
        shoppingTestBid(
          shopping: _view(
            orderBefore: DateTime.now().subtract(const Duration(days: 1)),
          ),
        ),
      ],
    );
    await pump(tester);
    expect(find.textContaining('À commander avant'), findsNothing);
    expect(
      find.textContaining('votre achat risque d\'arriver après le départ'),
      findsOneWidget,
    );
  });

  testWidgets('réponse reçue sous un autre écran : il n est pas remplacé', (
    tester,
  ) async {
    final reply = Completer<BidModel>();
    when(() => bids.getBidById(_bid)).thenAnswer((_) => reply.future);
    final router = await pump(tester, settle: false);
    await tester.pump();
    unawaited(router.push<void>(kShoppingSiteRoute));
    await tester.pump(const Duration(seconds: 1));
    reply.complete(
      shoppingTestBid(shopping: _view(orders: [shoppingTestOrder()])),
    );
    await tester.pumpAndSettle();
    expect(find.text('fermer le site'), findsOneWidget);

    await tester.tap(find.text('fermer le site'));
    await tester.pumpAndSettle();
    expect(find.text('fiche'), findsOneWidget);
  });

  testWidgets('« Voir mon colis » ouvre la fiche', (tester) async {
    answer(() => [shoppingTestBid(shopping: _view())]);
    await pump(tester);
    await tester.tap(k('shopping-address-parcel'));
    await tester.pumpAndSettle();
    expect(find.text('fiche'), findsOneWidget);
  });

  testWidgets('lecture en échec : dite, puis un nouvel essai', (tester) async {
    var down = true;
    when(() => bids.getBidById(_bid)).thenAnswer((_) async {
      if (down) throw const NetworkException('hors ligne');
      return shoppingTestBid(shopping: _view());
    });
    await pump(tester);
    expect(k('shopping-address-error'), findsOneWidget);
    down = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Faites livrer chez Moussa'), findsOneWidget);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp (${locale.languageCode}) : une ligne par bouton, rien '
        'ne déborde', (tester) async {
      answer(() => [shoppingTestBid(shopping: _view(orderBefore: _soon))]);
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingAddressScreen));
      await pump(tester, locale: locale, width: 360, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  }

  group('ShoppingAddressCubit', () {
    ShoppingAddressCubit cubit() =>
        ShoppingAddressCubit(bids, retryDelay: Duration.zero);

    blocTest<ShoppingAddressCubit, ShoppingAddressState>(
      'juste payé, adresse pas encore servie : relue, puis montrée',
      setUp: () => answer(
        () => [
          shoppingTestBid(
            status: 'AWAITING_PAYMENT',
            shopping: _view(address: null),
          ),
          shoppingTestBid(shopping: _view()),
        ],
      ),
      build: cubit,
      act: (c) => c.load(_bid),
      expect: () => [isA<ShoppingAddressReady>()],
      verify: (_) => verify(() => bids.getBidById(_bid)).called(2),
    );

    blocTest<ShoppingAddressCubit, ShoppingAddressState>(
      'adresse jamais servie : la fiche, après trois relectures',
      setUp: () =>
          answer(() => [shoppingTestBid(shopping: _view(address: null))]),
      build: cubit,
      act: (c) => c.load(_bid),
      expect: () => [isA<ShoppingAddressMoved>()],
      verify: (_) => verify(() => bids.getBidById(_bid)).called(4),
    );

    for (final status in ['CANCELLED', 'IN_TRANSIT', 'DELIVERED']) {
      blocTest<ShoppingAddressCubit, ShoppingAddressState>(
        '$status : la fiche, sans relire',
        setUp: () => answer(
          () => [
            shoppingTestBid(status: status, shopping: _view(address: null)),
          ],
        ),
        build: cubit,
        act: (c) => c.load(_bid),
        expect: () => [isA<ShoppingAddressMoved>()],
        verify: (_) => verify(() => bids.getBidById(_bid)).called(1),
      );
    }

    blocTest<ShoppingAddressCubit, ShoppingAddressState>(
      'colis ordinaire : la fiche',
      setUp: () => answer(
        () => [shoppingTestBid(withShopping: false, parcelKind: 'STANDARD')],
      ),
      build: cubit,
      act: (c) => c.load(_bid),
      expect: () => [isA<ShoppingAddressMoved>()],
    );

    test('relecture en échec : l adresse affichée reste', () async {
      var down = false;
      when(() => bids.getBidById(_bid)).thenAnswer((_) async {
        if (down) throw const NetworkException('hors ligne');
        return shoppingTestBid(shopping: _view());
      });
      final c = cubit();
      await c.load(_bid);
      down = true;
      await c.load(_bid);
      expect(c.state, isA<ShoppingAddressReady>());
      await c.close();
    });
  });
}
