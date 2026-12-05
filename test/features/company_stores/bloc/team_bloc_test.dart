import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _cocody = StoreModel(id: 's1', name: 'Abidjan, Cocody');
const _paris = StoreModel(id: 's2', name: 'Paris 18e');

const _moussa = TeamMemberModel(
  id: 'l1',
  username: 'moussa.d',
  firstName: 'Moussa',
  status: 'ACCEPTED',
);
const _ibrahim = TeamMemberModel(id: 'l2', username: 'ibrahim.k');
const _seydou = TeamMemberModel(
  id: 'l3',
  username: 'seydou.b',
  firstName: 'Seydou',
  status: 'ACCEPTED',
  role: 'STOREKEEPER',
  storeId: 's2',
  storeName: 'Paris 18e',
);
const _awa = TeamMemberModel(
  id: 'l4',
  username: 'awa.s',
  firstName: 'Awa',
  status: 'PENDING_CONFIRMATION',
  role: 'STOREKEEPER',
  storeId: 's1',
  storeName: 'Abidjan, Cocody',
);
const _fanta = TeamMemberModel(
  id: 'l5',
  username: 'fanta.t',
  firstName: 'Fanta',
  status: 'PENDING_CONFIRMATION',
);

const _link = ActiveInviteLinkModel(id: 'k1', role: 'STOREKEEPER');

