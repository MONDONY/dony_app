import 'package:dony/core/currency/country_catalog.dart';
import 'package:dony/core/phone/phone_country.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/data/company_account.dart';
import 'package:dony/features/company_stores/data/store_timezone.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Pays nommés par l'app (`countryName…` des ARB), dont ceux hors catalogue.
const _appCountryNameCodes = [
  'CD', 'GN', 'MA', 'BG', 'CZ', 'DK', 'HU', 'PL', 'RO', 'SE', //
];

void main() {
  group('storeTimezoneFor', () {
    test('pays à un seul fuseau', () {
      expect(storeTimezoneFor('CI', 5.35, -4.0), 'Africa/Abidjan');
      expect(storeTimezoneFor('sn', 14.7, -17.4), 'Africa/Dakar');
      expect(storeTimezoneFor('ML', 12.6, -8.0), 'Africa/Bamako');
      expect(storeTimezoneFor('CM', 4.05, 9.7), 'Africa/Douala');
      expect(storeTimezoneFor('FR', 48.89, 2.35), 'Europe/Paris');
      expect(storeTimezoneFor('GB', 51.5, -0.1), 'Europe/London');
    });

    test('États-Unis et Canada : fuseau selon la longitude', () {
      expect(storeTimezoneFor('US', 40.7, -74.0), 'America/New_York');
      expect(storeTimezoneFor('US', 41.9, -87.6), 'America/Chicago');
      expect(storeTimezoneFor('US', 39.7, -105.0), 'America/Denver');
      expect(storeTimezoneFor('US', 34.05, -118.2), 'America/Los_Angeles');
      expect(storeTimezoneFor('CA', 45.5, -73.6), 'America/Toronto');
      expect(storeTimezoneFor('CA', 49.3, -123.1), 'America/Vancouver');
    });

    test('pays des listes de l’app, hors catalogue', () {
      expect(storeTimezoneFor('GN', 9.5, -13.7), 'Africa/Conakry');
      expect(storeTimezoneFor('NG', 6.5, 3.4), 'Africa/Lagos');
      expect(storeTimezoneFor('MA', 33.6, -7.6), 'Africa/Casablanca');
      expect(storeTimezoneFor('CD', -4.3, 15.3), 'Africa/Kinshasa');
      expect(storeTimezoneFor('CD', -11.7, 27.5), 'Africa/Lubumbashi');
      expect(storeTimezoneFor('PL', 52.2, 21.0), 'Europe/Warsaw');
      expect(storeTimezoneFor('SE', 59.3, 18.1), 'Europe/Stockholm');
    });

    test('chaque pays proposé par l’app a son fuseau', () {
      final l = lookupAppLocalizations(AppL10n.fr);
      final codes = {
        for (final c in CountryCatalog.all) c.code,
        for (final c in kPhoneCountries) c.code,
        for (final code in _appCountryNameCodes)
          if (countryName(l, code) != code) code,
      };
      for (final code in codes) {
        expect(
          storeTimezoneFor(code, 0, 0),
          isNot(startsWith('Etc/')),
          reason: code,
        );
      }
    });

    test('pays inconnu : fuseau déduit de la longitude', () {
      expect(storeTimezoneFor('ZZ', 0, 0), 'Etc/GMT');
      expect(storeTimezoneFor('ZZ', 5.6, -0.2), 'Etc/GMT');
      expect(storeTimezoneFor('ZZ', 9, 38.7), 'Etc/GMT-3');
      expect(storeTimezoneFor('ZZ', -22.9, -43.2), 'Etc/GMT+3');
      expect(storeTimezoneFor('', 0, 179.9), 'Etc/GMT-12');
      expect(storeTimezoneFor('', 0, -179.9), 'Etc/GMT+12');
    });

    // Base IANA complète, comme celle de la JVM du back (`ZoneId`).
    test('chaque fuseau rendu est un identifiant IANA connu', () {
      tz_data.initializeTimeZones();
      for (final zone in storeTimezones) {
        expect(() => tz.getLocation(zone), returnsNormally, reason: zone);
      }
      for (var lng = -180.0; lng <= 180; lng += 7.5) {
        final zone = storeTimezoneFor('ZZ', 0, lng);
        expect(() => tz.getLocation(zone), returnsNormally, reason: zone);
      }
    });
  });

  group('isCompanyAccount', () {
    const base = UserModel(
      id: 'u1',
      roles: ['TRAVELER'],
      kycStatus: 'VERIFIED',
      status: 'ACTIVE',
    );

    test('GP Pro avec raison sociale et pays : société', () {
      expect(
        isCompanyAccount(
          base.copyWith(
            gpPro: true,
            businessName: 'ETS KONE',
            businessCountry: 'CI',
          ),
        ),
        isTrue,
      );
    });

    test('sans GP Pro, sans raison sociale ou sans pays : pas une société', () {
      expect(isCompanyAccount(null), isFalse);
      expect(isCompanyAccount(base), isFalse);
      expect(
        isCompanyAccount(
          base.copyWith(gpPro: true, businessName: ' ', businessCountry: 'CI'),
        ),
        isFalse,
      );
      expect(
        isCompanyAccount(base.copyWith(gpPro: true, businessName: 'ETS')),
        isFalse,
      );
      expect(
        isCompanyAccount(
          base.copyWith(businessName: 'ETS', businessCountry: 'CI'),
        ),
        isFalse,
      );
    });
  });
}
