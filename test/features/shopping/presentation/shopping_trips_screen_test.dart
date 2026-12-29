import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_check_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_delivery_date_card.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_trips_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

AnnouncementModel _trip(String id) => AnnouncementModel(
  id: id,
  travelerId: 't-$id',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 28),
  availableKg: 12,
  totalKg: 20,
  pricePerKg: 9,
  pricePerKgDisplay: 9,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
  // Une adresse servie par erreur ne doit jamais s'afficher.
  pickupAddress: const AddressData(
    label: '12 rue Secrète, Paris',
    lat: 48.8,
    lng: 2.3,
    street: '12 rue Secrète',
  ),
  traveler: const TravelerProfile(
    id: 't1',
    displayName: 'Moussa',
    phoneNumber: '+33612345678',
    averageRating: 4.7,
    totalTrips: 12,
    kycVerified: true,
  ),
);

ShoppingTripsPage _page({bool slow = false, List<AnnouncementModel>? trips}) =>
    ShoppingTripsPage(
      deliveryDate: slow ? DateTime(2027, 1, 9) : DateTime(2026, 12, 22),
      deliveryDateMin: slow ? DateTime(2026, 12, 25) : DateTime(2026, 12, 18),
      deliveryDateMax: slow ? DateTime(2027, 1, 9) : DateTime(2026, 12, 22),
      earliestDeparture: slow ? DateTime(2027, 1, 11) : DateTime(2026, 12, 24),
      slowDelivery: slow,
      trips: trips ?? [_trip('a')],
    );

final _zara = ShoppingCartDraft(
  merchantKey: 'zara',
  merchantCode: 'zara',
  merchantName: 'Zara',
  createdAt: DateTime(2026, 12, 15),
);

final _other = ShoppingCartDraft(
  merchantKey: 'shop.example.com',
  createdAt: DateTime(2026, 12, 15),
);

/// Nombre de lignes du texte [finder], mesuré sur son rendu.
int _lines(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final style = paragraph.text.style!;
  return (paragraph.size.height / (style.fontSize! * style.height!)).round();
}

