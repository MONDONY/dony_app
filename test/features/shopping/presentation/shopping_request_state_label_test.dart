import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_request_test_helpers.dart';

void main() {
  // La boutique livre chez le voyageur : personne ne lui a « remis » le colis.
  test('achat reçu par le voyageur : « Reçu », jamais « Remis »', () {
    final thread = requestThread(status: 'HANDED_OVER');
    expect(
      shoppingRequestStateLabel(
        lookupAppLocalizations(AppL10n.fr),
        thread,
        ShoppingRequestStage.underway,
      ),
      'Reçu',
    );
    expect(
      shoppingRequestStateLabel(
        lookupAppLocalizations(AppL10n.en),
        thread,
        ShoppingRequestStage.underway,
      ),
      'Received',
    );
  });
}
