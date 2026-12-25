import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/package_request/bloc/negotiation_filter_cubit.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/presentation/screens/shared/my_negotiations_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockRequestListBloc
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

class _MockTripListBloc
    extends MockBloc<BidNegotiationListEvent, BidNegotiationListState>
    implements BidNegotiationListBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _kSettle = Duration(milliseconds: 600);

NegotiationThread _thread({
  NegotiationThreadStatus status = NegotiationThreadStatus.open,
  String? travelerName = 'Mamadou Diallo',
  DateTime? lastActivityAt,
}) => NegotiationThread(
  id: 't-1',
  packageRequestId: 'pr-1',
  travelerId: 'tr-1',
  travelerTravelDate: DateTime(2026, 6, 15),
  travelerAvailableKg: 10,
  status: status,
  currentPriceEur: 45,
  roundsCount: 2,
  lastActivityAt: lastActivityAt ?? DateTime(2026, 5, 10),
  createdAt: DateTime(2026, 5, 10),
  messages: const [],
  travelerName: travelerName,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  weightKg: 5,
);

BidNegotiationSummary _summary({
  String bidId = 'bid-1',
  String status = 'NEGOTIATING',
  String? counterparty = 'Awa Diop',
  DateTime? updatedAt,
  bool myTurn = false,
  bool hasUnread = false,
  String? role,
}) => BidNegotiationSummary(
  bidId: bidId,
  announcementId: 'ann-1',
  status: status,
  myTurn: myTurn,
  hasUnread: hasUnread,
  role: role,
  round: 2,
  proposedGrossEur: 42,
  counterpartyName: counterparty,
  departureCity: 'Lyon',
  arrivalCity: 'Abidjan',
  updatedAt: updatedAt ?? DateTime(2026, 5, 20),
);