const _storeNotActive = ConflictException('x', code: 'store-not-active');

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

  void stubList({
    List<TeamMemberModel> members = const [_moussa, _awa, _ibrahim, _seydou],
    List<StoreModel> stores = const [_cocody, _paris],
    List<ActiveInviteLinkModel> links = const [_link],
  }) {
    when(() => repo.listMembers()).thenAnswer((_) async => members);
    when(() => repo.listStores()).thenAnswer((_) async => stores);
    when(() => repo.listInviteLinks()).thenAnswer((_) async => links);
  }

  TeamBloc build() => TeamBloc(repo, analytics);

  TeamState loaded({
    List<TeamMemberModel> members = const [_moussa, _awa, _ibrahim, _seydou],
  }) => TeamState(
    status: TeamStatus.loaded,
    members: members,
    stores: const [_cocody, _paris],
    links: const [_link],
  );

  group('team_bloc_lists_members_with_role_and_store', () {
    blocTest<TeamBloc, TeamState>(
      'deux lectures rapprochées : seule la dernière s’affiche',
      setUp: () {
        stubList();
        var calls = 0;
        // La première lecture répond après la seconde, avec une équipe
        // périmée : elle ne doit jamais écraser la plus récente.
        when(() => repo.listMembers()).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return const [_ibrahim];
          }
          return const [_moussa, _seydou];
        });
      },
      build: build,
      act: (b) async {
        b.add(const TeamListRequested(trackView: true));
        await Future<void>.delayed(const Duration(milliseconds: 5));
        b.add(const TeamListRequested(signalRefreshFailure: true));
        await Future<void>.delayed(const Duration(milliseconds: 80));
      },
      verify: (b) {
        expect(b.state.status, TeamStatus.loaded);
        expect(b.state.members, const [_moussa, _seydou]);
      },
    );

    blocTest<TeamBloc, TeamState>(
      'membres, magasins et liens lus ensemble, rangés par rôle',
      setUp: stubList,
      build: build,
      act: (b) => b.add(const TeamListRequested(trackView: true)),
      expect: () => [
        isA<TeamState>()
            .having((s) => s.status, 'status', TeamStatus.loaded)
            .having((s) => s.stores, 'stores', const [_cocody, _paris])
            .having((s) => s.links, 'links', const [_link])
            .having((s) => s.travelers, 'travelers', const [_moussa, _ibrahim])
            .having((s) => s.storekeepers, 'storekeepers', const [_seydou])
            .having(
              (s) => s.storekeepers.single.storeName,
              'storeName',
              'Paris 18e',
            ),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamViewed,
          properties: {'count': 4, 'pending': 1},
        ),
      ).called(1),
    );

    blocTest<TeamBloc, TeamState>(
      'membres seuls (ligne du profil) : ni magasins ni liens lus',
      setUp: stubList,
      build: build,
      act: (b) => b.add(const TeamListRequested(membersOnly: true)),
      expect: () => [
        isA<TeamState>()
            .having((s) => s.status, 'status', TeamStatus.loaded)
            .having((s) => s.members.length, 'members', 4),
      ],
      verify: (_) {
        verifyNever(() => repo.listStores());
        verifyNever(() => repo.listInviteLinks());
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.companyTeamViewed,
            properties: any(named: 'properties'),
          ),
        );
      },
    );

    blocTest<TeamBloc, TeamState>(
      'liens en échec : l’équipe s’affiche quand même',
      setUp: () {
        stubList();
        when(
          () => repo.listInviteLinks(),
        ).thenThrow(const ServerException('x'));
      },
      build: build,
      act: (b) => b.add(const TeamListRequested()),
      expect: () => [
        isA<TeamState>()
            .having((s) => s.status, 'status', TeamStatus.loaded)
            .having((s) => s.links, 'links', isEmpty),
      ],
    );

    blocTest<TeamBloc, TeamState>(
      'lecture en échec : erreur tracée avec son code',
      setUp: () {
        stubList();
        when(() => repo.listMembers()).thenThrow(const OfflineException());
      },
      build: build,
      act: (b) => b.add(const TeamListRequested(trackView: true)),
      expect: () => [
        const TeamState(status: TeamStatus.failure, error: OfflineException()),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamLoadFailed,
          properties: {'error_code': 'OFFLINE'},
        ),
      ).called(1),
    );

    blocTest<TeamBloc, TeamState>(
      'relecture en échec d’une équipe affichée : la liste reste, un signal '
      'demande de réessayer',
      setUp: () {
        stubList();
        when(() => repo.listMembers()).thenThrow(const OfflineException());
      },
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamListRequested(signalRefreshFailure: true)),
      expect: () => [
        isA<TeamState>()
            .having((s) => s.status, 'status', TeamStatus.loaded)
            .having((s) => s.members.length, 'members', 4)
            .having((s) => s.refreshError, 'refreshError', isNotNull),
      ],
    );

    blocTest<TeamBloc, TeamState>(
      'relecture silencieuse (ligne du profil) en échec : rien ne change',
      setUp: () {
        stubList();
        when(() => repo.listMembers()).thenThrow(const OfflineException());
      },
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamListRequested()),
      expect: () => const <TeamState>[],
    );
  });

  group('team_screen_hides_when_unavailable (bloc)', () {
    blocTest<TeamBloc, TeamState>(
      'magasins absents du back : fonction absente, rien de tracé',
      setUp: () {
        stubList();
        when(
          () => repo.listStores(),
        ).thenThrow(const StoresUnavailableException(status: 404));
      },
      build: build,
      act: (b) => b.add(const TeamListRequested(trackView: true)),
      expect: () => const [TeamState(status: TeamStatus.unavailable)],
      verify: (_) => verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ),
    );

    blocTest<TeamBloc, TeamState>(
      'route des membres absente : fonction absente',
      setUp: () {
        stubList();
        when(
          () => repo.listMembers(),
        ).thenThrow(const StoresUnavailableException(status: 404));
      },
      build: build,
      act: (b) => b.add(const TeamListRequested(membersOnly: true)),
      expect: () => const [TeamState(status: TeamStatus.unavailable)],
    );
  });

  test('pending_confirmation_members_are_first', () {
    final state = loaded(members: const [_moussa, _awa, _ibrahim, _fanta]);
    expect(state.pendingConfirmation, const [_awa, _fanta]);
    // « À confirmer » n'apparaît dans aucune autre section.
    expect(state.travelers, const [_moussa, _ibrahim]);
    expect(state.storekeepers, isEmpty);
    expect(state.sections.first, TeamSection.pendingConfirmation);
    expect(
      loaded(members: const [_moussa]).sections,
      isNot(contains(TeamSection.pendingConfirmation)),
    );
  });

  group('confirm_and_reject_update_list', () {
    blocTest<TeamBloc, TeamState>(
      'confirmer : la personne passe dans son rôle',
      setUp: () =>
          when(() => repo.confirmMember('l4')).thenAnswer((_) async {}),
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberConfirmRequested('l4')),
      expect: () => [
        isA<TeamState>()
            .having((s) => s.busyId, 'busyId', 'l4')
            .having((s) => s.action, 'action', TeamAction.confirm),
        isA<TeamState>()
            .having((s) => s.busyId, 'busyId', isNull)
            .having((s) => s.actionError, 'actionError', isNull)
            .having((s) => s.action, 'action', TeamAction.confirm)
            .having((s) => s.pendingConfirmation, 'pending', isEmpty)
            .having((s) => s.storekeepers.map((m) => m.id), 'storekeepers', [
              'l4',
              'l3',
            ])
            .having((s) => s.storekeepers.first.status, 'status', 'ACCEPTED'),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamMemberConfirmed,
          properties: {'role': 'storekeeper'},
        ),
      ).called(1),
    );

    blocTest<TeamBloc, TeamState>(
      'refuser : la personne quitte la liste',
      setUp: () => when(() => repo.rejectMember('l4')).thenAnswer((_) async {}),
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberRejectRequested('l4')),
      skip: 1,
      expect: () => [
        isA<TeamState>()
            .having((s) => s.busyId, 'busyId', isNull)
            .having((s) => s.action, 'action', TeamAction.reject)
            .having((s) => s.members.map((m) => m.id), 'members', [
              'l1',
              'l2',
              'l3',
            ]),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamMemberRejected,
          properties: {'role': 'storekeeper'},
        ),
      ).called(1),
    );

    blocTest<TeamBloc, TeamState>(
      'une action à la fois : un second geste pendant l’envoi est ignoré',
      setUp: () =>
          when(() => repo.confirmMember(any())).thenAnswer((_) async {}),
      build: build,
      seed: () => loaded().copyWith(busyId: 'l4', action: TeamAction.confirm),
      act: (b) => b.add(const TeamMemberRejectRequested('l4')),
      expect: () => const <TeamState>[],
      verify: (_) => verifyNever(() => repo.rejectMember(any())),
    );

    blocTest<TeamBloc, TeamState>(
      'déjà traitée ailleurs (company-member-state) : erreur puis relecture',
      setUp: () {
        stubList(members: const [_moussa, _ibrahim, _seydou]);
        when(
          () => repo.confirmMember('l4'),
        ).thenThrow(const ConflictException('x', code: 'company-member-state'));
      },
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberConfirmRequested('l4')),
      wait: const Duration(milliseconds: 10),
      verify: (b) {
        verify(() => repo.listMembers()).called(1);
        expect(b.state.pendingConfirmation, isEmpty);
      },
    );
  });

  blocTest<TeamBloc, TeamState>(
    'confirm_with_store_not_active_shows_error_and_keeps_pending',
    setUp: () =>
        when(() => repo.confirmMember('l4')).thenThrow(_storeNotActive),
    build: build,
    seed: loaded,
    act: (b) => b.add(const TeamMemberConfirmRequested('l4')),
    skip: 1,
    expect: () => [
      isA<TeamState>()
          .having((s) => s.busyId, 'busyId', isNull)
          .having((s) => s.actionError, 'actionError', _storeNotActive)
          .having((s) => s.pendingConfirmation, 'pending', const [_awa]),
    ],
    verify: (_) {
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamActionFailed,
          properties: {'action': 'confirm', 'error_code': 'store-not-active'},
        ),
      ).called(1);
      // Le magasin archivé ne se répare pas en relisant : rien n'est relu.
      verifyNever(() => repo.listMembers());
    },
  );

  group('changer de magasin', () {
    blocTest<TeamBloc, TeamState>(
      'le magasin choisi remplace l’ancien, la personne reste à confirmer',
      setUp: () => when(() => repo.changeMemberStore('l4', 's2')).thenAnswer(
        (_) async => const TeamMemberModel(
          id: 'l4',
          username: 'awa.s',
          firstName: 'Awa',
          status: 'PENDING_CONFIRMATION',
          role: 'STOREKEEPER',
          storeId: 's2',
          storeName: 'Paris 18e',
        ),
      ),
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberStoreChangeRequested('l4', 's2')),
      skip: 1,
      expect: () => [
        isA<TeamState>()
            .having((s) => s.action, 'action', TeamAction.changeStore)
            .having(
              (s) => s.pendingConfirmation.single.storeName,
              'storeName',
              'Paris 18e',
            ),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(AnalyticsEvents.companyTeamStoreChanged),
      ).called(1),
    );
  });

  group('retirer', () {
    blocTest<TeamBloc, TeamState>(
      'retiré de l’équipe (ou invitation annulée) : la ligne disparaît',
      setUp: () => when(() => repo.removeMember('l2')).thenAnswer((_) async {}),
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberRemoveRequested('l2')),
      skip: 1,
      expect: () => [
        isA<TeamState>()
            .having((s) => s.action, 'action', TeamAction.remove)
            .having((s) => s.members.map((m) => m.id), 'members', [
              'l1',
              'l4',
              'l3',
            ]),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.companyTeamMemberRemoved,
          properties: {'role': 'traveler', 'status': 'invited'},
        ),
      ).called(1),
    );

    blocTest<TeamBloc, TeamState>(
      'refus du serveur : la ligne reste, erreur affichée',
      setUp: () => when(
        () => repo.removeMember('l1'),
      ).thenThrow(const OfflineException()),
      build: build,
      seed: loaded,
      act: (b) => b.add(const TeamMemberRemoveRequested('l1')),
      skip: 1,
      expect: () => [
        isA<TeamState>()
            .having(
              (s) => s.actionError,
              'actionError',
              const OfflineException(),
            )
            .having((s) => s.members.length, 'members', 4),
      ],
    );
  });

  blocTest<TeamBloc, TeamState>(
    'annuler un lien envoyé : il quitte la liste',
    setUp: () =>
        when(() => repo.revokeInviteLink('k1')).thenAnswer((_) async {}),
    build: build,
    seed: loaded,
    act: (b) => b.add(const TeamInviteLinkRevokeRequested('k1')),
    skip: 1,
    expect: () => [
      isA<TeamState>()
          .having((s) => s.action, 'action', TeamAction.revokeLink)
          .having((s) => s.links, 'links', isEmpty),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(AnalyticsEvents.companyTeamInviteLinkRevoked),
    ).called(1),
  );
}
