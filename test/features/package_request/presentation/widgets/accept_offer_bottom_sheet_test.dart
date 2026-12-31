import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/commission_calculator.dart';
import 'package:dony/core/pricing/commission_grid_store.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/negotiation_quote.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/thread_pricing.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:dony/features/package_request/data/negotiation_repository.dart';
import 'package:dony/features/package_request/presentation/widgets/accept_offer_bottom_sheet.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_gap_notice.dart';
import 'package:dony/features/payments/data/payment_gateway.dart';
import 'package:dony/features/payments/data/repositories/payment_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/commission_grid_test_doubles.dart';
import '../../../../helpers/error_reporting_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';

class _MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

class _MockLocalAuthService extends Mock implements LocalAuthService {}

class _MockBox extends Mock implements Box {}

class _MockPaymentGateway extends Mock implements PaymentGateway {}

class _MockPaymentRepository extends Mock implements PaymentRepository {}

class _MockNegotiationRepository extends Mock
    implements NegotiationRepository {}

/// [HiveService.userPrefs] normally opens a real Hive box — overridden here
/// so tests can inject a [Box] mock without touching the filesystem.
class _FakeHiveService extends HiveService {
  _FakeHiveService(this._box);
  final Box _box;

  @override
  Box get userPrefs => _box;
}

