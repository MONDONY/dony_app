import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/declaration_card.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/bid_fakes.dart';
import '../../helpers/gate_harness.dart';
import '../../helpers/pending_fakes.dart';

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

void main() {
  late MockHandoverDeclarationRepository repository;
  late MockPendingConfirmationBloc pending;
  late _MockBidBloc bidBloc;

  setUpAll(() async {
    await loadAppFonts();
    setUpPendingFakes();
    registerFallbackValue(BidDetailRequested('b'));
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
}
