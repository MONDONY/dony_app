import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/billet/colis_billet.dart';
import 'package:dony/features/shopping/bloc/shopping_next_trip_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/presentation/shopping_stepper.dart';
import 'package:dony/features/shopping/presentation/track/shopping_deferred_cards.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockBidBloc extends Mock implements BidBloc {}

class _FakeEvent extends Fake implements BidEvent {}

final _wait = find.byKey(const Key('shopping-deferred-wait'));
final _cancel = find.byKey(const Key('shopping-deferred-cancel'));
final _add = find.byKey(const Key('shopping-next-trip-add'));

BidModel _deferred({
  bool received = false,
  bool waiting = false,
  DateTime? next,
  bool oldBack = false,
}) => shoppingTestBid(
  departureDate: DateTime(2026, 12, 20),
  shopping: shoppingTestView(
    state: received ? ShoppingState.receivedDeferred : ShoppingState.deferred,
    orders: [shoppingTestOrder()],
    nextTrip: oldBack
        ? null
        : ShoppingNextTrip(
            waitChosenAt: waiting ? DateTime(2026, 12, 21) : null,
            departureDate: next,
          ),
  ),
);

ShoppingNextTripOption _trip(String id, int day, {bool fits = true}) =>
    ShoppingNextTripOption(
      announcementId: id,
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2027, 2, day),
      remainingKg: fits ? 12 : 1,
      fits: fits,
    );

