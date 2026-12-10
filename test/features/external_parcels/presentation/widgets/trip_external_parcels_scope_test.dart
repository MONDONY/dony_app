import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/widgets/trip_external_parcels_scope.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/l10n/generated/app_localizations_fr.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCubit extends MockCubit<TripExternalParcelsState>
    implements TripExternalParcelsCubit {}

class _MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

AnnouncementModel _trip({int? external, double? externalKg}) =>
    AnnouncementModel(
      id: 'trip-1',
      travelerId: 'trav-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 11, 12),
      availableKg: 20,
      totalKg: 20,
      pricePerKg: 7,
      status: 'ACTIVE',
      externalParcelCount: external,
      externalParcelKg: externalKg,
      createdAt: DateTime(2026, 10),
      updatedAt: DateTime(2026, 10),
    );

ExternalParcel _parcel(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.arrived,
}) => ExternalParcel(
  id: id,
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-$id',
  status: status,
  weightKg: 1,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: 'A',
  senderPhone: '+33612345678',
  recipientName: 'B',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('fr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  setUp(DonySnackbar.clearDedup);

  group('TripExternalParcelsBuilder', () {
    testWidgets('sans cubit : état vide et cubit nul', (tester) async {
      TripExternalParcelsState? seen;
      TripExternalParcelsCubit? cubit = _MockCubit();
      await tester.pumpWidget(
        _app(
          TripExternalParcelsBuilder(
            builder: (context, state, c) {
              seen = state;
              cubit = c;
              return const Text('rendu');
            },
          ),
        ),
      );
      expect(find.text('rendu'), findsOneWidget);
      expect(seen, const TripExternalParcelsState());
      expect(cubit, isNull);
    });

    testWidgets('suit le cubit et le donne au builder', (tester) async {
      final cubit = _MockCubit();
      whenListen(
        cubit,
        Stream.fromIterable([
          TripExternalParcelsState(
            status: TripExternalParcelsStatus.loaded,
            parcels: [_parcel('a')],
          ),
        ]),
        initialState: const TripExternalParcelsState(),
      );
      await tester.pumpWidget(
        _app(
          BlocProvider<TripExternalParcelsCubit>.value(
            value: cubit,
            child: TripExternalParcelsBuilder(
              builder: (context, state, c) =>
                  Text('n=${state.parcels.length} ${identical(c, cubit)}'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('n=1 true'), findsOneWidget);
    });

    testWidgets('présente l\'erreur d\'un geste, une fois par erreur', (
      tester,
    ) async {
      final cubit = _MockCubit();
      const error = ConflictException(
        'x',
        code: 'external-parcel-invalid-transition',
      );
      whenListen(
        cubit,
        Stream.fromIterable([
          const TripExternalParcelsState(
            status: TripExternalParcelsStatus.loaded,
            error: error,
            errorVersion: 1,
          ),
        ]),
        initialState: const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
        ),
      );
      await tester.pumpWidget(
        _app(
          BlocProvider<TripExternalParcelsCubit>.value(
            value: cubit,
            child: TripExternalParcelsBuilder(
              builder: (_, _, _) => const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Colis déjà mis à jour'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('un échec de lecture ne montre aucun message', (tester) async {
      final cubit = _MockCubit();
      whenListen(
        cubit,
        Stream.fromIterable([
          const TripExternalParcelsState(
            status: TripExternalParcelsStatus.failure,
            error: OfflineException(),
          ),
        ]),
        initialState: const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
      );
      await tester.pumpWidget(
        _app(
          BlocProvider<TripExternalParcelsCubit>.value(
            value: cubit,
            child: TripExternalParcelsBuilder(
              builder: (_, _, _) => const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final offline = ErrorPresenter.resolve(
        const OfflineException(),
        l10n: AppLocalizationsFr(),
      );
      expect(find.text(offline.title), findsNothing);
      expect(find.text(offline.message), findsNothing);
    });
  });

  group('erreur d\'un geste après une lecture en échec', () {
    testWidgets('est montrée', (tester) async {
      final cubit = _MockCubit();
      whenListen(
        cubit,
        Stream.fromIterable([
          // Lecture en échec : rien à présenter (version inchangée).
          const TripExternalParcelsState(
            status: TripExternalParcelsStatus.failure,
            error: OfflineException(),
          ),
          // Puis un geste refusé : le statut reste « failure », version +1.
          const TripExternalParcelsState(
            status: TripExternalParcelsStatus.failure,
            error: ConflictException(
              'x',
              code: 'external-parcel-invalid-transition',
            ),
            errorVersion: 1,
          ),
        ]),
        initialState: const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
      );
      await tester.pumpWidget(
        _app(
          BlocProvider<TripExternalParcelsCubit>.value(
            value: cubit,
            child: TripExternalParcelsBuilder(
              builder: (_, _, _) => const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Colis déjà mis à jour'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('TripExternalParcelsLoader', () {
    late _MockCubit cubit;
    late _MockAnnouncementBloc announcement;

    setUp(() {
      cubit = _MockCubit();
      announcement = _MockAnnouncementBloc();
      when(() => cubit.load(any())).thenAnswer((_) async {});
    });

    Future<void> mount(
      WidgetTester tester, {
      required AnnouncementState initial,
      Stream<AnnouncementState>? later,
      required TripExternalParcelsState parcels,
    }) async {
      whenListen(
        announcement,
        later ?? const Stream<AnnouncementState>.empty(),
        initialState: initial,
      );
      when(() => cubit.state).thenReturn(parcels);
      await tester.pumpWidget(
        _app(
          MultiBlocProvider(
            providers: [
              BlocProvider<AnnouncementBloc>.value(value: announcement),
              BlocProvider<TripExternalParcelsCubit>.value(value: cubit),
            ],
            child: const TripExternalParcelsLoader(
              announcementId: 'trip-1',
              child: SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('trajet chargé, fonction allumée, cubit au repos : charge', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 2)),
        parcels: const TripExternalParcelsState(),
      );
      verify(() => cubit.load('trip-1')).called(1);
    });

    testWidgets('fonction éteinte (champ absent) : ne charge jamais', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip()),
        later: Stream.value(AnnouncementDetailLoaded(_trip())),
        parcels: const TripExternalParcelsState(),
      );
      verifyNever(() => cubit.load(any()));
    });

    testWidgets('trajet qui arrive après coup : charge à son arrivée', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementLoading(),
        later: Stream.value(AnnouncementDetailLoaded(_trip(external: 0))),
        parcels: const TripExternalParcelsState(),
      );
      verify(() => cubit.load('trip-1')).called(1);
    });

    testWidgets('compteur qui change entre deux fiches : relit la liste', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 1)),
        later: Stream.value(AnnouncementDetailLoaded(_trip(external: 2))),
        parcels: TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
      );
      verify(() => cubit.load('trip-1')).called(1);
    });

    testWidgets('kilos qui changent entre deux fiches : relit la liste', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 1, externalKg: 4)),
        later: Stream.value(
          AnnouncementDetailLoaded(_trip(external: 1, externalKg: 9)),
        ),
        parcels: TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
      );
      verify(() => cubit.load('trip-1')).called(1);
    });

    testWidgets('mêmes compteurs de fiche en fiche : ne relit pas', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 1)),
        later: Stream.fromIterable([
          AnnouncementDetailLoaded(_trip(external: 1)),
          AnnouncementDetailLoaded(_trip(external: 1)),
        ]),
        parcels: TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
          parcels: [_parcel('a')],
        ),
      );
      verifyNever(() => cubit.load(any()));
    });

    testWidgets('un colis annulé (la liste en a plus que le compteur) ne '
        'relance aucune lecture en boucle', (tester) async {
      // Le compteur du back exclut les colis annulés : 1 compté, 2 listés.
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 1, externalKg: 4)),
        later: Stream.fromIterable([
          AnnouncementDetailLoaded(_trip(external: 1, externalKg: 4)),
          AnnouncementDetailLoaded(_trip(external: 1, externalKg: 4)),
          AnnouncementDetailLoaded(_trip(external: 1, externalKg: 4)),
        ]),
        parcels: TripExternalParcelsState(
          status: TripExternalParcelsStatus.loaded,
          parcels: [
            _parcel('a'),
            _parcel('b', status: ExternalParcelStatus.cancelled),
          ],
        ),
      );
      await tester.pump();
      verifyNever(() => cubit.load(any()));
    });

    testWidgets('indisponible (404) : ne boucle pas', (tester) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 3)),
        parcels: const TripExternalParcelsState(
          status: TripExternalParcelsStatus.unavailable,
        ),
      );
      verifyNever(() => cubit.load(any()));
    });

    testWidgets('lecture en cours : n\'en relance pas une autre', (
      tester,
    ) async {
      await mount(
        tester,
        initial: AnnouncementDetailLoaded(_trip(external: 3)),
        parcels: const TripExternalParcelsState(
          status: TripExternalParcelsStatus.loading,
        ),
      );
      verifyNever(() => cubit.load(any()));
    });
  });
}
