import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ce qui appartient au compte qui part s'oublie à la déconnexion : la
/// partie Shopping est remise à zéro (`resetShoppingSessionMemory`) dans le
/// bloc `AccountResetGuard` du `BlocListener<AuthBloc>` de `app.dart`.
///
/// Le contenu de cette remise à zéro (accords, panier gardé, rappel de
/// paiement, cookies des sites marchands, échecs du vidage tus) est vérifié
/// par son propre test : `shopping_session_reset_test.dart`. Celui-ci ne
/// garde que le branchement, faute de pouvoir monter toute l'application.
void main() {
  test('déconnexion : la mémoire Shopping est remise à zéro sous '
      'AccountResetGuard', () {
    final source = File('lib/app/app.dart').readAsStringSync();
    final start = source.indexOf(
      'AccountResetGuard.shouldResetAccountScopedBlocs(state)',
    );
    expect(start, isNot(-1));
    final block = source.substring(start, start + 2900);
    expect(block, contains('resetShoppingSessionMemory('));
    expect(block, contains('getIt<ShoppingSiteBannerMemory>()'));
    expect(block, contains('getIt<ShoppingSelectionVault>()'));
    expect(block, contains('getIt<ShoppingDestinationMemory>()'));
  });

  test('lancement : la liste gardée se relit avant le drapeau', () {
    final source = File('lib/main.dart').readAsStringSync();
    final start = source.indexOf('loadShoppingConfigAtLaunch(');
    expect(start, isNot(-1));
    expect(
      source.substring(start, start + 200),
      contains('vault: getIt<ShoppingSelectionVault>()'),
    );
  });
}
