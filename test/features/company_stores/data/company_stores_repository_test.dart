import 'package:dio/dio.dart';
import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

const _storeJson = {'id': 's1', 'name': 'Awa', 'status': 'ACTIVE'};
const _problem404 = {
  'type': 'https://api.yadony.com/problems/store-not-found',
  'code': 'store-not-found',
  'status': 404,
};

void main() {
  late RecordingApi api;
  late CompanyStoresRepository repo;

  setUp(() {
    api = RecordingApi();
    repo = CompanyStoresRepository(CompanyStoresDatasource(api.client));
  });

  test(
    'repository_maps_404_store_not_found_to_StoresUnavailableException',
    () async {
      api.on('GET', '/company/stores', _problem404, status: 404);
      api.on('POST', '/company/stores', _problem404, status: 404);
      api.on('GET', '/company/invite-links', _problem404, status: 404);
      api.on('POST', '/company/invite-links', _problem404, status: 404);
      const req = StoreRequest(
        name: 'A',
        addressLabel: 'x',
        city: 'Paris',
        country: 'FR',
        lat: 1,
        lng: 2,
        timezone: 'Europe/Paris',
        openingHours: StoreHoursModel(),
      );
      await expectLater(
        repo.listStores(),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.createStore(req),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.listInviteLinks(),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.createInviteLink(role: 'TRAVELER'),
        throwsA(isA<StoresUnavailableException>()),
      );
    },
  );

  test('repository_maps_type_only_problem_too', () async {
    api.on('GET', '/company/stores', {
      'type': 'https://api.yadony.com/problems/store-not-found',
    }, status: 404);
    await expectLater(
      repo.listStores(),
      throwsA(isA<StoresUnavailableException>()),
    );
  });

  test('repository_does_not_map_other_404', () async {
    api.on('GET', '/company/stores', {
      'code': 'company-member-not-found',
    }, status: 404);
    api.on('PUT', '/company/stores/s1', _problem404, status: 404);
    api.on('POST', '/company/invite-links', _problem404, status: 404);
    await expectLater(repo.listStores(), throwsA(isA<DioException>()));
    // Un magasin précis inconnu ou archivé : erreur ordinaire, pas « absent ».
    const req = StoreRequest(
      name: 'A',
      addressLabel: 'x',
      city: 'Paris',
      country: 'FR',
      lat: 1,
      lng: 2,
      timezone: 'Europe/Paris',
      openingHours: StoreHoursModel(),
    );
    await expectLater(
      repo.updateStore('s1', req),
      throwsA(isA<DioException>()),
    );
    await expectLater(
      repo.createInviteLink(role: 'STOREKEEPER', storeId: 's1'),
      throwsA(isA<DioException>()),
    );
  });

  test('repository_does_not_map_other_status', () async {
    api.on('GET', '/company/stores', {'code': 'company-required'}, status: 403);
    await expectLater(repo.listStores(), throwsA(isA<DioException>()));
  });

  test('repository_sends_store_request_body_exactly', () async {
    api.on('POST', '/company/stores', _storeJson, status: 201);
    api.on('PUT', '/company/stores/s1', _storeJson);
    const req = StoreRequest(
      name: 'Awa',
      addressLabel: '12 rue X',
      city: 'Paris',
      country: 'FR',
      lat: 48.85,
      lng: 2.35,
      phoneE164: '+33612345678',
      timezone: 'Europe/Paris',
      openingHours: StoreHoursModel({
        'monday': [StoreHoursRange(open: '09:00', close: '19:00')],
      }),
    );
    await repo.createStore(req);
    expect(api.last.method, 'POST');
    expect(api.last.path, '/company/stores');
    final body = api.last.data as Map;
    expect(body.keys.toSet(), {
      'name',
      'addressLabel',
      'city',
      'country',
      'lat',
      'lng',
      'phoneE164',
      'timezone',
      'openingHours',
    });
    expect(body['phoneE164'], '+33612345678');
    expect((body['openingHours'] as Map)['monday'], [
      {'open': '09:00', 'close': '19:00'},
    ]);
    await repo.updateStore('s1', req);
    expect(api.last.method, 'PUT');
    expect(api.last.path, '/company/stores/s1');
  });

  test('repository_calls_the_documented_routes', () async {
    api.on('GET', '/company/stores', [_storeJson]);
    api.on('POST', '/company/stores/s1/archive', null, status: 204);
    api.on('GET', '/company/members', [
      {'id': 'l1', 'role': 'STOREKEEPER', 'storeId': 's1'},
    ]);
    api.on('POST', '/company/members', {'id': 'l2'}, status: 201);
    api.on('PUT', '/company/members/l2/store', {'id': 'l2'});
    api.on('GET', '/company/members/l2/activity', {
      'content': [],
      'page': 1,
      'last': true,
    });
    api.on('POST', '/company/invite-links', {
      'url': 'https://x/i/t',
      'linkId': 'k1',
      'expiresAt': '2026-12-08T10:00:00Z',
    }, status: 201);
    api.on('GET', '/company/invite-links', [
      {'id': 'k1', 'role': 'TRAVELER'},
    ]);
    api.on('GET', '/company/invite-links/by-token/tok', {
      'companyName': 'X',
      'role': 'TRAVELER',
    });
    api.on('GET', '/me/memberships', [
      {'linkId': 'l1', 'role': 'STOREKEEPER'},
    ]);

    expect(await repo.listStores(), hasLength(1));
    await repo.archiveStore('s1');
    expect(api.last.path, '/company/stores/s1/archive');
    expect((await repo.listMembers()).single.isStorekeeper, isTrue);

    await repo.inviteMember(
      username: 'awa',
      role: 'STOREKEEPER',
      storeId: 's1',
    );
    expect(api.last.data, {
      'username': 'awa',
      'role': 'STOREKEEPER',
      'storeId': 's1',
    });
    await repo.inviteMember(username: 'bob', role: 'TRAVELER');
    expect(api.last.data, {'username': 'bob', 'role': 'TRAVELER'});

    await repo.changeMemberStore('l2', 's2');
    expect(api.last.method, 'PUT');
    expect(api.last.data, {'storeId': 's2'});

    await repo.confirmMember('l2');
    expect(api.last.path, '/company/members/l2/confirm');
    await repo.rejectMember('l2');
    expect(api.last.path, '/company/members/l2/reject');
    await repo.removeMember('l2');
    expect(api.last.method, 'DELETE');
    expect(api.last.path, '/company/members/l2');

    final page = await repo.memberActivity('l2', 1);
    expect(page.page, 1);
    expect(api.last.queryParameters, {'page': 1});

    final link = await repo.createInviteLink(role: 'TRAVELER');
    expect(link.linkId, 'k1');
    expect(api.last.data, {'role': 'TRAVELER'});
    await repo.createInviteLink(role: 'STOREKEEPER', storeId: 's1');
    expect(api.last.data, {'role': 'STOREKEEPER', 'storeId': 's1'});
    expect(await repo.listInviteLinks(), hasLength(1));
    await repo.revokeInviteLink('k1');
    expect(api.last.path, '/company/invite-links/k1/revoke');
    expect((await repo.previewInvite('tok')).companyName, 'X');
    await repo.acceptInvite('tok');
    expect(api.last.method, 'POST');
    expect(api.last.path, '/company/invite-links/by-token/tok/accept');
    expect((await repo.myMemberships()).single.isStorekeeper, isTrue);
  });

  test('refuse_invite_posts_by_token_refuse (contrat j)', () async {
    api.on(
      'POST',
      '/company/invite-links/by-token/tok/refuse',
      null,
      status: 204,
    );
    await repo.refuseInvite('tok');
    expect(api.last.method, 'POST');
    expect(api.last.path, '/company/invite-links/by-token/tok/refuse');
  });

  test('refuse_invite_absent_or_flag_off_is_unavailable', () async {
    // Ancien back (route inconnue) ou magasins éteints (`store-not-found`).
    for (final body in <Object?>[
      null,
      {'code': 'not-found'},
      {'code': 'store-not-found', 'status': 404},
    ]) {
      api.on(
        'POST',
        '/company/invite-links/by-token/tok/refuse',
        body,
        status: 404,
      );
      await expectLater(
        repo.refuseInvite('tok'),
        throwsA(isA<StoresUnavailableException>()),
      );
    }
  });

  test('repository_maps_route_absent_404', () async {
    // Back sans la fonction : 404 sans code, ou `type …/not-found`.
    for (final body in <Object?>[
      null,
      {'type': 'https://api.yadony.com/problems/not-found', 'status': 404},
      {'code': 'not-found'},
    ]) {
      api.on('GET', '/company/stores', body, status: 404);
      api.on('GET', '/company/members', body, status: 404);
      api.on('GET', '/me/memberships', body, status: 404);
      api.on('POST', '/company/stores/s1/archive', body, status: 404);
      await expectLater(
        repo.listStores(),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.listMembers(),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.myMemberships(),
        throwsA(isA<StoresUnavailableException>()),
      );
      await expectLater(
        repo.archiveStore('s1'),
        throwsA(isA<StoresUnavailableException>()),
      );
    }
  });

  test('store_not_found_on_a_precise_store_route_stays_an_error', () async {
    api.on('POST', '/company/stores/s1/archive', _problem404, status: 404);
    api.on('PUT', '/company/members/l1/store', _problem404, status: 404);
    await expectLater(repo.archiveStore('s1'), throwsA(isA<DioException>()));
    await expectLater(
      repo.changeMemberStore('l1', 's9'),
      throwsA(isA<DioException>()),
    );
  });

  test('members_404_with_business_code_stays_an_error', () async {
    api.on('GET', '/company/members/l1/activity', {
      'code': 'company-member-not-found',
    }, status: 404);
    await expectLater(
      repo.memberActivity('l1', 0),
      throwsA(isA<DioException>()),
    );
  });
}
