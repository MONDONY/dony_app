import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ce qui appartient au compte qui part s'oublie à la déconnexion : le
/// brouillon de panier de la vitrine (« Trouver un voyageur ») est vidé dans
/// le même bloc que les accords de réception retenus pour la session. Sans
/// lui, le compte suivant retrouvait la boutique et le lien du panier du
/// précédent dans sa première demande « achat en ligne ».
void main() {
  test('déconnexion : le brouillon de panier est vidé avec les accords de '
      'réception', () {
    final source = File('lib/app/app.dart').readAsStringSync();
    final start = source.indexOf(
      'AccountResetGuard.shouldResetAccountScopedBlocs(state)',
    );
    expect(start, isNot(-1));
    final block = source.substring(start, start + 2500);
    expect(block, contains('resetShoppingConsentMemory();'));
    expect(block, contains('ShoppingCartDraftStore.clear();'));
  });
}
