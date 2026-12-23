import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/bid_supplement/supplement_request_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/matching/data/repositories/bid_supplement_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_flow.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockSupplementRepository extends Mock
    implements BidSupplementRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeInput extends Fake implements ShoppingReceptionInput {}

class _FakeBidEvent extends Fake implements BidEvent {}

final _submit = find.byKey(const Key('shopping-reception-submit'));
final _addPhoto = find.byKey(const Key('shopping-reception-add-photo'));
final _problem = find.byKey(const Key('shopping-reception-problem'));
final _less = find.byKey(const Key('shopping-reception-weight-less'));
final _more = find.byKey(const Key('shopping-reception-weight-more'));

Finder _item(String id) => find.byKey(Key('shopping-reception-item-$id'));

Finder _stepDone(int step) =>
    find.byKey(Key('shopping-reception-step-$step-done'));

/// Colis attendu chez le voyageur : 2 kg prévus, une commande Zara.
BidModel _bid({
  ShoppingState state = ShoppingState.consented,
  double weightKg = 2,
  BidSupplement? supplement,
  List<ShoppingItem> items = const [],
}) => shoppingTestBid(
  weightKg: weightKg,
  supplement: supplement,
  shopping: shoppingTestView(
    state: state,
    items: items,
    orders: [
      shoppingTestOrder(),
      shoppingTestOrder(id: 'order-2', orderNumber: 'ZR777', amount: 29.95),
    ],
  ),
);

/// Fiche rendue par le back après la réception.
BidModel _answer({
  String status = 'HANDED_OVER',
  ShoppingState state = ShoppingState.received,
  double weightKg = 2,
  bool conform = true,
  bool supplementAllowed = false,
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
}) {
  return shoppingTestBid(
    status: status,
    paymentMethod: paymentMethod,
    supplementRequestAllowed: supplementAllowed,
    shopping: shoppingTestView(
      state: state,
      orders: [shoppingTestOrder()],
      reception: ShoppingReception(
        weightKg: weightKg,
        conform: conform,
        photoUrls: const ['https://cdn.test/tracking/bid-shop-1/a.jpg'],
      ),
    ),
  );
}

