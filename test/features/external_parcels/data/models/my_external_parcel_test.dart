import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json() => {
  'id': 'm1',
  'trackingNumber': 'DON-HY-123456',
  'role': 'RECIPIENT',
  'status': 'ARRIVED',
  'departureCity': 'Paris',
  'arrivalCity': 'Dakar',
  'departureAt': '2026-12-07T09:00:00',
  'weightKg': '7.50',
  'contentCategory': 'FOOD',
  'photoUrl': 'https://cdn.test/m1.jpg',
  'counterpartFirstName': 'Awa',
  'travelerFirstName': 'Ibrahima',
  'trackingUrl': 'https://yadony.com/t/abc',
  'steps': [
    {'type': 'ARRIVED', 'label': 'Arrivé', 'occurredAt': '2026-12-08T08:00:00'},
    {
      'type': 'HANDED_OVER',
      'label': 'Remis au voyageur',
      'occurredAt': '2026-12-07T10:00:00',
    },
    {
      'type': 'CREATED',
      'label': 'Enregistré',
      'occurredAt': '2026-12-06T10:00:00',
    },
    {'type': 'BROKEN', 'label': 'Sans date'},
  ],
};

void main() {
  group('MyExternalParcel.fromJson', () {
    test('décode la réponse complète, étapes triées par date', () {
      final p = MyExternalParcel.fromJson(_json())!;

      expect(p.id, 'm1');
      expect(p.trackingNumber, 'DON-HY-123456');
      expect(p.role, ExternalParcelRole.recipient);
      expect(p.status, ExternalParcelStatus.arrived);
      expect(p.departureCity, 'Paris');
      expect(p.arrivalCity, 'Dakar');
      expect(p.departureAt, DateTime.utc(2026, 12, 7, 9));
      expect(p.weightKg, 7.5);
      expect(p.contentCategory, 'FOOD');
      expect(p.photoUrl, 'https://cdn.test/m1.jpg');
      expect(p.counterpartFirstName, 'Awa');
      expect(p.travelerFirstName, 'Ibrahima');
      expect(p.trackingUrl, 'https://yadony.com/t/abc');
      expect(p.steps.map((s) => s.type), ['CREATED', 'HANDED_OVER', 'ARRIVED']);
      expect(p.steps.first.label, 'Enregistré');
      expect(p.steps.first.occurredAt, DateTime.utc(2026, 12, 6, 10));
    });

    test('rôle expéditeur', () {
      expect(
        MyExternalParcel.fromJson({..._json(), 'role': 'SENDER'})!.role,
        ExternalParcelRole.sender,
      );
    });

    test('rôle inconnu : destinataire (le moins privilégié)', () {
      expect(
        MyExternalParcel.fromJson({..._json(), 'role': 'X'})!.role,
        ExternalParcelRole.recipient,
      );
    });

    test('id ou numéro absent : null', () {
      expect(MyExternalParcel.fromJson({..._json()}..remove('id')), isNull);
      expect(
        MyExternalParcel.fromJson({..._json()}..remove('trackingNumber')),
        isNull,
      );
    });

    test('champs absents : valeurs neutres', () {
      final p = MyExternalParcel.fromJson({
        'id': 'm1',
        'trackingNumber': 'DON-HY-1',
      })!;

      expect(p.status, ExternalParcelStatus.unknown);
      expect(p.steps, isEmpty);
      expect(p.departureAt, isNull);
      expect(p.photoUrl, isNull);
      expect(p.trackingUrl, isNull);
      expect(p.departureCity, '');
      expect(p.weightKg, 0);
    });

    test('égalité par valeur', () {
      expect(
        MyExternalParcel.fromJson(_json()),
        MyExternalParcel.fromJson(_json()),
      );
    });
  });

  group('ExternalParcelShare.fromJson', () {
    test('décode les six champs', () {
      final s = ExternalParcelShare.fromJson(const {
        'trackingUrl': 'https://yadony.com/t/abc',
        'appUrl': 'https://yadony.com/app/abc',
        'senderMessage': 'Bonjour expéditeur',
        'recipientArrivalMessage': 'Bonjour destinataire',
        'senderPhone': '+33612345678',
        'recipientPhone': '+221771234567',
      });

      expect(s.trackingUrl, 'https://yadony.com/t/abc');
      expect(s.appUrl, 'https://yadony.com/app/abc');
      expect(s.senderMessage, 'Bonjour expéditeur');
      expect(s.recipientArrivalMessage, 'Bonjour destinataire');
      expect(s.senderPhone, '+33612345678');
      expect(s.recipientPhone, '+221771234567');
    });

    test('champs absents : chaînes vides', () {
      final s = ExternalParcelShare.fromJson(const {});

      expect(s.trackingUrl, '');
      expect(s.senderMessage, '');
      expect(s.recipientPhone, '');
    });
  });

  group('ExternalParcelDraft.toJson', () {
    test('les sept champs du back', () {
      const d = ExternalParcelDraft(
        photoKey: 'external-parcels/a1/1_photo.jpg',
        weightKg: 4.5,
        contentCategory: 'CLOTHES',
        senderName: 'Awa',
        senderPhone: '+33612345678',
        recipientName: 'Moussa',
        recipientPhone: '+221771234567',
      );

      expect(d.toJson(), {
        'photoKey': 'external-parcels/a1/1_photo.jpg',
        'weightKg': 4.5,
        'contentCategory': 'CLOTHES',
        'senderName': 'Awa',
        'senderPhone': '+33612345678',
        'recipientName': 'Moussa',
        'recipientPhone': '+221771234567',
      });
    });
  });
}