void main() {
  late _MockRepository repository;
  late _MockBidBloc bids;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(_FakeEvent());
  });

  setUp(() async {
    DonySnackbar.clearDedup();
    repository = _MockRepository();
    bids = _MockBidBloc();
    when(() => bids.stream).thenAnswer((_) => const Stream<BidState>.empty());
    when(() => bids.state).thenReturn(BidInitial());
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    await getIt.reset();
    getIt.registerFactory<ShoppingNextTripCubit>(
      () => ShoppingNextTripCubit(repository, analytics),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1000),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<BidBloc>.value(
        value: bids,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  List<BidModel> replaced() => verify(
    () => bids.add(captureAny()),
  ).captured.whereType<BidDetailReplaced>().map((e) => e.bid).toList();

  group('suivi en quatre dates', () {
    final bid = shoppingTestBid(
      departureDate: DateTime(2030, 1, 5),
      arrivalDate: DateTime(2030, 1, 6),
      shopping: shoppingTestView(
        orders: [shoppingTestOrder(orderedAt: DateTime(2029, 12, 24, 18))],
        expectedDeliveryDate: DateTime(2029, 12, 31),
      ),
    );

    testWidgets('commandé : grand état et quatre dates, à la place du tampon, '
        'de la frise et des villes', (tester) async {
      await pump(tester, ColisBillet(bid: bid, isSender: true));
      expect(find.text('Votre colis est'), findsOneWidget);
      expect(find.text('En route vers Moussa'), findsOneWidget);
      expect(find.text('Commandé chez Zara'), findsOneWidget);
      expect(find.text('lun. 24 déc.'), findsOneWidget);
      expect(find.text('Reçu par Moussa'), findsOneWidget);
      expect(find.text('vers le 31 déc.'), findsOneWidget);
      expect(find.text('Départ de Paris'), findsOneWidget);
      expect(find.text('sam. 5 janv.'), findsOneWidget);
      expect(find.text('À retirer à Dakar'), findsOneWidget);
      expect(find.text('dès le 6 janv.'), findsOneWidget);
      expect(find.byType(ShoppingStepper), findsNothing);
      expect(find.byKey(const Key('billet_arrival_city')), findsNothing);
    });

    testWidgets('sans date d arrivée : « après le », jamais une date '
        'inventée', (tester) async {
      await pump(
        tester,
        ColisBillet(
          bid: shoppingTestBid(
            departureDate: DateTime(2030, 1, 5),
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
          isSender: true,
        ),
      );
      expect(find.text('après le 5 janv.'), findsOneWidget);
    });

    testWidgets('le voyageur et le colis pas encore commandé gardent la '
        'frise', (tester) async {
      await pump(tester, ColisBillet(bid: bid, isSender: false));
      expect(find.byType(ShoppingParcelTrackView), findsNothing);
      expect(find.byType(ShoppingStepper), findsOneWidget);
      await pump(tester, ColisBillet(bid: shoppingTestBid(), isSender: true));
      expect(find.byType(ShoppingParcelTrackView), findsNothing);
    });

    testWidgets('resté à quai : « Resté à Paris », la date du départ manqué '
        'ne revient pas', (tester) async {
      await pump(tester, ColisBillet(bid: _deferred(), isSender: true));
      expect(find.text('Resté à Paris'), findsOneWidget);
      expect(find.text('date à venir'), findsNWidgets(2));
      expect(find.textContaining('20 déc.'), findsNothing);
    });

    testWidgets('« Et si Zara livre en retard ? » tant que l achat n est pas '
        'reçu', (tester) async {
      await pump(tester, ShoppingLateCard(bid: bid));
      expect(find.text('Et si Zara livre en retard ?'), findsOneWidget);
      bool shows(BidModel bid) =>
          ShoppingLateCard.shows(bid, shoppingTrackOf(bid));
      expect(shows(bid), isTrue);
      expect(shows(_deferred()), isFalse);
      expect(ShoppingLateCard.shows(bid, null), isFalse);
      // Back d'avant ce lot (aucune date d'enregistrement servie) : ni attente
      // ni annulation sans frais n'y existent, rien n'est promis.
      expect(
        shows(
          shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        ),
        isFalse,
      );
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('360 dp ${locale.languageCode} ×$scale : aucun '
            'débordement', (tester) async {
          await pump(
            tester,
            ColisBillet(
              bid: shoppingTestBid(
                travelerName: 'Mamadou-Abdoulaye Traoré',
                shopping: shoppingTestView(
                  merchantName: 'Zalando Lounge Privé',
                  orders: [
                    shoppingTestOrder(orderedAt: DateTime(2029, 12, 24)),
                  ],
                ),
              ),
              isSender: true,
            ),
            locale: locale,
            size: const Size(360, 1200),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('client, achat arrivé trop tard', () {
    test(
      'rien avec un back antérieur, ni pour un colis qui suit son cours',
      () {
        expect(
          ShoppingDeferredChoiceCard.shows(_deferred(oldBack: true)),
          isFalse,
        );
        expect(ShoppingDeferredChoiceCard.shows(shoppingTestBid()), isFalse);
        expect(ShoppingDeferredChoiceCard.shows(_deferred()), isTrue);
      },
    );

    testWidgets('attendre ou annuler, avec la date du prochain départ', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingDeferredChoiceCard(bid: _deferred(next: DateTime(2027, 2, 2))),
      );
      expect(find.text('Que voulez-vous faire ?'), findsOneWidget);
      expect(
        find.text(
          "À son départ, le 20 déc., Moussa n'avait pas encore reçu votre "
          'colis.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Prochain départ le 2 févr., au même prix.'),
        findsOneWidget,
      );
      expect(find.text('Attendre son prochain voyage'), findsOneWidget);
      expect(find.text('Annuler sans frais'), findsOneWidget);
    });

    testWidgets('aucun voyage publié : « Pas encore de date »', (tester) async {
      await pump(tester, ShoppingDeferredChoiceCard(bid: _deferred()));
      expect(find.textContaining('Pas encore de date'), findsOneWidget);
    });

    testWidgets('attendre : la fiche rendue par le back remplace celle de '
        'l écran', (tester) async {
      final updated = _deferred(waiting: true);
      when(
        () => repository.waitForNextTrip('bid-shop-1'),
      ).thenAnswer((_) async => updated);
      await pump(tester, ShoppingDeferredChoiceCard(bid: _deferred()));
      await tester.tap(_wait);
      await tester.pump();
      await tester.pump();
      expect(replaced(), [updated]);
      expect(find.text("C'est noté, nous prévenons Moussa."), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('en attente : plus de « Attendre », l annulation reste ; déjà '
        'chez le voyageur, les 30 jours sont dits', (tester) async {
      await pump(
        tester,
        ShoppingDeferredChoiceCard(
          bid: _deferred(waiting: true, received: true),
        ),
      );
      expect(
        find.text('Vous attendez le prochain voyage de Moussa'),
        findsOneWidget,
      );
      expect(_wait, findsNothing);
      expect(_cancel, findsOneWidget);
      expect(find.textContaining('30 jours'), findsOneWidget);
    });

    testWidgets('refus du back : le message du catalogue, le choix reste', (
      tester,
    ) async {
      when(
        () => repository.waitForNextTrip(any()),
      ).thenThrow(const ConflictException('x', code: 'shopping-not-deferred'));
      await pump(tester, ShoppingDeferredChoiceCard(bid: _deferred()));
      await tester.tap(_wait);
      await tester.pump();
      await tester.pump();
      expect(find.text('Colis déjà traité'), findsOneWidget);
      expect(tester.widget<DonyButton>(_wait).onPressed, isNotNull);
      await tester.pump(const Duration(seconds: 8));
    });
  });

  group('voyageur, achat arrivé après son départ', () {
    testWidgets('le client n a rien choisi : dit, aucun trajet lu', (
      tester,
    ) async {
      await pump(tester, ShoppingNextTripCard(bid: _deferred()));
      expect(find.textContaining("Awa n'a pas encore choisi"), findsOneWidget);
      expect(_add, findsNothing);
      verifyNever(() => repository.nextTrips(any()));
    });

    testWidgets('le client attend : ses trajets, le plus proche où le colis '
        'tient est choisi, puis ajouté', (tester) async {
      when(() => repository.nextTrips('bid-shop-1')).thenAnswer(
        (_) async => ShoppingNextTrips(
          clientWaits: true,
          trips: [_trip('plein', 1, fits: false), _trip('a', 2), _trip('b', 9)],
        ),
      );
      final moved = shoppingTestBid(status: 'HANDED_OVER');
      when(
        () => repository.moveToNextTrip('bid-shop-1', 'b'),
      ).thenAnswer((_) async => moved);
      await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
      expect(
        find.text(
          'Awa attend votre prochain voyage. Choisissez celui où vous '
          "l'emportez.",
        ),
        findsOneWidget,
      );
      expect(find.text('Paris vers Dakar'), findsNWidgets(3));
      expect(find.text('mar. 2 févr., il vous reste 12,0 kg'), findsOneWidget);
      expect(find.text('lun. 1 févr., plus assez de place'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shopping-next-trip-b')));
      await tester.pump();
      await tester.tap(_add);
      await tester.pump();
      await tester.pump();
      expect(replaced(), [moved]);
      expect(
        find.text('Colis ajouté à votre voyage du 9 févr.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('aucun trajet vers la même ville : publier le prochain', (
      tester,
    ) async {
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async => const ShoppingNextTrips(clientWaits: true, trips: []),
      );
      await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
      expect(
        find.textContaining('Publiez un trajet vers Dakar'),
        findsOneWidget,
      );
      expect(find.text('Publier un trajet'), findsOneWidget);
      expect(_add, findsNothing);
    });

    testWidgets('retour de « Publier un trajet » : les trajets sont relus', (
      tester,
    ) async {
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async => const ShoppingNextTrips(clientWaits: true, trips: []),
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ShoppingNextTripCard(bid: _deferred(waiting: true)),
            ),
          ),
          GoRoute(
            path: '/trips/publish-intro',
            builder: (_, _) => const Text('publier'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider<BidBloc>.value(
          value: bids,
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: AppL10n.fr,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shopping-next-trip-publish')));
      await tester.pumpAndSettle();
      expect(find.text('publier'), findsOneWidget);

      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async =>
            ShoppingNextTrips(clientWaits: true, trips: [_trip('a', 2)]),
      );
      router.pop();
      await tester.pumpAndSettle();
      expect(_add, findsOneWidget);
    });

    for (final (code, message) in [
      (
        'capacity-insufficient',
        "Ce voyage n'a plus assez de place pour ce colis.",
      ),
      (
        'shopping-next-trip-not-possible',
        'Choisissez un de vos trajets en avion vers la même ville, dans les 60 '
            "jours d'attente de l'expéditeur.",
      ),
    ]) {
      testWidgets('refus $code : message juste, trajets relus', (tester) async {
        var reads = 0;
        when(() => repository.nextTrips(any())).thenAnswer((_) async {
          reads++;
          return ShoppingNextTrips(
            clientWaits: true,
            trips: [
              _trip('a', 2, fits: reads == 1),
              _trip('b', 9),
            ],
          );
        });
        when(
          () => repository.moveToNextTrip(any(), any()),
        ).thenThrow(ConflictException('x', code: code));
        await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
        await tester.tap(_add);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.text(message), findsOneWidget);
        expect(reads, 2);
        expect(find.text('mar. 2 févr., plus assez de place'), findsOneWidget);
        expect(tester.widget<DonyButton>(_add).onPressed, isNotNull);
        await tester.pump(const Duration(seconds: 8));
      });
    }

    testWidgets('colis traité ailleurs entre-temps : la fiche est relue', (
      tester,
    ) async {
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async =>
            ShoppingNextTrips(clientWaits: true, trips: [_trip('a', 2)]),
      );
      when(
        () => repository.moveToNextTrip(any(), any()),
      ).thenThrow(const ConflictException('x', code: 'shopping-not-deferred'));
      await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
      await tester.tap(_add);
      await tester.pump();
      await tester.pump();
      verify(() => bids.add(any(that: isA<BidDetailRequested>()))).called(1);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('trajets illisibles : réessayer', (tester) async {
      when(
        () => repository.nextTrips(any()),
      ).thenThrow(const NetworkException('offline'));
      await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
      expect(
        find.text("Vos trajets n'ont pas pu être chargés."),
        findsOneWidget,
      );
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async =>
            ShoppingNextTrips(clientWaits: true, trips: [_trip('a', 2)]),
      );
      await tester.tap(find.byKey(const Key('shopping-next-trip-retry')));
      await tester.pump();
      await tester.pump();
      expect(_add, findsOneWidget);
    });

    testWidgets('le client choisit pendant que la fiche est ouverte : les '
        'trajets se lisent', (tester) async {
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async =>
            ShoppingNextTrips(clientWaits: true, trips: [_trip('a', 2)]),
      );
      await pump(tester, ShoppingNextTripCard(bid: _deferred()));
      await pump(tester, ShoppingNextTripCard(bid: _deferred(waiting: true)));
      await tester.pump();
      expect(_add, findsOneWidget);
      verify(() => repository.nextTrips(any())).called(1);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : boutons à leur taille, aucun '
        'débordement', (tester) async {
      when(() => repository.nextTrips(any())).thenAnswer(
        (_) async => ShoppingNextTrips(
          clientWaits: true,
          trips: [_trip('a', 2), _trip('b', 9, fits: false)],
        ),
      );
      await pump(
        tester,
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ShoppingDeferredChoiceCard(bid: _deferred()),
              ShoppingNextTripCard(bid: _deferred(waiting: true)),
            ],
          ),
        ),
        locale: locale,
        size: const Size(360, 1200),
      );
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(Scaffold));
    });
  }
}
