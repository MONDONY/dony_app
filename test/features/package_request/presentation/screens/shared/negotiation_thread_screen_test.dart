import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/data/models/linked_trip_summary.dart';
import 'package:dony/features/package_request/data/models/negotiation_message.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/presentation/screens/shared/negotiation_thread_screen.dart';
import 'package:dony/features/package_request/presentation/widgets/thread/linked_trip_card.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_gap_notice.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/app_fonts.dart';
import '../../../../../helpers/l10n_test_helpers.dart';
import '../../../../../helpers/mock_analytics_backend.dart';

const _emptyHelpConfigJson = '''
{
  "schemaVersion": 1,
  "socialLinks": [],
  "tutorials": []
}
''';

class _StaticHelpCenterSource implements HelpCenterConfigSource {
  const _StaticHelpCenterSource(this.json);

  final String json;

  @override
  String get activatedJson => json;

  @override
  Future<String?> fetchAndActivate() async => json;
}

class _MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

class _MockNegotiationListBloc
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

NegotiationThread _thread({
  String? travelerName = 'Fatou Ndiaye',
  double? travelerRating = 4.9,
  int? travelerTripsCount = 24,
  NegotiationThreadStatus status = NegotiationThreadStatus.open,
  LinkedTripSummary? linkedTrip,
  List<NegotiationMessage> messages = const [],
  double? grossPriceEur,
  String? senderName,
  String? senderId,
  bool travelerGpPro = false,
  bool senderGpPro = false,
  String? arrivalCity,
}) => NegotiationThread(
  id: 't-1',
  packageRequestId: 'pr-1',
  travelerId: 'tr-1',
  travelerTravelDate: DateTime(2026, 6, 15),
  travelerAvailableKg: 10,
  status: status,
  currentPriceEur: 50,
  roundsCount: 1,
  lastActivityAt: DateTime(2026, 5, 10),
  createdAt: DateTime(2026, 5, 10),
  messages: messages,
  grossPriceEur: grossPriceEur,
  travelerName: travelerName,
  travelerRating: travelerRating,
  travelerTripsCount: travelerTripsCount,
  linkedTrip: linkedTrip,
  senderName: senderName,
  senderId: senderId,
  travelerGpPro: travelerGpPro,
  senderGpPro: senderGpPro,
  departureCity: arrivalCity == null ? null : 'Paris',
  arrivalCity: arrivalCity,
);

const _sampleLinkedTrip = LinkedTripSummary(
  announcementId: 'ann-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: '2026-06-15',
  availableKg: 10,
  capacityUnit: 'SUITCASE_23KG',
);

