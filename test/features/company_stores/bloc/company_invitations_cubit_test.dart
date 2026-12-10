import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/company_invitations_cubit.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _kone = CompanyInvitationModel(
  linkId: 'l1',
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeName: 'Abidjan, Cocody',
);
const _diallo = CompanyInvitationModel(
  linkId: 'l2',
  companyName: 'Diallo Fret',
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  CompanyInvitationsCubit build() => CompanyInvitationsCubit(repo, analytics);

  test('old_back_without_role_defaults_to_traveler_label', () {
    final model = CompanyInvitationModel.fromJson(const {
      'id': 'l9',
      'companyId': 'c9',
      'companyName': 'Ancienne Société',
      'status': 'INVITED',
      'invitedAt': '2026-11-30T10:00:00Z',
    });
    expect(model.linkId, 'l9');
    expect(model.role, 'TRAVELER');
    expect(model.isStorekeeper, isFalse);
    expect(model.storeName, isNull);
  });

  blocTest<CompanyInvitationsCubit, CompanyInvitationsState>(
    'invitation_banner_shows_pending_count : liste lue, bannière mesurée',
    setUp: () => when(
      () => repo.listInvitations(),
    ).thenAnswer((_) async => [_kone, _diallo]),
    build: build,
    act: (c) => c.load(trackBanner: true),
    expect: () => [
      const CompanyInvitationsState(
        status: CompanyInvitationsStatus.loaded,
        invitations: [_kone, _diallo],
      ),
    ],
    verify: (c) {
      expect(c.state.count, 2);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInvitationBannerShown,
          properties: {'count': 2},
        ),
      ).called(1);
    },
  );

  blocTest<CompanyInvitationsCubit, CompanyInvitationsState>(
    'back ancien (404) : rien à afficher, rien mesuré',
    setUp: () => when(
      () => repo.listInvitations(),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    act: (c) => c.load(trackBanner: true),
    expect: () => [
      const CompanyInvitationsState(status: CompanyInvitationsStatus.hidden),
    ],
    verify: (_) => verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ),
  );

  blocTest<CompanyInvitationsCubit, CompanyInvitationsState>(
    'accept_refuse_update_state',
    setUp: () {
      when(
        () => repo.listInvitations(),
      ).thenAnswer((_) async => [_kone, _diallo]);
      when(() => repo.acceptInvitation('l1')).thenAnswer((_) async {});
      when(() => repo.refuseInvitation('l2')).thenAnswer((_) async {});
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.answer('l1', accept: true);
      await c.answer('l2', accept: false);
    },
    skip: 1,
    expect: () => [
      const CompanyInvitationsState(
        status: CompanyInvitationsStatus.loaded,
        invitations: [_kone, _diallo],
        busyId: 'l1',
      ),
      const CompanyInvitationsState(
        status: CompanyInvitationsStatus.loaded,
        invitations: [_diallo],
        answered: CompanyInvitationAnswer.accepted,
        answerId: 1,
      ),
      const CompanyInvitationsState(
        status: CompanyInvitationsStatus.loaded,
        invitations: [_diallo],
        busyId: 'l2',
        answered: CompanyInvitationAnswer.accepted,
        answerId: 1,
      ),
      const CompanyInvitationsState(
        status: CompanyInvitationsStatus.loaded,
        answered: CompanyInvitationAnswer.refused,
        answerId: 2,
      ),
    ],
    verify: (_) {
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInvitationAnswered,
          properties: {'answer': 'accepted', 'role': 'storekeeper'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyInvitationAnswered,
          properties: {'answer': 'refused', 'role': 'traveler'},
        ),
      ).called(1);
    },
  );

  blocTest<CompanyInvitationsCubit, CompanyInvitationsState>(
    'réponse refusée : invitation gardée, erreur signalée',
    setUp: () {
      when(() => repo.listInvitations()).thenAnswer((_) async => [_kone]);
      when(
        () => repo.acceptInvitation('l1'),
      ).thenThrow(const ConflictException('x', code: 'company-member-state'));
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.answer('l1', accept: true);
    },
    skip: 2,
    expect: () => [
      isA<CompanyInvitationsState>()
          .having((s) => s.invitations, 'invitations', [_kone])
          .having((s) => s.busyId, 'busyId', isNull)
          .having((s) => s.error?.code, 'error', 'company-member-state')
          .having((s) => s.errorId, 'errorId', 1),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyInvitationAnswerFailed,
        properties: {'action': 'accept', 'error_code': 'company-member-state'},
      ),
    ).called(1),
  );

  for (final code in ['company-member-state', 'company-member-not-found']) {
    blocTest<CompanyInvitationsCubit, CompanyInvitationsState>(
      '$code : la liste est relue',
      setUp: () {
        var calls = 0;
        when(() => repo.listInvitations()).thenAnswer((_) async {
          calls++;
          return calls == 1 ? [_kone, _diallo] : [_diallo];
        });
        when(
          () => repo.acceptInvitation('l1'),
        ).thenThrow(ConflictException('x', code: code));
      },
      build: build,
      act: (c) async {
        await c.load();
        await c.answer('l1', accept: true);
      },
      verify: (c) {
        verify(() => repo.listInvitations()).called(2);
        expect(c.state.invitations, [_diallo]);
        expect(c.state.error?.code, code);
      },
    );
  }
}
