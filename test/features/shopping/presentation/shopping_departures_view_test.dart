import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_home_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockMerchants extends Mock implements IShoppingMerchantsRepository {}

class _MockBids extends Mock implements BidRepository {}

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockUser extends Mock implements UserModel {}

class _MockConnectivity extends MockCubit<ConnectivityState>
    implements ConnectivityCubit {}

Finder _shop(String code) => find.byKey(Key('shopping-shop-$code'));
Finder _traveler(String id) => find.byKey(ValueKey('shopping-departure-$id'));
Finder _date(String id) => find.byKey(ValueKey('shopping-date-$id'));
final _oneItem = find.byKey(const Key('shopping-one-item'));
final _late = find.byKey(const Key('shopping-late-shops'));
final _linkField = find.descendant(
  of: find.byKey(const Key('shopping-other-site-field')),
  matching: find.byType(EditableText),
);
final _linkOpen = find.byKey(const Key('shopping-link-open'));

/// Accueil Shopping « voyageur d'abord ».
void main() {
  late _MockAnalytics analytics;
  late _MockMerchants merchants;
  late _MockBids bids;
  late _MockShopping shopping;
  late List<Object?> opened;
  SeededDeparturesCubit? cubit;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  setUp(() async {
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    SeededDeparturesCubit.now = DateTime.utc(2026, 12, 22, 10);
    DonySnackbar.clearDedup();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    merchants = _MockMerchants();
    when(
      merchants.merchants,
    ).thenAnswer((_) async => kEmbeddedShoppingMerchants);
    bids = _MockBids();
    shopping = _MockShopping();
    opened = [];
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  ShoppingDeparturesState loaded({
    ShoppingDeparture? first,
    String selected = 'moussa',
  }) => ShoppingDeparturesState(
    status: ShoppingDeparturesStatus.loaded,
    destination: abidjan,
    departures: [first ?? moussa(), fanta()],
    selectedId: selected,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester,
    ShoppingDeparturesState seed, {
    Locale locale = AppL10n.fr,
    Size size = const Size(360, 1500),
    double textScale = 1,
    UserModel? user,
    ThemeData? theme,
    ConnectivityCubit? network,
  }) async {
    await getIt.reset();
    getIt
      ..registerFactory<ShoppingOngoingCubit>(
        () =>
            ShoppingOngoingCubit(bids, analytics, hasRealSession: () => false),
      )
      ..registerFactory<ShoppingSelectionCubit>(
        () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
      )
      ..registerFactory<ShoppingMerchantsCubit>(
        () => ShoppingMerchantsCubit(merchants),
      )
      ..registerFactory<ShoppingHomeCubit>(() => ShoppingHomeCubit(analytics))
      ..registerFactory<ShoppingDeparturesCubit>(
        () => cubit = SeededDeparturesCubit(shopping, analytics, seed: seed),
      );
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final auth = _MockAuthBloc();
    when(
      () => auth.state,
    ).thenReturn(user == null ? const AuthInitial() : AuthAuthenticated(user));
    final router = GoRouter(
      initialLocation: kShoppingHomeRoute,
      routes: [
        GoRoute(
          path: kShoppingHomeRoute,
          builder: (_, _) => const ShoppingHomeScreen(),
        ),
        GoRoute(
          path: kShoppingSiteRoute,
          builder: (_, state) {
            opened.add(state.extra);
            return const Scaffold(body: Text('site'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          if (network != null)
            BlocProvider<ConnectivityCubit>.value(value: network),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: theme ?? AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('ville, voyageurs, puis les boutiques à temps avec leur date', (
    tester,
  ) async {
    await pump(tester, loaded());

    expect(find.text('Livrer à Abidjan'), findsOneWidget);
    expect(find.text('Part mar. 5 janv.'), findsOneWidget);
    expect(find.text('Part mar. 19 janv.'), findsOneWidget);
    expect(find.text('Moussa D.'), findsOneWidget);
    expect(
      find.descendant(
        of: _shop('zara'),
        matching: find.text("Jusqu'au 27\u00a0déc."),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _shop('amazon'),
        matching: find.text("Jusqu'au 29\u00a0déc."),
      ),
      findsOneWidget,
    );
    expect(_shop('shein'), findsNothing);
    expect(find.text('Shein, Temu : trop tard pour Moussa.'), findsOneWidget);
    expect(
      find.text("Yadony n'est pas partenaire de ces boutiques."),
      findsOneWidget,
    );
    // À 360 dp, la date tient sur une ligne, même en septembre (la plus
    // longue).
    final date = tester.renderObject<RenderParagraph>(
      find.text("Jusqu'au 27\u00a0déc."),
    );
    final longest = TextPainter(
      text: TextSpan(
        text: "Jusqu'au 28\u00a0sept.",
        style: (date.text as TextSpan).style,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    addTearDown(longest.dispose);
    expect(longest.width, lessThanOrEqualTo(date.constraints.maxWidth));
    // Ni la recherche ni les catégories de la vitrine d'avant.
    expect(find.byKey(const Key('shopping-home-search')), findsNothing);
  });

  testWidgets('second voyageur touché : boutiques et dates changent, sans '
      'lecture', (tester) async {
    await pump(tester, loaded());
    await tester.tap(_traveler('fanta'));
    await settle(tester);

    expect(
      find.descendant(
        of: _shop('shein'),
        matching: find.text("Jusqu'au 3\u00a0janv."),
      ),
      findsOneWidget,
    );
    expect(find.text('AliExpress : trop tard pour Fanta.'), findsOneWidget);
    expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    verifyNever(
      () => shopping.shoppingDepartures(
        arrivalCity: any(named: 'arrivalCity'),
        arrivalCountry: any(named: 'arrivalCountry'),
        size: any(named: 'size'),
      ),
    );
  });

  testWidgets('boutique en retard : raccourci vers le voyageur qui convient', (
    tester,
  ) async {
    await pump(tester, loaded());
    await tester.tap(find.text('Voir Fanta'));
    await settle(tester);
    expect(cubit!.state.selectedId, 'fanta');
    verify(
      () => analytics.logEvent(
        'shopping_departure_chosen',
        properties: {'rank': 2, 'source': 'late_shop'},
      ),
    ).called(1);
    // Personne ne rattrape AliExpress : le constat seul.
    expect(_late, findsOneWidget);
    expect(find.textContaining('Voir '), findsNothing);
  });

  group('un voyageur, plusieurs départs', () {
    ShoppingDeparturesState twice({
      String selected = 'moussa',
      List<ShoppingDeparture>? departures,
    }) => ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.loaded,
      destination: abidjan,
      departures: departures ?? [moussa(), moussaLater(), fanta()],
      selectedId: selected,
    );

    testWidgets('une seule ligne, ses dates dessous', (tester) async {
      await pump(tester, twice());
      expect(find.text('Moussa D.'), findsOneWidget);
      expect(find.text('Part mar. 5 janv.'), findsOneWidget);
      expect(find.text('5\u00a0janv.'), findsOneWidget);
      expect(find.text('19\u00a0janv.'), findsOneWidget);
      // Un seul départ : pas de dates à choisir.
      expect(_date('fanta'), findsNothing);
    });

    testWidgets('autre voyageur choisi : ses dates se replient en une '
        'phrase', (tester) async {
      await pump(tester, twice(selected: 'fanta'));
      expect(find.text('+ 1 autre date'), findsOneWidget);
      expect(_date('moussa-2'), findsNothing);
      await tester.tap(_traveler('moussa'));
      await settle(tester);
      expect(cubit!.state.selectedId, 'moussa');
      expect(_date('moussa-2'), findsOneWidget);
    });

    testWidgets('date touchée : départ, boutiques et prix suivent', (
      tester,
    ) async {
      await pump(tester, twice());
      await tester.tap(_date('moussa-2'));
      await settle(tester);
      expect(cubit!.state.selectedId, 'moussa-2');
      expect(find.text('Part mar. 19 janv.'), findsNWidgets(2));
      expect(_shop('shein'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          'shopping_departure_chosen',
          properties: {'rank': 1, 'source': 'date'},
        ),
      ).called(1);
      // Sa propre ligne touchée : la date choisie reste.
      await tester.tap(find.text('Moussa D.'));
      await settle(tester);
      expect(cubit!.state.selectedId, 'moussa-2');
    });

    testWidgets('boutique en retard : la date, jamais « trop tard pour '
        'Moussa, voir Moussa »', (tester) async {
      await pump(tester, twice(departures: [moussa(), moussaLater()]));
      expect(
        find.text('Shein, Temu : trop tard pour le 5\u00a0janv.'),
        findsOneWidget,
      );
      expect(find.text('Voir Moussa'), findsNothing);
      await tester.tap(find.text('Voir le 19\u00a0janv.'));
      await settle(tester);
      expect(cubit!.state.selectedId, 'moussa-2');
      expect(
        find.text('AliExpress : trop tard pour le 19\u00a0janv.'),
        findsOneWidget,
      );
    });

    testWidgets('même jour depuis deux villes : la ville départage', (
      tester,
    ) async {
      await pump(
        tester,
        twice(
          departures: [
            moussa(),
            moussaLater(
              id: 'lyon',
              departure: DateTime(2027, 1, 5),
              departureCity: 'Lyon',
            ),
          ],
        ),
      );
      expect(find.text('5\u00a0janv., Paris'), findsOneWidget);
      expect(find.text('5\u00a0janv., Lyon'), findsOneWidget);
    });

    testWidgets('lien d une boutique en retard : l autre date du même '
        'voyageur', (tester) async {
      await pump(tester, twice(departures: [moussa(), moussaLater()]));
      await tester.tap(_oneItem);
      await settle(tester);
      await tester.enterText(_linkField, 'https://fr.shein.com/robe-p-1.html');
      await settle(tester);
      expect(
        find.text('Shein livre trop tard pour le 5 janv.'),
        findsOneWidget,
      );
      expect(
        find.text(
          "Moussa part aussi le 19 janv. : à commander jusqu'au 3 janvier.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ouvrir pour le 19 janv.'));
      await settle(tester);
      expect(ShoppingTripChoiceStore.value?.tripId, 'moussa-2');
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('12 dates à 360 dp, ${locale.languageCode} : aucun '
          'débordement', (tester) async {
        for (final scale in [1.0, 1.3]) {
          await pump(
            tester,
            twice(
              departures: [
                moussa(),
                for (var i = 0; i < 11; i++)
                  moussaLater(id: 'm$i', departure: DateTime(2027, 1, 9 + i)),
                fanta(),
              ],
            ),
            locale: locale,
            textScale: scale,
            size: const Size(360, 2400),
          );
          expect(tester.takeException(), isNull, reason: '$scale');
          expect(_date('m10'), findsOneWidget);
        }
      });
    }
  });

  testWidgets('écran resté ouvert au-delà du dernier jour : trop tard, plus '
      'jamais une date passée', (tester) async {
    SeededDeparturesCubit.now = DateTime.utc(2026, 12, 28, 0, 5);
    await pump(tester, loaded());
    expect(_shop('zara'), findsNothing);
    expect(_shop('amazon'), findsOneWidget);
    expect(
      find.text('Zara, Shein, Temu : trop tard pour Moussa.'),
      findsOneWidget,
    );
  });

  testWidgets('app reprise après une absence : relecture', (tester) async {
    await pump(tester, loaded());
    final binding = tester.binding;
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(cubit!.refreshes, 0);
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(cubit!.refreshes, 1);
  });

  testWidgets('boutique touchée : son site s ouvre', (tester) async {
    await pump(tester, loaded());
    await tester.tap(_shop('zara'));
    await settle(tester);
    expect(
      opened.single,
      ShoppingSiteArgs(
        merchantCode: 'zara',
        startUrl: Uri.parse('https://www.zara.com/fr/'),
      ),
    );
  });

  group('profil vérifié', () {
    UserModel user({required bool verified}) {
      final u = _MockUser();
      when(() => u.isKycVerified).thenReturn(verified);
      when(() => u.kycStatus).thenReturn(verified ? 'VERIFIED' : 'NOT_STARTED');
      when(() => u.city).thenReturn('Abidjan');
      when(() => u.country).thenReturn('CI');
      return u;
    }

    final notice = find.byKey(const Key('shopping-verify-notice'));

    testWidgets('exigé, et le mien ne l est pas : dit ici', (tester) async {
      await pump(
        tester,
        loaded(first: moussa(acceptsUnverified: false)),
        user: user(verified: false),
      );
      expect(
        find.text('Moussa ne prend que les profils vérifiés.'),
        findsOneWidget,
      );
      expect(find.text('Vérifier'), findsOneWidget);
      // L'autre voyageur accepte tout le monde.
      await tester.tap(_traveler('fanta'));
      await settle(tester);
      expect(notice, findsNothing);
    });

    testWidgets('déjà vérifié : rien', (tester) async {
      await pump(
        tester,
        loaded(first: moussa(acceptsUnverified: false)),
        user: user(verified: true),
      );
      expect(notice, findsNothing);
    });
  });

  group('sans voyageur', () {
    const nobody = ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.empty,
      destination: abidjan,
    );

    testWidgets('dit avant d ouvrir une boutique, avec une alerte', (
      tester,
    ) async {
      await pump(tester, nobody);
      expect(
        find.text("Personne ne part vers Abidjan pour l'instant"),
        findsOneWidget,
      );
      expect(find.text('Créer une alerte'), findsOneWidget);
      expect(_shop('zara'), findsNothing);
    });

    testWidgets('« Préparer ma liste » : les boutiques, sans date', (
      tester,
    ) async {
      await pump(tester, nobody);
      await tester.tap(find.byKey(const Key('shopping-prepare-list')));
      await settle(tester);
      expect(_shop('zara'), findsOneWidget);
      expect(_shop('aliexpress'), findsOneWidget);
      expect(find.textContaining("Jusqu'au"), findsNothing);
      expect(find.byKey(const Key('shopping-prepare-list')), findsNothing);
    });

    testWidgets('aucune ville connue : à choisir', (tester) async {
      await pump(
        tester,
        const ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.needsCity,
        ),
      );
      expect(find.text('Où faut-il livrer ?'), findsOneWidget);
      expect(find.byKey(const Key('shopping-choose-city')), findsOneWidget);
      expect(find.byKey(const Key('shopping-destination')), findsNothing);
    });

    testWidgets('chargement : la forme de la page', (tester) async {
      await pump(tester, const ShoppingDeparturesState(destination: abidjan));
      expect(
        find.byKey(const Key('shopping-departures-loading')),
        findsOneWidget,
      );
      expect(find.text('Livrer à Abidjan'), findsOneWidget);
    });
  });

  testWidgets('back sans les départs : la vitrine d avant, sans message', (
    tester,
  ) async {
    await pump(
      tester,
      const ShoppingDeparturesState(
        status: ShoppingDeparturesStatus.unavailable,
      ),
    );
    expect(find.byKey(const Key('shopping-home-search')), findsOneWidget);
    expect(find.byKey(const Key('shopping-merchant-zara')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  group('accueil d avant après une panne : nouvel essai', () {
    const down = ShoppingDeparturesState(
      status: ShoppingDeparturesStatus.unavailable,
      destination: abidjan,
    );

    void comeBack(WidgetTester tester) => tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    testWidgets('connexion retrouvée, une fois par retour', (tester) async {
      final network = _MockConnectivity();
      final states = StreamController<ConnectivityState>.broadcast();
      addTearDown(states.close);
      whenListen(
        network,
        states.stream,
        initialState: const ConnectivityState(status: ConnectivityStatus.weak),
      );
      await pump(tester, down, network: network);
      expect(cubit!.retries, 0);
      states.add(const ConnectivityState(justReconnected: true));
      await settle(tester);
      expect(cubit!.retries, 1);
      // Le bandeau vert qui s'efface n'est pas un retour de plus.
      states.add(const ConnectivityState());
      await settle(tester);
      expect(cubit!.retries, 1);
    });

    testWidgets('app reprise', (tester) async {
      await pump(tester, down);
      comeBack(tester);
      expect(cubit!.retries, 1);
    });

    testWidgets('recherche en cours de saisie : jamais remplacée', (
      tester,
    ) async {
      await pump(tester, down);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('shopping-home-search')),
          matching: find.byType(EditableText),
        ),
        'zara',
      );
      await settle(tester);
      comeBack(tester);
      expect(cubit!.retries, 0);
    });
  });

  testWidgets('voyageur choisi parti entre-temps : dit une fois', (
    tester,
  ) async {
    await pump(tester, loaded());
    cubit!.emit(cubit!.state.copyWith(goneTraveler: true));
    await settle(tester);
    expect(
      find.text(
        "Votre voyageur n'est plus disponible. Vérifiez qui vous l'apporte.",
      ),
      findsOneWidget,
    );
    // Message hors du masque du replay : jamais de prénom.
    expect(
      find.descendant(
        of: find.byType(Overlay),
        matching: find.textContaining('Moussa n'),
      ),
      findsNothing,
    );
    expect(cubit!.state.goneTraveler, isFalse);
    await tester.pump(const Duration(seconds: 10));
  });

  group('coller un lien', () {
    Future<void> paste(WidgetTester tester, String link) async {
      await tester.tap(_oneItem);
      await settle(tester);
      await tester.enterText(_linkField, link);
      await settle(tester);
    }

    testWidgets('boutique à temps : le dernier jour, puis le site', (
      tester,
    ) async {
      await pump(tester, loaded());
      await paste(tester, 'https://www.zara.com/fr/fr/robe-p1.html');
      expect(find.text("Avec Moussa, jusqu'au 27 déc."), findsOneWidget);
      expect(find.text("Ouvrir l'article"), findsOneWidget);
      await tester.tap(_linkOpen);
      await settle(tester);
      expect((opened.single! as ShoppingSiteArgs).merchantCode, 'zara');
      expect(cubit!.state.selectedId, 'moussa');
    });

    testWidgets('boutique en retard : dit avant d ouvrir, et change de '
        'voyageur', (tester) async {
      await pump(tester, loaded());
      await paste(tester, 'https://fr.shein.com/robe-p-1.html');
      expect(find.text('Shein livre trop tard pour Moussa'), findsOneWidget);
      expect(
        find.text("Fanta part assez tard : à commander jusqu'au 3 janvier."),
        findsOneWidget,
      );
      expect(opened, isEmpty);
      await tester.tap(find.text('Ouvrir avec Fanta'));
      await settle(tester);
      expect(opened, hasLength(1));
      expect(ShoppingTripChoiceStore.value?.tripId, 'fanta');
    });

    testWidgets('site inconnu : 25 jours comptés', (tester) async {
      await pump(tester, loaded());
      await paste(tester, 'https://boutique-wax.fr/robe-bleue');
      expect(
        find.text(
          'Nous ne connaissons pas cette boutique. Nous comptons 25 jours de '
          'livraison.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ce site livre trop tard pour Moussa'), findsOneWidget);
    });

    testWidgets('personne ne part assez tard : ouvrir quand même', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.loaded,
          destination: abidjan,
          departures: [moussa()],
          selectedId: 'moussa',
        ),
      );
      await paste(tester, 'https://fr.shein.com/robe-p-1.html');
      expect(
        find.text("Personne ne part assez tard pour l'instant."),
        findsOneWidget,
      );
      await tester.tap(find.text('Ouvrir quand même'));
      await settle(tester);
      expect(opened, hasLength(1));
      expect(cubit!.state.selectedId, 'moussa');
    });

    testWidgets('boutique dont le back ne dit rien : jamais « trop tard »', (
      tester,
    ) async {
      await pump(tester, loaded());
      // ASOS n'est ni à temps ni en retard dans ces départs.
      await paste(tester, 'https://www.asos.com/fr/robe/prd/1');
      expect(find.byKey(const Key('shopping-link-late')), findsNothing);
      expect(find.text("Ouvrir l'article"), findsOneWidget);
      await tester.tap(_linkOpen);
      await settle(tester);
      expect(opened, hasLength(1));
      expect(cubit!.state.selectedId, 'moussa');
    });

    testWidgets('touche « Aller » du clavier : même voyageur que le bouton', (
      tester,
    ) async {
      await pump(tester, loaded());
      await paste(tester, 'https://fr.shein.com/robe-p-1.html');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await settle(tester);
      expect(opened, hasLength(1));
      expect(cubit!.state.selectedId, 'fanta');
    });

    testWidgets('lien refusé : la raison, rien ne s ouvre', (tester) async {
      await pump(tester, loaded());
      await paste(tester, 'http://promo-zara.xyz/x');
      expect(find.byKey(const Key('shopping-link-late')), findsNothing);
      await tester.tap(_linkOpen);
      await settle(tester);
      expect(
        find.byKey(const Key('shopping-other-site-error')),
        findsOneWidget,
      );
      expect(opened, isEmpty);
    });
  });

  group('logos', () {
    Finder logo(String code) => find.byKey(Key('shopping-merchant-logo-$code'));
    final fallback = find.byKey(const Key('shopping-merchant-logo-fallback'));

    testWidgets('éteints (défaut, ou back ancien) : l icône de magasin', (
      tester,
    ) async {
      await pump(tester, loaded());
      expect(logo('zara'), findsNothing);
      expect(fallback, findsNWidgets(2));
    });

    testWidgets('allumés : le logo ; boutique nouvelle : l icône, sans '
        'erreur', (tester) async {
      setShoppingConfig(
        const ShoppingConfig(enabled: true, logosEnabled: true),
      );
      when(merchants.merchants).thenAnswer(
        (_) async => [
          ...kEmbeddedShoppingMerchants,
          ShoppingMerchant(
            code: 'neuve',
            name: 'Neuve',
            startUrl: Uri.parse('https://neuve.fr/'),
            order: 9,
          ),
        ],
      );
      await pump(
        tester,
        loaded(
          first: ShoppingDeparture(
            trip: departureTrip('moussa', name: 'Moussa D.'),
            orderBefore: {
              for (final m in kEmbeddedShoppingMerchants)
                m.code: DateTime(2026, 12, 27),
              'neuve': DateTime(2026, 12, 27),
              'pas-dans-la-vitrine': DateTime(2026, 12, 27),
            },
          ),
        ),
      );
      for (final m in kEmbeddedShoppingMerchants) {
        expect(logo(m.code), findsOneWidget, reason: m.code);
      }
      expect(
        find.descendant(of: _shop('neuve'), matching: fallback),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('360 dp, ${locale.languageCode}, texte $scale : aucun '
          'débordement', (tester) async {
        for (final state in [
          loaded(first: moussa(acceptsUnverified: false)),
          loaded(selected: 'fanta'),
          const ShoppingDeparturesState(
            status: ShoppingDeparturesStatus.empty,
            destination: abidjan,
            preparing: true,
          ),
          const ShoppingDeparturesState(
            status: ShoppingDeparturesStatus.needsCity,
          ),
        ]) {
          await pump(
            tester,
            state,
            locale: locale,
            textScale: scale,
            size: const Size(360, 2200),
          );
          expect(tester.takeException(), isNull, reason: '${state.status}');
        }
      });
    }

    testWidgets('360 dp, ${locale.languageCode} : boutons à leur taille', (
      tester,
    ) async {
      final body = find.byKey(const Key('shopping-departures-list'));
      for (final state in [
        const ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.empty,
          destination: abidjan,
        ),
        const ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.needsCity,
        ),
        ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.loaded,
          destination: abidjan,
          departures: [
            moussa(),
            for (var i = 0; i < 4; i++)
              moussaLater(id: 'm$i', departure: DateTime(2027, 1, 9 + i)),
            fanta(),
            for (var i = 0; i < 3; i++)
              ShoppingDeparture(
                trip: departureTrip('v$i', name: 'V$i'),
                orderBefore: {'zara': DateTime(2026, 12, 27)},
              ),
          ],
          selectedId: 'moussa',
        ),
      ]) {
        await pump(tester, state, locale: locale);
        expectDonyButtonLabelsFit(tester, body);
      }
    });
  }

  testWidgets('mode sombre : se construit', (tester) async {
    await pump(tester, loaded(), theme: AppTheme.dark());
    expect(tester.takeException(), isNull);
  });
}
