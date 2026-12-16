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

/// Colis attendu chez le voyageur : 2 kg prévus, une commande Zara.
BidModel _bid({
  ShoppingState state = ShoppingState.consented,
  double weightKg = 2,
  BidSupplement? supplement,
}) => shoppingTestBid(
  weightKg: weightKg,
  supplement: supplement,
  shopping: shoppingTestView(
    state: state,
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
    await tester.tap(find.text(takePhoto));
    await settle(tester);
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await settle(tester);
  }

  DonyButton submitButton(WidgetTester tester) =>
      tester.widget<DonyButton>(_submit);

  group('écran', () {
    testWidgets('en-tête, commandes, poids prérempli, bouton inactif', (
      tester,
    ) async {
      await open(tester);

      expect(find.text('Réception du colis'), findsOneWidget);
      expect(find.text('Commande Zara · Awa'), findsOneWidget);
      expect(find.text('Ouvrez le colis et vérifiez'), findsOneWidget);
      expect(find.text('Commande ZR48201937'), findsOneWidget);
      expect(find.text('Commande ZR777'), findsOneWidget);
      expect(find.text('2,0'), findsOneWidget);
      expect(find.text('prévu : 2,0 kg'), findsOneWidget);
      expect(find.text('Oui, conforme'), findsOneWidget);
      expect(find.text('Il y a un problème'), findsOneWidget);
      expect(submitButton(tester).label, 'Confirmer la réception');
      expect(submitButton(tester).onPressed, isNull);
      // Le bouton vit dans le pied collant, hors du contenu qui défile.
      expect(
        find.ancestor(
          of: _submit,
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
    });

    testWidgets('commandes cochées : information seulement', (tester) async {
      await open(tester);
      final box = find.byKey(const Key('shopping-reception-order-order-1'));
      expect(
        tester
            .widget<Checkbox>(
              find.descendant(of: box, matching: find.byType(Checkbox)),
            )
            .value,
        isFalse,
      );
      await tester.tap(box);
      await settle(tester);
      expect(
        tester
            .widget<Checkbox>(
              find.descendant(of: box, matching: find.byType(Checkbox)),
            )
            .value,
        isTrue,
      );
      expect(submitButton(tester).onPressed, isNull);
    });

    testWidgets('− et + changent le poids par pas de 0,5, jamais sous 0,5', (
      tester,
    ) async {
      await open(tester);
      final less = find.byKey(const Key('shopping-reception-weight-less'));
      final more = find.byKey(const Key('shopping-reception-weight-more'));

      await tester.ensureVisible(more);
      await tester.tap(more);
      await settle(tester);
      expect(find.text('2,5'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await tester.tap(less);
        await settle(tester);
      }
      expect(find.text('0,5'), findsOneWidget);
    });

    testWidgets('1 photo puis « Oui, conforme » : bouton actif', (
      tester,
    ) async {
      await open(tester);
      await addPhoto(tester);
      expect(submitButton(tester).onPressed, isNull);

      await choose(tester, 'Oui, conforme');

      expect(submitButton(tester).onPressed, isNotNull);
      verify(
        () => repository.uploadReceptionPhoto(
          'bid-shop-1',
          '/tmp/reception-introuvable-0.jpg',
        ),
      ).called(1);
    });

    testWidgets('photo retirée : bouton de nouveau inactif', (tester) async {
      await open(tester);
      await addPhoto(tester);
      await choose(tester, 'Oui, conforme');
      await tester.tap(find.bySemanticsLabel('Supprimer cette photo'));
      await settle(tester);
      expect(submitButton(tester).onPressed, isNull);
    });

    testWidgets('« Il y a un problème » : motif obligatoire, libellé du '
        'bouton changé', (tester) async {
      await open(tester);
      await addPhoto(tester);
      await choose(tester, 'Il y a un problème');

      expect(find.text('Quel est le problème ?'), findsOneWidget);
      expect(find.text('Un mot pour Awa'), findsOneWidget);
      expect(submitButton(tester).label, 'Signaler le problème');
      expect(submitButton(tester).onPressed, isNull);

      await choose(tester, 'Colis abîmé');
      expect(submitButton(tester).onPressed, isNotNull);
    });

    testWidgets('double tap : un seul envoi', (tester) async {
      final gate = Completer<BidModel>();
      when(
        () => repository.confirmReception(any(), any()),
      ).thenAnswer((_) => gate.future);
      await open(tester);
      await addPhoto(tester);
      await choose(tester, 'Oui, conforme');

      await tester.tap(_submit);
      await tester.tap(_submit, warnIfMissed: false);
      await tester.pump();
      gate.complete(_answer());
      await settle(tester);

      verify(() => repository.confirmReception(any(), any())).called(1);
    });
  });

  group('après l\'envoi', () {
    Future<void> confirm(WidgetTester tester, {bool problem = false}) async {
      await addPhoto(tester);
      if (problem) {
        await choose(tester, 'Il y a un problème');
        await choose(tester, 'Article manquant ou différent');
      } else {
        await choose(tester, 'Oui, conforme');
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
        'weight': 2.0,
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
      final more = find.byKey(const Key('shopping-reception-weight-more'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.tap(more);
      await settle(tester);
      await confirm(tester);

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
      final more = find.byKey(const Key('shopping-reception-weight-more'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.tap(more);
      await settle(tester);
      await confirm(tester);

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
      final more = find.byKey(const Key('shopping-reception-weight-more'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.tap(more);
      await settle(tester);
      await confirm(tester);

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
        await addPhoto(tester);
        final more = find.byKey(const Key('shopping-reception-weight-more'));
        await tester.ensureVisible(more);
        await tester.tap(more);
        await settle(tester);
        await choose(tester, 'Oui, conforme');
        await tester.tap(_submit);
        await settle(tester);

        expect(find.byType(ShoppingReceptionScreen), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.textContaining('Scannez'), findsNothing);
        expect(find.textContaining('scannez'), findsNothing);
        expect(find.bySemanticsLabel('Photo 1 du contenu'), findsOneWidget);
        expect(find.text('2,5'), findsOneWidget);
        expect(submitButton(tester).label, 'Confirmer la réception');
        expect(submitButton(tester).onPressed, isNotNull);
        verifyNever(() => bidBloc.add(any()));

        // Le problème reste signalable : le back ne garde que la remise.
        await choose(tester, 'Il y a un problème');
        await choose(tester, 'Colis abîmé');
        expect(submitButton(tester).label, 'Signaler le problème');
        expect(submitButton(tester).onPressed, isNotNull);
      });
    }

    testWidgets('supplément en attente : avertissement en mode conforme, '
        'sans interdire l\'envoi', (tester) async {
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
      await addPhoto(tester);
      expect(find.text(warning), findsNothing);

      await choose(tester, 'Oui, conforme');
      expect(find.text(warning), findsOneWidget);
      expect(submitButton(tester).onPressed, isNotNull);

      await choose(tester, 'Il y a un problème');
      expect(find.text(warning), findsNothing);
    });

    testWidgets('sans supplément bloquant : aucun avertissement', (
      tester,
    ) async {
      await open(tester);
      await addPhoto(tester);
      await choose(tester, 'Oui, conforme');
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
      await addPhoto(tester);
      await choose(tester, 'Oui, conforme');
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

      expect(find.text('0,5'), findsOneWidget);
      expect(find.textContaining('prévu'), findsNothing);

      await addPhoto(tester);
      await choose(tester, 'Oui, conforme');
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
        await choose(tester, l.shoppingReceiveConformNo);
        expect(tester.takeException(), isNull);
        expectLabelsFit(tester);

        await choose(tester, l.shoppingReceiveConformYes);
        final more = find.byKey(const Key('shopping-reception-weight-more'));
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.tap(more);
        await settle(tester);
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
        expect(l.shoppingReceiveSubmit.split(' ').length, lessThanOrEqualTo(4));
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
