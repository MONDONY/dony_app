import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json() => {
  'id': 'p1',
  'announcementId': 'a1',
  'trackingNumber': 'DON-HY-123456',
  'status': 'WITH_TRAVELER',
  'weightKg': 12.5,
  'contentCategory': 'CLOTHES',
  'photoUrl': 'https://cdn.test/p1.jpg',
  'senderName': 'Awa Traoré',
  'senderPhone': '+33612345678',
  'recipientName': 'Moussa Traoré',
  'recipientPhone': '+221771234567',
  'createdAt': '2026-12-06T10:30:00',
  'arrivedAt': '2026-12-08T08:00:00Z',
  'deliveredAt': null,
};

void main() {
  group('ExternalParcel.fromJson', () {
    test('decode la réponse complète', () {
      final p = ExternalParcel.fromJson(_json())!;

      expect(p.id, 'p1');
      expect(p.announcementId, 'a1');
      expect(p.trackingNumber, 'DON-HY-123456');
      expect(p.status, ExternalParcelStatus.withTraveler);
      expect(p.weightKg, 12.5);
      expect(p.contentCategory, 'CLOTHES');
      expect(p.photoUrl, 'https://cdn.test/p1.jpg');
      expect(p.senderName, 'Awa Traoré');
      expect(p.senderPhone, '+33612345678');
      expect(p.recipientName, 'Moussa Traoré');
      expect(p.recipientPhone, '+221771234567');
      expect(p.arrivedAt, DateTime.utc(2026, 12, 8, 8));
      expect(p.deliveredAt, isNull);
    });

    test('lit les dates sans fuseau comme de l\'UTC', () {
      final p = ExternalParcel.fromJson(_json())!;

      expect(p.createdAt, DateTime.utc(2026, 12, 6, 10, 30));
      expect(p.createdAt.isUtc, isTrue);
      expect(p.arrivedAt!.isUtc, isTrue);
    });

    test('statut inconnu ou absent devient unknown', () {
      expect(
        ExternalParcel.fromJson({..._json(), 'status': 'LOST'})!.status,
        ExternalParcelStatus.unknown,
      );
      expect(
        ExternalParcel.fromJson({..._json()}..remove('status'))!.status,
        ExternalParcelStatus.unknown,
      );
    });

    test('id ou numéro absent : null', () {
      expect(ExternalParcel.fromJson({..._json()}..remove('id')), isNull);
      expect(
        ExternalParcel.fromJson({..._json()}..remove('trackingNumber')),
        isNull,
      );
      expect(ExternalParcel.fromJson({..._json(), 'id': ''}), isNull);
    });

    test('weightKg en chaîne ou en nombre', () {
      expect(
        ExternalParcel.fromJson({..._json(), 'weightKg': '12.50'})!.weightKg,
        12.5,
      );
      expect(
        ExternalParcel.fromJson({..._json(), 'weightKg': 12})!.weightKg,
        12.0,
      );
      expect(
        ExternalParcel.fromJson({..._json(), 'weightKg': null})!.weightKg,
        0,
      );
      expect(
        ExternalParcel.fromJson({..._json(), 'weightKg': 'abc'})!.weightKg,
        0,
      );
    });

    test('champs optionnels absents ou date illisible', () {
      final p = ExternalParcel.fromJson({
        'id': 'p1',
        'trackingNumber': 'DON-HY-1',
        'createdAt': 'pas une date',
        'arrivedAt': 'nope',
        'photoUrl': '  ',
      })!;

      expect(p.photoUrl, isNull);
      expect(p.arrivedAt, isNull);
      expect(p.senderName, '');
      expect(p.announcementId, '');
      expect(p.createdAt.isUtc, isTrue);
    });

    test('égalité par valeur', () {
      expect(
        ExternalParcel.fromJson(_json()),
        ExternalParcel.fromJson(_json()),
      );
    });
  });

  group('ExternalParcelStatus', () {
    test('wire et fromWire', () {
      for (final s in ExternalParcelStatus.values) {
        if (s == ExternalParcelStatus.unknown) continue;
        expect(ExternalParcelStatus.fromWire(s.wire), s);
      }
      expect(ExternalParcelStatus.atDepartureStore.wire, 'AT_DEPARTURE_STORE');
      expect(ExternalParcelStatus.fromWire(null), ExternalParcelStatus.unknown);
      expect(ExternalParcelStatus.fromWire('x'), ExternalParcelStatus.unknown);
    });

    test('isOpen et isClosed', () {
      const open = {
        ExternalParcelStatus.atDepartureStore,
        ExternalParcelStatus.withTraveler,
        ExternalParcelStatus.arrived,
      };
      const closed = {
        ExternalParcelStatus.delivered,
        ExternalParcelStatus.returned,
        ExternalParcelStatus.cancelled,
      };
      for (final s in open) {
        expect(s.isOpen, isTrue, reason: '$s');
        expect(s.isClosed, isFalse, reason: '$s');
      }
      for (final s in closed) {
        expect(s.isOpen, isFalse, reason: '$s');
        expect(s.isClosed, isTrue, reason: '$s');
      }
      expect(ExternalParcelStatus.unknown.isOpen, isFalse);
      expect(ExternalParcelStatus.unknown.isClosed, isFalse);
    });
  });

  group('actions et réponses', () {
    test('chemins des actions', () {
      expect(ExternalParcelAction.handover.path, 'handover');
      expect(ExternalParcelAction.arrive.path, 'arrive');
      expect(ExternalParcelAction.deliver.path, 'deliver');
      expect(ExternalParcelAction.returnToSender.path, 'return');
      expect(ExternalParcelAction.cancel.path, 'cancel');
    });

    test('valeurs des réponses', () {
      expect(ExternalDeliveryAnswer.delivered.wire, 'DELIVERED');
      expect(ExternalDeliveryAnswer.notYet.wire, 'NOT_YET');
      expect(ExternalDeliveryAnswer.returned.wire, 'RETURNED');
    });
  });
}
