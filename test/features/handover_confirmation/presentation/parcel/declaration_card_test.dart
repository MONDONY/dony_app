import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/declaration_card.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/bid_fakes.dart';
import '../../helpers/gate_harness.dart';
import '../../helpers/pending_fakes.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockResolver extends Mock implements RatingEntryResolver {}

void main() {
  late MockHandoverDeclarationRepository repository;
  late MockPendingConfirmationBloc pending;
  late _MockBidBloc bidBloc;

  setUpAll(() async {
    await loadAppFonts();
    setUpPendingFakes();
    registerFallbackValue(BidDetailRequested('b'));
    registerFallbackValue(const PendingDeliveryDecidedNoted('b'));
  });

  setUp(() async {
    DonySnackbar.clearDedup();
    repository = MockHandoverDeclarationRepository();
    final analytics = MockAnalyticsService();
    stubAnalytics(analytics);
    pending = mockPendingBloc(
      const PendingConfirmationState(
        availability: PendingAvailability.available,
      ),
    );
    bidBloc = _MockBidBloc();
    when(() => bidBloc.state).thenReturn(BidInitial());
    when(
      () => repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
    ).thenAnswer((_) async => kDeclarationOk);
    await getIt.reset();
    getIt
      ..registerSingleton<PendingConfirmationBloc>(pending)
      ..registerFactory<ParcelDeclarationCubit>(
        () => ParcelDeclarationCubit(
          repository,
          MockDonyMediaService(),
          pending,
          analytics,
        ),
      );
  });

  tearDown(() async => getIt.reset());

  Future<void> pump(
    WidgetTester tester, {
    BidModel? bid,
    Locale locale = AppL10n.fr,
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<BidBloc>.value(
          value: bidBloc,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: DeclarationCard(bid: bid ?? fakeBid(), isSender: true),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('carte masquée si le service est indisponible', (tester) async {
    when(() => pending.state).thenReturn(
      const PendingConfirmationState(
        availability: PendingAvailability.unavailable,
      ),
    );
    await pump(tester);
    expect(find.byType(DonyButton), findsNothing);
    expect(DeclarationCard.shows(fakeBid(), isSender: true), isFalse);
  });

  testWidgets('dialogue_annule_rien_n_est_envoye', (tester) async {
    await pump(tester);
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(DeclarationCard.shows(fakeBid(), isSender: true), isTrue);
    await tester.tap(find.text(l.parcelDeclarationHandoverButton));
    await tester.pumpAndSettle();
    expect(
      find.text(l.parcelDeclarationHandoverConfirmTitle('Moussa')),
      findsOneWidget,
    );
    await tester.tap(find.text(l.commonCancel));
    await tester.pumpAndSettle();
    verifyNever(() => repository.declare(any(), any()));
  });

  testWidgets('succes_recharge_la_fiche_et_affiche_le_snackbar', (
    tester,
  ) async {
    await pump(tester);
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.parcelDeclarationHandoverButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.pendingAskHandoverYes));
    await tester.pumpAndSettle();
    verify(() => repository.declare('b1', DeclareAction.handedOver)).called(1);
    final event =
        verify(() => bidBloc.add(captureAny())).captured.single
            as BidDetailRequested;
    expect(event.bidId, 'b1');
    expect(find.text(l.parcelDeclarationSent('Moussa')), findsOneWidget);
  });

  testWidgets('404 feature-disabled : « Fonction indisponible », pas '
      '« Introuvable »', (tester) async {
    when(
      () => repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
    ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
    await pump(tester);
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.parcelDeclarationHandoverButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.pendingAskHandoverYes));
    await tester.pumpAndSettle();
    expect(l.errorFeatureDisabledTitle, 'Fonction indisponible');
    expect(find.text(l.errorFeatureDisabledMessage), findsOneWidget);
    expect(find.text(l.errorNotFoundMessage), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pump(tester, locale: locale);
      expectLabelsFit(tester);
    });
  }

  testWidgets('recu_demande_confirmation_puis_envoie', (tester) async {
    await pump(
      tester,
      bid: fakeBid(
        status: 'ARRIVED',
        departureAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.parcelDeclarationReceivedTitle), findsOneWidget);
    await tester.tap(find.text(l.pendingReceived));
    await tester.pumpAndSettle();
    expect(find.text(l.parcelDeclarationReceivedConfirmTitle), findsOneWidget);
    expect(
      find.text(l.parcelDeclarationReceivedConfirmBody('Moussa')),
      findsOneWidget,
    );
    await tester.tap(find.text(l.parcelDeclarationReceivedConfirm));
    await tester.pumpAndSettle();
    verify(() => repository.declare('b1', DeclareAction.received)).called(1);
    expect(find.text(l.parcelDeclarationReceivedDone), findsOneWidget);
  });

  group('« Reçu » puis la file des avis', () {
    Future<List<String>> pumpRouted(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pushed = <String>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => BlocProvider<BidBloc>.value(
              value: bidBloc,
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DeclarationCard(
                    bid: fakeBid(
                      status: 'ARRIVED',
                      departureAt: DateTime.now().subtract(
                        const Duration(days: 1),
                      ),
                    ),
                    isSender: true,
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/ratings/pending',
            builder: (_, state) {
              pushed.add(state.uri.toString());
              return const Scaffold(body: Text('file-test'));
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
      await tester.pump();
      return pushed;
    }

    Future<void> answerReceived(WidgetTester tester) async {
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.pendingReceived));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.parcelDeclarationReceivedConfirm));
      await tester.pumpAndSettle();
    }

    testWidgets('file servie : la file s\'ouvre sur ce colis', (tester) async {
      final resolver = _MockResolver();
      when(resolver.queueAvailable).thenAnswer((_) async => true);
      getIt.registerSingleton<RatingEntryResolver>(resolver);
      final pushed = await pumpRouted(tester);

      await answerReceived(tester);

      expect(pushed, ['/ratings/pending?focus=b1&source=received']);
    });

    testWidgets('back sans file : rien ne s\'ouvre', (tester) async {
      final resolver = _MockResolver();
      when(resolver.queueAvailable).thenAnswer((_) async => false);
      getIt.registerSingleton<RatingEntryResolver>(resolver);
      final pushed = await pumpRouted(tester);

      await answerReceived(tester);

      expect(pushed, isEmpty);
    });

    testWidgets('échec de la déclaration : rien ne s\'ouvre', (tester) async {
      final resolver = _MockResolver();
      when(resolver.queueAvailable).thenAnswer((_) async => true);
      getIt.registerSingleton<RatingEntryResolver>(resolver);
      when(
        () =>
            repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
      ).thenThrow(const NetworkException('hors ligne'));
      final pushed = await pumpRouted(tester);

      await answerReceived(tester);

      expect(pushed, isEmpty);
      verifyNever(resolver.queueAvailable);
    });
  });

  // D-4 : en espèces, le voyageur est payé en main propre. « Reçu » valide la
  // livraison sans parler de versement.
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('recu_en_especes_sans_versement (${locale.languageCode})', (
      tester,
    ) async {
      await pump(
        tester,
        locale: locale,
        bid: fakeBid(
          status: 'ARRIVED',
          paymentMethod: BidPaymentMethod.cash,
          departureAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      );
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.parcelDeclarationReceivedBodyCash), findsOneWidget);
      expect(
        find.text(l.parcelDeclarationReceivedBody('Moussa')),
        findsNothing,
      );
      expectLabelsFit(tester);
      await tester.tap(find.text(l.pendingReceived));
      await tester.pumpAndSettle();
      expect(
        find.text(l.parcelDeclarationReceivedConfirmBodyCash),
        findsOneWidget,
      );
      expect(
        find.text(l.parcelDeclarationReceivedConfirmBody('Moussa')),
        findsNothing,
      );
      for (final text in [
        l.parcelDeclarationReceivedBodyCash,
        l.parcelDeclarationReceivedConfirmBodyCash,
      ]) {
        expect(
          text,
          isNot(matches(RegExp('paiement|versé|paid', caseSensitive: false))),
        );
      }
    });
  }

  testWidgets('voyageur : « J ai livré » ouvre la feuille', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: AppL10n.fr,
        home: BlocProvider<BidBloc>.value(
          value: bidBloc,
          child: Scaffold(
            body: DeclarationCard(
              bid: fakeBid(
                status: 'IN_TRANSIT',
                departureAt: DateTime.now().subtract(const Duration(days: 1)),
              ),
              isSender: false,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.parcelDeclarationDeliveredButton));
    await tester.pumpAndSettle();
    expect(find.text(l.pendingAskDeliveryYes), findsOneWidget);
    await tester.tap(find.text(l.pendingAskDeliveryYes));
    await tester.pumpAndSettle();
    verify(() => repository.declare('b1', DeclareAction.delivered)).called(1);
    // Feuille fermée, message pour l'expéditeur.
    expect(find.text(l.pendingAskDeliveryYes), findsNothing);
    expect(find.text(l.parcelDeclarationSent('Awa')), findsOneWidget);
  });

  // yadony-back #811 : l'équipe a déjà tranché un litige sur la livraison.
  group('livraison déjà tranchée', () {
    final departed = DateTime.now().subtract(const Duration(days: 1));

    BidModel traveled({List<BidDeclaration> declarations = const []}) =>
        fakeBid(
          status: 'ARRIVED',
          departureAt: departed,
          declarations: declarations,
        );

    const superseded = BidDeclaration(
      id: 'x1',
      stage: 'DELIVERY',
      status: 'SUPERSEDED',
      declaredBy: 'TRAVELER',
    );

    /// Fiche du voyageur montée sous un vrai routeur, avec la page du support.
    Future<void> pumpTraveler(
      WidgetTester tester,
      BidModel bid, {
      Locale locale = AppL10n.fr,
    }) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => BlocProvider<BidBloc>.value(
              value: bidBloc,
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DeclarationCard(bid: bid, isSender: false),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/support',
            builder: (_, _) => const Scaffold(body: Text('page-support')),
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
        ),
      );
      await tester.pump();
    }

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('fiche : bandeau au lieu de « J ai livré », libellés sur '
          'une ligne à 360 dp (${locale.languageCode})', (tester) async {
        final bid = traveled(declarations: const [superseded]);
        await pumpTraveler(tester, bid, locale: locale);
        final l = lookupAppLocalizations(locale);
        expect(DeclarationCard.shows(bid, isSender: false), isTrue);
        expect(find.text(l.parcelDeclarationDeliveryDecided), findsOneWidget);
        expect(find.text(l.parcelDeclarationDeliveredButton), findsNothing);
        expect(find.byType(DonyButton), findsNothing);
        expect(find.text(l.supportContactCta), findsOneWidget);
        expectLabelsFit(tester);
      });
    }

    testWidgets('le lien du bandeau ouvre le support', (tester) async {
      await pumpTraveler(tester, traveled(declarations: const [superseded]));
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.supportContactCta));
      await tester.pumpAndSettle();
      expect(find.text('page-support'), findsOneWidget);
    });

    testWidgets('refus déjà reçu dans la session : bandeau', (tester) async {
      when(() => pending.state).thenReturn(
        const PendingConfirmationState(
          availability: PendingAvailability.available,
          deliveryDecidedBidIds: {'b1'},
        ),
      );
      final bid = traveled();
      expect(DeclarationCard.shows(bid, isSender: false), isTrue);
      await pumpTraveler(tester, bid);
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.parcelDeclarationDeliveryDecided), findsOneWidget);
      expect(find.text(l.parcelDeclarationDeliveredButton), findsNothing);
    });

    testWidgets('expéditeur : « Reçu » reste proposé', (tester) async {
      await pump(tester, bid: traveled(declarations: const [superseded]));
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.parcelDeclarationReceivedTitle), findsOneWidget);
      expect(find.text(l.parcelDeclarationDeliveryDecided), findsNothing);
    });

    testWidgets('« Oui, je l ai livré » refusé en 409 : feuille fermée, '
        'message avec le support, puis bandeau', (tester) async {
      final states = StreamController<PendingConfirmationState>();
      addTearDown(states.close);
      const available = PendingConfirmationState(
        availability: PendingAvailability.available,
      );
      whenListen(pending, states.stream, initialState: available);
      when(
        () =>
            repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
      ).thenThrow(
        const ConflictException('x', code: 'delivery-dispute-decided'),
      );
      await pumpTraveler(tester, traveled());
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.parcelDeclarationDeliveredButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.pendingAskDeliveryYes));
      await tester.pump();
      await tester.pump();

      // Le refus est retenu pour la session.
      final noted = verify(
        () => pending.add(captureAny()),
      ).captured.whereType<PendingDeliveryDecidedNoted>().single;
      expect(noted.bidId, 'b1');
      await tester.pumpAndSettle();
      // Feuille fermée, message du catalogue avec « Contacter le support ».
      expect(find.text(l.pendingAskDeliveryYes), findsNothing);
      expect(find.text(l.errorDeliveryDisputeDecidedMessage), findsOneWidget);
      expect(find.text(l.supportContactCta), findsOneWidget);

      // Le bloc a retenu le colis : la carte devient le bandeau.
      states.add(
        const PendingConfirmationState(
          availability: PendingAvailability.available,
          deliveryDecidedBidIds: {'b1'},
        ),
      );
      // Flux du bloc factice : un passage pour l'événement, un pour l'image.
      await tester.pump();
      await tester.pump();
      expect(find.text(l.parcelDeclarationDeliveryDecided), findsOneWidget);
      expect(find.text(l.parcelDeclarationDeliveredButton), findsNothing);

      // L'action du message mène au support.
      await tester.tap(
        find.widgetWithText(SnackBarAction, l.supportContactCta),
      );
      await tester.pumpAndSettle();
      expect(find.text('page-support'), findsOneWidget);
    });
  });

  group('état de la déclaration', () {
    final departed = DateTime.now().subtract(const Duration(days: 1));

    setUp(() {
      when(
        () =>
            repository.respond(any(), any(), photoKey: any(named: 'photoKey')),
      ).thenAnswer((_) async => kDeclarationOk);
    });

    testWidgets('attente_voyageur_sans_bouton', (tester) async {
      await pump(
        tester,
        bid: fakeBid(
          declarations: const [
            BidDeclaration(
              id: 'x1',
              stage: 'HANDOVER',
              status: 'PENDING',
              declaredBy: 'SENDER',
            ),
          ],
        ),
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(
        find.text(l.parcelDeclarationWaitingTraveler('Moussa')),
        findsOneWidget,
      );
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('attente_expediteur_affiche_la_validation_automatique', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: AppL10n.fr,
          home: BlocProvider<BidBloc>.value(
            value: bidBloc,
            child: Scaffold(
              body: DeclarationCard(
                bid: fakeBid(
                  status: 'ARRIVED',
                  departureAt: departed,
                  declarations: [
                    BidDeclaration(
                      id: 'x1',
                      stage: 'DELIVERY',
                      status: 'PENDING',
                      declaredBy: 'TRAVELER',
                      autoConfirmAt: DateTime.utc(2026, 11, 30, 16, 40),
                    ),
                  ],
                ),
                isSender: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.textContaining(
          'Livraison déclarée : Awa doit confirmer. Validation automatique le 30 nov.',
        ),
        findsOneWidget,
      );
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('correction_envoie_correct_to_received_puis_recharge', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: AppL10n.fr,
          home: BlocProvider<BidBloc>.value(
            value: bidBloc,
            child: Scaffold(
              body: DeclarationCard(
                bid: fakeBid(
                  declarations: const [
                    BidDeclaration(
                      id: 'x1',
                      stage: 'HANDOVER',
                      status: 'DENIED',
                      declaredBy: 'SENDER',
                    ),
                  ],
                ),
                isSender: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.parcelDeclarationCorrectTitle), findsOneWidget);
      await tester.tap(find.text(l.parcelDeclarationCorrectButton));
      await tester.pumpAndSettle();
      verify(
        () => repository.respond('x1', RespondAction.correctToReceived),
      ).called(1);
      verify(() => bidBloc.add(any(that: isA<BidDetailRequested>()))).called(1);
      expect(find.text(l.parcelDeclarationCorrected), findsOneWidget);
    });

    testWidgets('retrait_envoie_withdraw', (tester) async {
      await pump(
        tester,
        bid: fakeBid(
          declarations: const [
            BidDeclaration(
              id: 'x1',
              stage: 'HANDOVER',
              status: 'DENIED',
              declaredBy: 'SENDER',
            ),
          ],
        ),
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.pendingDeniedNoticeMistake));
      await tester.pumpAndSettle();
      verify(() => repository.respond('x1', RespondAction.withdraw)).called(1);
      expect(find.text(l.parcelDeclarationWithdrawn), findsOneWidget);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('cartes d état sur une ligne à 360 dp '
          '(${locale.languageCode})', (tester) async {
        for (final status in ['DENIED']) {
          await pump(
            tester,
            locale: locale,
            bid: fakeBid(
              declarations: [
                BidDeclaration(
                  id: 'x1',
                  stage: 'HANDOVER',
                  status: status,
                  declaredBy: 'SENDER',
                ),
              ],
            ),
          );
          expectLabelsFit(tester);
        }
      });
    }
  });
}