void main() {
  late _MockRepository repository;
  late _MockMedia media;
  late _MockBidBloc bidBloc;
  late _MockSupplementRepository supplements;
  late _MockAnalytics analytics;
  var picked = 0;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
    registerFallbackValue(_FakeInput());
    registerFallbackValue(_FakeBidEvent());
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() async {
    repository = _MockRepository();
    media = _MockMedia();
    bidBloc = _MockBidBloc();
    supplements = _MockSupplementRepository();
    analytics = _MockAnalytics();
    picked = 0;
    DonySnackbar.clearDedup();
    whenListen<BidState>(
      bidBloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );
    when(() => media.pick(source: any(named: 'source'))).thenAnswer(
      (_) async => XFile('/tmp/reception-introuvable-${picked++}.jpg'),
    );
    when(() => repository.uploadReceptionPhoto(any(), any())).thenAnswer(
      (inv) async => 'tracking/${inv.positionalArguments[0]}/p$picked.jpg',
    );
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    await getIt.reset();
    getIt.registerFactory<ShoppingReceptionCubit>(
      () => ShoppingReceptionCubit(repository, media, analytics: analytics),
    );
    getIt.registerFactory<SupplementRequestCubit>(
      () => SupplementRequestCubit(
        supplements,
        media,
        analytics,
        quoteDebounce: Duration.zero,
      ),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Fiche (hôte) avec son BidBloc, puis l'écran de réception ouvert par
  /// [openShoppingReception], comme le pied du voyageur.
  Future<void> open(
    WidgetTester tester, {
    BidModel? bid,
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shown = bid ?? _bid();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<BidBloc>.value(
            value: bidBloc,
            child: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openShoppingReception(context, shown),
                  child: const Text('fiche'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingReceptionRoute,
          builder: (_, state) =>
              ShoppingReceptionScreen(bid: state.extra! as BidModel),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('fiche'));
    await settle(tester);
  }

  Future<void> addPhoto(
    WidgetTester tester, {
    String takePhoto = 'Prendre une photo',
  }) async {
    await tester.ensureVisible(_addPhoto);
    await tester.tap(_addPhoto);
    await settle(tester);
    // Dans la feuille : en anglais, le geste de l'écran porte le même texte.
    await tester.tap(find.widgetWithText(ListTile, takePhoto));
    await settle(tester);
  }

  Future<void> touch(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> choose(WidgetTester tester, String label) =>
      touch(tester, find.text(label));

  /// Premier appui : le poids prévu. [more] appuis de plus : + 0,5 kg chacun.
  Future<void> weigh(WidgetTester tester, {int more = 0}) async {
    for (var i = 0; i <= more; i++) {
      await touch(tester, _more);
    }
  }

  /// Les trois gestes : contenu coché, une photo, colis pesé.
  Future<void> check(WidgetTester tester, {int more = 0}) async {
    await touch(tester, _item(kShoppingReceptionContent));
    await addPhoto(tester);
    await weigh(tester, more: more);
  }

  DonyButton submitButton(WidgetTester tester) =>
      tester.widget<DonyButton>(_submit);

  group('écran', () {
    testWidgets('en-tête, trois gestes, rien de fait d\'avance, bouton '
        'inactif', (tester) async {
      await open(tester);

      expect(find.text('Réception du colis'), findsOneWidget);
      expect(find.text('Commande Zara · Awa'), findsOneWidget);
      expect(find.text('Le colis est arrivé ?'), findsOneWidget);
      expect(find.text('Cochez ce qui est dedans'), findsOneWidget);
      expect(find.text('Prenez une photo'), findsOneWidget);
      expect(find.text('Pesez le colis'), findsOneWidget);
      for (final step in const [1, 2, 3]) {
        expect(_stepDone(step), findsNothing);
      }
      expect(find.text('À saisir'), findsOneWidget);
      expect(find.text('2,0'), findsNothing);
      expect(find.text('prévu : 2,0 kg'), findsOneWidget);
      expect(submitButton(tester).label, 'Tout est bon, je le garde');
      expect(submitButton(tester).onPressed, isNull);
      expect(tester.widget<DonyButton>(_problem).label, 'Il y a un problème');
      // Le numéro de commande de l'expéditeur n'aide pas à vérifier.
      expect(find.textContaining('ZR48201937'), findsNothing);
      // Les boutons vivent dans le pied collant, hors du contenu qui défile.
      for (final button in [_submit, _problem]) {
        expect(
          find.ancestor(
            of: button,
            matching: find.byType(SingleChildScrollView),
          ),
          findsNothing,
        );
      }
    });

    testWidgets('un geste fait : son numéro devient une coche', (tester) async {
      await open(tester);
      await touch(tester, _item(kShoppingReceptionContent));
      expect(_stepDone(1), findsOneWidget);
      expect(submitButton(tester).onPressed, isNull);
      await addPhoto(tester);
      expect(_stepDone(2), findsOneWidget);
      expect(submitButton(tester).onPressed, isNull);
      await weigh(tester);
      expect(_stepDone(3), findsOneWidget);
      expect(submitButton(tester).onPressed, isNotNull);
      verify(
        () => repository.uploadReceptionPhoto(
          'bid-shop-1',
          '/tmp/reception-introuvable-0.jpg',
        ),
      ).called(1);
    });

    testWidgets('une case par article, avec sa quantité ; toutes à cocher, '
        'sous le masque du replay', (tester) async {
      await open(
        tester,
        bid: _bid(
          items: [
            shoppingTestItem(),
            shoppingTestItem(id: 'item-2', position: 1, name: 'Ballerines'),
          ],
        ),
      );
      expect(_item(kShoppingReceptionContent), findsNothing);
      expect(find.text('Robe en lin'), findsOneWidget);
      expect(find.text('Ballerines'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Ballerines'),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );

      await addPhoto(tester);
      await weigh(tester);
      await touch(tester, _item('item-1'));
      expect(_stepDone(1), findsNothing);
      expect(submitButton(tester).onPressed, isNull);
      await touch(tester, _item('item-2'));
      expect(_stepDone(1), findsOneWidget);
      expect(submitButton(tester).onPressed, isNotNull);
      // Décocher un article referme l'envoi.
      await touch(tester, _item('item-1'));
      expect(submitButton(tester).onPressed, isNull);
    });

    testWidgets('premier appui : le poids prévu ; puis pas de 0,5, jamais '
        'sous 0,5', (tester) async {
      await open(tester);
      await touch(tester, _less);
      expect(find.text('2,0'), findsOneWidget);
      await touch(tester, _more);
      expect(find.text('2,5'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await touch(tester, _less);
      }
      expect(find.text('0,5'), findsOneWidget);
      expect(tester.widget<RoundStepButton>(_less).onPressed, isNull);
    });

    testWidgets('photo retirée : bouton de nouveau inactif', (tester) async {
      await open(tester);
      await check(tester);
      expect(submitButton(tester).onPressed, isNotNull);
      await tester.tap(find.bySemanticsLabel('Supprimer cette photo'));
      await settle(tester);
      expect(submitButton(tester).onPressed, isNull);
      expect(_stepDone(2), findsNothing);
    });

    testWidgets('« Il y a un problème » : photo et motif, sans cocher ni '
        'peser ; le retour garde la saisie', (tester) async {
      await open(tester);
      await touch(tester, _item(kShoppingReceptionContent));
      await addPhoto(tester);
      await touch(tester, _problem);

      expect(find.text('Quel est le problème ?'), findsOneWidget);
      expect(find.text('Un mot pour Awa'), findsOneWidget);
      expect(find.text('Pesez le colis'), findsNothing);
      expect(submitButton(tester).label, 'Signaler le problème');
      expect(submitButton(tester).onPressed, isNull);
      await choose(tester, 'Colis abîmé');
      expect(submitButton(tester).onPressed, isNotNull);

      expect(
        tester.widget<DonyButton>(_problem).label,
        'Revenir à la vérification',
      );
      await touch(tester, _problem);
      expect(_stepDone(1), findsOneWidget);
      expect(_stepDone(2), findsOneWidget);
      expect(submitButton(tester).label, 'Tout est bon, je le garde');
      expect(submitButton(tester).onPressed, isNull);
    });

    testWidgets('double tap : un seul envoi', (tester) async {
      final gate = Completer<BidModel>();
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) => gate.future);
      await open(tester);
      await check(tester);

      await tester.tap(_submit);
      await tester.tap(_submit, warnIfMissed: false);
      await tester.pump();
      gate.complete(_answer());
      await settle(tester);

      verify(() => repository.confirmReception(any(), any())).called(1);
    });
  });

  group('après l\'envoi', () {
    Future<void> confirm(
      WidgetTester tester, {
      bool problem = false,
      int more = 0,
    }) async {
      if (problem) {
        await touch(tester, _problem);
        await addPhoto(tester);
        await choose(tester, 'Article manquant ou différent');
      } else {
        await check(tester, more: more);
      }
      await tester.tap(_submit);
      await settle(tester);
    }

    testWidgets('409 shopping-already-received : message du catalogue, '
        'écran fermé, fiche relevée', (tester) async {
      when(() => repository.confirmReception(any(), any())).thenThrow(
        const ConflictException('x', code: 'shopping-already-received'),
      );
      await open(tester);
      await confirm(tester);

      expect(find.text('Colis déjà réceptionné'), findsOneWidget);
      expect(find.byType(ShoppingReceptionScreen), findsNothing);
      final events = verify(() => bidBloc.add(captureAny())).captured;
      expect(events.single, isA<BidDetailRequested>());
      expect((events.single as BidDetailRequested).bidId, 'bid-shop-1');
    });

    testWidgets(
      'conforme : mesure avec la boutique et le poids, rien d\'autre',
      (tester) async {
        when(
          () => repository.confirmReception(any(), any()),
        ).thenAnswer((_) async => _answer());
        await open(tester);
        await confirm(tester);

        final props =
            verify(
                  () => analytics.logEvent(
                    AnalyticsEvents.shoppingReceptionConfirmed,
                    properties: captureAny(named: 'properties'),
                  ),
                ).captured.single
                as Map<String, Object>;
        expect(props, {'merchant': 'zara', 'weight': 2.0, 'conform': true});
      },
    );

    testWidgets('problème : mesure avec le motif en énumération', (
      tester,
    ) async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(conform: false));
      await open(tester);
      await confirm(tester, problem: true);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingReceptionProblem,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {
        'merchant': 'zara',
        'conform': false,
        'reason': 'missing_or_different',
      });
    });

    testWidgets('refus du back : échec mesuré avec le code', (tester) async {
      when(() => repository.confirmReception(any(), any())).thenThrow(
        const ConflictException('x', code: 'shopping-already-received'),
      );
      await open(tester);
      await confirm(tester);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingReceptionFailed,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {
        'merchant': 'zara',
        'conform': true,
        'error_code': 'shopping-already-received',
      });
    });

    testWidgets('422 : message, l\'écran reste ouvert', (tester) async {
      when(() => repository.confirmReception(any(), any())).thenThrow(
        const ValidationException(
          'x',
          code: 'shopping-problem-reason-required',
        ),
      );
      await open(tester);
      await confirm(tester, problem: true);

      expect(find.text('Motif du problème requis'), findsOneWidget);
      expect(find.byType(ShoppingReceptionScreen), findsOneWidget);
      verifyNever(() => bidBloc.add(any()));
    });

    testWidgets('conforme, même poids : « Réception confirmée », fiche '
        'remplacée, pas de supplément', (tester) async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(supplementAllowed: true));
      await open(tester);
      await confirm(tester);

      expect(find.byType(ShoppingReceptionScreen), findsNothing);
      expect(
        find.text('Réception confirmée : nous prévenons Awa.'),
        findsOneWidget,
      );
      expect(find.text('Demander un supplément'), findsNothing);
      final event =
          verify(() => bidBloc.add(captureAny())).captured.single
              as BidDetailReplaced;
      expect(event.bid.status, 'HANDED_OVER');
    });

    testWidgets('poids réel 3,0 pour 2,0 prévus : supplément proposé, '
        '« Plus tard » ferme', (tester) async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(weightKg: 3, supplementAllowed: true));
      await open(tester);
      await confirm(tester, more: 2);

      expect(find.byType(ShoppingReceptionScreen), findsNothing);
      expect(find.text('Colis reçu'), findsOneWidget);
      expect(find.text('2,0 kg'), findsOneWidget);
      expect(find.text('3,0 kg'), findsOneWidget);
      expect(
        find.text('Le colis pèse 1,0 kg de plus que prévu'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(DonyButton, 'Demander un supplément'),
        findsOneWidget,
      );
      expect(find.widgetWithText(DonyButton, 'Plus tard'), findsOneWidget);
      final input =
          verify(
                () => repository.confirmReception(any(), captureAny()),
              ).captured.single
              as ShoppingReceptionInput;
      expect(input.weightKg, 3);
      // Pesé : rien de plus qu'avant dans le corps.
      expect(input.toJson(), isNot(contains('weighed')));
      expect(
        verify(() => bidBloc.add(captureAny())).captured.single,
        isA<BidDetailReplaced>(),
      );

      await tester.tap(find.widgetWithText(DonyButton, 'Plus tard'));
      await settle(tester);
      expect(find.text('Colis reçu'), findsNothing);
      expect(find.text('Demander un supplément'), findsNothing);
    });

    testWidgets('« Demander un supplément » ouvre la feuille du supplément, '
        'motif poids choisi', (tester) async {
      when(() => supplements.options(any())).thenAnswer(
        (_) async =>
            const SupplementOptions(currency: 'EUR', minNet: 1, maxNet: 300),
      );
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(weightKg: 3, supplementAllowed: true));
      await open(tester);
      await confirm(tester, more: 2);

      await tester.tap(
        find.widgetWithText(DonyButton, 'Demander un supplément'),
      );
      await settle(tester);

      expect(find.text('Poids supérieur à la déclaration'), findsOneWidget);
      final radio = tester.widget<DonyRadioGroup<BidSupplementReason>>(
        find.byType(DonyRadioGroup<BidSupplementReason>),
      );
      expect(radio.value, BidSupplementReason.extraWeight);
    });

    testWidgets('poids en plus mais supplément fermé par le serveur : '
        'aucune proposition', (tester) async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(weightKg: 3));
      await open(tester);
      await confirm(tester, more: 2);

      expect(find.text('Demander un supplément'), findsNothing);
      expect(
        find.text('Réception confirmée : nous prévenons Awa.'),
        findsOneWidget,
      );
    });

    testWidgets('RECEIVED_DEFERRED : « Colis reçu. Il partira avec votre '
        'prochain trajet. », jamais « remis »', (tester) async {
      when(() => repository.confirmReception(any(), any())).thenAnswer(
        (_) async =>
            _answer(status: 'ACCEPTED', state: ShoppingState.receivedDeferred),
      );
      await open(tester);
      await confirm(tester);

      expect(
        find.text('Colis reçu. Il partira avec votre prochain trajet.'),
        findsOneWidget,
      );
      expect(find.textContaining('remis'), findsNothing);
      expect(find.textContaining('Remis'), findsNothing);
      expect(
        verify(() => bidBloc.add(captureAny())).captured.single,
        isA<BidDetailReplaced>(),
      );
    });

    testWidgets('PROBLEM : message de suite, fiche relevée', (tester) async {
      when(() => repository.confirmReception(any(), any())).thenAnswer(
        (_) async => _answer(
          status: 'ACCEPTED',
          state: ShoppingState.problem,
          conform: false,
        ),
      );
      await open(tester);
      await confirm(tester, problem: true);

      expect(
        find.text('Problème signalé. Awa et l\'équipe Yadony sont prévenus.'),
        findsOneWidget,
      );
      final event =
          verify(() => bidBloc.add(captureAny())).captured.single
              as BidDetailReplaced;
      expect(event.bid.shopping?.state, ShoppingState.problem);
      final input =
          verify(
                () => repository.confirmReception(any(), captureAny()),
              ).captured.single
              as ShoppingReceptionInput;
      expect(input.conform, isFalse);
      expect(input.weighed, isFalse);
      expect(input.toJson()['weighed'], isFalse);
      expect(input.problemReason, ShoppingProblemReason.missingOrDifferent);
    });
  });

  group('suite de la réception (règle)', () {
    ShoppingReceptionDone done(
      BidModel bid,
      double kg, {
      bool conform = true,
    }) => ShoppingReceptionDone(bid: bid, weightKg: kg, conform: conform);

    test('problème d\'abord, puis supplément, report, réception', () {
      expect(
        shoppingReceptionFollowUpFor(
          done(
            _answer(status: 'ACCEPTED', state: ShoppingState.problem),
            3,
            conform: false,
          ),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.problem,
      );
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(weightKg: 3, supplementAllowed: true), 3),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.supplement,
      );
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(supplementAllowed: true), 2),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.received,
      );
      expect(
        shoppingReceptionFollowUpFor(
          done(
            _answer(status: 'ACCEPTED', state: ShoppingState.receivedDeferred),
            2,
          ),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.deferred,
      );
    });

    test('espèces à la livraison : jamais de supplément, même plus lourd', () {
      expect(
        shoppingReceptionFollowUpFor(
          done(
            _answer(
              weightKg: 3,
              supplementAllowed: true,
              paymentMethod: BidPaymentMethod.cash,
            ),
            3,
          ),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.received,
      );
    });

    test('poids prévu hors pas : comparé au préremplissage arrondi', () {
      // 2,3 kg prévus, 2,5 préremplis : laisser le compteur n'est pas un
      // poids en plus.
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(weightKg: 2.5, supplementAllowed: true), 2.5),
          plannedWeightKg: 2.3,
        ),
        ShoppingReceptionFollowUp.received,
      );
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(weightKg: 3, supplementAllowed: true), 3),
          plannedWeightKg: 2.3,
        ),
        ShoppingReceptionFollowUp.supplement,
      );
    });

    test('poids prévu absent ou nul : jamais de supplément', () {
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(weightKg: 3, supplementAllowed: true), 3),
          plannedWeightKg: 0,
        ),
        ShoppingReceptionFollowUp.received,
      );
    });

    test('poids lu dans la réponse du back avant le poids saisi', () {
      expect(
        shoppingReceptionFollowUpFor(
          done(_answer(supplementAllowed: true), 3),
          plannedWeightKg: 2,
        ),
        ShoppingReceptionFollowUp.received,
      );
    });
  });

  group('garde de remise (409) : écran ouvert, saisie gardée', () {
    for (final (code, message) in const [
      (
        'handover-supplement-pending',
        'Un supplément attend la réponse de Awa. Confirmez la réception dès '
            'sa réponse.',
      ),
      (
        'handover-amendment-pending',
        'Une modification du colis attend votre réponse. Répondez-y depuis '
            'la fiche du colis, puis confirmez la réception.',
      ),
      (
        'handover-sender-noshow-pending',
        "Un signalement sur ce colis est en cours d'examen par l'équipe "
            'Yadony. Vous pourrez confirmer la réception après sa décision.',
      ),
    ]) {
      testWidgets('$code : message de l\'achat en ligne, sans « Scannez », '
          'photos, poids et choix intacts', (tester) async {
        when(
          () => repository.confirmReception(any(), any()),
        ).thenThrow(ConflictException('x', code: code));
        await open(tester);
        await check(tester, more: 1);
        await tester.tap(_submit);
        await settle(tester);

        expect(find.byType(ShoppingReceptionScreen), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.textContaining('Scannez'), findsNothing);
        expect(find.textContaining('scannez'), findsNothing);
        expect(find.bySemanticsLabel('Photo 1 du contenu'), findsOneWidget);
        expect(find.text('2,5'), findsOneWidget);
        expect(submitButton(tester).label, 'Tout est bon, je le garde');
        expect(submitButton(tester).onPressed, isNotNull);
        verifyNever(() => bidBloc.add(any()));

        // Le message flotte 6 s sur le pied.
        await tester.pump(const Duration(seconds: 7));
        await settle(tester);

        // Le problème reste signalable : le back ne garde que la remise.
        await touch(tester, _problem);
        await choose(tester, 'Colis abîmé');
        expect(submitButton(tester).label, 'Signaler le problème');
        expect(submitButton(tester).onPressed, isNotNull);
      });
    }

    testWidgets('supplément en attente : averti dès l\'ouverture, sans '
        'interdire l\'envoi', (tester) async {
      const warning =
          'Un supplément attend encore la réponse de Awa. Si la réception ne '
          'passe pas tout de suite, réessayez dès sa réponse.';
      await open(
        tester,
        bid: _bid(
          supplement: const BidSupplement(
            id: 'sup-1',
            status: BidSupplementStatus.proposed,
            grossAmount: 15,
            blocksHandover: true,
          ),
        ),
      );
      expect(find.text(warning), findsOneWidget);
      await check(tester);
      expect(submitButton(tester).onPressed, isNotNull);

      await touch(tester, _problem);
      expect(find.text(warning), findsNothing);
    });

    testWidgets('sans supplément bloquant : aucun avertissement', (
      tester,
    ) async {
      await open(tester);
      await check(tester);
      expect(find.textContaining('Un supplément attend encore'), findsNothing);
    });
  });

  group('retour et poids prévu', () {
    testWidgets('flèche de l\'en-tête sans effet pendant l\'envoi', (
      tester,
    ) async {
      final gate = Completer<BidModel>();
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) => gate.future);
      await open(tester);
      await check(tester);
      await tester.tap(_submit);
      await tester.pump();

      await tester.tap(find.byTooltip('Retour'));
      await settle(tester);
      expect(find.byType(ShoppingReceptionScreen), findsOneWidget);

      gate.complete(_answer());
      await settle(tester);
      expect(find.byType(ShoppingReceptionScreen), findsNothing);
    });

    testWidgets('flèche de l\'en-tête hors envoi : retour à la fiche', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byTooltip('Retour'));
      await settle(tester);
      expect(find.byType(ShoppingReceptionScreen), findsNothing);
      verifyNever(() => bidBloc.add(any()));
    });

    testWidgets('poids prévu absent : ni ligne « prévu » ni supplément', (
      tester,
    ) async {
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) async => _answer(weightKg: 3, supplementAllowed: true));
      await open(tester, bid: _bid(weightKg: 0));

      expect(find.text('À saisir'), findsOneWidget);
      expect(find.textContaining('prévu'), findsNothing);

      await check(tester);
      expect(find.text('0,5'), findsOneWidget);
      await tester.tap(_submit);
      await settle(tester);

      expect(find.text('Demander un supplément'), findsNothing);
      expect(
        find.text('Réception confirmée : nous prévenons Awa.'),
        findsOneWidget,
      );
    });
  });

  group('360 dp', () {
    for (final locale in const [AppL10n.fr, Locale('en')]) {
      testWidgets('${locale.languageCode} : écran, problème et proposition '
          'sans débordement ni libellé rapetissé', (tester) async {
        final l = lookupAppLocalizations(locale);
        when(() => repository.confirmReception(any(), any())).thenAnswer(
          (_) async => _answer(weightKg: 3, supplementAllowed: true),
        );
        await open(tester, locale: locale, size: const Size(360, 800));
        expect(tester.takeException(), isNull);
        expectLabelsFit(tester);

        await addPhoto(tester, takePhoto: l.requestCreateTakePhoto);
        await touch(tester, _problem);
        expect(tester.takeException(), isNull);
        expectLabelsFit(tester);

        await touch(tester, _problem);
        await touch(tester, _item(kShoppingReceptionContent));
        await weigh(tester, more: 2);
        await tester.tap(_submit);
        await settle(tester);

        expect(find.text(l.shoppingReceiveOfferTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectLabelsFit(tester);
      });
    }

    for (final locale in const [AppL10n.fr, Locale('en')]) {
      testWidgets('${locale.languageCode} : libellés du pied', (tester) async {
        final l = lookupAppLocalizations(locale);
        expect(l.shoppingReceiveCta.length, lessThanOrEqualTo(16));
        expect(
          l.shoppingReceiveSubmitProblem.split(' ').length,
          lessThanOrEqualTo(4),
        );
      });
    }
  });
}

/// Aucun libellé de `DonyButton` rapetissé par le `FittedBox` du bouton : le
/// texte, à sa taille normale, tient dans la place qu'il reçoit.
void expectLabelsFit(WidgetTester tester) {
  for (final button in tester.widgetList<DonyButton>(find.byType(DonyButton))) {
    final label = find.descendant(
      of: find.byWidget(button),
      matching: find.text(button.label),
    );
    if (label.evaluate().isEmpty) continue;
    final fitted = find.ancestor(of: label, matching: find.byType(FittedBox));
    if (fitted.evaluate().isEmpty) continue;
    expect(
      tester.getSize(label).width,
      lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
      reason: button.label,
    );
  }
}
