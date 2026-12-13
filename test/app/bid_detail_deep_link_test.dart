import 'package:dony/app/app.dart';
import 'package:dony/app/bid_detail_deep_link.dart';
import 'package:dony/app/router.dart';
import 'package:flutter_test/flutter_test.dart';

/// `yadony://bids/{uuid}` est le deeplink des notifications d'un colis côté
/// back (`NotificationDeeplink` : HANDOVER_CONFIRMATION_PENDING,
/// BID_ACCEPTED…). L'app n'en routait que les chemins mobile money : le lien
/// ouvrait l'app sans aller à la fiche (recette « remise et livraison
/// confirmées », Redmi).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const uuid = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
  const other = '9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d';

  group('resolveBidDetailDeepLink', () {
    test('résout un UUID valide vers la fiche du colis', () {
      expect(
        resolveBidDetailDeepLink(Uri.parse('yadony://bids/$uuid')),
        '/bids/$uuid',
      );
    });

    test('accepte un UUID en majuscules', () {
      final upper = uuid.toUpperCase();
      expect(
        resolveBidDetailDeepLink(Uri.parse('yadony://bids/$upper')),
        '/bids/$upper',
      );
    });

    test('garde les actions que la fiche sait ouvrir', () {
      // Mise en avant de la commande d'un achat en ligne accepté.
      expect(kBidDetailDeepLinkActions, contains('shopping-order'));
      for (final action in kBidDetailDeepLinkActions) {
        expect(
          resolveBidDetailDeepLink(
            Uri.parse('yadony://bids/$uuid?action=$action'),
          ),
          '/bids/$uuid?action=$action',
          reason: action,
        );
      }
    });

    test('retire une action inconnue et tout autre paramètre', () {
      expect(
        resolveBidDetailDeepLink(
          Uri.parse('yadony://bids/$uuid?action=admin&from=payment'),
        ),
        '/bids/$uuid',
      );
    });

    test('ignore un autre schéma', () {
      expect(resolveBidDetailDeepLink(Uri.parse('https://bids/$uuid')), isNull);
    });

    test('ignore un autre hôte', () {
      expect(
        resolveBidDetailDeepLink(Uri.parse('yadony://negotiations/$uuid')),
        isNull,
      );
    });

    test('ignore un identifiant non UUID', () {
      expect(resolveBidDetailDeepLink(Uri.parse('yadony://bids/42')), isNull);
    });

    test("ignore l'absence d'identifiant", () {
      expect(resolveBidDetailDeepLink(Uri.parse('yadony://bids')), isNull);
      expect(resolveBidDetailDeepLink(Uri.parse('yadony://bids/')), isNull);
    });

    test('ignore une tentative de remontée', () {
      expect(
        resolveBidDetailDeepLink(Uri.parse('yadony://bids/../admin')),
        isNull,
      );
    });

    test('laisse les chemins plus longs aux autres résolveurs', () {
      for (final link in [
        'yadony://bids/$uuid/mobile-money/awaiting',
        'yadony://bids/$uuid/negotiation',
        'yadony://bids/$uuid/supplements/$other/mobile-money/awaiting',
      ]) {
        expect(resolveBidDetailDeepLink(Uri.parse(link)), isNull, reason: link);
      }
    });
  });

  group('resolveParameterizedDeepLink (ordre des résolveurs de app.dart)', () {
    test('yadony://bids/{id} ouvre la fiche du colis', () {
      expect(
        resolveParameterizedDeepLink(Uri.parse('yadony://bids/$uuid')),
        '/bids/$uuid',
      );
    });

    test('le mobile money du même hôte reste sur son écran d\'attente', () {
      expect(
        resolveParameterizedDeepLink(
          Uri.parse('yadony://bids/$uuid/mobile-money/awaiting'),
        ),
        '/bids/$uuid/mobile-money/awaiting',
      );
      expect(
        resolveParameterizedDeepLink(
          Uri.parse(
            'yadony://bids/$uuid/supplements/$other/mobile-money/awaiting',
          ),
        ),
        '/bids/$uuid/supplements/$other/mobile-money/awaiting',
      );
      expect(
        resolveParameterizedDeepLink(
          Uri.parse(
            'yadony://bids/$uuid/amendments/$other/mobile-money/awaiting',
          ),
        ),
        '/bids/$uuid/amendments/$other/mobile-money/awaiting',
      );
      expect(
        resolveParameterizedDeepLink(
          Uri.parse('yadony://negotiations/$uuid/mobile-money/awaiting'),
        ),
        '/negotiations/$uuid/mobile-money/awaiting',
      );
    });

    test('un chemin non reconnu reste sans route', () {
      expect(
        resolveParameterizedDeepLink(Uri.parse('yadony://bids/$uuid/edit')),
        isNull,
      );
      expect(
        resolveParameterizedDeepLink(Uri.parse('yadony://admin/$uuid')),
        isNull,
      );
    });

    test('chaque route rendue pour la fiche est une route du routeur', () {
      for (final link in [
        'yadony://bids/$uuid',
        'yadony://bids/$uuid?action=new-code',
        'yadony://bids/$uuid?action=supplement',
        'yadony://bids/$uuid?action=amendment',
        'yadony://bids/$uuid?action=shopping-order',
      ]) {
        final route = resolveParameterizedDeepLink(Uri.parse(link))!;
        final match = appRouter.configuration.findMatch(Uri.parse(route));
        expect(match.isError, isFalse, reason: route);
        expect(match.uri.path, '/bids/$uuid', reason: route);
      }
    });
  });
}
