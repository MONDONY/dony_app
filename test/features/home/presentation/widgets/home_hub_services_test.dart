import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/widgets/home_hub_services.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:dony/l10n/generated/app_localizations_en.dart';
import 'package:dony/l10n/generated/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(resetShoppingFlagForTest);

  /// Shopping visible : back allumé ET compte dans la liste PostHog.
  void shoppingOn() {
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(true);
  }

  group('hubRowServices', () {
    test('mode envoi, drapeau éteint : envoyer en premier, shopping « '
        'Bientôt » en dernier (inchangé)', () {
      final list = hubRowServices(
        SearchMode.trips,
        flights: true,
        shopping: false,
      );

      expect(list, const [
        HubService.sendParcel,
        HubService.publishTrip,
        HubService.flights,
        HubService.track,
        HubService.alerts,
        HubService.wallet,
        HubService.referral,
        HubService.shopping,
      ]);
      expect(list.last.soon, isTrue);
      expect(list, isNot(contains(HubService.scan)));
    });

    test('mode envoi, drapeau allumé : shopping en 3ᵉ place', () {
      shoppingOn();
      final list = hubRowServices(
        SearchMode.trips,
        flights: true,
        shopping: true,
      );

      expect(list, const [
        HubService.sendParcel,
        HubService.publishTrip,
        HubService.shopping,
        HubService.flights,
        HubService.track,
        HubService.alerts,
        HubService.wallet,
        HubService.referral,
      ]);
      expect(list[2].soon, isFalse);
    });

    test('mode envoi, drapeau allumé, billets coupés : shopping reste 3ᵉ', () {
      final list = hubRowServices(
        SearchMode.trips,
        flights: false,
        shopping: true,
      );

      expect(list.take(3), const [
        HubService.sendParcel,
        HubService.publishTrip,
        HubService.shopping,
      ]);
    });

    test('mode voyage : publier puis scanner en premier, shopping à sa place '
        'de toujours (dernière), quel que soit le drapeau', () {
      for (final on in [false, true]) {
        final list = hubRowServices(
          SearchMode.parcels,
          flights: true,
          shopping: on,
        );

        expect(list.take(2), [HubService.publishTrip, HubService.scan]);
        expect(list, contains(HubService.templates));
        expect(list.last, HubService.shopping, reason: 'drapeau $on');
      }
    });

    test('billets d avion masqués quand ils sont coupés', () {
      for (final mode in SearchMode.values) {
        for (final on in [false, true]) {
          expect(
            hubRowServices(mode, flights: false, shopping: on),
            isNot(contains(HubService.flights)),
          );
        }
      }
    });
  });

  group('hubServiceFamilies', () {
    test('drapeau éteint : cinq familles, shopping dans « Bientôt »', () {
      final families = hubServiceFamilies(flights: true, shopping: false);

      expect(families, hasLength(5));
      expect(families.last.$2, [HubService.shopping]);
      expect(families.first.$2, isNot(contains(HubService.shopping)));
      expect(families[2].$2, contains(HubService.flights));
    });

    test('drapeau allumé : shopping dans « Envoyer », « Bientôt » vide '
        '(masquée par la feuille)', () {
      final families = hubServiceFamilies(flights: true, shopping: true);

      expect(families, hasLength(5));
      expect(families.first.$2.take(2), [
        HubService.sendParcel,
        HubService.shopping,
      ]);
      expect(families.last.$2, isEmpty);
    });

    test('billets d avion retirés de leur famille quand ils sont coupés', () {
      final families = hubServiceFamilies(flights: false, shopping: false);

      expect(families[2].$2, [HubService.alerts]);
    });

    test('chaque service a un nom technique unique', () {
      final names = HubService.values.map((s) => s.analyticsName).toSet();

      expect(names, hasLength(HubService.values.length));
    });
  });

  group('HubService', () {
    test('drapeau éteint : seul shopping est à venir, sans écran, en gris', () {
      expect(HubService.values.where((s) => s.soon), [HubService.shopping]);
      expect(HubService.shopping.route, isNull);
      expect(HubService.shopping.tone, HubServiceTone.neutral);
    });

    test('drapeau allumé : plus aucun service à venir, shopping ouvre '
        '/shopping en terre cuite', () {
      shoppingOn();

      expect(HubService.values.where((s) => s.soon), isEmpty);
      expect(HubService.shopping.route, '/shopping');
      expect(HubService.shopping.tone, HubServiceTone.terra);
      expect(HubService.shopping.tab, isFalse);
    });

    for (final (label, back, account) in [
      ('back allumé, compte hors de la liste PostHog', true, false),
      ('back éteint, compte dans la liste PostHog', false, true),
    ]) {
      test('$label : shopping reste « Bientôt », sans écran, en gris', () {
        setShoppingConfig(ShoppingConfig(enabled: back));
        setShoppingAccountFlag(account);

        expect(HubService.shopping.soon, isTrue);
        expect(HubService.shopping.route, isNull);
        expect(HubService.shopping.tone, HubServiceTone.neutral);
      });
    }

    test('les autres services ne dépendent pas du drapeau', () {
      final off = {for (final s in HubService.values) s: (s.route, s.tone)};
      shoppingOn();
      for (final s in HubService.values) {
        if (s == HubService.shopping) continue;
        expect((s.route, s.tone), off[s], reason: s.name);
      }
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
        for (final (title, _) in hubServiceFamilies(
          flights: true,
          shopping: false,
        )) {
          expect(title(l), isNotEmpty);
        }
      });
    }
  });
}