void main() {
  late _MockRequestListBloc requestBloc;
  late _MockTripListBloc tripBloc;
  late _MockAuthBloc authBloc;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(const NegotiationListFetchRequested());
    registerFallbackValue(const BidNegotiationListFetchRequested());
  });

  setUp(() {
    requestBloc = _MockRequestListBloc();
    tripBloc = _MockTripListBloc();
    authBloc = _MockAuthBloc();

    when(() => requestBloc.state).thenReturn(NegotiationListState());
    when(
      () => requestBloc.stream,
    ).thenAnswer((_) => const Stream<NegotiationListState>.empty());
    when(() => tripBloc.state).thenReturn(const BidNegotiationListState());
    when(
      () => tripBloc.stream,
    ).thenAnswer((_) => const Stream<BidNegotiationListState>.empty());
    when(() => authBloc.state).thenReturn(
      const AuthAuthenticated(
        UserModel(
          id: 'sender-1',
          roles: ['SENDER'],
          kycStatus: 'VERIFIED',
          status: 'ACTIVE',
        ),
      ),
    );
    when(
      () => authBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());

    if (!getIt.isRegistered<NegotiationFilterCubit>()) {
      getIt.registerFactory<NegotiationFilterCubit>(
        () => NegotiationFilterCubit(),
      );
    }
  });

  tearDown(() async {
    if (getIt.isRegistered<NegotiationFilterCubit>()) {
      await getIt.unregister<NegotiationFilterCubit>();
    }
  });

  Widget wrap() => MaterialApp(
    theme: AppTheme.light(),
    home: MultiBlocProvider(
      providers: [
        BlocProvider<NegotiationListBloc>.value(value: requestBloc),
        BlocProvider<BidNegotiationListBloc>.value(value: tripBloc),
        BlocProvider<AuthBloc>.value(value: authBloc),
      ],
      child: const Scaffold(body: MyNegotiationsBody()),
    ),
  );

  void loadBoth({
    List<NegotiationThread> threads = const [],
    List<BidNegotiationSummary> summaries = const [],
  }) {
    when(() => requestBloc.state).thenReturn(
      NegotiationListState(
        status: NegotiationListStatus.loaded,
        threads: threads,
      ),
    );
    when(() => tripBloc.state).thenReturn(
      BidNegotiationListState(
        status: BidNegotiationListStatus.loaded,
        summaries: summaries,
      ),
    );
  }

  Future<void> pumpBody(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap());
    await tester.pump(_kSettle);
  }

  testWidgets('les deux sources apparaissent dans la meme liste', (
    tester,
  ) async {
    loadBoth(threads: [_thread()], summaries: [_summary()]);
    await pumpBody(tester);

    expect(find.text('Mamadou Diallo'), findsOneWidget);
    expect(find.text('Awa Diop'), findsOneWidget);
  });

  testWidgets('chaque carte porte son marqueur de source', (tester) async {
    loadBoth(threads: [_thread()], summaries: [_summary()]);
    await pumpBody(tester);

    expect(find.text('Demande'), findsOneWidget);
    expect(find.text('Trajet'), findsOneWidget);
  });

  testWidgets('les compteurs des chips comptent les deux sources', (
    tester,
  ) async {
    loadBoth(
      threads: [
        _thread(),
        _thread(status: NegotiationThreadStatus.rejected),
      ],
      summaries: [
        _summary(),
        _summary(bidId: 'bid-2', status: 'REJECTED'),
      ],
    );
    await pumpBody(tester);

    expect(find.text('Toutes (4)'), findsOneWidget);
    expect(find.text('En cours (2)'), findsOneWidget);
    expect(find.text('Terminées (2)'), findsOneWidget);
  });

  testWidgets('l etat vide ne s affiche que si les deux sources sont vides', (
    tester,
  ) async {
    loadBoth(summaries: [_summary()]);
    await pumpBody(tester);

    expect(find.text('Aucune négociation'), findsNothing);
    expect(find.text('Awa Diop'), findsOneWidget);
  });

  // Les deux cartes partagent un chassis : meme estompage des fils termines,
  // meme mise en avant des non-lus. Ce test tient les deux sources ensemble,
  // pour qu extraire le chassis ne puisse pas en desservir une seule.
  testWidgets('un fil termine est estompe, quelle que soit sa source', (
    tester,
  ) async {
    loadBoth(
      threads: [_thread(status: NegotiationThreadStatus.rejected)],
      summaries: [_summary(status: 'REJECTED')],
    );
    await pumpBody(tester);

    List<double> opacitiesAbove(String name) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(name), matching: find.byType(Opacity)),
        )
        .map((o) => o.opacity)
        .toList();

    expect(opacitiesAbove('Mamadou Diallo'), contains(0.65));
    expect(opacitiesAbove('Awa Diop'), contains(0.65));
  });

  testWidgets('un fil actif n est pas estompe, quelle que soit sa source', (
    tester,
  ) async {
    loadBoth(threads: [_thread()], summaries: [_summary()]);
    await pumpBody(tester);

    List<double> opacitiesAbove(String name) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(name), matching: find.byType(Opacity)),
        )
        .map((o) => o.opacity)
        .toList();

    expect(opacitiesAbove('Mamadou Diallo'), isNot(contains(0.65)));
    expect(opacitiesAbove('Awa Diop'), isNot(contains(0.65)));
  });

  testWidgets('un fil de trajet non lu reste ouvrable par sa cle', (
    tester,
  ) async {
    loadBoth(summaries: [_summary()]);
    await pumpBody(tester);

    expect(find.byKey(const Key('trip-nego-card-bid-1')), findsOneWidget);
  });

  testWidgets('la liste reste triee par activite la plus recente', (
    tester,
  ) async {
    loadBoth(
      threads: [_thread(lastActivityAt: DateTime(2026, 5, 10))],
      summaries: [_summary(updatedAt: DateTime(2026, 5, 25))],
    );
    await pumpBody(tester);

    final tripY = tester.getTopLeft(find.text('Awa Diop')).dy;
    final requestY = tester.getTopLeft(find.text('Mamadou Diallo')).dy;
    expect(tripY, lessThan(requestY));
  });

  // FLUTTER-BM : la carte de trajet se lit comme celle d'une demande.
  group('carte de trajet enrichie', () {
    testWidgets('en cours, à moi de jouer : pastilles, montant accentué', (
      tester,
    ) async {
      loadBoth(summaries: [_summary(myTurn: true)]);
      await pumpBody(tester);

      expect(find.text('En cours'), findsOneWidget);
      expect(find.text('À vous de jouer'), findsOneWidget);
      final amount = tester.widget<Text>(
        find.byKey(const Key('trip-nego-amount-bid-1')),
      );
      expect(amount.style?.color, AppTheme.light().colorScheme.primary);
      expect(find.byType(DonyAvatar), findsWidgets);
    });

    testWidgets('en cours, tour de l autre : nom de l interlocuteur', (
      tester,
    ) async {
      loadBoth(summaries: [_summary()]);
      await pumpBody(tester);

      expect(find.text('Au tour de Awa Diop'), findsOneWidget);
      expect(find.text('À vous de jouer'), findsNothing);
    });

    testWidgets('non lu : pastille NOUVEAU', (tester) async {
      loadBoth(summaries: [_summary(hasUnread: true)]);
      await pumpBody(tester);

      expect(find.byKey(const Key('trip-nego-new-bid-1')), findsOneWidget);
    });

    testWidgets('accord à payer : pastille PAIEMENT, plus de tour à jouer', (
      tester,
    ) async {
      loadBoth(summaries: [_summary(status: 'AWAITING_PAYMENT')]);
      await pumpBody(tester);

      expect(find.text('Paiement'), findsOneWidget);
      expect(find.text('Au tour de Awa Diop'), findsNothing);
    });

    testWidgets('espèces : pastille FRAIS', (tester) async {
      loadBoth(summaries: [_summary(status: 'PENDING')]);
      await pumpBody(tester);

      expect(find.text('Frais'), findsOneWidget);
    });

    testWidgets('accepté : pastille ACCEPTÉE', (tester) async {
      loadBoth(summaries: [_summary(status: 'ACCEPTED')]);
      await pumpBody(tester);

      expect(find.text('Acceptée'), findsOneWidget);
    });

    // Le serveur renvoie le statut brut du colis : payé, remis ou en route, il
    // se lisait « Terminé », comme une négociation ratée.
    for (final status in [
      'PAYMENT_ESCROWED',
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
      'DELIVERED',
      'COMPLETED',
    ]) {
      testWidgets('colis $status : pastille ACCEPTÉE', (tester) async {
        loadBoth(summaries: [_summary(status: status)]);
        await pumpBody(tester);

        expect(find.text('Acceptée'), findsOneWidget);
        expect(find.text('Terminé'), findsNothing);
      });
    }

    testWidgets('terminé : pastille TERMINÉ', (tester) async {
      loadBoth(summaries: [_summary(status: 'NEGOTIATION_CLOSED')]);
      await pumpBody(tester);

      expect(find.text('Terminé'), findsOneWidget);
    });

    testWidgets('voyageur : aucun montant brut sur la carte', (tester) async {
      loadBoth(summaries: [_summary(role: 'TRAVELER', myTurn: true)]);
      await pumpBody(tester);

      expect(find.byKey(const Key('trip-nego-amount-bid-1')), findsNothing);
      expect(find.text('À vous de jouer'), findsOneWidget);
    });
  });
}