void main() {
  late _MockNegotiationBloc bloc;

  // Épingle le taux : les bulles assertent des bruts calculés à 12 %.
  setUpAll(() => setDonyCommissionRate(0.12));
  tearDownAll(() => setDonyCommissionRate(kDonyCommissionRateDefault));

  setUpAll(() {
    registerFallbackValue(const NegotiationFetchRequested('t-1'));
    registerFallbackValue(const NegotiationCancelRequested(threadId: 't-1'));
  });

  setUp(() {
    bloc = _MockNegotiationBloc();
    when(() => bloc.state).thenReturn(const NegotiationInitial());
    when(
      () => bloc.stream,
    ).thenAnswer((_) => const Stream<NegotiationState>.empty());

    if (getIt.isRegistered<NegotiationBloc>()) {
      getIt.unregister<NegotiationBloc>();
    }
    getIt.registerFactory<NegotiationBloc>(() => bloc);
  });

  tearDown(() {
    if (getIt.isRegistered<NegotiationBloc>()) {
      getIt.unregister<NegotiationBloc>();
    }
  });

  Widget wrap({String viewerUserId = 'sender-1'}) =>
      BlocProvider<HelpCenterBloc>(
        create: (_) => HelpCenterBloc(
          HelpCenterRepository(
            const _StaticHelpCenterSource(_emptyHelpConfigJson),
            fallbackJsonLoader: () async => _emptyHelpConfigJson,
          ),
          makeDisabledAnalytics(MockAnalyticsBackend()),
        )..add(const HelpCenterLoadRequested()),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: NegotiationThreadScreen(
            threadId: 't-1',
            viewerUserId: viewerUserId,
          ),
        ),
      );

  /// Variante avec un vrai GoRouter (nécessaire pour le tap sur la carte
  /// tutoriel, qui appelle `context.push`) et un `HelpCenterBloc` réel fourni
  /// au-dessus de l'écran, comme fait globalement par `lib/app/app.dart`.
  Widget wrapWithHelpCenter({
    String viewerUserId = 'sender-1',
    String helpConfigJson = _emptyHelpConfigJson,
  }) {
    final router = GoRouter(
      initialLocation: '/negotiations/t-1',
      routes: [
        GoRoute(
          path: '/negotiations/:id',
          builder: (_, _) => NegotiationThreadScreen(
            threadId: 't-1',
            viewerUserId: viewerUserId,
          ),
        ),
        GoRoute(
          path: '/profile/public',
          builder: (_, state) => Scaffold(
            body: Text(
              'ProfileStub:${(state.extra! as ProfilePublicArgs).userId}',
            ),
          ),
        ),
        GoRoute(
          path: '/profile/help/tutorial/:tutorialId',
          builder: (_, state) => Scaffold(
            body: Text('TutorialStub:${state.pathParameters['tutorialId']}'),
          ),
        ),
      ],
    );
    return BlocProvider<HelpCenterBloc>(
      create: (_) => HelpCenterBloc(
        HelpCenterRepository(
          _StaticHelpCenterSource(helpConfigJson),
          fallbackJsonLoader: () async => _emptyHelpConfigJson,
        ),
        makeDisabledAnalytics(MockAnalyticsBackend()),
      )..add(const HelpCenterLoadRequested()),
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
  }

  group('badge GP Pro de la contrepartie', () {
    testWidgets('côté expéditeur : lit travelerGpPro', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerGpPro: true)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.byType(GpProBadge), findsOneWidget);
    });

    testWidgets('côté expéditeur : senderGpPro seul n\'affiche rien', (
      tester,
    ) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(senderGpPro: true)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.byType(GpProBadge), findsNothing);
    });

    testWidgets('côté voyageur : lit senderGpPro', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(senderGpPro: true)));
      await tester.pumpWidget(wrap(viewerUserId: 'tr-1'));
      await tester.pumpAndSettle();
      expect(find.byType(GpProBadge), findsOneWidget);
    });

    testWidgets('côté voyageur : travelerGpPro seul n\'affiche rien', (
      tester,
    ) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerGpPro: true)));
      await tester.pumpWidget(wrap(viewerUserId: 'tr-1'));
      await tester.pumpAndSettle();
      expect(find.byType(GpProBadge), findsNothing);
    });
  });

  group('NegotiationThreadScreen', () {
    testWidgets(
      'côté expéditeur, chaque bulle affiche le brut de SON prix, pas celui du fil',
      (tester) async {
        // Recette TestFlight du 2026-09-19 : toutes les bulles reprenaient le
        // brut du prix courant du fil, la proposition initiale semblait
        // « prendre la valeur » de la dernière contre-offre.
        final messages = [
          NegotiationMessage(
            id: 'm-1',
            threadId: 't-1',
            fromUserId: 'tr-1',
            kind: NegotiationMessageKind.proposal,
            proposedPriceEur: 30,
            createdAt: DateTime(2026, 5, 10, 9),
          ),
          NegotiationMessage(
            id: 'm-2',
            threadId: 't-1',
            fromUserId: 'sender-1',
            kind: NegotiationMessageKind.counter,
            proposedPriceEur: 50,
            createdAt: DateTime(2026, 5, 10, 9, 5),
          ),
        ];
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(_thread(messages: messages, grossPriceEur: 56)),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        // Proposition du voyageur : 30 × 1,12.
        expect(find.text('Vous payez 33,60\u00A0€'), findsOneWidget);
        // Contre-offre de l'expéditeur : 50 × 1,12 (bulle + carte PRIX ACTUEL).
        expect(find.text('Vous payez 56,00\u00A0€'), findsNWidgets(2));
      },
    );

    testWidgets('affiche un skeleton en état Initial', (tester) async {
      when(() => bloc.state).thenReturn(const NegotiationInitial());
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(find.byType(DonyChatSkeleton), findsOneWidget);
    });

    testWidgets('affiche "Négociation" dans l\'AppBar en état Initial', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const NegotiationInitial());
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(find.text('Négociation'), findsOneWidget);
    });

    testWidgets('affiche le nom du voyageur dans l\'AppBar une fois chargé', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(NegotiationLoaded(_thread()));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('Fatou Ndiaye'), findsOneWidget);
    });

    testWidgets('affiche la note et les trajets si disponibles', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(NegotiationLoaded(_thread()));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.textContaining('★4.9'), findsOneWidget);
      expect(find.textContaining('24 trajets'), findsOneWidget);
    });

    testWidgets('accorde "1 trajet" au singulier (correction d\'accord R39)', (
      tester,
    ) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerTripsCount: 1)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.textContaining('★4.9 · 1 trajet'), findsOneWidget);
      expect(find.textContaining('1 trajets'), findsNothing);
    });

    testWidgets('accorde "2 trajets" au pluriel', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerTripsCount: 2)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.textContaining('★4.9 · 2 trajets'), findsOneWidget);
    });

    testWidgets('affiche "Voyageur" si travelerName est null', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerName: null)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('Voyageur'), findsOneWidget);
    });

    testWidgets('n\'affiche pas la note si travelerRating est null', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(travelerRating: null, travelerTripsCount: null),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.textContaining('★'), findsNothing);
    });

    testWidgets('affiche l\'avatar du voyageur une fois chargé', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(NegotiationLoaded(_thread()));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.byType(DonyAvatar), findsOneWidget);
    });

    testWidgets('trajet proche : l\'expéditeur lit où son colis sera livré, '
        'au-dessus de la carte du trajet', (tester) async {
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(linkedTrip: _sampleLinkedTrip, arrivalCity: 'Thiès'),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      final notice = find.text(
        'Ce trajet arrive à Dakar, pas à Thiès. '
        'Votre colis sera livré à Dakar.',
      );
      expect(notice, findsOneWidget);
      expect(
        tester.getTopLeft(notice).dy,
        lessThan(tester.getTopLeft(find.byType(LinkedTripCard)).dy),
      );
    });

    testWidgets('trajet proche : rappel au voyageur', (tester) async {
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(linkedTrip: _sampleLinkedTrip, arrivalCity: 'Thiès'),
        ),
      );
      await tester.pumpWidget(wrap(viewerUserId: 'tr-1'));
      await tester.pumpAndSettle();

      expect(
        find.text('Vous livrez ce colis à Dakar, pas à Thiès.'),
        findsOneWidget,
      );
    });

    testWidgets('l\'avertissement disparaît quand le voyageur change pour un '
        'trajet aux deux villes identiques', (tester) async {
      final states = StreamController<NegotiationState>();
      // Un fil rechargé rafraîchit aussi la liste des discussions.
      final list = _MockNegotiationListBloc();
      when(() => list.state).thenReturn(NegotiationListState());
      getIt.registerSingleton<NegotiationListBloc>(list);
      addTearDown(() {
        getIt.unregister<NegotiationListBloc>();
      });
      whenListen(
        bloc,
        states.stream,
        initialState: NegotiationLoaded(
          _thread(linkedTrip: _sampleLinkedTrip, arrivalCity: 'Thiès'),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.byType(TripGapNotice), findsOneWidget);

      states.add(
        NegotiationLoaded(
          _thread(
            linkedTrip: const LinkedTripSummary(
              announcementId: 'ann-2',
              departureCity: 'Paris',
              arrivalCity: 'Thiès',
              departureDate: '2026-06-15',
              availableKg: 10,
            ),
            arrivalCity: 'Thiès',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LinkedTripCard), findsOneWidget);
      expect(find.byType(TripGapNotice), findsNothing);
      unawaited(states.close());
    });

    testWidgets('trajet proche, anglais, 360 dp, texte à 130 % : rien ne '
        'déborde', (tester) async {
      await loadAppFonts();
      useEnglish();
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(
            linkedTrip: _sampleLinkedTrip,
            arrivalCity: 'Saint-Louis-du-Sénégal',
          ),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(TripGapNotice), findsOneWidget);
    });

    testWidgets('affiche la carte du trajet lié dès que le thread est OPEN '
        '(offre initiale, avant tout paiement)', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(linkedTrip: _sampleLinkedTrip)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      expect(find.byType(LinkedTripCard), findsOneWidget);
    });

    testWidgets(
      'bouton retour sans pile de navigation (arrivée via go depuis un '
      'écran de succès) → repli vers /negotiations',
      (tester) async {
        when(() => bloc.state).thenReturn(const NegotiationInitial());
        final router = GoRouter(
          initialLocation: '/negotiations/t-1',
          routes: [
            GoRoute(
              path: '/negotiations',
              builder: (_, _) =>
                  const Scaffold(body: Text('LISTE_NEGOCIATIONS')),
            ),
            GoRoute(
              path: '/negotiations/:id',
              builder: (_, _) => const NegotiationThreadScreen(
                threadId: 't-1',
                viewerUserId: 'sender-1',
              ),
            ),
          ],
        );
        await tester.pumpWidget(
          BlocProvider<HelpCenterBloc>(
            create: (_) => HelpCenterBloc(
              HelpCenterRepository(
                const _StaticHelpCenterSource(_emptyHelpConfigJson),
                fallbackJsonLoader: () async => _emptyHelpConfigJson,
              ),
              makeDisabledAnalytics(MockAnalyticsBackend()),
            )..add(const HelpCenterLoadRequested()),
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byTooltip('Retour'));
        await tester.pumpAndSettle();

        expect(find.text('LISTE_NEGOCIATIONS'), findsOneWidget);
      },
    );
  });

  // Sentry FLUTTER-7K/7M : l'en-tête du fil ne menait nulle part.
  group('En-tête : profil de l\'autre partie', () {
    testWidgets('expéditeur : tap sur l\'en-tête → profil public du voyageur', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(NegotiationLoaded(_thread()));
      await tester.pumpWidget(wrapWithHelpCenter());
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('Voir le profil de Fatou Ndiaye'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('negotiation-partner-header')));
      await tester.pumpAndSettle();

      expect(find.text('ProfileStub:tr-1'), findsOneWidget);
    });

    testWidgets('voyageur : tap sur l\'en-tête → profil public de '
        'l\'expéditeur (senderId)', (tester) async {
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(senderName: 'Awa Diop', senderId: 'sender-uuid-1'),
        ),
      );
      await tester.pumpWidget(wrapWithHelpCenter(viewerUserId: 'tr-1'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('negotiation-partner-header')));
      await tester.pumpAndSettle();

      expect(find.text('ProfileStub:sender-uuid-1'), findsOneWidget);
    });

    testWidgets('voyageur, ancien back sans senderId : en-tête non cliquable', (
      tester,
    ) async {
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(senderName: 'Awa Diop')));
      await tester.pumpWidget(wrapWithHelpCenter(viewerUserId: 'tr-1'));
      await tester.pumpAndSettle();

      expect(find.text('Awa Diop'), findsOneWidget);
      expect(find.byKey(const Key('negotiation-partner-header')), findsNothing);
    });
  });

  group('Menu « ... » — mettre fin à la négociation', () {
    testWidgets(
      'statut pré-paiement (awaitingTrip) : ouvrir l\'ellipsis montre '
      '« Mettre fin à la négociation », confirmer dispatch '
      'NegotiationCancelRequested',
      (tester) async {
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(
            _thread(status: NegotiationThreadStatus.awaitingTrip),
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        expect(find.byType(PopupMenuButton<String>), findsOneWidget);
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();

        // L'item du menu, distinct du bouton visible de l'état d'attente
        // (FLUTTER-EQ) qui porte le même libellé.
        final menuItem = find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Mettre fin à la négociation'),
        );
        expect(menuItem, findsOneWidget);

        await tester.tap(menuItem);
        await tester.pumpAndSettle();

        expect(find.text('Mettre fin à cette négociation ?'), findsOneWidget);
        expect(find.text('Cette action est définitive.'), findsOneWidget);

        await tester.tap(find.text('Mettre fin'));
        await tester.pumpAndSettle();

        verify(
          () => bloc.add(const NegotiationCancelRequested(threadId: 't-1')),
        ).called(1);
      },
    );

    testWidgets(
      'statut AWAITING_DEPOSIT : l\'expéditeur peut encore mettre fin à la '
      'négociation (item présent dans l\'ellipsis)',
      (tester) async {
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(
            _thread(status: NegotiationThreadStatus.awaitingDeposit),
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        expect(find.byType(PopupMenuButton<String>), findsOneWidget);
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text('Mettre fin à la négociation'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'en attente du voyageur (awaitingTrip, expéditeur) : la sortie est aussi '
      'un bouton visible, qui passe par la même confirmation (FLUTTER-EQ)',
      (tester) async {
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(
            _thread(status: NegotiationThreadStatus.awaitingTrip),
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        final button = find.byKey(const Key('thread-end-negotiation-btn'));
        expect(button, findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.text('Mettre fin à cette négociation ?'), findsOneWidget);
        await tester.tap(find.text('Mettre fin'));
        await tester.pumpAndSettle();

        verify(
          () => bloc.add(const NegotiationCancelRequested(threadId: 't-1')),
        ).called(1);
      },
    );

    for (final status in const [
      NegotiationThreadStatus.awaitingPayment,
      NegotiationThreadStatus.awaitingDeposit,
    ]) {
      testWidgets(
        'FLUTTER-F9 — voyageur, $status : l\'item est désactivé et expliqué, '
        'aucun retrait possible',
        (tester) async {
          when(
            () => bloc.state,
          ).thenReturn(NegotiationLoaded(_thread(status: status)));
          await tester.pumpWidget(wrap(viewerUserId: 'tr-1'));
          await tester.pumpAndSettle();

          await tester.tap(find.byType(PopupMenuButton<String>));
          await tester.pumpAndSettle();

          final item = tester.widget<PopupMenuItem<String>>(
            find.byKey(const Key('thread-menu-end-negotiation')),
          );
          expect(item.enabled, isFalse);
          expect(
            find.descendant(
              of: find.byType(PopupMenuItem<String>),
              matching: find.textContaining('ne pouvez plus la retirer'),
            ),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const Key('thread-menu-end-negotiation')),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
          expect(find.text('Mettre fin à cette négociation ?'), findsNothing);
          verifyNever(
            () => bloc.add(any(that: isA<NegotiationCancelRequested>())),
          );
        },
      );
    }

    testWidgets(
      'FLUTTER-F9 — expéditeur, awaitingPayment : l\'item reste actif',
      (tester) async {
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(
            _thread(status: NegotiationThreadStatus.awaitingPayment),
          ),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        final item = tester.widget<PopupMenuItem<String>>(
          find.byKey(const Key('thread-menu-end-negotiation')),
        );
        expect(item.enabled, isTrue);
      },
    );

    testWidgets(
      'statut ACCEPTED : l\'item « Mettre fin à la négociation » est absent',
      (tester) async {
        when(() => bloc.state).thenReturn(
          NegotiationLoaded(_thread(status: NegotiationThreadStatus.accepted)),
        );
        await tester.pumpWidget(wrap());
        await tester.pumpAndSettle();

        // Le seul menu ⋯ est celui d'archivage (fil terminé, FLUTTER-EJ).
        expect(find.byKey(const Key('nego-archive-menu')), findsOneWidget);
        await tester.tap(find.byKey(const Key('nego-archive-menu')));
        await tester.pumpAndSettle();
        expect(find.text('Mettre fin à la négociation'), findsNothing);
        expect(find.text('Archiver'), findsOneWidget);
      },
    );
  });

  group(
    'Snackbar de fin de négociation — wording selon NegotiationRejected.cancelled',
    () {
      // Le listener appelle ctx.pop() après le snackbar : il faut une vraie
      // pile GoRouter (push depuis /negotiations) pour que pop() soit valide.
      Future<GoRouter> pumpOnThreadRoute(WidgetTester tester) async {
        final router = GoRouter(
          initialLocation: '/negotiations',
          routes: [
            GoRoute(
              path: '/negotiations',
              builder: (_, _) =>
                  const Scaffold(body: Text('LISTE_NEGOCIATIONS')),
            ),
            GoRoute(
              path: '/negotiations/:id',
              builder: (_, _) => const NegotiationThreadScreen(
                threadId: 't-1',
                viewerUserId: 'sender-1',
              ),
            ),
          ],
        );
        await tester.pumpWidget(
          BlocProvider<HelpCenterBloc>(
            create: (_) => HelpCenterBloc(
              HelpCenterRepository(
                const _StaticHelpCenterSource(_emptyHelpConfigJson),
                fallbackJsonLoader: () async => _emptyHelpConfigJson,
              ),
              makeDisabledAnalytics(MockAnalyticsBackend()),
            )..add(const HelpCenterLoadRequested()),
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Not awaited: push() only resolves when the pushed route is popped
        // (later in the test, via the snackbar listener's ctx.pop()).
        unawaited(router.push('/negotiations/t-1'));
        await tester.pumpAndSettle();
        return router;
      }

      testWidgets(
        'cancelled: true (fin de négociation via le menu) → "Négociation terminée"',
        (tester) async {
          final controller = StreamController<NegotiationState>();
          addTearDown(controller.close);
          whenListen(
            bloc,
            controller.stream,
            initialState: NegotiationLoaded(_thread()),
          );

          await pumpOnThreadRoute(tester);

          controller.add(const NegotiationRejected('t-1', cancelled: true));
          await tester.pumpAndSettle();

          expect(find.text('Négociation terminée'), findsOneWidget);
          expect(find.text('Négociation rejetée'), findsNothing);

          // Flush the snackbar's auto-dismiss timer so no Timer is left pending
          // once the test tree is disposed.
          await tester.pump(const Duration(seconds: 5));
        },
      );

      testWidgets(
        'cancelled: false (rejet via reject_bottom_sheet) → "Négociation rejetée"',
        (tester) async {
          final controller = StreamController<NegotiationState>();
          addTearDown(controller.close);
          whenListen(
            bloc,
            controller.stream,
            initialState: NegotiationLoaded(_thread()),
          );

          await pumpOnThreadRoute(tester);

          controller.add(const NegotiationRejected('t-1'));
          await tester.pumpAndSettle();

          expect(find.text('Négociation rejetée'), findsOneWidget);
          expect(find.text('Négociation terminée'), findsNothing);

          // Flush the snackbar's auto-dismiss timer so no Timer is left pending
          // once the test tree is disposed.
          await tester.pump(const Duration(seconds: 5));
        },
      );
    },
  );

  group('en anglais', () {
    testWidgets('titre de repli et nom du voyageur traduits', (tester) async {
      useEnglish();
      when(() => bloc.state).thenReturn(const NegotiationInitial());
      await tester.pumpWidget(wrap());
      await tester.pump();
      expect(find.text('Negotiation'), findsOneWidget);
    });

    testWidgets('fallback "Traveler" traduit', (tester) async {
      useEnglish();
      when(
        () => bloc.state,
      ).thenReturn(NegotiationLoaded(_thread(travelerName: null)));
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      expect(find.text('Traveler'), findsOneWidget);
    });

    testWidgets('menu et dialog de fin de négociation traduits', (
      tester,
    ) async {
      useEnglish();
      when(() => bloc.state).thenReturn(
        NegotiationLoaded(
          _thread(status: NegotiationThreadStatus.awaitingTrip),
        ),
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      final menuItem = find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('End the negotiation'),
      );
      expect(menuItem, findsOneWidget);

      await tester.tap(menuItem);
      await tester.pumpAndSettle();

      expect(find.text('End this negotiation?'), findsOneWidget);
      expect(find.text('This action is final.'), findsOneWidget);
      expect(find.text('End it'), findsOneWidget);
    });
  });

  // FLUTTER-WK : le clavier ouvert par la sheet de contre-offre rétrécissait
  // le body de l'écran posé dessous, et la colonne fixe débordait de 77 px
  // sur un Redmi en 360 dp.
  testWidgets('clavier ouvert à 360 dp : aucun débordement derrière la sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);

    when(
      () => bloc.state,
    ).thenReturn(NegotiationLoaded(_thread(linkedTrip: _sampleLinkedTrip)));
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final scaffold = tester.widget<Scaffold>(
      find
          .descendant(
            of: find.byType(NegotiationThreadScreen),
            matching: find.byType(Scaffold),
          )
          .first,
    );
    expect(scaffold.resizeToAvoidBottomInset, isFalse);
  });
}
