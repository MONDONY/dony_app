import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('store_model_parses_open_now_and_hours', () {
    final s = StoreModel.fromJson({
      'id': 's1',
      'name': 'Épicerie Awa',
      'addressLabel': '12 rue X',
      'city': 'Paris',
      'country': 'FR',
      'lat': 48.85,
      'lng': 2,
      'phoneE164': '+33612345678',
      'timezone': 'Europe/Paris',
      'openingHours': {
        'monday': [
          {'open': '09:00', 'close': '12:00'},
          {'open': '14:00', 'close': '19:00'},
        ],
        'sunday': [],
      },
      'status': 'ACTIVE',
      'openNow': true,
      'nextChangeLabel': 'Ferme à 19:00',
    });
    expect(s.openNow, isTrue);
    expect(s.lng, 2.0);
    expect(s.nextChangeLabel, 'Ferme à 19:00');
    expect(s.openingHours.rangesFor('monday'), hasLength(2));
    expect(s.openingHours.rangesFor('monday').last.close, '19:00');
    expect(s.openingHours.rangesFor('sunday'), isEmpty);
    expect(s.openingHours.rangesFor('tuesday'), isEmpty);
    expect(s.isArchived, isFalse);
  });

  test('store_model_tolerates_missing_optional_fields', () {
    final s = StoreModel.fromJson({'id': 's1', 'name': 'A'});
    expect(s.openNow, isFalse);
    expect(s.nextChangeLabel, isNull);
    expect(s.phoneE164, isNull);
    expect(s.storekeeperCount, isNull);
    expect(s.status, 'ACTIVE');
    expect(s.openingHours.rangesFor('monday'), isEmpty);
    expect(
      StoreModel.fromJson({'id': 'x', 'name': 'B', 'openingHours': null}),
      isA<StoreModel>(),
    );
  });

  test('store_request_sends_all_seven_days_and_drops_empty_phone', () {
    const r = StoreRequest(
      name: 'A',
      addressLabel: 'adr',
      city: 'Paris',
      country: 'FR',
      lat: 1,
      lng: 2,
      timezone: 'Europe/Paris',
      phoneE164: '',
      openingHours: StoreHoursModel({
        'monday': [StoreHoursRange(open: '09:00', close: '00:00')],
      }),
    );
    final j = r.toJson();
    expect(j.containsKey('phoneE164'), isFalse);
    final hours = j['openingHours'] as Map;
    expect(hours.keys, StoreHoursModel.dayKeys);
    expect(hours['sunday'], isEmpty);
    expect(hours['monday'], [
      {'open': '09:00', 'close': '00:00'},
    ]);
  });

  test('team_member_defaults_to_traveler_for_old_back', () {
    final m = TeamMemberModel.fromJson({
      'id': 'l1',
      'memberId': 'u1',
      'username': 'awa',
      'firstName': 'Awa',
      'status': 'ACCEPTED',
      'invitedAt': '2026-11-30T10:00:00Z',
    });
    expect(m.role, 'TRAVELER');
    expect(m.isStorekeeper, isFalse);
    expect(m.storeId, isNull);
    final k = TeamMemberModel.fromJson({
      'id': 'l2',
      'role': 'STOREKEEPER',
      'storeId': 's1',
      'storeName': 'Awa',
    });
    expect(k.isStorekeeper, isTrue);
    expect(k.storeName, 'Awa');
  });

  test('membership_invite_preview_and_activity_parse', () {
    final ms = MembershipModel.fromJson({
      'linkId': 'l',
      'companyId': 'c',
      'companyName': 'Yadony SARL',
      'role': 'STOREKEEPER',
      'storeId': 's',
      'storeName': 'Awa',
    });
    expect(ms.isStorekeeper, isTrue);
    final p = InvitePreviewModel.fromJson({
      'companyName': 'X',
      'role': 'STOREKEEPER',
      'storeName': 'Awa',
    });
    expect(p.isStorekeeper, isTrue);
    final page = MemberActivityPage.fromJson({
      'content': [
        {
          'bidId': 'b',
          'trackingNumber': 'DON-1',
          'step': 'STORE_ARRIVAL',
          'stepLabel': 'Au magasin · Awa',
          'scannedAt': '2026-11-30T10:00:00',
          'storeName': 'Awa',
        },
      ],
      'page': 0,
      'size': 50,
      'totalElements': 1,
      'totalPages': 1,
      'last': true,
    });
    expect(page.content.single.stepLabel, 'Au magasin · Awa');
    expect(page.last, isTrue);
    final unknown = MemberActivityModel.fromJson({'bidId': 'b', 'step': 'NEW'});
    expect(unknown.step, 'NEW');
  });

  test('member_activity_scanned_at_without_offset_is_read_as_utc', () {
    // Le back envoie un LocalDateTime UTC sans décalage : lu tel quel par
    // DateTime.parse, il serait pris pour l'heure locale du téléphone.
    final bare = MemberActivityModel.fromJson({
      'bidId': 'b',
      'scannedAt': '2026-11-30T10:00:00',
    });
    expect(bare.scannedAt!.isUtc, isTrue);
    expect(bare.scannedAt, DateTime.utc(2026, 11, 30, 10));

    final fraction = MemberActivityModel.fromJson({
      'bidId': 'b',
      'scannedAt': '2026-11-30T10:00:00.123456',
    });
    expect(fraction.scannedAt!.isUtc, isTrue);
    expect(fraction.scannedAt!.hour, 10);

    // Un décalage explicite reste respecté.
    final offset = MemberActivityModel.fromJson({
      'bidId': 'b',
      'scannedAt': '2026-11-30T12:00:00+02:00',
    });
    expect(offset.scannedAt!.toUtc(), DateTime.utc(2026, 11, 30, 10));
    final zulu = MemberActivityModel.fromJson({
      'bidId': 'b',
      'scannedAt': '2026-11-30T10:00:00Z',
    });
    expect(zulu.scannedAt, DateTime.utc(2026, 11, 30, 10));

    expect(MemberActivityModel.fromJson({'bidId': 'b'}).scannedAt, isNull);
  });

  test('invite_link_model_never_logs_token', () {
    const url = 'https://yadony.com/i/SECRET-TOKEN-123';
    final l = InviteLinkModel.fromJson({
      'url': url,
      'expiresAt': '2026-12-08T10:00:00Z',
      'linkId': 'l1',
    });
    expect(l.url, url);
    expect(l.toString(), isNot(contains('SECRET')));
    expect(l.toString(), isNot(contains('yadony.com')));
    final a = ActiveInviteLinkModel.fromJson({
      'id': 'l',
      'role': 'STOREKEEPER',
    });
    expect(a.role, 'STOREKEEPER');
  });
}