void main() {
  late _MockShopping shopping;
  late _MockAnalytics analytics;
  late List<(String, Map<String, Object?>?)> events;
  ShoppingProposalArgs? chosen;
  CorridorAlertDraft? alert;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    // Vraies polices : les lignes à 360 dp en dépendent.
    await loadAppFonts();
  });

  setUp(() async {
    shopping = _MockShopping();
    analytics = _MockAnalytics();
    final auth = _MockAuth();
    events = [];
    chosen = null;
    alert = null;
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((i) async {
      events.add((
        i.positionalArguments.first as String,
        i.namedArguments[#properties] as Map<String, Object?>?,
      ));
    });
    ShoppingTripChoiceStore.clear();
    await getIt.reset();
    // Même « aujourd'hui » pour les deux cubits : les dates limites de
    // [moussa] ne doivent pas être comparées à l'horloge réelle.
    DateTime clock() => DateTime.utc(2026, 12, 15, 9);
    getIt.registerFactory<ShoppingTripCheckCubit>(
      () => ShoppingTripCheckCubit(shopping, analytics, clock: clock),
    );
    getIt.registerFactory<ShoppingTripsCubit>(
      () => ShoppingTripsCubit(shopping, auth, analytics, clock: clock),
    );
  });

  tearDown(() {
    ShoppingTripChoiceStore.clear();
    return getIt.reset();
  });

  void serve(ShoppingTripsPage page) {
    when(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    ).thenAnswer((_) async => page);
  }

  void serveWith(Future<ShoppingTripsPage> Function(Invocation) answer) {
    when(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    ).thenAnswer(answer);
  }

  Future<void> pump(
    WidgetTester tester, {
    ShoppingCartDraft? draft,
    ShoppingTripChoice? choice,
    ShoppingDestination? destination,
    Locale locale = AppL10n.fr,
    double width = 400,
    bool pushed = false,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final screen = ShoppingTripsScreen(
      key: ValueKey(draft ?? _zara),
      args: ShoppingTripsArgs(
        draft: draft ?? _zara,
        choice: choice,
        destination: destination ?? choice?.destination,
      ),
      onTripChosen: (_, args) => chosen = args,
      openAlert: (_, prefill) async => alert = prefill,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Le pays du lecteur passe par la session dans l'app ; ici par le
        // profil (dépôt simulé), sans AuthBloc dans l'arbre.
        home: pushed ? const Text('hôte') : screen,
      ),
    );
    if (pushed) {
      unawaited(
        Navigator.of(
          tester.element(find.text('hôte')),
        ).push(MaterialPageRoute<void>(builder: (_) => screen)),
      );
    }
    // Pas de pumpAndSettle : le squelette du chargement scintille sans fin.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('étape en cours : Réserver', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fast shop shows the estimate and no way to change it', (
    tester,
  ) async {
    serve(_page());
    await pump(tester);

    expect(find.text('Choisir un voyageur'), findsOneWidget);
    expect(find.text('Chez le voyageur vers le 22 déc.'), findsOneWidget);
    expect(
      find.text('Zara annonce 3 à 7 jours : nous retenons la fin du délai'),
      findsOneWidget,
    );
    expect(
      find.text('Trajets en avion au départ de France à partir du 24 déc.'),
      findsOneWidget,
    );
    expect(find.text('Livraison lente'), findsNothing);

    // Rien à toucher sur la carte : ni « Changer », ni calendrier.
    final card = find.byType(ShoppingDeliveryDateCard);
    for (final type in [TextButton, InkWell, GestureDetector, IconButton]) {
      expect(
        find.descendant(of: card, matching: find.byType(type)),
        findsNothing,
        reason: '$type',
      );
    }
    expect(find.text('Changer'), findsNothing);
    await tester.tap(find.byKey(const Key('shopping-trips-delivery-date')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DatePickerDialog), findsNothing);
  });

  testWidgets('retour de la proposition avec une date refusée : la vue se '
      'relit', (tester) async {
    serve(_page());
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ShoppingTripsScreen(
            args: ShoppingTripsArgs(draft: _zara),
            openAlert: (_, _) async {},
          ),
        ),
        GoRoute(
          path: kShoppingProposalRoute,
          builder: (context, state) {
            expect(state.extra, isA<ShoppingProposalArgs>());
            return TextButton(
              onPressed: () => context.pop(ShoppingProposalResult.reloadTrips),
              child: const Text('back'),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(TravelerCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('back'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    verify(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: any(named: 'arrivalCountry'),
        page: any(named: 'page'),
      ),
    ).called(2);
  });

  testWidgets('slow shop: estimate, badge and why, no calendar', (
    tester,
  ) async {
    serve(_page(slow: true));
    await pump(tester, draft: _other);

    expect(find.text('Chez le voyageur vers le 9 janv.'), findsOneWidget);
    expect(find.text('Livraison lente'), findsOneWidget);
    expect(
      find.text('Les colis de cette boutique arrivent souvent en retard'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Un autre site livre souvent en 10 à 25 jours : nous retenons la fin '
        'du délai',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Date fixe'), findsNothing);
    expect(find.text('Changer'), findsNothing);
  });

  testWidgets('empty state offers an alert', (tester) async {
    serve(_page(trips: const []));
    await pump(tester);

    expect(
      find.text('Aucun voyageur ne part assez tard pour cette commande'),
      findsOneWidget,
    );
    await tester.tap(find.text('Créer une alerte'));
    await tester.pump();

    expect(alert, isNotNull);
    expect(alert!.direction, AlertDirection.senderWantsTrips);
    expect(alert!.departureCountryCode, 'FR');
    expect(alert!.dateFrom, DateTime(2026, 12, 24));
    expect(
      events.map((e) => e.$1),
      contains(AnalyticsEvents.shoppingTripsAlertTapped),
    );
  });

  testWidgets('trip cards show price per kg, seats, rating and KYC, never an '
      'address', (tester) async {
    serve(_page());
    await pump(tester);

    expect(find.byKey(const ValueKey('shopping-trip-a')), findsOneWidget);
    expect(find.textContaining('/kg'), findsOneWidget);
    expect(find.textContaining('12'), findsWidgets);
    expect(find.text('4.7'), findsOneWidget);
    final avatar = tester.widget<DonyAvatar>(find.byType(DonyAvatar));
    expect(avatar.verified, isTrue);
    expect(find.textContaining('Secrète'), findsNothing);
    expect(find.textContaining('+33'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('shopping-trip-a')));
    await tester.pump();
    expect(chosen!.trip.id, 'a');
    expect(chosen!.deliveryDate, DateTime(2026, 12, 22));
    expect(chosen!.draft, same(_zara));
    expect(events.last.$1, AnalyticsEvents.shoppingTripChosen);
    expect(events.last.$2, {'rank': 1});
    expect(chosen.toString(), isNot(contains('Zara')));
  });

  testWidgets('loading: header skeleton and trip skeletons, no list yet', (
    tester,
  ) async {
    final pending = Completer<ShoppingTripsPage>();
    serveWith((_) => pending.future);
    await pump(tester);

    expect(find.byType(DonyTripCardSkeleton), findsWidgets);
    expect(find.byType(TravelerCard), findsNothing);
    expect(find.byKey(const Key('shopping-trips-delivery-card')), findsNothing);

    pending.complete(_page());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DonyTripCardSkeleton), findsNothing);
    expect(find.byType(TravelerCard), findsOneWidget);
  });

  testWidgets('error: message and Réessayer reloads', (tester) async {
    var fail = true;
    serveWith((_) async {
      if (fail) throw const OfflineException();
      return _page();
    });
    await pump(tester);

    expect(find.text("Impossible d'afficher les voyageurs"), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Réessayer'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TravelerCard), findsOneWidget);
  });

  testWidgets('next page on a short list: loaded without scrolling; a failure '
      'shows Réessayer, which asks it again', (tester) async {
    var failNext = true;
    serveWith((i) async {
      final page = i.namedArguments[#page] as int;
      if (page == 0) {
        return ShoppingTripsPage(
          deliveryDate: DateTime(2026, 12, 22),
          deliveryDateMin: DateTime(2026, 12, 18),
          deliveryDateMax: DateTime(2026, 12, 22),
          earliestDeparture: DateTime(2026, 12, 24),
          slowDelivery: false,
          trips: [_trip('a')],
          hasMore: true,
        );
      }
      if (failNext) throw const OfflineException();
      return ShoppingTripsPage(
        deliveryDate: DateTime(2026, 12, 22),
        deliveryDateMin: DateTime(2026, 12, 18),
        deliveryDateMax: DateTime(2026, 12, 22),
        earliestDeparture: DateTime(2026, 12, 24),
        slowDelivery: false,
        trips: [_trip('b')],
        page: page,
      );
    });
    await pump(tester);

    // La liste ne défile pas : la page 1 a été demandée quand même.
    expect(find.byKey(const Key('shopping-trips-more-failed')), findsOneWidget);
    expect(
      find.text("Impossible d'afficher la suite des voyageurs."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shopping-trips-more-loading')), findsNothing);

    failNext = false;
    await tester.tap(find.byKey(const Key('shopping-trips-more-retry')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('shopping-trip-b')), findsOneWidget);
    expect(find.byKey(const Key('shopping-trips-more-failed')), findsNothing);
    verify(
      () => shopping.shoppingTrips(
        merchantCodes: ['zara'],
        deliveryDate: DateTime(2026, 12, 22),
        page: 1,
      ),
    ).called(2);
  });

  testWidgets('a date refused while loading more: the view reloads once, '
      'then the footer waits for Réessayer', (tester) async {
    final asked = <(DateTime?, int)>[];
    serveWith((i) async {
      final d = i.namedArguments[#deliveryDate] as DateTime?;
      final page = i.namedArguments[#page] as int;
      asked.add((d, page));
      // Vrai réseau : la réponse arrive plusieurs images plus tard.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (page > 0) {
        throw const ValidationException(
          'x',
          code: 'shopping-delivery-too-early',
        );
      }
      return ShoppingTripsPage(
        deliveryDate: DateTime(2026, 12, 22),
        deliveryDateMin: DateTime(2026, 12, 18),
        deliveryDateMax: DateTime(2026, 12, 22),
        earliestDeparture: DateTime(2026, 12, 24),
        slowDelivery: false,
        trips: [_trip('a')],
        hasMore: true,
      );
    });
    await pump(tester);

    // Le pied redemande la suite dès que la vue relue s'affiche : sans garde,
    // la vue se relirait sans fin.
    expect(asked, [
      (null, 0),
      (DateTime(2026, 12, 22), 1),
      (null, 0),
      (DateTime(2026, 12, 22), 1),
    ]);
    expect(find.byType(TravelerCard), findsOneWidget);
    expect(find.byKey(const Key('shopping-trips-more-failed')), findsOneWidget);
    expect(find.byType(DonyStatusBanner), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('next-page Réessayer fits on one line at 360 dp '
        '(${locale.languageCode})', (tester) async {
      serveWith((i) async {
        if (i.namedArguments[#page] as int > 0) {
          throw const OfflineException();
        }
        return ShoppingTripsPage(
          deliveryDate: DateTime(2026, 12, 22),
          deliveryDateMin: DateTime(2026, 12, 18),
          deliveryDateMax: DateTime(2026, 12, 22),
          earliestDeparture: DateTime(2026, 12, 24),
          slowDelivery: false,
          trips: [_trip('a')],
          hasMore: true,
        );
      });
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(
        tester,
        find.byKey(const Key('shopping-trips-more-failed')),
      );
    });
  }

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('labels fit on one line at 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      serve(_page(trips: const []));
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingTripsScreen));

      // Pastille lente : une ligne aussi.
      serve(_page(slow: true, trips: const []));
      await pump(tester, draft: _other, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('shopping-trips-slow-badge')),
        findsOneWidget,
      );
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingTripsScreen));
    });
  }

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('range line fits at 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      // Mois le plus long dans les deux langues, boutique au nom le plus long.
      Future<void> check(ShoppingCartDraft draft, {required bool slow}) async {
        serve(
          ShoppingTripsPage(
            deliveryDate: DateTime(2026, 9, 28),
            deliveryDateMin: DateTime(2026, 12, 25),
            deliveryDateMax: DateTime(2027, 1, 9),
            earliestDeparture: DateTime(2026, 9, 30),
            slowDelivery: slow,
            trips: [_trip('a')],
          ),
        );
        await pump(tester, draft: draft, locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        final date = find.byKey(const Key('shopping-trips-delivery-date'));
        expect(_lines(tester, date), 1, reason: 'date sur une ligne');
        // La phrase du délai se lit en entier, en deux lignes au plus.
        final range = find.byKey(const Key('shopping-trips-range'));
        expect(_lines(tester, range), lessThanOrEqualTo(2));
        expect(
          tester.renderObject<RenderParagraph>(range).didExceedMaxLines,
          isFalse,
        );
        if (slow) {
          final badge = find.descendant(
            of: find.byKey(const Key('shopping-trips-slow-badge')),
            matching: find.byType(Text),
          );
          expect(_lines(tester, badge), 1);
        }
      }

      await check(
        ShoppingCartDraft(
          merchantKey: 'aliexpress',
          merchantCode: 'aliexpress',
          merchantName: 'AliExpress',
          createdAt: DateTime(2026, 12, 15),
        ),
        slow: true,
      );
      await check(_zara, slow: false);
      await check(_other, slow: true);
    });
  }

  group('voyageur déjà choisi sur l accueil Shopping', () {
    final choice = ShoppingTripChoice.of(moussa(), abidjan);
    final gone = find.byKey(const Key('shopping-trips-gone'));

    void recheck(
      Future<({AnnouncementModel trip, DateTime deliveryDate, double? maxKg})?>
      Function()
      f,
    ) => when(
      () => shopping.recheckTrip(
        'moussa',
        merchantCodes: const ['zara'],
        arrivalCountry: 'CI',
        arrivalCity: 'Abidjan',
      ),
    ).thenAnswer((_) => f());

    void serveCity(ShoppingTripsPage page) => when(
      () => shopping.shoppingTrips(
        merchantCodes: any(named: 'merchantCodes'),
        deliveryDate: any(named: 'deliveryDate'),
        arrivalCountry: 'CI',
        arrivalCity: 'Abidjan',
        page: any(named: 'page'),
      ),
    ).thenAnswer((_) async => page);

    testWidgets('toujours disponible : la proposition s ouvre avec lui, la '
        'liste n est pas lue', (tester) async {
      recheck(
        () async => (
          trip: moussa().trip,
          deliveryDate: DateTime(2026, 12, 29),
          maxKg: 5.0,
        ),
      );
      await pump(tester, choice: choice);

      expect(chosen?.trip.id, 'moussa');
      expect(chosen?.deliveryDate, DateTime(2026, 12, 29));
      expect(chosen?.maxKg, 5);
      expect(chosen?.draft, same(_zara));
      verifyNever(
        () => shopping.shoppingTrips(
          merchantCodes: any(named: 'merchantCodes'),
          deliveryDate: any(named: 'deliveryDate'),
          arrivalCountry: any(named: 'arrivalCountry'),
          arrivalCity: any(named: 'arrivalCity'),
          page: any(named: 'page'),
        ),
      );
    });

    testWidgets('complet : dit, et les autres voyageurs vers la même ville ; '
        'celui touché le remplace', (tester) async {
      recheck(() async => null);
      serveCity(_page(trips: [fanta().trip]));
      await pump(tester, choice: choice);

      expect(
        find.text(
          "Moussa n'est plus disponible pour cette commande. Choisissez un "
          'autre voyageur, votre liste est gardée.',
        ),
        findsOneWidget,
      );
      expect(chosen, isNull);

      await tester.tap(find.byKey(const ValueKey('shopping-trip-fanta')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(chosen?.trip.id, 'fanta');
      final kept = ShoppingTripChoiceStore.value!;
      expect(kept.tripId, 'fanta');
      expect(kept.destination, abidjan);
      // Lu le 15/12 ; départ le 19/01, premier départ accepté le 24/12 : 26
      // jours de marge. C'est aussi 19/01 moins 2 jours moins les 7 de Zara.
      expect(kept.orderBefore, {'zara': DateTime(2027, 1, 10)});
    });

    testWidgets('boutique trop lente : la boutique est nommée, jamais « plus '
        'disponible »', (tester) async {
      final late = ShoppingTripChoice(
        tripId: 'moussa',
        travelerName: 'Moussa D.',
        departureDate: DateTime(2027, 1, 5),
        destination: abidjan,
        lateMerchants: const {'zara'},
      );
      recheck(() async => null);
      serveCity(_page(trips: [fanta().trip]));
      await pump(tester, choice: late);
      expect(
        find.text(
          'Zara livre trop tard pour Moussa (départ le 5 janv.). Choisissez '
          'un autre départ, votre liste est gardée.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('plus disponible'), findsNothing);
    });

    testWidgets('relecture impossible : la liste, sans rien affirmer', (
      tester,
    ) async {
      recheck(() async => throw Exception('coupure'));
      serveCity(_page(trips: [fanta().trip]));
      await pump(tester, choice: choice);
      expect(gone, findsNothing);
      expect(find.byKey(const ValueKey('shopping-trip-fanta')), findsOneWidget);
    });

    testWidgets('personne d autre : l alerte porte la ville', (tester) async {
      recheck(() async => null);
      serveCity(_page(trips: const []));
      await pump(tester, choice: choice);
      await tester.tap(find.byKey(const Key('shopping-trips-create-alert')));
      await tester.pump();
      expect(alert?.arrivalCity, 'Abidjan');
      expect(alert?.arrivalCountryCode, 'CI');
    });

    testWidgets('retour touché pendant la vérification : rien ne s ouvre', (
      tester,
    ) async {
      final answer =
          Completer<
            ({AnnouncementModel trip, DateTime deliveryDate, double? maxKg})?
          >();
      recheck(() => answer.future);
      await pump(tester, choice: choice, pushed: true);
      expect(find.text('Choisir un voyageur'), findsOneWidget);
      Navigator.of(tester.element(find.text('Choisir un voyageur'))).pop();
      await tester.pump(const Duration(milliseconds: 20));
      answer.complete((
        trip: moussa().trip,
        deliveryDate: DateTime(2026, 12, 29),
        maxKg: null,
      ));
      await tester.pump(const Duration(milliseconds: 20));
      expect(chosen, isNull);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('personne ne part vers la ville de l accueil : la liste reste '
        'sur cette ville', (tester) async {
      serveCity(_page(trips: const []));
      await pump(tester, destination: abidjan);
      await tester.tap(find.byKey(const Key('shopping-trips-create-alert')));
      await tester.pump();
      expect(alert?.arrivalCity, 'Abidjan');
    });

    testWidgets('sans choix, un voyageur touché ne change pas l accueil', (
      tester,
    ) async {
      serve(_page());
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey('shopping-trip-a')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(chosen?.trip.id, 'a');
      expect(ShoppingTripChoiceStore.value, isNull);
    });
  });
}
