import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/store_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Map<String, Object> _range(String open, String close) => {
  'open': open,
  'close': close,
};

StoreHoursModel _hours(Map<String, List<Map<String, Object>>> days) =>
    StoreHoursModel.fromJson(days);

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUpAll(() async => initializeDateFormatting());

  group('storeTimeLabel', () {
    test('français : 8h, 17h30, minuit', () {
      expect(storeTimeLabel(fr, 480), '8h');
      expect(storeTimeLabel(fr, 1050), '17h30');
      expect(storeTimeLabel(fr, 1440), 'minuit');
      expect(storeTimeLabel(fr, 0), 'minuit');
    });

    test('anglais : 8 AM, 5:30 PM, 12 PM, midnight', () {
      expect(storeTimeLabel(en, 480), '8 AM');
      expect(storeTimeLabel(en, 1050), '5:30 PM');
      expect(storeTimeLabel(en, 720), '12 PM');
      expect(storeTimeLabel(en, 1440), 'midnight');
    });
  });

  group('storeDayShort', () {
    test('trois lettres, majuscule, sans point', () {
      expect(storeDayShort(fr, 'monday'), 'Lun');
      expect(storeDayShort(fr, 'sunday'), 'Dim');
      expect(storeDayShort(en, 'thursday'), 'Thu');
    });
  });

  group('storeHoursSummary', () {
    final weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday'];

    test('lundi au samedi, mêmes horaires', () {
      final hours = _hours({
        for (final d in [...weekdays, 'saturday'])
          d: [_range('08:00', '18:00')],
      });
      expect(storeHoursSummary(fr, hours), ['Lundi au samedi, 8h à 18h']);
      expect(storeHoursSummary(en, hours), [
        'Monday to Saturday, 8 AM to 6 PM',
      ]);
    });

    test('tous les jours', () {
      final hours = _hours({
        for (final d in StoreHoursModel.dayKeys) d: [_range('10:00', '19:30')],
      });
      expect(storeHoursSummary(fr, hours), ['Tous les jours, 10h à 19h30']);
    });

    test('deux groupes, pause de midi', () {
      final hours = _hours({
        for (final d in weekdays)
          d: [_range('09:00', '12:00'), _range('14:00', '17:30')],
        'saturday': [_range('09:00', '13:00')],
      });
      expect(storeHoursSummary(fr, hours), [
        'Lundi au vendredi, 9h à 12h, 14h à 17h30',
        'Samedi, 9h à 13h',
      ]);
    });

    test('jours non consécutifs et fermeture à minuit', () {
      final hours = _hours({
        'monday': [_range('08:00', '18:00')],
        'wednesday': [_range('08:00', '18:00')],
        'saturday': [_range('10:00', '00:00')],
        'sunday': [_range('10:00', '00:00')],
      });
      expect(storeHoursSummary(fr, hours), [
        'Lundi, mercredi, 8h à 18h',
        'Samedi, dimanche, 10h à minuit',
      ]);
    });

    test('jamais ouvert', () {
      expect(storeHoursSummary(fr, const StoreHoursModel()), [
        'Fermé tous les jours',
      ]);
    });
  });

  group('storePhoneLabel', () {
    test('numéro groupé comme sur la carte du magasin', () {
      expect(storePhoneLabel('+2250700000000'), '+225 07 00 00 00 00');
      expect(storePhoneLabel('+33142000000'), '+33 1 42 00 00 00');
      expect(storePhoneLabel('+223 76123456'), '+223 76 12 34 56');
      expect(storePhoneLabel('+221771234567'), '+221 77 123 45 67');
      expect(storePhoneLabel('+12125550100'), '+1 212 555 0100');
    });

    test('indicatif inconnu ou numéro local : affiché tel quel', () {
      expect(storePhoneLabel('+999123456'), '+999123456');
      expect(storePhoneLabel('0700000000'), '0700000000');
      expect(storePhoneLabel('+1 2'), '+1 2');
    });
  });

  group('storeStatusLabel', () {
    test('ouvert ou fermé, avec le libellé du serveur quand il existe', () {
      expect(
        storeStatusLabel(
          fr,
          const StoreModel(
            id: 's',
            name: 'n',
            openNow: true,
            nextChangeLabel: 'jusqu’à 18h',
          ),
        ),
        'Ouvert · jusqu’à 18h',
      );
      expect(
        storeStatusLabel(
          fr,
          const StoreModel(
            id: 's',
            name: 'n',
            nextChangeLabel: 'ouvre lundi, 9h',
          ),
        ),
        'Fermé · ouvre lundi, 9h',
      );
      expect(
        storeStatusLabel(fr, const StoreModel(id: 's', name: 'n')),
        'Fermé',
      );
      expect(
        storeStatusLabel(
          en,
          const StoreModel(id: 's', name: 'n', openNow: true),
        ),
        'Open',
      );
    });
  });
}
