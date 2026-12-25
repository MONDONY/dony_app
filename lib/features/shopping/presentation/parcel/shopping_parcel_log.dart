import 'dart:async';

import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';

/// Geste d'une ligne de la fiche d'un achat ; [wire] est la valeur `line` de
/// `shopping_parcel_line_opened`.
enum ShoppingParcelLine {
  order('order'),

  /// « Ajouter », à droite d'une commande sans numéro.
  orderNumber('order_number'),
  address('address'),
  reception('reception'),
  items('items'),
  tracking('tracking'),
  places('places'),
  code('pickup_code'),
  recipient('recipient'),
  payment('transport'),
  late('late');

  const ShoppingParcelLine(this.wire);

  final String wire;
}

/// Mesure `shopping_parcel_line_opened` : la ligne et la boutique (même règle
/// que `shopping_address_copied`), jamais ce que la ligne affiche. Émis depuis
/// le widget : geste d'intention sans état métier.
void logShoppingParcelLineOpened(BidModel bid, ShoppingParcelLine line) {
  unawaited(
    getItSafe<AnalyticsService>()?.logEvent(
      AnalyticsEvents.shoppingParcelLineOpened,
      properties: shoppingEventProperties(
        merchant:
            shoppingVitrineAnalyticsCode(bid.shopping?.merchantCode) ??
            shoppingMerchantAnalyticsCode(name: bid.shopping?.merchantName),
        line: line.wire,
      ),
    ),
  );
}
