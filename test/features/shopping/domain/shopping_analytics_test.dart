import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shoppingMerchantAnalyticsCode', () {
    test('code connu : rendu tel quel, casse ignorée', () {
      expect(shoppingMerchantAnalyticsCode(code: 'zara'), 'zara');
      expect(shoppingMerchantAnalyticsCode(code: ' SHEIN '), 'shein');
    });

    test('code inconnu et nom libre : rien (jamais le nom saisi)', () {
      expect(
        shoppingMerchantAnalyticsCode(code: 'boutique-x', name: 'Chez Awa'),
        isNull,
      );
      expect(shoppingMerchantAnalyticsCode(name: 'Mon voisin Paul'), isNull);
      expect(shoppingMerchantAnalyticsCode(), isNull);
      expect(shoppingMerchantAnalyticsCode(code: '', name: '  '), isNull);
    });

    test('nom d une boutique connue, sans code : le code de la boutique', () {
      expect(shoppingMerchantAnalyticsCode(name: 'Zara'), 'zara');
      expect(shoppingMerchantAnalyticsCode(name: 'h&m'), 'hm');
      expect(shoppingMerchantAnalyticsCode(name: ' ASOS '), 'asos');
    });

    test('code inconnu mais nom d une boutique connue : par le nom', () {
      expect(
        shoppingMerchantAnalyticsCode(code: 'autre', name: 'Amazon'),
        'amazon',
      );
    });
  });

  group('shoppingEventProperties', () {
    test('seules les valeurs présentes partent', () {
      expect(shoppingEventProperties(), isEmpty);
      expect(
        shoppingEventProperties(
          merchant: 'zara',
          weight: 2.5,
          conform: false,
          reason: ShoppingProblemReason.missingOrDifferent,
          errorCode: 'shopping-already-received',
          action: 'add',
          field: 'street',
        ),
        {
          'merchant': 'zara',
          'weight': 2.5,
          'conform': false,
          'reason': 'missing_or_different',
          'error_code': 'shopping-already-received',
          'action': 'add',
          'field': 'street',
        },
      );
    });

    test('aucune clé d adresse, de nom, de numéro de commande ou de lien', () {
      final keys = shoppingEventProperties(
        merchant: 'zara',
        weight: 1,
        conform: true,
        reason: ShoppingProblemReason.damaged,
        errorCode: 'x',
        action: 'add',
        field: 'all',
      ).keys;
      const forbidden = [
        'address',
        'street',
        'recipientName',
        'recipient_name',
        'orderNumber',
        'order_number',
        'phone',
        'url',
        'link',
        'amount',
        'name',
        'merchantName',
      ];
      for (final key in forbidden) {
        expect(keys, isNot(contains(key)));
      }
    });
  });

  test('noms des événements shopping', () {
    expect(AnalyticsEvents.shoppingParcelCreated, 'shopping_parcel_created');
    expect(AnalyticsEvents.shoppingConsentGiven, 'shopping_consent_given');
    expect(AnalyticsEvents.shoppingAddressCopied, 'shopping_address_copied');
    expect(AnalyticsEvents.shoppingItemLinkOpened, 'shopping_item_link_opened');
    expect(AnalyticsEvents.shoppingOrderRecorded, 'shopping_order_recorded');
    expect(AnalyticsEvents.shoppingOrderFailed, 'shopping_order_failed');
    expect(
      AnalyticsEvents.shoppingReceptionConfirmed,
      'shopping_reception_confirmed',
    );
    expect(
      AnalyticsEvents.shoppingReceptionProblem,
      'shopping_reception_problem',
    );
    expect(
      AnalyticsEvents.shoppingReceptionFailed,
      'shopping_reception_failed',
    );
    expect(AnalyticsEvents.shoppingStrayDeclared, 'shopping_stray_declared');
  });
}
