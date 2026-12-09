import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/home_hub_services.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:dony/l10n/generated/app_localizations_en.dart';
import 'package:dony/l10n/generated/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hubRowServices', () {
    test('mode envoi : envoyer en premier, shopping en dernier', () {
      final list = hubRowServices(SearchMode.trips, flights: true);

      expect(list.first, HubService.sendParcel);
      expect(list.last, HubService.shopping);
      expect(list, contains(HubService.track));
      expect(list, isNot(contains(HubService.scan)));
    });

    test('mode voyage : publier puis scanner en premier', () {
      final list = hubRowServices(SearchMode.parcels, flights: true);

      expect(list.take(2), [HubService.publishTrip, HubService.scan]);
      expect(list, contains(HubService.templates));
    });

    test('billets d avion masqués quand ils sont coupés', () {
      for (final mode in SearchMode.values) {
        expect(
          hubRowServices(mode, flights: false),
          isNot(contains(HubService.flights)),
        );
      }
    });
  });

  group('hubServiceFamilies', () {
    test('cinq familles, shopping dans « Bientôt »', () {
      final families = hubServiceFamilies(flights: true);

      expect(families, hasLength(5));
      expect(families.last.$2, [HubService.shopping]);
      expect(families[2].$2, contains(HubService.flights));
    });

    test('billets d avion retirés de leur famille quand ils sont coupés', () {
      final families = hubServiceFamilies(flights: false);

      expect(families[2].$2, [HubService.alerts]);
    });

    test('chaque service a un nom technique unique', () {
      final names = HubService.values.map((s) => s.analyticsName).toSet();

      expect(names, hasLength(HubService.values.length));
    });
  });

  group('HubService', () {
    test('seul shopping est à venir', () {
      expect(HubService.values.where((s) => s.soon), [HubService.shopping]);
    });

    test('suivre et scanner ouvrent un onglet', () {
      expect(HubService.values.where((s) => s.tab), [
        HubService.track,
        HubService.scan,
      ]);
    });

    for (final AppLocalizations l in [
      AppLocalizationsFr(),
      AppLocalizationsEn(),
    ]) {
      test('chaque service a un libellé (${l.localeName})', () {
        for (final s in HubService.values) {
          expect(s.label(l), isNotEmpty);
        }
      });

      test('chaque famille a un titre (${l.localeName})', () {
        for (final (title, _) in hubServiceFamilies(flights: true)) {
          expect(title(l), isNotEmpty);
        }
      });
    }
  });
}
