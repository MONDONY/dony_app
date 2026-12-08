// Feuilles « À traiter » ouvertes depuis un écran qui porte le cubit des colis
// hors Yadony, comme la vraie route du trajet (elle le fournit toujours, même
// fonction éteinte). Elles suivent les mêmes données que la section
// (`TripTodoLive`) : sans ce cubit sous le navigateur racine, la feuille
// entière était remplacée par un écran d'erreur (recette du 08/12/2026).
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/trip_parcels_summary.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/todo_tile_views.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo_parcels_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo_section.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_todo_sheets.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/tracking/bloc/trip_depart_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/mock_analytics_backend.dart';
import '../../../../../helpers/stripe_account_test_doubles.dart';
import 'trip_owner_harness.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

class _MockDepart extends MockCubit<TripDepartState>
    implements TripDepartCubit {}

typedef _Open =
    Future<void> Function(
      BuildContext context,
      AnnouncementModel trip,
      List<BidModel> bids,
    );

void main() {
  late AnalyticsService analytics;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  setUp(() async {
    analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    await getIt.reset();
    getIt.registerSingleton<AnalyticsService>(analytics);
  });

  tearDown(() async => getIt.reset());

  final accepted = [
    ownerBid('b1', 'ACCEPTED', departureDate: DateTime(2099, 12, 18)),
  ];
  final departing = ownerTrip(
    trackingActive: true,
    parcelsSummary: const TripParcelsSummary(
      count: 1,
      totalKg: 3,
      netAmount: 30,
      currency: 'EUR',
    ),
  );

  final sheets = <(String, AnnouncementModel, List<BidModel>, _Open)>[
    (
      'trip-owner/todo-presence',
      ownerTrip(),
      accepted,
      (context, trip, bids) => openTripTodoParcelsSheet(
        context,
        trip,
        TripTodoKind.presence,
        source: TripTodoSource.card,
        bids: bids,
      ),
    ),
    (
      'trip-owner/todo-depart',
      departing,
      accepted,
      (context, trip, bids) => openTripTodoSheet(
        context,
        trip,
        TripTodoKind.depart,
        source: TripTodoSource.card,
        bids: bids,
      ),
    ),
    (
      'trip-owner/todo-addCard',
      ownerTrip(methods: const {BidPaymentMethod.cash}),
      const <BidModel>[],
      (context, trip, bids) => openTripTodoSheet(
        context,
        trip,
        TripTodoKind.addCard,
        source: TripTodoSource.card,
        bids: bids,
      ),
    ),
    (
      'trip-owner/todo-all',
      departing,
      accepted,
      (context, trip, bids) => openTripTodoListSheet(
        context,
        trip,
        views: TodoTileViewLog(),
        bids: bids,
      ),
    ),
  ];

  for (final (name, trip, bids, open) in sheets) {
    testWidgets('$name se construit avec le cubit des colis hors Yadony', (
      tester,
    ) async {
      final announcement = MockAnnouncementBloc();
      whenListen(
        announcement,
        const Stream<AnnouncementState>.empty(),
        initialState: AnnouncementDetailLoaded(trip),
      );
      final bidBloc = MockBidBloc();
      whenListen(
        bidBloc,
        const Stream<BidState>.empty(),
        initialState: BidListLoaded(bids),
      );
      final depart = _MockDepart();
      whenListen(
        depart,
        const Stream<TripDepartState>.empty(),
        initialState: const TripDepartState(),
      );
      // Au repos, comme sur la route tant que la fonction est éteinte.
      final external = TripExternalParcelsCubit(_MockRepository(), analytics);
      addTearDown(external.close);

      await pumpTripOwnerScreen(
        tester,
        announcement: announcement,
        bids: bidBloc,
        body: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<StripeAccountBloc>.value(
              value: stubStripeAccountBloc(),
            ),
            BlocProvider<TripDepartCubit>.value(value: depart),
            BlocProvider<TripExternalParcelsCubit>.value(value: external),
          ],
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(open(context, trip, bids)),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      // La feuille est restée ouverte, avec sa croix.
      final close = find.byTooltip('Fermer');
      expect(close, findsOneWidget);
      expect(sheetRouteName(tester, close), '/sheet/$name');
    });
  }
}
