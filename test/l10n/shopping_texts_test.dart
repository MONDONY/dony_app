import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  group('textes anglais d’un achat en ligne', () {
    test('livraison chez le voyageur : à venir, jamais au passé', () {
      expect(
        en.shoppingSummaryDelivery('December 15'),
        "Estimated delivery at the traveler's around December 15",
      );
      expect(
        en.shoppingSenderDeliveryLine('December 15'),
        "Delivery to the traveler's address around December 15.",
      );
      expect(
        en.shoppingSenderDeliveryLineNoDate,
        "Delivery to the traveler's address.",
      );
      for (final text in [
        en.shoppingSummaryDelivery('December 15'),
        en.shoppingSenderDeliveryLine('December 15'),
        en.shoppingSenderDeliveryLineNoDate,
      ]) {
        expect(text, isNot(contains('Delivered')));
      }
    });

    test('titre de l’étape 2 et carte d’attente : deux textes différents', () {
      expect(
        en.shoppingProgressTravelerReplies,
        isNot(en.shoppingWaitingTitleGeneric),
      );
      expect(
        fr.shoppingProgressTravelerReplies,
        isNot(fr.shoppingWaitingTitleGeneric),
      );
    });

    // Le champ s'appelle « Date annoncée par la boutique » : l'aide repliée
    // nomme la même chose.
    test('aide de « Plus de détails » : la date annoncée par la boutique', () {
      expect(
        fr.shoppingOrderMoreHelp.toLowerCase(),
        contains(fr.shoppingOrderDateLabel.toLowerCase()),
      );
      expect(
        en.shoppingOrderMoreHelp.toLowerCase(),
        contains(en.shoppingOrderDateLabel.toLowerCase()),
      );
    });

    test('« Postal code », jamais « Postcode »', () {
      expect(en.shoppingCopyFieldPostalCode, 'Postal code');
      expect(en.shoppingDeliveryCityLabel, 'Postal code and city');
    });
  });
}
