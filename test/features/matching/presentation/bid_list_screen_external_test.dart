// Liste « Colis » du trajet (`BidListScreen`) avec des colis hors Yadony :
// cartes avec badge après les colis Yadony, compteurs et filtres Actifs /
// Clôturés, recherche (destinataire, expéditeur, numéro), « J'ai livré », et
// rendu inchangé sans cubit, sans colis ou fonction éteinte (404).
import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_list_filter_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/screens/bid_list_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockRepository extends Mock implements ExternalParcelRepository {}

BidModel _bid(String id, String status, {String sender = 'Moussa Traoré'}) =>
    BidModel(
      id: id,
      announcementId: 'ann-1',
      senderId: 'sender-$id',
      senderName: sender,
      weightKg: 3,
      pricePerKg: 15,
      contentCategory: 'Vêtements',
      status: status,
      createdAt: DateTime(2026, 5),
      updatedAt: DateTime(2026, 5),
    );

ExternalParcel _external(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  String recipient = 'Moussa Ba',
  String sender = 'Awa Diop',
}) => ExternalParcel(
  id: id,
  announcementId: 'ann-1',
  trackingNumber: 'DON-HY-$id',
  status: status,
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: sender,
  senderPhone: '+33612345678',
  recipientName: recipient,
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late _MockBidBloc bidBloc;
  late _MockRepository repository;
  late MockAnalyticsBackend backend;

  setUpAll(() {
    registerFallbackValue(BidListRequested('ann-1'));
    registerFallbackValue(ExternalParcelAction.deliver);
  });

  setUp(() {
    bidBloc = _MockBidBloc();
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
  });

  Future<TripExternalParcelsCubit?> pump(
    WidgetTester tester, {
    List<BidModel> bids = const [],
    List<ExternalParcel>? external,
    Object? listError,
    Locale locale = const Locale('fr'),
    Size size = const Size(800, 2200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      bidBloc,
      const Stream<BidState>.empty(),
      initialState: BidListLoaded(bids),
    );
    TripExternalParcelsCubit? cubit;
    if (external != null || listError != null) {
      if (listError != null) {
        when(() => repository.listForTrip('ann-1')).thenThrow(listError);
      } else {
        when(
          () => repository.listForTrip('ann-1'),
        ).thenAnswer((_) async => external!);
      }
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      cubit = TripExternalParcelsCubit(repository, analytics);
      addTearDown(cubit.close);
      await cubit.load('ann-1');
    }
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) {
            final screen = BlocProvider<BidBloc>.value(
              value: bidBloc,
              child: const BidListScreenTesting(announcementId: 'ann-1'),
            );
            return cubit == null
                ? screen
                : BlocProvider<TripExternalParcelsCubit>.value(
                    value: cubit,
                    child: screen,
                  );
          },
        ),
        GoRoute(
          path: '/bids/:id',
          builder: (_, state) => Scaffold(body: Text('detail ${state.uri}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  Finder card(String id) => find.byKey(Key('bid-list-external-$id'));

  testWidgets('les colis hors Yadony suivent les colis Yadony, avec le '
      'badge, sans prix', (tester) async {
    await pump(
      tester,
      bids: [_bid('b1', 'ACCEPTED')],
      external: [_external('e1'), _external('e2')],
    );
    expect(card('e1'), findsOneWidget);
    expect(card('e2'), findsOneWidget);
    expect(find.text('Hors Yadony'), findsNWidgets(2));
    expect(find.text('Tous (3)'), findsOneWidget);
    final bidCard = find.text('Moussa Traoré');
    expect(
      tester.getTopLeft(card('e1')).dy,
      greaterThan(tester.getBottomLeft(bidCard).dy),
    );
  });

  testWidgets('colis hors Yadony seuls : pas d\'état vide', (tester) async {
    await pump(tester, external: [_external('e1')]);
    expect(find.text('Aucune demande acceptée'), findsNothing);
    expect(card('e1'), findsOneWidget);
    expect(find.text('Tous (1)'), findsOneWidget);
  });

  testWidgets('filtre « Actifs » : isOpen ; « Clôturés » : isClosed', (
    tester,
  ) async {
    await pump(
      tester,
      bids: [_bid('b1', 'ACCEPTED'), _bid('b2', 'NO_SHOW')],
      external: [
        _external('open1'),
        _external('open2', status: ExternalParcelStatus.arrived),
        _external('open3', status: ExternalParcelStatus.atDepartureStore),
        _external('done', status: ExternalParcelStatus.delivered),
        _external('back', status: ExternalParcelStatus.returned),
        _external('off', status: ExternalParcelStatus.cancelled),
      ],
    );
    expect(find.text('Tous (8)'), findsOneWidget);
    expect(find.text('Actifs (4)'), findsOneWidget);
    expect(find.text('Clôturés (4)'), findsOneWidget);

    await tester.tap(find.text('Actifs (4)'));
    await tester.pumpAndSettle();
    for (final id in ['open1', 'open2', 'open3']) {
      expect(card(id), findsOneWidget);
    }
    for (final id in ['done', 'back', 'off']) {
      expect(card(id), findsNothing);
    }

    await tester.tap(find.text('Clôturés (4)'));
    await tester.pumpAndSettle();
    for (final id in ['done', 'back', 'off']) {
      expect(card(id), findsOneWidget);
    }
    expect(card('open1'), findsNothing);
  });

  group('recherche', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
    }

    final external = [
      _external('e1'),
      _external('e2', recipient: 'Fatou Sy', sender: 'Ibrahima Fall'),
    ];

    testWidgets('par destinataire, et surlignage', (tester) async {
      await pump(tester, external: external);
      await type(tester, 'fatou');
      expect(card('e2'), findsOneWidget);
      expect(card('e1'), findsNothing);
      expect(find.text('Tous (1)'), findsOneWidget);
    });

    testWidgets('par expéditeur', (tester) async {
      await pump(tester, external: external);
      await type(tester, 'diop');
      expect(card('e1'), findsOneWidget);
      expect(card('e2'), findsNothing);
    });

    testWidgets('par numéro', (tester) async {
      await pump(tester, external: external);
      await type(tester, 'hy-e2');
      expect(card('e2'), findsOneWidget);
      expect(card('e1'), findsNothing);
    });

    testWidgets('aucun résultat : l\'état vide de la recherche', (
      tester,
    ) async {
      await pump(tester, bids: [_bid('b1', 'ACCEPTED')], external: external);
      await type(tester, 'zzz');
      expect(find.text('Aucun résultat'), findsOneWidget);
    });
  });

  group('« J\'ai livré »', () {
    testWidgets('un colis arrivé : bouton, tap, carte mise à jour', (
      tester,
    ) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.deliver),
      ).thenAnswer(
        (_) async => _external('e1', status: ExternalParcelStatus.delivered),
      );
      await pump(
        tester,
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
      );
      expect(find.text("J'ai livré"), findsOneWidget);
      expect(find.text('Prévenir'), findsOneWidget);
      await tester.tap(find.byKey(const Key('external-parcel-deliver-e1')));
      await tester.pumpAndSettle();
      expect(find.text("J'ai livré"), findsNothing);
      expect(find.text('Livré'), findsOneWidget);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'deliver',
        }),
      ).called(1);
    });

    testWidgets('un colis en route : aucun bouton', (tester) async {
      await pump(tester, external: [_external('e1')]);
      expect(find.text("J'ai livré"), findsNothing);
      expect(find.text('Prévenir'), findsNothing);
    });

    testWidgets('« Prévenir » ouvre la feuille de partage du destinataire', (
      tester,
    ) async {
      when(() => repository.share('e1')).thenAnswer(
        (_) async => const ExternalParcelShare(
          trackingUrl: 'https://yadony.com/t/abc',
          appUrl: 'https://yadony.com/app',
          senderMessage: 'Bonjour Awa',
          recipientArrivalMessage: 'Bonjour Moussa, votre colis est arrivé.',
          senderPhone: '+33612345678',
          recipientPhone: '+221771234567',
        ),
      );
      await pump(
        tester,
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
      );
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      getIt.registerFactoryParam<
        ExternalParcelShareCubit,
        ExternalParcelShareArgs,
        void
      >(
        (args, _) => ExternalParcelShareCubit(
          repository,
          analytics,
          parcelId: args.parcelId,
          arrival: args.arrival,
        ),
      );
      addTearDown(getIt.reset);

      await tester.tap(find.byKey(const Key('external-parcel-notify-e1')));
      await tester.pumpAndSettle();

      expect(find.text('Prévenir le destinataire'), findsOneWidget);
      expect(
        find.text('Bonjour Moussa, votre colis est arrivé.'),
        findsOneWidget,
      );
      verify(() => repository.share('e1')).called(1);
    });
  });

  group('rendu d\'avant', () {
    testWidgets('sans cubit', (tester) async {
      await pump(tester, bids: [_bid('b1', 'ACCEPTED')]);
      expect(find.text('Hors Yadony'), findsNothing);
      expect(find.text('Tous (1)'), findsOneWidget);
    });

    testWidgets('sans colis hors Yadony', (tester) async {
      await pump(tester, bids: [_bid('b1', 'ACCEPTED')], external: const []);
      expect(find.text('Hors Yadony'), findsNothing);
      expect(find.text('Tous (1)'), findsOneWidget);
    });

    testWidgets('sans aucun colis : l\'état vide habituel', (tester) async {
      await pump(tester, external: const []);
      expect(find.text('Aucune demande acceptée'), findsOneWidget);
    });

    testWidgets('404 (fonction éteinte) : rien de nouveau, aucune erreur', (
      tester,
    ) async {
      await pump(
        tester,
        bids: [_bid('b1', 'ACCEPTED')],
        listError: const NotFoundException(apiCode: 'feature-disabled'),
      );
      expect(find.text('Hors Yadony'), findsNothing);
      expect(find.text('Tous (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final locale in const [Locale('fr'), Locale('en')]) {
    testWidgets('${locale.languageCode} à 360 dp : aucun débordement', (
      tester,
    ) async {
      await pump(
        tester,
        bids: [_bid('b1', 'ACCEPTED')],
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
        locale: locale,
        size: const Size(360, 900),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          locale.languageCode == 'fr' ? 'Hors Yadony' : 'Outside Yadony',
        ),
        findsOneWidget,
      );
    });
  }

  group('BidListScreen : lecture selon la fiche du trajet', () {
    Future<void> mount(
      WidgetTester tester, {
      required bool on,
      String? tripStatus,
    }) async {
      await getIt.reset();
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      getIt
        ..registerFactory<BidBloc>(() => bidBloc)
        ..registerFactory<BidListFilterCubit>(BidListFilterCubit.new)
        ..registerFactory<TripExternalParcelsCubit>(
          () => TripExternalParcelsCubit(repository, analytics),
        );
      addTearDown(getIt.reset);
      whenListen(
        bidBloc,
        const Stream<BidState>.empty(),
        initialState: BidListLoaded([_bid('b1', 'ACCEPTED')]),
      );
      when(
        () => repository.listForTrip('ann-1'),
      ).thenAnswer((_) async => [_external('e1')]);
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BidListScreen(
            announcementId: 'ann-1',
            externalParcels: on,
            tripStatus: tripStatus,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('fonction allumée : les colis hors Yadony sont lus et '
        'montrés', (tester) async {
      await mount(tester, on: true);
      verify(() => repository.listForTrip('ann-1')).called(1);
      expect(card('e1'), findsOneWidget);
    });

    testWidgets('toucher la carte : détail du colis, annulation permise sur '
        'un trajet ACTIVE, geste par le cubit de la liste', (tester) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.cancel),
      ).thenAnswer(
        (_) async => _external('e1', status: ExternalParcelStatus.cancelled),
      );
      await mount(tester, on: true, tripStatus: 'ACTIVE');

      await tester.tap(card('e1'));
      await tester.pumpAndSettle();
      expect(find.text('Détail du colis'), findsOneWidget);
      expect(
        find.byKey(const Key('external-parcel-owner-cancel')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('external-parcel-owner-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Annuler le colis'));
      await tester.pumpAndSettle();

      verify(
        () => repository.transition('e1', ExternalParcelAction.cancel),
      ).called(1);
      expect(find.text('Détail du colis'), findsNothing);
      expect(find.text('Annulé'), findsOneWidget);
    });

    testWidgets('statut du trajet absent ou parti : rendu seulement, jamais '
        'd\'annulation', (tester) async {
      await mount(tester, on: true, tripStatus: 'IN_PROGRESS');
      await tester.tap(card('e1'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('external-parcel-owner-cancel')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('external-parcel-owner-return')),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await mount(tester, on: true);
      await tester.tap(card('e1'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('external-parcel-owner-cancel')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
        findsNothing,
      );
    });

    testWidgets('par défaut : rien n\'est lu, liste d\'avant', (tester) async {
      await mount(tester, on: false);
      verifyNever(() => repository.listForTrip(any()));
      expect(find.text('Hors Yadony'), findsNothing);
      expect(find.text('Tous (1)'), findsOneWidget);
    });
  });
}
