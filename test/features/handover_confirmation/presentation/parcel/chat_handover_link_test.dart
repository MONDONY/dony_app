import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/presentation/parcel/chat_handover_link.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';
import '../../helpers/pending_fakes.dart';

ConversationModel _conversation({
  String role = 'Voyageur',
  String? parcelStatus = 'ACCEPTED',
  String kind = ConversationModel.kindSenderTraveler,
  String name = 'Moussa Diallo',
}) => ConversationModel(
  id: 'c1',
  bidId: 'b1',
  firestoreConversationId: 'conv_b1',
  otherParticipant: ParticipantModel(id: 'u2', name: name, role: role),
  kind: kind,
  parcelStatus: parcelStatus,
);

void main() {
  late MockHandoverDeclarationRepository repository;
  late MockPendingConfirmationBloc pending;

  setUpAll(() async {
    await loadAppFonts();
    setUpPendingFakes();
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
    WidgetTester tester,
    ConversationModel conversation, {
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
        home: Scaffold(
          body: Column(
            children: [ChatHandoverLink(conversation: conversation)],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final link = find.byKey(const ValueKey('chat-handover-link'));

  testWidgets('visible_pour_l_expediteur_d_un_colis_accepte', (tester) async {
    await pump(tester, _conversation());
    expect(link, findsOneWidget);
    expect(find.text('Colis remis à Moussa ?'), findsOneWidget);
    await tester.tap(link);
    await tester.pumpAndSettle();
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.pendingAskHandoverYes));
    await tester.pumpAndSettle();
    verify(() => repository.declare('b1', DeclareAction.handedOver)).called(1);
    expect(find.text(l.parcelDeclarationSent('Moussa')), findsOneWidget);
    expect(link, findsNothing);
  });

  testWidgets('masque_pour_le_voyageur', (tester) async {
    await pump(tester, _conversation(role: 'Expéditeur'));
    expect(link, findsNothing);
  });

  testWidgets('masque_apres_la_remise', (tester) async {
    await pump(tester, _conversation(parcelStatus: 'HANDED_OVER'));
    expect(link, findsNothing);
  });

  testWidgets('masque dans une conversation avec le destinataire', (
    tester,
  ) async {
    await pump(
      tester,
      _conversation(kind: ConversationModel.kindRecipientTraveler),
    );
    expect(link, findsNothing);
  });

  testWidgets('masque_si_indisponible', (tester) async {
    when(() => pending.state).thenReturn(
      const PendingConfirmationState(
        availability: PendingAvailability.unavailable,
      ),
    );
    await pump(tester, _conversation());
    expect(link, findsNothing);
  });

  test('role_voyageur_reconnu_fr_en', () {
    for (final role in ['Voyageur', 'voyageur', ' TRAVELER ', 'Traveler']) {
      expect(
        ParticipantModel(id: 'u', name: 'n', role: role).isTravelerRole,
        isTrue,
        reason: role,
      );
    }
    for (final role in [null, 'Expéditeur', 'Destinataire', '']) {
      expect(
        ParticipantModel(id: 'u', name: 'n', role: role).isTravelerRole,
        isFalse,
        reason: role,
      );
    }
  });

  testWidgets('lien_sur_une_ligne_360_en', (tester) async {
    await pump(
      tester,
      _conversation(name: 'MAXIMILIENNE DIALLO'),
      locale: AppL10n.en,
    );
    expectLabelsFit(tester);
    expect(find.text('I handed it over'), findsOneWidget);
  });
}
