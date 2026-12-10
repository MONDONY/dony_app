import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/external_parcels/bloc/my_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/screens/shipment_list_screen.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/mock_analytics_backend.dart';
import '../../../helpers/recording_url_launcher.dart';

/// Puce de filtre rapide (« En attente » est aussi le badge des cartes).
Finder _chip(String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is StatusChipsRow),
  matching: find.text(text),
);

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements ExternalParcelRepository {}

BidModel _bid(String status, String arrivee, {DateTime? departureDate}) =>
    BidModel(
      id: 'b_$arrivee',
      announcementId: 'a1',
      senderId: 's1',
      status: status,
      departureCity: 'Paris',
      arrivalCity: arrivee,
      departureDate: departureDate,
      createdAt: DateTime(2026, 5),
      updatedAt: DateTime(2026, 5),
    );

MyExternalParcel _external(
  String id, {
  String arrivalCity = 'Dakar',
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  ExternalParcelRole role = ExternalParcelRole.sender,
  String? counterpart = 'Khady',
}) => MyExternalParcel(
  id: id,
  trackingNumber: 'DON-HY-$id',
  role: role,
  status: status,
  departureCity: 'Lyon',
  arrivalCity: arrivalCity,
  departureAt: DateTime.utc(2026, 12, 20, 10),
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  counterpartFirstName: counterpart,
  travelerFirstName: 'Ibrahima',
  trackingUrl: 'https://yadony.com/t/$id',
  steps: const [],
);

