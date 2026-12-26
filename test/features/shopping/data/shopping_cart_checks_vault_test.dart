import 'dart:convert';

import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/form_draft_test_doubles.dart';

void main() {
  late InMemoryFormDraftStorage storage;
  late DateTime now;
  String? uid;

  setUp(() {
    storage = InMemoryFormDraftStorage();
    now = DateTime(2026, 12, 24, 10);
    uid = 'awa';
  });

  ShoppingCartChecksVault vault() => ShoppingCartChecksVault(
    storage: storage,
    currentUid: () => uid,
    clock: () => now,
  );

  test(
    'les cases d un colis reviennent après une fermeture de l app',
    () async {
      await vault().write('bid-1', {'a', 'b'});
      expect(await vault().read('bid-1'), {'a', 'b'});
      expect(await vault().read('bid-2'), isEmpty);
    },
  );

  test(
    'chaque colis a ses 7 jours, comptés depuis son dernier geste',
    () async {
      final v = vault();
      await v.write('vieux', {'a'});
      now = now.add(const Duration(days: 5));
      await v.write('récent', {'b'});
      now = now.add(const Duration(days: 3));
      expect(await v.read('vieux'), isEmpty);
      expect(await v.read('récent'), {'b'});
      // Une écriture suivante ne garde pas les colis trop vieux.
      await v.write('récent', {'b', 'c'});
      final saved = jsonDecode(storage.values.values.single) as Map;
      expect((saved['parcels'] as Map).keys, ['récent']);
    },
  );

  test('deux cases cochées de suite ne s effacent pas l une l autre', () async {
    final v = vault();
    await Future.wait([
      v.write('bid-1', {'a'}),
      v.write('bid-2', {'b'}),
    ]);
    expect(await v.read('bid-1'), {'a'});
    expect(await v.read('bid-2'), {'b'});
  });

  test('tout décoché : le colis est oublié, puis plus rien sur le '
      'téléphone', () async {
    final v = vault();
    await v.write('bid-1', {'a'});
    await v.write('bid-1', {});
    expect(storage.values, isEmpty);
  });

  test('un autre compte ne lit ni n écrase les cases du premier, un visiteur '
      'n écrit rien', () async {
    await vault().write('bid-1', {'a'});
    uid = 'moussa';
    expect(await vault().read('bid-1'), isEmpty);
    uid = null;
    final before = {...storage.values};
    await vault().write('bid-1', {'z'});
    expect(storage.values, before);
  });

  test('déconnexion : tout est effacé, une écriture demandée avant ne revient '
      'pas', () async {
    final v = vault();
    await v.write('bid-1', {'a'});
    final late = v.write('bid-1', {'a', 'b'});
    final forgotten = v.forget();
    await Future.wait([late, forgotten]);
    expect(storage.values, isEmpty);
  });

  test(
    'trousseau muet ou contenu illisible : aucune erreur, liste vide',
    () async {
      storage.failReads = true;
      expect(await vault().read('bid-1'), isEmpty);
      storage.failReads = false;
      storage.values['shopping_cart_checks'] = '{pas du json';
      expect(await vault().read('bid-1'), isEmpty);
      storage.failWrites = true;
      await vault().write('bid-1', {'a'});
    },
  );
}
