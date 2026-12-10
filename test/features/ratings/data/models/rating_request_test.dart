import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json() => {
  'id': 'r1',
  'raterRole': 'SENDER',
  'otherParty': {
    'id': 'u2',
    'displayName': 'Moussa D.',
    'avatarUrl': 'https://img/m.jpg',
    'identityVerified': true,
  },
  'trip': {
    'departureCity': 'Paris',
    'arrivalCity': 'Dakar',
    'departureDate': '2026-12-12',
  },
  'parcelCount': 2,
  'totalWeightKg': 7.5,
  'lastDeliveredAt': '2026-12-09T10:30:00',
  'expiresAt': '2026-12-23T10:30:00',
  'photoUrl': 'https://img/p.jpg',
  'bidIds': ['b1', 'b2'],
};

void main() {
  group('RatingRequest.fromJson', () {
    test('lit tous les champs, dates en UTC', () {
      final r = RatingRequest.fromJson(_json());
      expect(r.id, 'r1');
      expect(r.raterRole, RaterRole.sender);
      expect(r.otherPartyId, 'u2');
      expect(r.otherPartyName, 'Moussa D.');
      expect(r.otherPartyAvatarUrl, 'https://img/m.jpg');
      expect(r.identityVerified, isTrue);
      expect(r.departureCity, 'Paris');
      expect(r.arrivalCity, 'Dakar');
      expect(r.departureDate, DateTime.utc(2026, 12, 12));
      expect(r.parcelCount, 2);
      expect(r.totalWeightKg, 7.5);
      expect(r.lastDeliveredAt, DateTime.utc(2026, 12, 9, 10, 30));
      expect(r.lastDeliveredAt.isUtc, isTrue);
      expect(r.expiresAt, DateTime.utc(2026, 12, 23, 10, 30));
      expect(r.photoUrl, 'https://img/p.jpg');
      expect(r.bidIds, ['b1', 'b2']);
    });

    test('photoUrl et avatarUrl absents ou nuls restent nuls', () {
      final json = _json()
        ..['photoUrl'] = null
        ..['otherParty'] = {
          'id': 'u2',
          'displayName': 'Moussa D.',
          'identityVerified': false,
        };
      final r = RatingRequest.fromJson(json);
      expect(r.photoUrl, isNull);
      expect(r.otherPartyAvatarUrl, isNull);
      expect(r.identityVerified, isFalse);
    });

    test('rôle TRAVELER, poids entier et date avec fuseau', () {
      final json = _json()
        ..['raterRole'] = 'TRAVELER'
        ..['totalWeightKg'] = 8
        ..['lastDeliveredAt'] = '2026-12-09T10:30:00Z';
      final r = RatingRequest.fromJson(json);
      expect(r.raterRole, RaterRole.traveler);
      expect(r.totalWeightKg, 8.0);
      expect(r.lastDeliveredAt, DateTime.utc(2026, 12, 9, 10, 30));
    });

    test('rôle inconnu : FormatException', () {
      final json = _json()..['raterRole'] = 'ADMIN';
      expect(() => RatingRequest.fromJson(json), throwsFormatException);
    });
  });
}
