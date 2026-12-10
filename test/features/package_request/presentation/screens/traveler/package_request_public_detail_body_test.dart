import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/price_estimation_repository.dart';
import 'package:dony/features/package_request/presentation/screens/traveler/package_request_public_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

class _MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockPriceEstimationRepository extends Mock
    implements PriceEstimationRepository {}

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

PackageRequest _req({
  List<String> photoUrls = const [],
  PackageRequestStatus status = PackageRequestStatus.open,
  bool negotiable = true,
  String? viewerThreadId,
  DateTime? desiredDate,
  double? targetPriceEur = 35,
  double? grossPriceEur,
  List<String> categories = const ['Vêtements'],
  bool flexibleDate = false,
  String departureCity = 'Paris',
  String arrivalCity = 'Dakar',
  Set<PaymentMethod> acceptedPaymentMethods = const {},
  double? parcelValue,
  String? parcelValueCurrency,
  bool highValueParcel = false,
}) => PackageRequest(
  id: 'pr-1',
  senderId: 'sender-1',
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  desiredDate: flexibleDate ? null : desiredDate ?? DateTime(2026, 8),
  dateToleranceDays: flexibleDate ? 0 : 3,
  weightKg: 5,
  parcelSize: ParcelSize.medium,
  transportMode: TransportMode.plane,
  categories: categories,
  status: status,
  createdAt: DateTime(2026, 6),
  negotiable: negotiable,
  targetPriceEur: targetPriceEur,
  grossPriceEur: grossPriceEur,
  photoUrls: photoUrls,
  viewerThreadId: viewerThreadId,
  acceptedPaymentMethods: acceptedPaymentMethods,
  parcelValue: parcelValue,
  parcelValueCurrency: parcelValueCurrency,
  highValueParcel: highValueParcel,
);

