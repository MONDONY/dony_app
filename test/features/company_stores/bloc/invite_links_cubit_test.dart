import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/company_stores/bloc/invite_links_cubit.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockLauncher extends Mock implements ContactLinkLauncher {}

const _cocody = StoreModel(id: 's1', name: 'Abidjan, Cocody');
const _paris = StoreModel(id: 's2', name: 'Paris 18e');
const _url = 'https://yadony.com/i/SECRET-TOKEN-42';

String _message(String url, String? store) =>
    'ETS KONE vous invite${store == null ? '' : ' au magasin $store'} : $url';

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  late _MockLauncher launcher;
  late List<String> shared;
  late List<Rect?> origins;

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    launcher = _MockLauncher();
    shared = [];
    origins = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  InviteLinksCubit build({List<StoreModel> stores = const [_cocody, _paris]}) =>
      InviteLinksCubit(
        repo,
        analytics,
        stores: stores,
        launcher: launcher,
        shareText: (text, origin) async {
          shared.add(text);
          origins.add(origin);
        },
      );

  test(
    'voyageur choisi d’office, magasin seul préchoisi pour un magasinier',
    () {
      final one = build(stores: const [_cocody]);
      expect(one.state.role, TeamRole.traveler);
      expect(one.state.storeId, isNull);
      one.selectRole(TeamRole.storekeeper);
      expect(one.state.storeId, 's1');
      one.selectRole(TeamRole.traveler);
      // Un voyageur n'a pas de magasin : le back refuserait (422).
      expect(one.state.storeId, isNull);

      final two = build();
      two.selectRole(TeamRole.storekeeper);
      expect(two.state.storeId, isNull);
      two.selectStore('s2');
      expect(two.state.storeId, 's2');
      expect(two.state.storeName, 'Paris 18e');
    },
  );

  test('sans magasin, le rôle magasinier n’est pas proposable', () {
    final none = build(stores: const []);
    expect(none.state.canChooseStorekeeper, isFalse);
    none.selectRole(TeamRole.storekeeper);
    expect(none.state.role, TeamRole.traveler);
  });

  group(
    'invite_link_opens_whatsapp_with_prefilled_message_and_never_tracks_url',
    () {
      blocTest<InviteLinksCubit, InviteLinksState>(
        'magasinier : lien créé pour son magasin, WhatsApp ouvert avec le '
        'message prêt',
        setUp: () {
          when(
            () => repo.createInviteLink(role: 'STOREKEEPER', storeId: 's1'),
          ).thenAnswer(
            (_) async => const InviteLinkModel(url: _url, linkId: 'k1'),
          );
          when(() => launcher.open(any())).thenAnswer((_) async => true);
        },
        build: build,
        act: (c) async {
          c
            ..selectRole(TeamRole.storekeeper)
            ..selectStore('s1');
          await c.shareByWhatsApp(_message);
        },
        skip: 2,
        expect: () => [
          isA<InviteLinksState>().having(
            (s) => s.status,
            'status',
            InviteStatus.sending,
          ),
          isA<InviteLinksState>().having(
            (s) => s.status,
            'status',
            InviteStatus.shared,
          ),
        ],
        verify: (_) {
          final uri =
              verify(() => launcher.open(captureAny())).captured.single as Uri;
          expect(uri, whatsAppShareUri(_message(_url, 'Abidjan, Cocody')));
          expect(uri.queryParameters['text'], contains(_url));
          expect(shared, isEmpty);
          // [nom, propriétés] de chaque événement émis.
          final captured = verify(
            () => analytics.logEvent(
              captureAny(),
              properties: captureAny(named: 'properties'),
            ),
          ).captured;
          expect(captured, [
            AnalyticsEvents.companyTeamInviteLinkShared,
            {'role': 'storekeeper', 'channel': 'whatsapp'},
          ]);
          // Ni l'URL ni le jeton, dans aucun événement.
          for (final p in captured) {
            expect('$p', isNot(contains('SECRET')));
            expect('$p', isNot(contains('yadony.com')));
          }
        },
      );

      blocTest<InviteLinksCubit, InviteLinksState>(
        'WhatsApp absent : la feuille de partage du système prend le relais',
        setUp: () {
          when(() => repo.createInviteLink(role: 'TRAVELER')).thenAnswer(
            (_) async => const InviteLinkModel(url: _url, linkId: 'k1'),
          );
          when(() => launcher.open(any())).thenAnswer((_) async => false);
        },
        build: build,
        act: (c) => c.shareByWhatsApp(_message),
        verify: (c) {
          expect(c.state.status, InviteStatus.shared);
          expect(shared, [_message(_url, null)]);
          verify(
            () => analytics.logEvent(
              AnalyticsEvents.companyTeamInviteLinkShared,
              properties: {'role': 'traveler', 'channel': 'share_sheet'},
            ),
          ).called(1);
        },
      );

      blocTest<InviteLinksCubit, InviteLinksState>(
        'repli sur le partage : ancré au bouton touché (iPad)',
        setUp: () {
          when(() => repo.createInviteLink(role: 'TRAVELER')).thenAnswer(
            (_) async => const InviteLinkModel(url: _url, linkId: 'k1'),
          );
          when(() => launcher.open(any())).thenAnswer((_) async => false);
        },
        build: build,
        act: (c) => c.shareByWhatsApp(
          _message,
          origin: const Rect.fromLTWH(10, 700, 340, 52),
        ),
        verify: (_) => expect(origins, const [Rect.fromLTWH(10, 700, 340, 52)]),
      );

      blocTest<InviteLinksCubit, InviteLinksState>(
        'magasinier sans magasin choisi : rien n’est créé',
        build: build,
        act: (c) async {
          c.selectRole(TeamRole.storekeeper);
          await c.shareByWhatsApp(_message);
        },
        verify: (c) {
          expect(c.state.storeMissing, isTrue);
          expect(c.state.status, InviteStatus.idle);
          verifyNever(
            () => repo.createInviteLink(
              role: any(named: 'role'),
              storeId: any(named: 'storeId'),
            ),
          );
        },
      );

      blocTest<InviteLinksCubit, InviteLinksState>(
        'trop de liens actifs : erreur avec son code, rien d’ouvert',
        setUp: () =>
            when(() => repo.createInviteLink(role: 'TRAVELER')).thenThrow(
              const ConflictException('x', code: 'invite-link-limit-reached'),
            ),
        build: build,
        act: (c) => c.shareByWhatsApp(_message),
        verify: (c) {
          expect(c.state.status, InviteStatus.failure);
          expect(c.state.error?.code, 'invite-link-limit-reached');
          verifyNever(() => launcher.open(any()));
          verify(
            () => analytics.logEvent(
              AnalyticsEvents.companyTeamInviteLinkFailed,
              properties: {'error_code': 'invite-link-limit-reached'},
            ),
          ).called(1);
        },
      );

      blocTest<InviteLinksCubit, InviteLinksState>(
        'fonction absente : la feuille se ferme sans erreur',
        setUp: () => when(
          () => repo.createInviteLink(role: 'TRAVELER'),
        ).thenThrow(const StoresUnavailableException(status: 404)),
        build: build,
        act: (c) => c.shareByWhatsApp(_message),
        verify: (c) => expect(c.state.status, InviteStatus.unavailable),
      );
    },
  );

  group('invite_by_username_requires_store_for_storekeeper', () {
    blocTest<InviteLinksCubit, InviteLinksState>(
      'magasinier sans magasin : rien n’est envoyé, le magasin est signalé',
      build: build,
      act: (c) async {
        c
          ..showUsername()
          ..selectRole(TeamRole.storekeeper)
          ..usernameChanged('awa.s');
        await c.inviteByUsername();
      },
      verify: (c) {
        expect(c.state.storeMissing, isTrue);
        verifyNever(
          () => repo.inviteMember(
            username: any(named: 'username'),
            role: any(named: 'role'),
            storeId: any(named: 'storeId'),
          ),
        );
      },
    );

    blocTest<InviteLinksCubit, InviteLinksState>(
      'magasinier avec son magasin : invitation envoyée, pseudo nettoyé',
      setUp: () => when(
        () => repo.inviteMember(
          username: 'awa.s',
          role: 'STOREKEEPER',
          storeId: 's2',
        ),
      ).thenAnswer((_) async => const TeamMemberModel(id: 'l9')),
      build: build,
      act: (c) async {
        c
          ..showUsername()
          ..selectRole(TeamRole.storekeeper)
          ..selectStore('s2')
          ..usernameChanged(' @Awa.S ');
        await c.inviteByUsername();
      },
      verify: (c) {
        expect(c.state.status, InviteStatus.invited);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyTeamMemberInvited,
            properties: {'role': 'storekeeper'},
          ),
        ).called(1);
      },
    );

    blocTest<InviteLinksCubit, InviteLinksState>(
      'pseudo inconnu : message sous le champ, pas d’erreur générique',
      setUp: () => when(
        () => repo.inviteMember(username: 'inconnu', role: 'TRAVELER'),
      ).thenThrow(const NotFoundException(apiCode: 'user-not-found')),
      build: build,
      act: (c) async {
        c.usernameChanged('inconnu');
        await c.inviteByUsername();
      },
      verify: (c) {
        expect(c.state.usernameNotFound, isTrue);
        expect(c.state.status, InviteStatus.idle);
        expect(c.state.error, isNull);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyTeamInviteFailed,
            properties: {'error_code': 'user-not-found'},
          ),
        ).called(1);
      },
    );

    blocTest<InviteLinksCubit, InviteLinksState>(
      'réinvitation trop tôt : erreur du catalogue',
      setUp: () =>
          when(
            () => repo.inviteMember(username: 'moussa', role: 'TRAVELER'),
          ).thenThrow(
            const ConflictException('x', code: 'company-invitation-cooldown'),
          ),
      build: build,
      act: (c) async {
        c.usernameChanged('moussa');
        await c.inviteByUsername();
      },
      verify: (c) {
        expect(c.state.status, InviteStatus.failure);
        expect(c.state.error?.code, 'company-invitation-cooldown');
      },
    );

    test('pseudo vide : le bouton reste inactif', () {
      final c = build();
      expect(c.state.canInviteByUsername, isFalse);
      c.usernameChanged('  @ ');
      expect(c.state.canInviteByUsername, isFalse);
      c.usernameChanged('moussa');
      expect(c.state.canInviteByUsername, isTrue);
    });
  });
}