void main() {
  late _MockBidBloc bidBloc;
  late _MockPaymentBloc paymentBloc;
  late _MockAnalytics analytics;
  late _MockRepository repository;
  late MockAnalyticsBackend backend;
  late RecordingUrlLauncher launcher;
  late EnvoisRefreshNotifier notifier;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    registerFallbackValue(const BidMyListAutoRefreshRequested());
  });

  setUp(() {
    bidBloc = _MockBidBloc();
    paymentBloc = _MockPaymentBloc();
    whenListen<PaymentState>(
      paymentBloc,
      const Stream<PaymentState>.empty(),
      initialState: const PaymentInitial(),
    );
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
    launcher = RecordingUrlLauncher();
    notifier = EnvoisRefreshNotifier();
    DonySnackbar.clearDedup();
    getIt.registerFactory(() => ShipmentFilterCubit(analytics));
    getIt.registerLazySingleton<EnvoisRefreshNotifier>(() => notifier);
    getIt.registerLazySingleton<ExternalUrlLauncher>(
      () => ExternalUrlLauncher(launcher: launcher),
    );
  });

  tearDown(() => getIt.reset());

  AnalyticsService enabledAnalytics() {
    final service = makeEnabledAnalytics(backend);
    unawaited(service.onConfigured());
    return service;
  }

  void bids(List<BidModel> list) => whenListen(
    bidBloc,
    Stream<BidState>.fromIterable([BidListLoaded(list)]),
    initialState: BidListLoaded(list),
  );

  /// Monte la liste. [withCubit] faux : aucun cubit au-dessus (écran monté
  /// hors de Mes colis, comme les tests historiques).
  Future<MyExternalParcelsCubit?> pump(
    WidgetTester tester, {
    bool withCubit = true,
    Locale locale = const Locale('fr'),
    double width = 800,
  }) async {
    tester.view.physicalSize = Size(width, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = withCubit
        ? MyExternalParcelsCubit(repository, enabledAnalytics())
        : null;
    addTearDown(() => cubit?.close());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<PaymentBloc>.value(value: paymentBloc),
            if (cubit != null)
              BlocProvider<MyExternalParcelsCubit>.value(value: cubit),
          ],
          child: const ShipmentListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  group('colis hors Yadony mêlés aux colis Yadony', () {
    testWidgets('la carte hors Yadony apparaît avec les colis Yadony', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => [_external('x1')]);

      await pump(tester);

      expect(find.text('Bamako'), findsOneWidget);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      expect(find.byType(ExternalBadge), findsOneWidget);
      expect(find.text('Dakar'), findsOneWidget);
      expect(find.text('Pour Khady'), findsOneWidget);
    });

    testWidgets('sans aucun colis Yadony, les colis hors Yadony remplacent '
        'l\'état vide', (tester) async {
      bids(const []);
      when(() => repository.mine()).thenAnswer((_) async => [_external('x1')]);

      await pump(tester);

      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      expect(find.text('Rechercher un trajet'), findsNothing);
    });

    testWidgets('« Livrés » ne garde que les livrés des deux sortes', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako'), _bid('COMPLETED', 'Abidjan')]);
      when(() => repository.mine()).thenAnswer(
        (_) async => [
          _external('open'),
          _external(
            'done',
            arrivalCity: 'Conakry',
            status: ExternalParcelStatus.delivered,
          ),
        ],
      );
      await pump(tester);
      expect(find.byType(ExternalShipmentCard), findsNWidgets(2));

      await tester.tap(find.text('Livrés'));
      await tester.pumpAndSettle();

      expect(find.text('Abidjan'), findsOneWidget);
      expect(find.text('Conakry'), findsOneWidget);
      expect(find.text('Dakar'), findsNothing);
      expect(find.text('Bamako'), findsNothing);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
    });

    testWidgets('« En cours » garde les colis hors Yadony ouverts', (
      tester,
    ) async {
      bids([_bid('COMPLETED', 'Abidjan')]);
      when(() => repository.mine()).thenAnswer(
        (_) async => [
          _external('open'),
          _external(
            'done',
            arrivalCity: 'Conakry',
            status: ExternalParcelStatus.delivered,
          ),
        ],
      );
      await pump(tester);

      await tester.tap(find.text('En cours'));
      await tester.pumpAndSettle();

      expect(find.text('Dakar'), findsOneWidget);
      expect(find.text('Conakry'), findsNothing);
      expect(find.text('Abidjan'), findsNothing);
    });

    testWidgets('« À venir » : aucun colis hors Yadony (ni attente ni '
        'paiement)', (tester) async {
      bids([_bid('PENDING', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => [_external('x1')]);
      await pump(tester);

      await tester.tap(_chip('En attente'));
      await tester.pumpAndSettle();

      expect(find.text('Bamako'), findsOneWidget);
      expect(find.byType(ExternalShipmentCard), findsNothing);
    });

    testWidgets('la recherche trouve aussi un colis hors Yadony', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(
        () => repository.mine(),
      ).thenAnswer((_) async => [_external('x1', counterpart: 'Moussa')]);
      await pump(tester);

      await tester.enterText(find.byType(TextField).first, 'moussa');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      expect(find.text('Bamako'), findsNothing);
    });

    testWidgets('colis hors Yadony seul filtré à vide : « aucun résultat » '
        'comme pour les autres', (tester) async {
      bids(const []);
      when(() => repository.mine()).thenAnswer((_) async => [_external('x1')]);
      await pump(tester);

      await tester.tap(find.text('Livrés'));
      await tester.pumpAndSettle();

      expect(find.byType(ExternalShipmentCard), findsNothing);
      expect(find.text('Réinitialiser'), findsOneWidget);
    });

    testWidgets('360 dp en français et en anglais : aucun débordement', (
      tester,
    ) async {
      AppL10n.debugEnglishEnabled = true;
      addTearDown(() => AppL10n.debugEnglishEnabled = null);
      bids(const []);
      when(() => repository.mine()).thenAnswer(
        (_) async => [
          _external(
            'x1',
            role: ExternalParcelRole.recipient,
            counterpart: 'Moussa',
          ),
        ],
      );
      await pump(tester, locale: const Locale('en'), width: 360);
      expect(find.text('From Moussa'), findsOneWidget);
      // L'anglais est le plus long : la frise (étapes) tient dans la carte.
      expect(tester.takeException(), isNull);
    });
  });

  group('feuille de détail', () {
    testWidgets('toucher la carte ouvre la feuille, « Ouvrir le suivi » '
        'ouvre le navigateur', (tester) async {
      installUrlLauncher(launcher, addTearDown);
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => [_external('x1')]);
      await pump(tester);

      await tester.tap(find.byType(ExternalShipmentCard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Colis hors Yadony'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('external-shipment-open-tracking')),
      );
      await tester.pumpAndSettle();
      expect(launcher.urls, ['https://yadony.com/t/x1']);
    });
  });

  group('drapeau éteint ou lecture en échec : Mes colis reste identique', () {
    testWidgets('404 feature-disabled : liste Yadony seule, aucun message', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenThrow(const NotFoundException());

      final cubit = await pump(tester);

      expect(cubit!.state.isUnavailable, isTrue);
      expect(find.text('Bamako'), findsOneWidget);
      expect(find.byType(ExternalShipmentCard), findsNothing);
      expect(find.byType(ExternalBadge), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('indisponible'), findsNothing);
      expect(find.textContaining('Yadony'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('404 et aucun colis Yadony : l\'état vide d\'avant', (
      tester,
    ) async {
      bids(const []);
      when(() => repository.mine()).thenThrow(const NotFoundException());

      await pump(tester);

      expect(find.byType(ExternalShipmentCard), findsNothing);
      expect(find.text('Rechercher un trajet'), findsOneWidget);
    });

    testWidgets('échec de lecture : aucun message, la liste Yadony reste', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(
        () => repository.mine(),
      ).thenThrow(const NetworkException('hors ligne'));

      await pump(tester);

      expect(find.text('Bamako'), findsOneWidget);
      expect(find.byType(ExternalShipmentCard), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans cubit au-dessus : rendu historique, aucune erreur', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);

      await pump(tester, withCubit: false);

      expect(find.text('Bamako'), findsOneWidget);
      verifyNever(() => repository.mine());
      expect(tester.takeException(), isNull);
    });

    testWidgets('lecture encore en cours : rendu historique', (tester) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      final never = Completer<List<MyExternalParcel>>();
      when(() => repository.mine()).thenAnswer((_) => never.future);

      tester.view.physicalSize = const Size(360, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = MyExternalParcelsCubit(repository, enabledAnalytics());
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<BidBloc>.value(value: bidBloc),
              BlocProvider<PaymentBloc>.value(value: paymentBloc),
              BlocProvider<MyExternalParcelsCubit>.value(value: cubit),
            ],
            child: const ShipmentListScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Bamako'), findsOneWidget);
      expect(cubit.state.status, MyExternalParcelsStatus.loading);
    });
  });

  group('lecture hors Yadony pas encore arrivée, sans colis Yadony', () {
    /// Monte la liste avec un cubit dont la première lecture reste en attente.
    Future<Completer<List<MyExternalParcel>>> pumpPending(
      WidgetTester tester,
    ) async {
      bids(const []);
      final pending = Completer<List<MyExternalParcel>>();
      when(() => repository.mine()).thenAnswer((_) => pending.future);
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = MyExternalParcelsCubit(repository, enabledAnalytics());
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<BidBloc>.value(value: bidBloc),
              BlocProvider<PaymentBloc>.value(value: paymentBloc),
              BlocProvider<MyExternalParcelsCubit>.value(value: cubit),
            ],
            child: const ShipmentListScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return pending;
    }

    testWidgets('chargement, jamais l\'écran vide, puis la liste reçue', (
      tester,
    ) async {
      final pending = await pumpPending(tester);

      expect(find.byType(DonyUserCardSkeleton), findsWidgets);
      expect(find.text('Rechercher un trajet'), findsNothing);
      expect(find.byType(ExternalShipmentCard), findsNothing);

      pending.complete([_external('x1')]);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(DonyUserCardSkeleton), findsNothing);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      expect(find.text('Rechercher un trajet'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('puis 404 : l\'écran vide habituel s\'affiche', (tester) async {
      final pending = await pumpPending(tester);
      expect(find.byType(DonyUserCardSkeleton), findsWidgets);

      pending.completeError(const NotFoundException());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(DonyUserCardSkeleton), findsNothing);
      expect(find.text('Rechercher un trajet'), findsOneWidget);
      // Fonction éteinte : ni message d'échec ni bouton « Réessayer ».
      expect(find.text('Réessayer'), findsNothing);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsNothing,
      );
    });

    testWidgets('puis lecture vide : l\'écran vide habituel s\'affiche', (
      tester,
    ) async {
      final pending = await pumpPending(tester);

      pending.complete(const []);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(DonyUserCardSkeleton), findsNothing);
      expect(find.text('Rechercher un trajet'), findsOneWidget);
    });
  });

  group('échec de lecture sans colis Yadony', () {
    testWidgets('jamais de liste reçue (drapeau éteint, délai dépassé, 5xx) : '
        "l'ancien état vide, sans message ni « Réessayer »", (tester) async {
      bids(const []);
      when(
        () => repository.mine(),
      ).thenThrow(const NetworkException('hors ligne'));

      await pump(tester);

      expect(find.text('Rechercher un trajet'), findsOneWidget);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('external-shipment-load-retry')),
        findsNothing,
      );
      expect(
        find.text("Vos colis hors Yadony n'ont pas pu être chargés."),
        findsNothing,
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('après une liste déjà reçue : un message discret et '
        '« Réessayer » qui relance la lecture', (tester) async {
      bids(const []);
      var calls = 0;
      when(() => repository.mine()).thenAnswer((_) async {
        calls++;
        if (calls == 1) return const <MyExternalParcel>[];
        if (calls == 2) throw const NetworkException('hors ligne');
        return [_external('x1')];
      });

      await pump(tester);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsNothing,
      );

      notifier.requestRefresh();
      await tester.pumpAndSettle();

      expect(find.text('Rechercher un trajet'), findsOneWidget);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsOneWidget,
      );
      expect(
        find.text("Vos colis hors Yadony n'ont pas pu être chargés."),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.byKey(const Key('external-shipment-load-retry')));
      await tester.pumpAndSettle();

      expect(calls, 3);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsNothing,
      );
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('avec des colis Yadony, l\'échec reste silencieux', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(
        () => repository.mine(),
      ).thenThrow(const NetworkException('hors ligne'));

      await pump(tester);

      expect(find.text('Bamako'), findsOneWidget);
      expect(
        find.byKey(const Key('external-shipment-load-failed')),
        findsNothing,
      );
    });

    testWidgets('360 dp en français et en anglais : message et bouton '
        'sans débordement', (tester) async {
      AppL10n.debugEnglishEnabled = true;
      addTearDown(() => AppL10n.debugEnglishEnabled = null);
      bids(const []);

      for (final locale in const [Locale('fr'), Locale('en')]) {
        var calls = 0;
        when(() => repository.mine()).thenAnswer((_) async {
          calls++;
          if (calls == 1) return const <MyExternalParcel>[];
          throw const NetworkException('hors ligne');
        });
        // Écran neuf à chaque langue : l'ancien garderait son cubit fermé.
        await tester.pumpWidget(const SizedBox());
        await pump(tester, locale: locale, width: 360);
        notifier.requestRefresh();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('external-shipment-load-failed')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: locale.languageCode);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('relecture', () {
    testWidgets('lue à l\'ouverture', (tester) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => const []);
      await pump(tester);
      verify(() => repository.mine()).called(1);
    });

    testWidgets('relue quand un push demande le rafraîchissement', (
      tester,
    ) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      var calls = 0;
      when(() => repository.mine()).thenAnswer((_) async {
        calls++;
        return calls == 1 ? const [] : [_external('x1')];
      });
      await pump(tester);
      expect(find.byType(ExternalShipmentCard), findsNothing);

      notifier.requestRefresh();
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      // Draine les animations d'entrée de la liste (flutter_animate).
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('relue au retour au premier plan', (tester) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => const []);
      await pump(tester);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();

      verify(() => repository.mine()).called(2);
    });

    testWidgets('tirer pour rafraîchir relit les deux listes', (tester) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenAnswer((_) async => const []);
      await pump(tester);

      await tester.fling(find.text('Bamako'), const Offset(0, 500), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      verify(() => repository.mine()).called(2);
      verify(
        () => bidBloc.add(any(that: isA<BidMyListAutoRefreshRequested>())),
      ).called(greaterThanOrEqualTo(2));
    });

    testWidgets('fonction indisponible : les rafraîchissements automatiques '
        'ne rappellent pas le serveur', (tester) async {
      bids([_bid('ACCEPTED', 'Bamako')]);
      when(() => repository.mine()).thenThrow(const NotFoundException());
      await pump(tester);

      notifier.requestRefresh();
      await tester.pumpAndSettle();

      verify(() => repository.mine()).called(1);
    });
  });
}