Widget _buildApp({
  required _MockNegotiationBloc bloc,
  bool isTraveler = false,
  bool isCheckout = false,
  bool hasLinkedTrip = false,
  double? grossPriceEur,
  double priceEur = 35.0,
  String? gridId,
  PaymentMethod? paymentMethod,
  TripCityGap? gap,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: BlocProvider.value(
        value: bloc,
        child: Builder(
          builder: (ctx) => ElevatedButton(
            key: const Key('open'),
            onPressed: () => AcceptOfferBottomSheet.show(
              ctx,
              bloc: bloc,
              threadId: 't-1',
              priceEur: priceEur,
              grossPriceEur: grossPriceEur,
              isTraveler: isTraveler,
              isCheckout: isCheckout,
              hasLinkedTrip: hasLinkedTrip,
              pricer: ThreadPricer(gridId: gridId),
              paymentMethod: paymentMethod,
              gap: gap,
            ),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  late _MockNegotiationBloc bloc;

  setUp(() {
    // DonyPaymentSheet.show resout ErrorReportingService via GetIt.
    registerNoopErrorReporting();

    bloc = _MockNegotiationBloc();
    when(() => bloc.state).thenReturn(const NegotiationInitial());
    when(
      () => bloc.stream,
    ).thenAnswer((_) => const Stream<NegotiationState>.empty());
  });

  tearDown(() => bloc.close());

  testWidgets('shows "Accepter l\'offre" title when not checkout', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(bloc: bloc));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('Accepter l\'offre'), findsOneWidget);
  });

  testWidgets('trajet proche : dit où le colis sera livré, au-dessus du prix', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        bloc: bloc,
        gap: const TripCityGap(
          side: TripCityGapSide.arrival,
          tripCity: 'Dakar',
          requestCity: 'Thiès',
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    final notice = find.text(
      'Ce trajet arrive à Dakar, pas à Thiès. '
      'Votre colis sera livré à Dakar.',
    );
    expect(notice, findsOneWidget);
    expect(
      tester.getTopLeft(notice).dy,
      lessThan(tester.getTopLeft(find.text('Total à régler')).dy),
    );
  });

  testWidgets('trajet aux deux villes identiques : aucun avertissement', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(bloc: bloc));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.byType(TripGapNotice), findsNothing);
  });

  testWidgets('shows "Payer en escrow" title when isCheckout', (tester) async {
    await tester.pumpWidget(_buildApp(bloc: bloc, isCheckout: true));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('Payer en toute sécurité'), findsOneWidget);
  });

  testWidgets('shows "Vous recevez" label for traveler', (tester) async {
    await tester.pumpWidget(_buildApp(bloc: bloc, isTraveler: true));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('Vous recevez'), findsOneWidget);
  });

  testWidgets('shows "Total à régler" label for sender', (tester) async {
    await tester.pumpWidget(_buildApp(bloc: bloc));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('Total à régler'), findsOneWidget);
  });

  testWidgets('affiche le détail de la commission Yadony (%) à l\'expéditeur', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(bloc: bloc, grossPriceEur: 39.20));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Frais de service'), findsOneWidget);
    expect(find.text('Prix du voyageur'), findsOneWidget);
  });

  // YADONY-FLUTTER-PROD-1J : carte et mobile money, le voyageur ne voit que
  // son net ; les frais sont payés par l'expéditeur.
  for (final method in [
    PaymentMethod.stripe,
    PaymentMethod.mobileMoney,
    null,
  ]) {
    testWidgets('voyageur, paiement $method : seulement son net', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildApp(
          bloc: bloc,
          isTraveler: true,
          grossPriceEur: 39.20,
          paymentMethod: method,
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(find.text('Vous recevez'), findsOneWidget);
      expect(find.textContaining('35,00'), findsWidgets);
      expect(find.textContaining('Frais de service'), findsNothing);
      expect(find.text('Prix payé par l\'expéditeur'), findsNothing);
      expect(find.textContaining('39,20'), findsNothing);
      expect(find.textContaining('min'), findsNothing);
    });
  }

  // Espèces : l'expéditeur remet le total, frais de service compris ; le
  // voyageur les a avancés sur son solde Yadony.
  testWidgets('voyageur, espèces : total remis, frais avancés sur le solde', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(
        bloc: bloc,
        isTraveler: true,
        grossPriceEur: 39.20,
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('L\'expéditeur vous remet'), findsOneWidget);
    expect(find.textContaining('39,20'), findsOneWidget);
    expect(
      find.text('dont frais de service, avancés sur votre solde Yadony'),
      findsOneWidget,
    );
    expect(find.textContaining('4,20'), findsOneWidget);
    expect(find.text('Pour vous'), findsOneWidget);
    expect(find.textContaining('35,00'), findsWidgets);
    expect(find.textContaining('minimum'), findsNothing);
  });

  testWidgets('confirms button label uses Payer (amount) when isCheckout', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(bloc: bloc, isCheckout: true));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    // The button text contains the amount, not just "Payer"
    expect(find.textContaining('Payer ('), findsOneWidget);
  });

  testWidgets('no error when NegotiationLoading state', (tester) async {
    when(() => bloc.state).thenReturn(const NegotiationLoading());
    when(
      () => bloc.stream,
    ).thenAnswer((_) => Stream.value(const NegotiationLoading()));
    await tester.pumpWidget(_buildApp(bloc: bloc));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pump(const Duration(milliseconds: 500));
    // Sheet rendered without error - button is present
    expect(find.byType(ElevatedButton), findsWidgets);
  });

  testWidgets('traveler sees correct info text', (tester) async {
    await tester.pumpWidget(_buildApp(bloc: bloc, isTraveler: true));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('l\'expéditeur effectuera le paiement'),
      findsOneWidget,
    );
  });

  testWidgets('sender sees escrow info text', (tester) async {
    await tester.pumpWidget(_buildApp(bloc: bloc));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.textContaining('bloqué et sécurisé'), findsOneWidget);
  });

  // ── Checkout Stripe réussi → DonySuccessScreen ─────────────────────────

  group('Acceptation offre cash (non-checkout)', () {
    late _MockLocalAuthService authService;
    late _MockBox userPrefsBox;

    setUpAll(() {
      registerFallbackValue(const NegotiationAcceptRequested(threadId: 't-1'));
    });

    setUp(() {
      authService = _MockLocalAuthService();
      userPrefsBox = _MockBox();
      when(
        () => userPrefsBox.get(
          HiveService.kBiometricEnabled,
          defaultValue: any(named: 'defaultValue'),
        ),
      ).thenReturn(true);
      when(
        () => authService.isBiometricAvailable(),
      ).thenAnswer((_) async => true);
      when(
        () => authService.authenticateWithBiometric(),
      ).thenAnswer((_) async => true);

      if (getIt.isRegistered<LocalAuthService>()) {
        getIt.unregister<LocalAuthService>();
      }
      getIt.registerFactory<LocalAuthService>(() => authService);

      if (getIt.isRegistered<HiveService>()) {
        getIt.unregister<HiveService>();
      }
      getIt.registerFactory<HiveService>(() => _FakeHiveService(userPrefsBox));
    });

    tearDown(() {
      if (getIt.isRegistered<LocalAuthService>()) {
        getIt.unregister<LocalAuthService>();
      }
      if (getIt.isRegistered<HiveService>()) {
        getIt.unregister<HiveService>();
      }
    });

    Future<void> accept(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Confirmer ('));
      // Attend l'authentification biométrique
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    testWidgets(
      'expéditeur accepte → DonySuccessScreen "Accord confirmé !", copy '
      'orienté prochaine étape (trajet puis règlement), sans mention espèces, '
      'et dispatch NegotiationAcceptRequested',
      (tester) async {
        await tester.pumpWidget(_buildApp(bloc: bloc));
        await accept(tester);

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Accord confirmé !'), findsOneWidget);
        expect(
          find.textContaining('Le voyageur va confirmer son trajet'),
          findsOneWidget,
        );
        expect(find.textContaining('espèces'), findsNothing);

        verify(
          () => bloc.add(
            any(
              that: isA<NegotiationAcceptRequested>().having(
                (e) => e.threadId,
                'threadId',
                't-1',
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'voyageur accepte sans trajet lié → copy orienté "lie un trajet", '
      'sans mention espèces',
      (tester) async {
        await tester.pumpWidget(_buildApp(bloc: bloc, isTraveler: true));
        await accept(tester);

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Accord confirmé !'), findsOneWidget);
        expect(find.textContaining('liez ou créez un trajet'), findsOneWidget);
        expect(find.textContaining('espèces'), findsNothing);
        expect(find.textContaining('vous remettez le montant'), findsNothing);
      },
    );

    testWidgets(
      'voyageur accepte avec trajet déjà lié → copy "l\'expéditeur va '
      'finaliser", sans mention espèces',
      (tester) async {
        await tester.pumpWidget(
          _buildApp(bloc: bloc, isTraveler: true, hasLinkedTrip: true),
        );
        await accept(tester);

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Accord confirmé !'), findsOneWidget);
        expect(
          find.textContaining('L\'expéditeur va finaliser'),
          findsOneWidget,
        );
        expect(find.textContaining('espèces'), findsNothing);
        expect(find.textContaining('vous remettez le montant'), findsNothing);
      },
    );

    // Sentry FLUTTER-7J : la feuille s'ouvre depuis le fil, atteint par `go`.
    // L'ancien CTA « Voir le suivi » faisait `go` vers l'adresse affichée,
    // go_router ne reconstruisait rien et l'écran de succès restait bloqué.
    testWidgets(
      'depuis /negotiations/{id} : « Voir la négociation » retire l\'écran de '
      'succès et ramène au fil',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Accueil')),
            ),
            GoRoute(
              path: '/negotiations/:id',
              builder: (ctx, state) => Scaffold(
                body: Column(
                  children: [
                    Text('Fil ${state.pathParameters['id']}'),
                    Builder(
                      builder: (ctx) => ElevatedButton(
                        key: const Key('open'),
                        onPressed: () => AcceptOfferBottomSheet.show(
                          ctx,
                          bloc: bloc,
                          threadId: 't-1',
                          priceEur: 35.0,
                          pricer: const ThreadPricer(),
                        ),
                        child: const Text('Ouvrir'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        router.go('/negotiations/t-1');
        await tester.pumpAndSettle();

        await accept(tester);
        await tester.pumpAndSettle();
        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Voir le suivi'), findsNothing);

        await tester.ensureVisible(find.text('Voir la négociation'));
        await tester.tap(find.text('Voir la négociation'));
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsNothing);
        expect(find.text('Fil t-1'), findsOneWidget);
      },
    );
  });

  group('Paiement checkout Stripe réussi', () {
    late _MockLocalAuthService authService;
    late _MockBox userPrefsBox;
    late _MockPaymentGateway paymentGateway;
    late _MockPaymentRepository paymentRepository;
    late _MockNegotiationRepository negotiationRepository;

    setUpAll(() {
      registerFallbackValue(
        const NegotiationCheckoutRequested(
          threadId: 't-1',
          paymentIntentId: 'pi_test',
        ),
      );
    });

    setUp(() {
      authService = _MockLocalAuthService();
      userPrefsBox = _MockBox();
      // Biométrie activée + réussie → requirePaymentAuth ne passe jamais par
      // l'écran PIN '/auth/local' (pas de route stub nécessaire).
      when(
        () => userPrefsBox.get(
          HiveService.kBiometricEnabled,
          defaultValue: any(named: 'defaultValue'),
        ),
      ).thenReturn(true);
      when(
        () => authService.isBiometricAvailable(),
      ).thenAnswer((_) async => true);
      when(
        () => authService.authenticateWithBiometric(),
      ).thenAnswer((_) async => true);

      paymentGateway = _MockPaymentGateway();
      // PlatformPayButton (Apple/Google Pay) plante hors iOS/Android réel —
      // on désactive le wallet et paie via PayPal (bouton Flutter classique).
      when(
        () => paymentGateway.isPlatformPaySupported(),
      ).thenAnswer((_) async => false);
      when(() => paymentGateway.confirmPayPal(any())).thenAnswer((_) async {});

      paymentRepository = _MockPaymentRepository();
      negotiationRepository = _MockNegotiationRepository();
      when(
        () => negotiationRepository.initiatePayment(
          't-1',
          promoCode: any(named: 'promoCode'),
        ),
      ).thenAnswer(
        (_) async => (
          clientSecret: 'pi_test_secret',
          paymentIntentId: 'pi_test',
          amountEur: 35.0,
          currencyCode: 'EUR',
          paymentMethodTypes: ['paypal'],
        ),
      );
      // Devis initial (sans promo) chargé silencieusement à l'ouverture de la
      // sheet côté expéditeur au checkout — reflète le taux réel résolu
      // serveur (peut différer de l'estimation locale en cas d'override).
      when(
        () => negotiationRepository.quote(
          't-1',
          promoCode: any(named: 'promoCode'),
        ),
      ).thenAnswer(
        (_) async => const NegotiationQuote(
          netEur: 35.0,
          rate: 0.05,
          commissionEur: 1.75,
          totalEur: 36.75,
          promoApplied: false,
        ),
      );

      if (getIt.isRegistered<LocalAuthService>()) {
        getIt.unregister<LocalAuthService>();
      }
      getIt.registerFactory<LocalAuthService>(() => authService);

      if (getIt.isRegistered<HiveService>()) {
        getIt.unregister<HiveService>();
      }
      getIt.registerFactory<HiveService>(() => _FakeHiveService(userPrefsBox));

      if (getIt.isRegistered<PaymentGateway>()) {
        getIt.unregister<PaymentGateway>();
      }
      getIt.registerFactory<PaymentGateway>(() => paymentGateway);

      if (getIt.isRegistered<PaymentRepository>()) {
        getIt.unregister<PaymentRepository>();
      }
      getIt.registerFactory<PaymentRepository>(() => paymentRepository);

      if (getIt.isRegistered<NegotiationRepository>()) {
        getIt.unregister<NegotiationRepository>();
      }
      getIt.registerFactory<NegotiationRepository>(() => negotiationRepository);
    });

    tearDown(() {
      if (getIt.isRegistered<LocalAuthService>()) {
        getIt.unregister<LocalAuthService>();
      }
      if (getIt.isRegistered<HiveService>()) {
        getIt.unregister<HiveService>();
      }
      if (getIt.isRegistered<PaymentGateway>()) {
        getIt.unregister<PaymentGateway>();
      }
      if (getIt.isRegistered<PaymentRepository>()) {
        getIt.unregister<PaymentRepository>();
      }
      if (getIt.isRegistered<NegotiationRepository>()) {
        getIt.unregister<NegotiationRepository>();
      }
    });

    Widget buildRoutedApp() {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (ctx, state) => Scaffold(
              body: BlocProvider.value(
                value: bloc,
                child: Builder(
                  builder: (ctx) => ElevatedButton(
                    key: const Key('open'),
                    onPressed: () => AcceptOfferBottomSheet.show(
                      ctx,
                      bloc: bloc,
                      threadId: 't-1',
                      priceEur: 35.0,
                      isCheckout: true,
                      pricer: const ThreadPricer(),
                    ),
                    child: const Text('Ouvrir'),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/negotiations/:id',
            builder: (_, state) => Scaffold(
              body: Center(
                child: Text('Fil de négociation ${state.pathParameters['id']}'),
              ),
            ),
          ),
        ],
      );
      return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
    }

    testWidgets(
      'onSuccess du paiement checkout → NegotiationCheckoutRequested + '
      'DonySuccessScreen puis CTA vers /negotiations/{threadId}',
      (tester) async {
        await tester.pumpWidget(buildRoutedApp());
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();

        // Confirmez le paiement (auth biométrique mockée en succès) → ouvre la
        // DonyPaymentSheet Stripe. `pumpAndSettle` n'est PAS utilisable ici : le
        // bouton "Payer" de la sheet extérieure passe en `isLoading: true`
        // (spinner indéterminé) et reste monté sous la DonyPaymentSheet tant
        // que celle-ci n'est pas fermée — `pumpAndSettle` ne convergerait
        // jamais. On enchaîne donc des pumps bornés pour vider les gaps async
        // (requirePaymentAuth, initiatePayment, ouverture de la sheet,
        // PaymentSheetStarted).
        await tester.tap(find.textContaining('Payer ('));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }

        // La DonyPaymentSheet est ouverte (PayPal dispo, aucune carte
        // enregistrée) → on paie via le bouton PayPal.
        expect(
          find.byKey(const Key('paymentSheetPayPalButton')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('paymentSheetPayPalButton')));
        await tester.pump(); // PaymentSheetProcessing
        await tester
            .pump(); // PaymentSheetSuccess (résolution async du gateway)
        await tester.pump(
          const Duration(milliseconds: 900),
        ); // déclenchement onSuccess
        // Laisse l'animation de fermeture de la sheet extérieure se terminer —
        // toujours pas de pumpAndSettle, même raison que ci-dessus.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }

        verify(
          () => bloc.add(
            any(
              that: isA<NegotiationCheckoutRequested>()
                  .having((e) => e.threadId, 'threadId', 't-1')
                  .having(
                    (e) => e.paymentIntentId,
                    'paymentIntentId',
                    'pi_test',
                  ),
            ),
          ),
        ).called(1);

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Offre acceptée et payée !'), findsOneWidget);

        await tester.ensureVisible(find.text('Voir le suivi'));
        await tester.tap(find.text('Voir le suivi'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Fil de négociation t-1'), findsOneWidget);
      },
    );

    testWidgets(
      'aucun champ code promo à cette étape — saisi plus tôt à la publication '
      'de la demande, jamais resaisi au paiement',
      (tester) async {
        await tester.pumpWidget(buildRoutedApp());
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();

        expect(find.text('CODE PROMO (OPTIONNEL)'), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
      },
    );

    testWidgets(
      'promo déjà appliqué côté serveur (auto, saisi à la publication) → '
      'reflété dans le breakdown et le libellé du bouton, sans action '
      'expéditeur',
      (tester) async {
        when(() => negotiationRepository.quote('t-1')).thenAnswer(
          (_) async => const NegotiationQuote(
            netEur: 35.0,
            rate: 0.05,
            commissionEur: 1.75,
            totalEur: 35.50,
            promoApplied: true,
            promoLabel: 'Code WELCOME6 : 3 % de réduction',
          ),
        );

        await tester.pumpWidget(buildRoutedApp());
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();

        expect(find.text('Promo'), findsOneWidget);
        expect(find.textContaining('Payer (35,50'), findsOneWidget);

        await tester.tap(find.textContaining('Payer ('));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }

        // Aucun promoCode transmis explicitement : le backend l'applique seul
        // depuis le thread (déjà porté depuis la demande).
        verify(() => negotiationRepository.initiatePayment('t-1')).called(1);
      },
    );
  });

  group('AcceptOfferBottomSheet — anglais', () {
    testWidgets('titre, décomposition de prix et bouton traduits', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        _buildApp(bloc: bloc, isTraveler: true, grossPriceEur: 39.20),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();

      expect(find.text('Accept the offer'), findsOneWidget);
      expect(find.text('You receive'), findsOneWidget);
      expect(find.text('Price paid by the sender'), findsNothing);
      expect(find.textContaining('Service fee'), findsNothing);
      expect(find.textContaining('Confirm'), findsOneWidget);
    });

    testWidgets('mode paiement final → titre et bouton "Pay" traduits', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(_buildApp(bloc: bloc, isCheckout: true));
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();

      expect(find.text('Pay securely'), findsOneWidget);
      expect(find.text('Total to settle'), findsOneWidget);
      expect(find.textContaining('Pay ('), findsOneWidget);
    });
  });

  // FLUTTER-R6 : le taux de commission n'est plus affiché, seul son montant.
  group('commission sans taux, montant seul', () {
    setUp(() => setDonyCommissionRate(0.125));
    tearDown(() => setDonyCommissionRate(kDonyCommissionRateDefault));

    testWidgets('fr : « Frais de service Yadony », sans pourcentage', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp(bloc: bloc, grossPriceEur: 39.20));
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();

      expect(find.text('Frais de service'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('en : « Yadony service fee », sans pourcentage', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(_buildApp(bloc: bloc, grossPriceEur: 39.20));
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();

      expect(find.text('Service fee'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    });
  });

  group('commission par paliers', () {
    late _MockNegotiationRepository negotiationRepository;

    setUp(() {
      negotiationRepository = _MockNegotiationRepository();
      if (getIt.isRegistered<NegotiationRepository>()) {
        getIt.unregister<NegotiationRepository>();
      }
      getIt.registerFactory<NegotiationRepository>(() => negotiationRepository);
    });

    tearDown(() {
      if (getIt.isRegistered<NegotiationRepository>()) {
        getIt.unregister<NegotiationRepository>();
      }
    });

    testWidgets(
      'fil scellé (devis null) : le bouton affiche grossPriceEur du serveur, '
      'aucun recalcul',
      (tester) async {
        useTestCommissionGrid();
        // 409 negotiation/thread-sealed : le dépôt rend null.
        when(
          () => negotiationRepository.quote(
            't-1',
            promoCode: any(named: 'promoCode'),
          ),
        ).thenAnswer((_) async => null);
        // Net 5 € : brut scellé servi 6,00 € (frais au minimum). Le calcul
        // local tomberait ici sur la grille en vigueur à 10 % (5,50 €) : le
        // bouton doit lire le brut du serveur, pas recalculer.
        CommissionGridStore.setConfig(
          CommissionGridConfig(
            current: CommissionGrid(
              id: 'grid-other',
              effectiveFrom: DateTime.utc(2026, 9),
              tiers: const [CommissionTier(fromEur: 0, rate: 0.10)],
              minimums: const {'EUR': 0.10},
            ),
          ),
        );
        await tester.pumpWidget(
          _buildApp(
            bloc: bloc,
            isCheckout: true,
            priceEur: 5,
            grossPriceEur: 6.00,
            gridId: 'grid-inconnue',
          ),
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();

        verify(
          () => negotiationRepository.quote(
            't-1',
            promoCode: any(named: 'promoCode'),
          ),
        ).called(1);
        expect(find.text('Payer (6,00\u00a0€)'), findsOneWidget);
        expect(find.textContaining('5,50'), findsNothing);
        expect(find.text('1,00\u00a0€'), findsOneWidget);
      },
    );

    testWidgets(
      'fil scellé (devis null), brut servi égal au minimum de la grille du '
      'fil : « (minimum) » conservé',
      (tester) async {
        useTestCommissionGrid();
        when(
          () => negotiationRepository.quote(
            't-1',
            promoCode: any(named: 'promoCode'),
          ),
        ).thenAnswer((_) async => null);
        await tester.pumpWidget(
          _buildApp(
            bloc: bloc,
            isCheckout: true,
            priceEur: 5,
            grossPriceEur: 6.00,
            gridId: kTestGridId,
          ),
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        expect(find.text('Payer (6,00\u00a0€)'), findsOneWidget);
        expect(find.text('1,00\u00a0€'), findsOneWidget);
      },
    );

    testWidgets('sous grille sans brut servi : frais 1,00 € (minimum), '
        'total 6,00 €', (tester) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        _buildApp(bloc: bloc, priceEur: 5, gridId: kTestGridId),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(find.text('1,00 €'), findsOneWidget);
      expect(find.text('Confirmer (6,00 €)'), findsOneWidget);
    });

    testWidgets('fil sans grille figée sous grille : taux unique', (
      tester,
    ) async {
      useTestCommissionGrid();
      setDonyCommissionRate(0.05);
      addTearDown(() => setDonyCommissionRate(kDonyCommissionRateDefault));
      await tester.pumpWidget(_buildApp(bloc: bloc, priceEur: 20));
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(find.text('Confirmer (21,00 €)'), findsOneWidget);
      expect(find.textContaining('(minimum)'), findsNothing);
    });

    testWidgets('devis au minimum : « (minimum) » sur les frais du devis', (
      tester,
    ) async {
      useTestCommissionGrid();
      when(
        () => negotiationRepository.quote(
          't-1',
          promoCode: any(named: 'promoCode'),
        ),
      ).thenAnswer(
        (_) async => const NegotiationQuote(
          netEur: 5,
          rate: 0.07,
          commissionEur: 1,
          totalEur: 6,
          promoApplied: false,
          minimumApplied: true,
          minimumAmount: 1,
          commissionGridId: kTestGridId,
        ),
      );
      await tester.pumpWidget(
        _buildApp(
          bloc: bloc,
          isCheckout: true,
          priceEur: 5,
          gridId: kTestGridId,
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(find.text('1,00 €'), findsOneWidget);
      expect(find.text('Payer (6,00 €)'), findsOneWidget);
    });

    testWidgets('promo sans effet (frais au minimum) : indice affiché à '
        'l\'expéditeur', (tester) async {
      useTestCommissionGrid();
      when(
        () => negotiationRepository.quote(
          't-1',
          promoCode: any(named: 'promoCode'),
        ),
      ).thenAnswer(
        (_) async => const NegotiationQuote(
          netEur: 5,
          rate: 0.07,
          commissionEur: 1,
          totalEur: 6,
          promoApplied: false,
          minimumApplied: true,
          commissionGridId: kTestGridId,
          promoIneffectiveReason: 'COMMISSION_MINIMUM',
        ),
      );
      await tester.pumpWidget(
        _buildApp(
          bloc: bloc,
          isCheckout: true,
          priceEur: 5,
          gridId: kTestGridId,
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('negotiation-promo-ineffective')),
        findsOneWidget,
      );
      expect(
        find.text('Ce code ne change rien sur ce montant'),
        findsOneWidget,
      );
    });

    testWidgets('sans promo sans effet : pas d\'indice', (tester) async {
      useTestCommissionGrid();
      await tester.pumpWidget(
        _buildApp(bloc: bloc, priceEur: 5, gridId: kTestGridId),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('negotiation-promo-ineffective')),
        findsNothing,
      );
    });
  });
}
