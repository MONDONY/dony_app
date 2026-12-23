import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/form_draft_test_doubles.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';

/// Trousseau en mémoire qui compte les écritures.
class _CountingStorage extends InMemoryFormDraftStorage {
  int writes = 0;

  @override
  Future<void> write(String key, String value) {
    writes++;
    return super.write(key, value);
  }
}

/// Trousseau qui ne se lit pas tant que [failing] est vrai.
class _FlakyReadStorage implements FormDraftStorage {
  _FlakyReadStorage(this._inner);

  final FormDraftStorage _inner;
  bool failing = true;

  @override
  Future<String?> read(String key) =>
      failing ? Future.error(Exception('muet')) : _inner.read(key);

  @override
  Future<void> write(String key, String value) => _inner.write(key, value);

  @override
  Future<void> delete(String key) => _inner.delete(key);
}

/// La liste d'articles survit à la fermeture de l'app (7 jours, par compte).
void main() {
  final now = DateTime(2026, 12, 22, 18);
  const delay = Duration(milliseconds: 20);
  const key = 'shopping_selection';

  late _CountingStorage storage;
  late Directory images;
  final vaults = <ShoppingSelectionVault>[];

  final robe = ShoppingSelectionItem(
    localId: 'a',
    merchantKey: 'zara',
    merchantCode: 'zara',
    merchantName: 'Zara',
    name: 'Robe longue plissée',
    priceAmount: 39.95,
    priceCurrency: 'EUR',
    productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
    imageSourceUrl: Uri.parse('https://static.zara.net/robe.jpg'),
    source: ShoppingItemSource.page,
    addedAt: DateTime(2026, 12, 22, 17),
  );

  setUp(() async {
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    storage = _CountingStorage();
    images = await Directory.systemTemp.createTemp('shopping_vault_test');
  });

  tearDown(() async {
    for (final v in vaults) {
      await v.dispose();
    }
    vaults.clear();
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    if (images.existsSync()) await images.delete(recursive: true);
  });

  ShoppingSelectionVault vault(
    String? uid, {
    Directory? directory,
    FormDraftStorage? on,
    DateTime Function()? clock,
    String? Function()? currentUid,
  }) {
    final v = ShoppingSelectionVault(
      storage: on ?? storage,
      currentUid: currentUid ?? () => uid,
      imageDirectory: () async => directory ?? images,
      clock: clock ?? () => now,
      writeDelay: delay,
    );
    vaults.add(v);
    return v;
  }

  Future<void> written() =>
      Future<void>.delayed(delay + const Duration(milliseconds: 40));

  /// L'app est tuée : plus personne n'écoute la liste, la mémoire est vide.
  Future<void> killApp(ShoppingSelectionVault v) async {
    await v.dispose();
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
  }

  String saved({
    required DateTime at,
    String uid = 'uid-1',
    String? image,
    Object? items,
  }) => jsonEncode({
    'v': 1,
    'uid': uid,
    'savedAt': at.toIso8601String(),
    'items':
        items ??
        [
          {...robe.toJson(), 'image': ?image},
        ],
  });

  test(
    'fermée puis rouverte : articles, tailles et photos reviennent',
    () async {
      final photo = File('${images.path}/a.jpg')..writeAsBytesSync([1]);
      final first = vault('uid-1')..start();
      ShoppingSelectionStore.add(
        robe.copyWith(
          options: () => 'M',
          quantity: 2,
          localImagePath: photo.path,
        ),
      );
      await written();
      await killApp(first);

      expect(await vault('uid-1').restore(), isTrue);

      expect(
        ShoppingSelectionStore.items.single,
        robe.copyWith(
          options: () => 'M',
          quantity: 2,
          localImagePath: photo.path,
        ),
      );
    },
  );

  test('un autre compte ne voit rien, et la liste du premier part', () async {
    storage.values[key] = saved(at: now);
    await vault('uid-2').restore();
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(storage.values, isEmpty);
  });

  test('au-delà de 7 jours : vide, et la clé est effacée', () async {
    storage.values[key] = saved(
      at: now.subtract(const Duration(days: 7, minutes: 1)),
    );
    await vault('uid-1').restore();
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(storage.values, isEmpty);
  });

  test('7 jours pile : la liste est encore là', () async {
    storage.values[key] = saved(at: now.subtract(const Duration(days: 7)));
    await vault('uid-1').restore();
    expect(ShoppingSelectionStore.items, hasLength(1));
  });

  test(
    'dossier de l’app déplacé par une mise à jour : la photo suit',
    () async {
      final moved = Directory('${images.path}/ailleurs')..createSync();
      File('${moved.path}/a.jpg').writeAsBytesSync([1]);
      storage.values[key] = saved(at: now, image: 'a.jpg');
      await vault('uid-1', directory: moved).restore();
      expect(
        ShoppingSelectionStore.items.single.localImagePath,
        '${moved.path}/a.jpg',
      );
    },
  );

  test('photo disparue : l’article reste, sans photo', () async {
    storage.values[key] = saved(at: now, image: 'partie.jpg');
    await vault('uid-1').restore();
    expect(ShoppingSelectionStore.items.single.name, robe.name);
    expect(ShoppingSelectionStore.items.single.localImagePath, isNull);
  });

  test('contenu illisible : vide, clé effacée, rien ne remonte', () async {
    for (final raw in [
      'pas du json',
      '[]',
      jsonEncode({'v': 99, 'uid': 'uid-1', 'items': <Object>[]}),
      jsonEncode({'v': 1, 'uid': 'uid-1', 'savedAt': 'hier', 'items': 3}),
      saved(at: now, items: 'robe'),
    ]) {
      storage.values[key] = raw;
      expect(await vault('uid-1').restore(), isTrue, reason: raw);
      expect(ShoppingSelectionStore.items, isEmpty, reason: raw);
      expect(storage.values, isEmpty, reason: raw);
    }
  });

  test('un article illisible n’emporte pas les autres', () async {
    storage.values[key] = saved(
      at: now,
      items: [
        {'name': 'sans lien'},
        robe.toJson(),
      ],
    );
    await vault('uid-1').restore();
    expect(ShoppingSelectionStore.items.single.localId, 'a');
  });

  test('stockage en panne : la liste marche en mémoire', () async {
    storage
      ..failReads = true
      ..failWrites = true;
    final v = vault('uid-1');
    // Faux : la liste gardée n'a pas pu être lue, ses photos ne doivent pas
    // être effacées.
    expect(await v.restore(), isFalse);
    v.start();
    ShoppingSelectionStore.add(robe);
    await written();
    expect(ShoppingSelectionStore.items, hasLength(1));
  });

  test('visiteur sans compte : rien n’est écrit', () async {
    vault(null).start();
    ShoppingSelectionStore.add(robe);
    await written();
    expect(storage.writes, 0);
    expect(storage.values, isEmpty);
  });

  test('cinq changements à la suite : une seule écriture', () async {
    vault('uid-1').start();
    for (var i = 0; i < 5; i++) {
      ShoppingSelectionStore.add(
        robe.copyWith(
          localId: '$i',
          productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p$i.html'),
        ),
      );
    }
    await written();
    expect(storage.writes, 1);
    final v = vault('uid-1');
    ShoppingSelectionStore.clear();
    await v.restore();
    expect(ShoppingSelectionStore.items, hasLength(5));
  });

  test('liste vidée : la clé est effacée', () async {
    vault('uid-1').start();
    ShoppingSelectionStore.add(robe);
    await written();
    expect(storage.values, isNotEmpty);
    ShoppingSelectionStore.clear();
    await written();
    expect(storage.values, isEmpty);
  });

  test('relire la liste ne repousse pas ses 7 jours', () async {
    final at = now.subtract(const Duration(days: 6));
    storage.values[key] = saved(at: at);
    final v = vault('uid-1')..start();
    await v.restore();
    await written();
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(storage.writes, 0);
    expect(
      (jsonDecode(storage.values[key]!) as Map)['savedAt'],
      at.toIso8601String(),
    );
  });

  test(
    'forget : la liste gardée part aussitôt, même avant l’écriture',
    () async {
      final v = vault('uid-1')..start();
      ShoppingSelectionStore.add(robe);
      await written();
      ShoppingSelectionStore.add(
        robe.copyWith(
          localId: 'b',
          productUrl: Uri.parse('https://www.zara.com/fr/fr/jupe-p2.html'),
        ),
      );
      await v.forget();
      ShoppingSelectionStore.clear();
      await written();
      expect(storage.values, isEmpty);
    },
  );

  test('compte changé pendant le délai : la liste de l’un ne s’écrit jamais '
      'au nom de l’autre', () async {
    String? uid = 'uid-1';
    vault(null, currentUid: () => uid).start();
    ShoppingSelectionStore.add(robe);
    uid = 'uid-2';
    await written();
    expect(storage.values, isEmpty);
  });

  group('compte qui part pendant la relecture au lancement', () {
    late Completer<Directory> directory;
    String? uid;

    /// Relecture arrêtée juste avant de rendre les articles.
    Future<({ShoppingSelectionVault vault, Future<bool> restored})>
    restoring() async {
      storage.values[key] = saved(at: now);
      uid = 'uid-1';
      directory = Completer();
      final v = ShoppingSelectionVault(
        storage: storage,
        currentUid: () => uid,
        imageDirectory: () => directory.future,
        clock: () => now,
        writeDelay: delay,
      );
      vaults.add(v);
      final restored = v.restore();
      await pumpEventQueue();
      return (vault: v, restored: restored);
    }

    test('déconnexion : sa liste ne revient jamais', () async {
      final (:vault, :restored) = await restoring();
      final forgotten = vault.forget();
      ShoppingSelectionStore.clear();
      directory.complete(images);
      await restored;
      await forgotten;
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(storage.values, isEmpty);
    });

    test('changement de compte : rien n’est rendu au suivant', () async {
      final (vault: _, :restored) = await restoring();
      uid = 'uid-2';
      directory.complete(images);
      await restored;
      expect(ShoppingSelectionStore.items, isEmpty);
    });
  });

  test(
    'un article déjà ajouté dans cette session n’est jamais écrasé',
    () async {
      storage.values[key] = saved(at: now);
      final other = robe.copyWith(localId: 'neuf', name: 'Baskets en toile');
      ShoppingSelectionStore.add(other);
      await vault('uid-1').restore();
      expect(ShoppingSelectionStore.items, [other]);
    },
  );

  group('voyageur choisi', () {
    final choice = ShoppingTripChoice.of(moussa(), abidjan);

    test('gardé avec la liste, et sans elle', () async {
      final first = vault('uid-1')..start();
      ShoppingTripChoiceStore.choose(choice);
      await written();
      await killApp(first);

      final second = vault('uid-1');
      expect(await second.restore(), isTrue);
      expect(ShoppingTripChoiceStore.value, choice);
      expect(ShoppingSelectionStore.items, isEmpty);

      second.start();
      ShoppingSelectionStore.add(robe);
      await written();
      await killApp(second);
      await vault('uid-1').restore();
      expect(ShoppingTripChoiceStore.value, choice);
      expect(ShoppingSelectionStore.items.single.localId, 'a');
    });

    test('un autre compte ne le voit jamais', () async {
      final first = vault('uid-1')..start();
      ShoppingTripChoiceStore.choose(choice);
      await written();
      await killApp(first);

      await vault('uid-2').restore();
      expect(ShoppingTripChoiceStore.value, isNull);
      expect(await storage.read(key), isNull);
    });

    test('déjà parti : oublié, les articles restent', () async {
      final first = vault('uid-1')..start();
      ShoppingSelectionStore.add(robe);
      ShoppingTripChoiceStore.choose(
        ShoppingTripChoice(
          tripId: 't',
          travelerName: 'Moussa D.',
          departureDate: DateTime(2026, 12, 21),
          destination: abidjan,
        ),
      );
      await written();
      await killApp(first);

      await vault('uid-1').restore();
      expect(ShoppingTripChoiceStore.value, isNull);
      expect(ShoppingSelectionStore.items, hasLength(1));
    });

    test('plus d article ni de voyageur : rien ne reste gardé', () async {
      vault('uid-1').start();
      ShoppingTripChoiceStore.choose(choice);
      await written();
      expect(await storage.read(key), isNotNull);
      ShoppingTripChoiceStore.clear();
      await written();
      expect(await storage.read(key), isNull);
    });

    test('voyageur choisi d office avant la fin de la relecture : la liste '
        'gardée revient quand même, et reste gardée', () async {
      final first = vault('uid-1')..start();
      ShoppingSelectionStore.add(robe);
      await written();
      await killApp(first);

      ShoppingTripChoiceStore.choose(choice);
      final second = vault('uid-1');
      await second.restore();
      second.start();
      expect(ShoppingSelectionStore.items.single.localId, 'a');
      expect(ShoppingTripChoiceStore.value, choice);
      ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(fanta(), abidjan));
      await written();
      expect(await storage.read(key), contains('robe-p1'));
    });

    test('trousseau muet au lancement : un voyageur choisi d office n efface '
        'pas la liste gardée', () async {
      final first = vault('uid-1')..start();
      ShoppingSelectionStore.add(robe);
      await written();
      await killApp(first);

      final flaky = _FlakyReadStorage(storage);
      final second = vault('uid-1', on: flaky);
      expect(await second.restore(), isFalse);
      second.start();
      // Toujours muet : rien n'est écrit par-dessus.
      ShoppingTripChoiceStore.choose(choice);
      await written();
      expect(await storage.read(key), contains('robe-p1'));
      // Il répond de nouveau : la liste revient avant l'écriture.
      flaky.failing = false;
      ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(fanta(), abidjan));
      await written();
      expect(ShoppingSelectionStore.items.single.localId, 'a');
      expect(await storage.read(key), contains('robe-p1'));
    });

    test('voyageur choisi pendant la relecture : jamais écrasé', () async {
      final first = vault('uid-1')..start();
      ShoppingTripChoiceStore.choose(choice);
      await written();
      await killApp(first);

      final fresh = ShoppingTripChoice.of(fanta(), abidjan);
      ShoppingTripChoiceStore.choose(fresh);
      await vault('uid-1').restore();
      expect(ShoppingTripChoiceStore.value, fresh);
    });
  });
}
