import 'package:bloc_test/bloc_test.dart';
import 'package:dony/app/activity_indicators.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTravelerBidsBloc
    extends MockBloc<TravelerBidsEvent, TravelerBidsState>
    implements TravelerBidsBloc {}

class _MockNegotiationListBloc
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

class _MockBidNegotiationListBloc
    extends MockBloc<BidNegotiationListEvent, BidNegotiationListState>
    implements BidNegotiationListBloc {}

class _Probe implements FirebaseSessionProbe {
  const _Probe({required this.real});
  final bool real;
  @override
  bool get hasSession => real;
  @override
  bool get isAnonymous => !real;
  @override
  bool get hasRealSession => real;
}

/// Revue finale du lot 4 bis (I2) : au vrai retour d'arrière-plan, le shell
/// relit en silence les compteurs d'Activités (les mêmes singletons que le
/// hub), sans relire tout le hub ni ses tuiles en squelette. Face ID et le
/// centre de notifications (`inactive` seul) ne relisent rien.
void main() {
  late _MockTravelerBidsBloc travelerBids;
  late _MockNegotiationListBloc requests;
  late _MockBidNegotiationListBloc trips;

  setUpAll(() {
    registerFallbackValue(const TravelerBidsRequested());
    registerFallbackValue(const NegotiationListRefreshRequested());
    registerFallbackValue(const BidNegotiationListRefreshRequested());
  });

  setUp(() {
    travelerBids = _MockTravelerBidsBloc();
    when(() => travelerBids.state).thenReturn(const TravelerBidsInitial());
    requests = _MockNegotiationListBloc();
    when(() => requests.state).thenReturn(NegotiationListState());
    trips = _MockBidNegotiationListBloc();
    when(() => trips.state).thenReturn(const BidNegotiationListState());
    getIt.registerSingleton<BidNegotiationListBloc>(trips);
  });

  tearDown(() => getIt.reset());

  Future<void> pump(WidgetTester tester, {bool realSession = true}) async {
    getIt.registerSingleton<FirebaseSessionProbe>(_Probe(real: realSession));
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TravelerBidsBloc>.value(value: travelerBids),
          BlocProvider<NegotiationListBloc>.value(value: requests),
        ],
        child: const ActivityIndicatorsResumeReload(child: SizedBox.shrink()),
      ),
    );
  }

  void backgroundThenForeground(WidgetTester tester) {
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
  }

  void verifyNoReload() {
    verifyNever(() => travelerBids.add(any()));
    verifyNever(() => requests.add(any()));
    verifyNever(() => trips.add(any()));
  }

  testWidgets('hidden puis resumed : les trois compteurs, en silence', (
    tester,
  ) async {
    await pump(tester);
    verifyNoReload();

    backgroundThenForeground(tester);
    await tester.pump();

    verify(
      () => travelerBids.add(const TravelerBidsRequested(force: true)),
    ).called(1);
    verify(
      () => requests.add(const NegotiationListRefreshRequested()),
    ).called(1);
    verify(
      () => trips.add(const BidNegotiationListRefreshRequested()),
    ).called(1);
    // Jamais les chargements avec squelette.
    verifyNever(() => requests.add(const NegotiationListFetchRequested()));
    verifyNever(() => trips.add(const BidNegotiationListFetchRequested()));
  });

  testWidgets('inactive puis resumed (Face ID, centre de notifications) : '
      'rien', (tester) async {
    await pump(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    verifyNoReload();
  });

  testWidgets('un retour ne relit qu une fois', (tester) async {
    await pump(tester);

    backgroundThenForeground(tester);
    await tester.pump();
    // Puis un simple Face ID : pas de seconde relecture.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    verify(() => trips.add(any())).called(1);
  });

  testWidgets('visiteur sans compte : rien', (tester) async {
    await pump(tester, realSession: false);

    backgroundThenForeground(tester);
    await tester.pump();

    verifyNoReload();
  });
}
