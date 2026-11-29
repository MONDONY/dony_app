import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _baseJson() => {
  'id': 'a1',
  'travelerId': 't1',
  'departureCity': 'Paris',
  'arrivalCity': 'Dakar',
  'departureDate': '2026-12-05',
  'availableKg': 20,
  'totalKg': 20,
  'pricePerKg': 9,
  'status': 'ACTIVE',
  'createdAt': '2026-11-01T10:00:00',
  'updatedAt': '2026-11-01T10:00:00',
};

void main() {
  group('SeriesDateModel.tryParse', () {
    test('lit une date complète', () {
      final d = SeriesDateModel.tryParse({
        'announcementId': 'b2',
        'departureDate': '2026-12-12',
        'availableKg': 12.5,
        'status': 'FULL',
      });
      expect(d, isNotNull);
      expect(d!.announcementId, 'b2');
      expect(d.departureDate, DateTime(2026, 12, 12));
      expect(d.availableKg, 12.5);
      expect(d.isFull, isTrue);
    });

    test('statut absent : réservable ; kilos absents : null', () {
      final d = SeriesDateModel.tryParse({
        'announcementId': 'b2',
        'departureDate': '2026-12-12',
      });
      expect(d!.status, 'ACTIVE');
      expect(d.isFull, isFalse);
      expect(d.availableKg, isNull);
    });

    test('ligne inexploitable : null', () {
      expect(SeriesDateModel.tryParse('x'), isNull);
      expect(SeriesDateModel.tryParse({'departureDate': '2026-12-12'}), isNull);
      expect(
        SeriesDateModel.tryParse({
          'announcementId': 'b2',
          'departureDate': 'pas une date',
        }),
        isNull,
      );
    });

    test('toJson : date sans heure', () {
      final json = SeriesDateModel(
        announcementId: 'b2',
        departureDate: DateTime(2026, 12, 12),
        availableKg: 10,
        status: 'FULL',
      ).toJson();
      expect(json, {
        'announcementId': 'b2',
        'departureDate': '2026-12-12',
        'availableKg': 10.0,
        'status': 'FULL',
      });
    });
  });

  group('seriesDatesFromJson', () {
    test('absent ou pas une liste : aucune autre date', () {
      expect(seriesDatesFromJson(null), isEmpty);
      expect(seriesDatesFromJson('x'), isEmpty);
    });

    test('ignore les lignes illisibles sans casser la liste', () {
      final dates = seriesDatesFromJson([
        {'announcementId': 'b2', 'departureDate': '2026-12-12'},
        'cassée',
        {'announcementId': 'b3', 'departureDate': '2026-12-19'},
      ]);
      expect(dates.map((d) => d.announcementId), ['b2', 'b3']);
    });

    test('aller-retour via seriesDatesToJson', () {
      final dates = seriesDatesFromJson([
        {
          'announcementId': 'b2',
          'departureDate': '2026-12-12',
          'availableKg': 7,
          'status': 'ACTIVE',
        },
      ]);
      expect(
        seriesDatesFromJson(seriesDatesToJson(dates)).single.availableKg,
        7,
      );
    });
  });

  group('AnnouncementModel.otherDates', () {
    test('ancien back sans le champ : liste vide, pas de série', () {
      final a = AnnouncementModel.fromJson(_baseJson());
      expect(a.otherDates, isEmpty);
      expect(a.hasOtherDates, isFalse);
    });

    test('avec les autres dates : lues dans l\'ordre reçu', () {
      final a = AnnouncementModel.fromJson({
        ..._baseJson(),
        'otherDates': [
          {'announcementId': 'b2', 'departureDate': '2026-12-12'},
          {
            'announcementId': 'b3',
            'departureDate': '2026-12-19',
            'status': 'FULL',
          },
        ],
      });
      expect(a.hasOtherDates, isTrue);
      expect(a.otherDates.map((d) => d.announcementId), ['b2', 'b3']);
      expect(a.otherDates.last.isFull, isTrue);
    });

    test('toJson réécrit otherDates', () {
      final a = AnnouncementModel.fromJson({
        ..._baseJson(),
        'otherDates': [
          {'announcementId': 'b2', 'departureDate': '2026-12-12'},
        ],
      });
      final back = AnnouncementModel.fromJson(a.toJson());
      expect(back.otherDates.single.announcementId, 'b2');
    });
  });
}