void main() {
  Widget wrap(PackageRequest r) => MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: PackageRequestPublicDetailBody(request: r)),
  );

  Widget wrapLogged(PackageRequest r, {String uid = 'traveler-1'}) =>
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PackageRequestPublicDetailBody(request: r, currentUserId: uid),
        ),
      );

  testWidgets('request_detail_shows_value_row', (tester) async {
    await tester.pumpWidget(
      wrap(_req(parcelValue: 300000, parcelValueCurrency: 'XOF')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Valeur estimée'), findsOneWidget);
    expect(find.text(formatPriceIn(300000, 'XOF')), findsOneWidget);
  });

  testWidgets('request_detail hides value row when null', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    expect(find.text('Valeur estimée'), findsNothing);
  });

  testWidgets('identité colis-first + chip statut Ouverte + CTA', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    // Plus de badge « Demande d'envoi » dans la carte : c'est le titre de
    // l'écran (nouveau style, lot 2c).
    expect(find.text('Demande d\'envoi'), findsNothing);
    expect(find.text('Ouverte'), findsOneWidget);
    expect(find.text('Vêtements'), findsOneWidget);
    expect(find.text('5 kg'), findsOneWidget);
    expect(find.text('Proposer mon trajet'), findsOneWidget);
  });

  testWidgets('la pastille de statut ouvre la carte, en haut à gauche', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byKey(const Key('request-hero-card')));
    final chip = tester.getRect(find.text('Ouverte'));
    final corridor = tester.getRect(
      find.byKey(const Key('request-public-corridor')),
    );
    // À la place de l'ancien badge « Demande d'envoi » : contre le bord
    // gauche (marge interne de 16), dans la moitié gauche, au-dessus du
    // corridor.
    expect(chip.left - card.left, lessThan(40));
    expect(chip.right, lessThan(card.center.dx));
    expect(chip.bottom, lessThanOrEqualTo(corridor.top));
  });

  testWidgets('urgent : pastille d\'état à gauche, badge urgent à droite', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(_req(desiredDate: DateTime.now().add(const Duration(days: 1)))),
    );
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byKey(const Key('request-hero-card')));
    final chip = tester.getRect(find.text('Ouverte'));
    final urgent = tester.getRect(find.text('🔥 Urgent'));
    expect(chip.left - card.left, lessThan(40));
    expect(card.right - urgent.right, lessThan(40));
    expect(urgent.left, greaterThan(card.center.dx));
    // Sur la même ligne.
    expect((urgent.center.dy - chip.center.dy).abs(), lessThan(8));
  });

  testWidgets('le budget est affiché une seule fois, dans la carte héros', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req(targetPriceEur: 40)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-hero-price')), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('request-hero-card')),
        matching: find.byKey(const Key('request-hero-price')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('prix ferme à 320 dp avec texte ×2 : aucun débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: PackageRequestPublicDetailBody(
              request: _req(negotiable: false, desiredDate: DateTime.now()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('demande sans date : « Date flexible », jamais urgente', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req(flexibleDate: true)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Date flexible'), findsOneWidget);
    expect(find.textContaining('null'), findsNothing);
    expect(find.textContaining('Urgent'), findsNothing);
  });

  testWidgets('corridor : villes et sous-titres Départ / Arrivée, date dans la '
      'carte héros', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    final corridor = find.byKey(const Key('request-public-corridor'));
    expect(corridor, findsOneWidget);
    expect(
      find.descendant(of: corridor, matching: find.text('Paris')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: corridor, matching: find.text('Dakar')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: corridor,
        matching: find.textContaining('Départ', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: corridor,
        matching: find.textContaining('Arrivée', findRichText: true),
      ),
      findsOneWidget,
    );
    // Le corridor vit dans la carte héros, qui porte aussi la date.
    final hero = find.byKey(const Key('request-hero-card'));
    expect(find.descendant(of: hero, matching: corridor), findsOneWidget);
    expect(
      find.descendant(
        of: hero,
        matching: find.textContaining('2026', findRichText: true),
      ),
      findsOneWidget,
    );
  });

  testWidgets('carte Poids / Taille : poids, taille et libellé', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    final facts = find.byKey(const Key('request-facts-card'));
    expect(
      find.descendant(of: facts, matching: find.text('5 kg')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: facts, matching: find.text('M')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: facts, matching: find.text('Carton')),
      findsOneWidget,
    );
  });

  testWidgets('aucune photo → bandeau d\'illustration', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    expect(find.text('Pas de photo pour ce colis'), findsOneWidget);
  });

  testWidgets('avec photos → pas de bandeau d\'illustration', (tester) async {
    await tester.pumpWidget(wrap(_req(photoUrls: const ['u1', 'u2'])));
    await tester.pumpAndSettle();
    expect(find.text('Pas de photo pour ce colis'), findsNothing);
  });

  testWidgets('signalement : bouton absent sans callback', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-public-report-button')), findsNothing);
  });

  testWidgets('signalement : bouton en bas de fiche → callback', (
    tester,
  ) async {
    var reported = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PackageRequestPublicDetailBody(
            request: _req(),
            onReport: () => reported++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('request-public-report-button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(reported, 1);
  });

  testWidgets('photos → carousel avec compteur', (tester) async {
    await tester.pumpWidget(wrap(_req(photoUrls: const ['u1', 'u2'])));
    await tester.pumpAndSettle();
    expect(find.text('📷 1 / 2'), findsOneWidget);
  });

  testWidgets('aucune photo → pas de compteur carousel', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();
    expect(find.textContaining('📷'), findsNothing);
  });

  group('photos : tap → galerie plein écran', () {
    const urls = ['https://host.invalid/1.jpg', 'https://host.invalid/2.jpg'];

    testWidgets('toucher la photo ouvre la galerie sur la photo affichée', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(_req(photoUrls: urls)));
      await tester.pumpAndSettle();
      expect(find.byType(DonyPhotoDismiss), findsNothing);

      await tester.tap(find.byKey(const Key('request-photo-0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DonyPhotoDismiss), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
    });

    testWidgets('après avoir balayé le carrousel, la galerie s\'ouvre sur la '
        'photo touchée', (tester) async {
      await tester.pumpWidget(wrap(_req(photoUrls: urls)));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const Key('request-photo-0')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-photo-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('2 / 2'), findsOneWidget);
    });

    testWidgets('l\'ouverture est mesurée (nombre de photos et rang)', (
      tester,
    ) async {
      final analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerLazySingleton<AnalyticsService>(() => analytics);
      addTearDown(() => getIt.unregister<AnalyticsService>());

      await tester.pumpWidget(wrap(_req(photoUrls: urls)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-photo-0')));
      await tester.pump();

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.packageRequestPhotosViewed,
          properties: {'photo_count': 2, 'index': 0},
        ),
      ).called(1);
    });

    testWidgets('la photo se présente comme un bouton accessible', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wrap(_req(photoUrls: urls)));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('Voir la photo en plein écran'),
        findsWidgets,
      );
      semantics.dispose();
    });

    testWidgets('anglais : libellé d\'accessibilité traduit', (tester) async {
      useEnglish();
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wrap(_req(photoUrls: urls)));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('View photo full screen'), findsWidgets);
      semantics.dispose();
    });
  });

  testWidgets('statut reflété par le chip', (tester) async {
    await tester.pumpWidget(
      wrap(_req(status: PackageRequestStatus.negotiating)),
    );
    await tester.pumpAndSettle();
    expect(find.text('En négociation'), findsOneWidget);
  });

  testWidgets('offre en cours (négociable) → bouton « Voir ma négociation »', (
    tester,
  ) async {
    await tester.pumpWidget(wrapLogged(_req(viewerThreadId: 'thread-1')));
    await tester.pumpAndSettle();
    expect(find.text('Voir ma négociation'), findsOneWidget);
    expect(find.text('Proposer mon trajet'), findsNothing);
  });

  testWidgets('offre en cours (prix ferme) → bouton « Voir ma proposition »', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapLogged(_req(viewerThreadId: 'thread-1', negotiable: false)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Voir ma proposition'), findsOneWidget);
    expect(find.text('Proposer mon trajet'), findsNothing);
    expect(find.text('Voir ma négociation'), findsNothing);
  });

  testWidgets('tap → navigue vers /negotiations/:id', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: PackageRequestPublicDetailBody(
              request: _req(viewerThreadId: 't-9'),
              currentUserId: 'traveler-1',
            ),
          ),
        ),
        GoRoute(
          path: '/negotiations/:id',
          builder: (ctx, st) =>
              Scaffold(body: Text('NEGO ${st.pathParameters['id']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir ma négociation'));
    await tester.pumpAndSettle();
    expect(find.text('NEGO t-9'), findsOneWidget);
  });

  // Le thread peut être annulé depuis l'écran de négociation : au retour, le
  // détail doit se recharger pour que le CTA redevienne « Proposer mon trajet ».
  testWidgets('retour de /negotiations/:id → onChanged rappelé', (
    tester,
  ) async {
    var changed = 0;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: PackageRequestPublicDetailBody(
              request: _req(viewerThreadId: 't-9'),
              currentUserId: 'traveler-1',
              onChanged: () => changed++,
            ),
          ),
        ),
        GoRoute(
          path: '/negotiations/:id',
          builder: (ctx, st) => Scaffold(
            body: TextButton(
              onPressed: () => ctx.pop(),
              child: const Text('RETOUR'),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir ma négociation'));
    await tester.pumpAndSettle();
    expect(changed, 0);

    await tester.tap(find.text('RETOUR'));
    await tester.pumpAndSettle();
    expect(changed, 1);
  });

  // ── Sheet d'offre : rechargement à la fermeture ───────────────────────────
  //
  // Bug terrain (2026-09-18) : après « Offre envoyée », la sheet se ferme et
  // la négo est poussée par-dessus le détail, qui garde son ancien
  // `viewerThreadId == null`. Au retour, « Proposer mon trajet » réapparaissait
  // au lieu de « Voir ma négociation ». Le détail doit se recharger dès que la
  // sheet se ferme, quelle qu'en soit la raison.
  group('sheet d\'offre', () {
    late _MockNegotiationBloc negoBloc;
    late _MockPriceEstimationRepository priceRepo;
    late _MockAnnouncementRepository announcementRepo;

    setUpAll(() async {
      await initializeDateFormatting('fr');
    });

    setUp(() {
      negoBloc = _MockNegotiationBloc();
      priceRepo = _MockPriceEstimationRepository();
      announcementRepo = _MockAnnouncementRepository();
      when(() => negoBloc.state).thenReturn(const NegotiationInitial());
      when(
        () => negoBloc.stream,
      ).thenAnswer((_) => const Stream<NegotiationState>.empty());
      when(
        () => priceRepo.estimate(
          from: any(named: 'from'),
          to: any(named: 'to'),
          weight: any(named: 'weight'),
          currency: any(named: 'currency'),
        ),
      ).thenThrow(Exception('no estimate'));
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
      );
      if (getIt.isRegistered<AnalyticsService>()) {
        getIt.unregister<AnalyticsService>();
      }
      if (getIt.isRegistered<NegotiationBloc>()) {
        getIt.unregister<NegotiationBloc>();
      }
      if (getIt.isRegistered<PriceEstimationRepository>()) {
        getIt.unregister<PriceEstimationRepository>();
      }
      if (getIt.isRegistered<AnnouncementRepository>()) {
        getIt.unregister<AnnouncementRepository>();
      }
      // La feuille d'offre mesure chaque étape affichée.
      final analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerLazySingleton<AnalyticsService>(() => analytics);
      getIt.registerFactory<NegotiationBloc>(() => negoBloc);
      getIt.registerLazySingleton<PriceEstimationRepository>(() => priceRepo);
      getIt.registerLazySingleton<AnnouncementRepository>(
        () => announcementRepo,
      );
    });

    tearDown(() {
      if (getIt.isRegistered<AnalyticsService>()) {
        getIt.unregister<AnalyticsService>();
      }
      if (getIt.isRegistered<NegotiationBloc>()) {
        getIt.unregister<NegotiationBloc>();
      }
      if (getIt.isRegistered<PriceEstimationRepository>()) {
        getIt.unregister<PriceEstimationRepository>();
      }
      if (getIt.isRegistered<AnnouncementRepository>()) {
        getIt.unregister<AnnouncementRepository>();
      }
    });

    // La sheet capture `GoRouter.of(context)` à l'ouverture : il faut un
    // routeur dans l'arbre, même si aucune navigation n'a lieu ici.
    Future<void> pumpRouted(
      WidgetTester tester,
      PackageRequest request,
      VoidCallback onChanged,
    ) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: PackageRequestPublicDetailBody(
                request: request,
                currentUserId: 'traveler-1',
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
      );
      await tester.pumpAndSettle();
    }

    Future<void> closeSheet(WidgetTester tester) async {
      final closeBtn = find.ancestor(
        of: find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'x'),
        matching: find.byType(IconButton),
      );
      expect(closeBtn, findsOneWidget);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
    }

    testWidgets('négociable : sheet fermée → onChanged rappelé', (
      tester,
    ) async {
      var changed = 0;
      await pumpRouted(tester, _req(), () => changed++);

      await tester.tap(find.text('Proposer mon trajet'));
      await tester.pumpAndSettle();
      expect(find.text('Faire une offre'), findsOneWidget);
      expect(changed, 0);

      await closeSheet(tester);
      expect(find.text('Faire une offre'), findsNothing);
      expect(changed, 1);
    });

    testWidgets('prix ferme : sheet fermée → onChanged rappelé', (
      tester,
    ) async {
      var changed = 0;
      await pumpRouted(tester, _req(negotiable: false), () => changed++);

      await tester.tap(find.byKey(const Key('take-firm-price')));
      await tester.pumpAndSettle();
      expect(find.text('Prendre ce colis'), findsOneWidget);
      expect(changed, 0);

      await closeSheet(tester);
      expect(find.text('Prendre ce colis'), findsNothing);
      expect(changed, 1);
    });
  });

  testWidgets('invité : tap CTA ouvre la sheet de connexion', (tester) async {
    await tester.pumpWidget(wrap(_req()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Proposer mon trajet'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion requise'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Continuer à explorer'), findsOneWidget);
    expect(find.text('Recherche libre'), findsOneWidget);
  });

  // ── Vue propriétaire ─────────────────────────────────────────────────────

  Widget wrapOwner(PackageRequest r, {String? uid = 'sender-1'}) => MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: PackageRequestPublicDetailBody(request: r, currentUserId: uid),
    ),
  );

  testWidgets('propriétaire + demande éditable → Modifier + Offres reçues', (
    tester,
  ) async {
    await tester.pumpWidget(wrapOwner(_req()));
    await tester.pumpAndSettle();
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Offres reçues'), findsOneWidget);
    expect(find.text('Proposer mon trajet'), findsNothing);
  });

  testWidgets('propriétaire + NEGOTIATING → Modifier toujours visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapOwner(_req(status: PackageRequestStatus.negotiating)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Offres reçues'), findsOneWidget);
  });

  testWidgets('propriétaire + non éditable (ACCEPTED) → Offres reçues seul', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapOwner(_req(status: PackageRequestStatus.accepted)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Offres reçues'), findsOneWidget);
    expect(find.text('Modifier'), findsNothing);
  });

  testWidgets('non-propriétaire → CTA voyageur, aucun bouton owner', (
    tester,
  ) async {
    await tester.pumpWidget(wrapOwner(_req(), uid: 'someone-else'));
    await tester.pumpAndSettle();
    expect(find.text('Proposer mon trajet'), findsOneWidget);
    expect(find.text('Offres reçues'), findsNothing);
    expect(find.text('Modifier'), findsNothing);
  });

  testWidgets('tap Offres reçues → /package-requests/:id', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: PackageRequestPublicDetailBody(
              request: _req(),
              currentUserId: 'sender-1',
            ),
          ),
        ),
        GoRoute(
          path: '/package-requests/:id',
          builder: (ctx, st) =>
              Scaffold(body: Text('OWNER ${st.pathParameters['id']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offres reçues'));
    await tester.pumpAndSettle();
    expect(find.text('OWNER pr-1'), findsOneWidget);
  });

  // ── Budget (brut vs net, PR #219) ───────────────────────────────────────────

  testWidgets(
    'carte Budget affiche le brut (grossPriceEur) quand le serveur le fournit',
    (tester) async {
      await tester.pumpWidget(wrap(_req(grossPriceEur: 40)));
      await tester.pumpAndSettle();
      expect(find.textContaining('40'), findsWidgets);
      // Jamais les deux montants côte à côte (révélerait la commission).
      expect(find.textContaining('35'), findsNothing);
    },
  );

  testWidgets(
    'carte Budget retombe sur le net (targetPriceEur) quand grossPriceEur est absent',
    (tester) async {
      await tester.pumpWidget(wrap(_req()));
      await tester.pumpAndSettle();
      expect(find.textContaining('35'), findsWidgets);
    },
  );

  testWidgets('CTA invité prix ferme annonce le brut, pas le net', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_req(negotiable: false, grossPriceEur: 40)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Prendre à'), findsOneWidget);
    expect(find.textContaining('40'), findsWidgets);
    expect(find.textContaining('35'), findsNothing);
  });

  // ── Badge urgent (repli local — PackageRequest n'expose pas `urgent`) ───────

  testWidgets('date souhaitée proche → badge urgent affiché', (tester) async {
    await tester.pumpWidget(
      wrap(_req(desiredDate: DateTime.now().add(const Duration(days: 1)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('🔥 Urgent'), findsOneWidget);
  });

  testWidgets('date souhaitée lointaine → badge urgent absent', (tester) async {
    await tester.pumpWidget(
      wrap(_req(desiredDate: DateTime.now().add(const Duration(days: 30)))),
    );
    await tester.pumpAndSettle();
    expect(find.text('🔥 Urgent'), findsNothing);
  });

  // ── Anglais ──────────────────────────────────────────────────────────────

  testWidgets('en anglais : identité, catégorie et CTA traduits', (
    tester,
  ) async {
    useEnglish();
    await tester.pumpWidget(
      wrap(_req(categories: const ['Vêtements & tissus'])),
    );
    await tester.pumpAndSettle();
    // Plus de badge « Shipping request » : seule la pastille d'état reste.
    expect(find.text('Shipping request'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Clothing & fabrics'), findsOneWidget);
    expect(find.text('Propose my trip'), findsOneWidget);
    expect(find.text('Demande d\'envoi'), findsNothing);
  });

  testWidgets('en anglais : prix ferme avec montant → « Take it for »', (
    tester,
  ) async {
    useEnglish();
    await tester.pumpWidget(wrap(_req(negotiable: false, targetPriceEur: 40)));
    await tester.pumpAndSettle();
    // Espace insécable (U+00A0) entre le montant et « € », posé par
    // NumberFormat.currency('fr_FR') — jamais une espace normale.
    expect(find.text('Take it for 40,00\u{a0}€ · Fixed price'), findsOneWidget);
  });

  // ── Réassurance sous le bouton fixe ───────────────────────────────────────
  group('réassurance sous le bouton', () {
    const secured = 'Paiement sécurisé : versé après la livraison';
    const negotiable = "Vous proposez votre prix, l'expéditeur répond";
    final reassurance = find.byKey(const Key('request-reassurance'));

    // Le bouton de prix ferme résout son BLoC de négociation via GetIt.
    setUp(() {
      final negoBloc = _MockNegotiationBloc();
      when(() => negoBloc.state).thenReturn(const NegotiationInitial());
      whenListen(
        negoBloc,
        const Stream<NegotiationState>.empty(),
        initialState: const NegotiationInitial(),
      );
      getIt.registerFactory<NegotiationBloc>(() => negoBloc);
    });
    tearDown(() {
      if (getIt.isRegistered<NegotiationBloc>()) {
        getIt.unregister<NegotiationBloc>();
      }
    });

    testWidgets('négociable, carte acceptée : les deux lignes', (tester) async {
      await tester.pumpWidget(
        wrapLogged(_req(acceptedPaymentMethods: {PaymentMethod.stripe})),
      );
      await tester.pumpAndSettle();

      expect(reassurance, findsOneWidget);
      expect(find.text(secured), findsOneWidget);
      expect(find.text(negotiable), findsOneWidget);
    });

    testWidgets('prix ferme, mobile money : seulement la première ligne', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapLogged(
          _req(
            negotiable: false,
            acceptedPaymentMethods: {
              PaymentMethod.stripe,
              PaymentMethod.mobileMoney,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(secured), findsOneWidget);
      expect(find.text(negotiable), findsNothing);
    });

    testWidgets('négociable, espèces seules : seulement la seconde ligne', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapLogged(_req(acceptedPaymentMethods: {PaymentMethod.cash})),
      );
      await tester.pumpAndSettle();

      expect(find.text(secured), findsNothing);
      expect(find.text(negotiable), findsOneWidget);
    });

    testWidgets('espèces parmi les moyens acceptés : jamais « sécurisé »', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapLogged(
          _req(
            negotiable: false,
            acceptedPaymentMethods: {PaymentMethod.stripe, PaymentMethod.cash},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(reassurance, findsNothing);
      expect(find.text(secured), findsNothing);
    });

    testWidgets('prix ferme sans moyen connu : rien n\'est promis', (
      tester,
    ) async {
      await tester.pumpWidget(wrapLogged(_req(negotiable: false)));
      await tester.pumpAndSettle();

      expect(reassurance, findsNothing);
    });

    testWidgets('invité : aucune ligne', (tester) async {
      await tester.pumpWidget(
        wrap(_req(acceptedPaymentMethods: {PaymentMethod.stripe})),
      );
      await tester.pumpAndSettle();

      expect(reassurance, findsNothing);
    });

    testWidgets('propriétaire : aucune ligne', (tester) async {
      await tester.pumpWidget(
        wrapOwner(_req(acceptedPaymentMethods: {PaymentMethod.stripe})),
      );
      await tester.pumpAndSettle();

      expect(reassurance, findsNothing);
    });

    testWidgets('offre déjà en cours : aucune ligne', (tester) async {
      await tester.pumpWidget(
        wrapLogged(
          _req(
            viewerThreadId: 'thread-1',
            acceptedPaymentMethods: {PaymentMethod.stripe},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(reassurance, findsNothing);
      expect(find.text('Voir ma négociation'), findsOneWidget);
    });

    testWidgets('aucun montant dans les lignes, texte lisible', (tester) async {
      await tester.pumpWidget(
        wrapLogged(
          _req(
            grossPriceEur: 40,
            acceptedPaymentMethods: {PaymentMethod.stripe},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: reassurance, matching: find.textContaining('€')),
        findsNothing,
      );
      final text = tester.widget<Text>(find.text(secured));
      expect(text.style?.fontSize, greaterThanOrEqualTo(12));
    });

    testWidgets('en anglais', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        wrapLogged(_req(acceptedPaymentMethods: {PaymentMethod.stripe})),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Secure payment: paid out after delivery'),
        findsOneWidget,
      );
      expect(
        find.text('You propose your price, the sender replies'),
        findsOneWidget,
      );
    });
  });
}
