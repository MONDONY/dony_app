import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('normalize : base64url de 1 à 64 caractères, rien d’autre', () {
    expect(PendingExternalClaimStore.normalize(' $_token '), _token);
    expect(PendingExternalClaimStore.normalize('a'), 'a');
    expect(PendingExternalClaimStore.normalize('a' * 64), 'a' * 64);
    expect(PendingExternalClaimStore.normalize('a' * 65), isNull);
    expect(PendingExternalClaimStore.normalize(''), isNull);
    expect(PendingExternalClaimStore.normalize('  '), isNull);
    expect(PendingExternalClaimStore.normalize('../admin'), isNull);
    expect(PendingExternalClaimStore.normalize('a%2Fb'), isNull);
    expect(PendingExternalClaimStore.normalize(null), isNull);
  });

  test('save ignore un jeton mal formé', () async {
    final store = PendingExternalClaimStore();
    await store.save('../admin');
    expect(store.current, isNull);
  });

  test('take rend le jeton une seule fois, puis l’efface du disque', () async {
    final store = PendingExternalClaimStore();
    await store.ready;
    await store.save(_token);
    expect(store.take(), _token);
    expect(store.take(), isNull);
    expect(store.current, isNull);
    await Future<void>.delayed(Duration.zero);
    final again = PendingExternalClaimStore();
    await again.ready;
    expect(again.current, isNull);
  });

  test(
    'save prévient les écouteurs, le dernier lien remplace le premier',
    () async {
      final store = PendingExternalClaimStore();
      await store.ready;
      var calls = 0;
      store.addListener(() => calls++);
      await store.save(_token);
      await store.save('autreJeton-1234');
      expect(calls, 2);
      expect(store.current, 'autreJeton-1234');
    },
  );

  test('un jeton gardé est relu par une nouvelle instance (relance)', () async {
    final store = PendingExternalClaimStore();
    await store.save(_token);
    final reloaded = PendingExternalClaimStore();
    var notified = false;
    reloaded.addListener(() => notified = true);
    await reloaded.ready;
    expect(reloaded.current, _token);
    expect(notified, isTrue);
  });

  test('expire après 7 jours, en mémoire comme sur le disque', () async {
    var now = DateTime(2026, 12, 1, 10);
    final store = PendingExternalClaimStore(now: () => now);
    await store.ready;
    await store.save(_token);

    now = DateTime(2026, 12, 8, 10);
    final reloaded = PendingExternalClaimStore(now: () => now);
    await reloaded.ready;
    expect(reloaded.current, _token);

    now = DateTime(2026, 12, 8, 10, 1);
    expect(reloaded.current, isNull);
    expect(reloaded.take(), isNull);
    final expired = PendingExternalClaimStore(now: () => now);
    await expired.ready;
    expect(expired.current, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.contains('external')), isEmpty);
  });

  test('clear efface le jeton', () async {
    final store = PendingExternalClaimStore();
    await store.save(_token);
    await store.clear();
    expect(store.current, isNull);
    final again = PendingExternalClaimStore();
    await again.ready;
    expect(again.current, isNull);
  });

  test('toString ne montre jamais le jeton', () async {
    final store = PendingExternalClaimStore();
    await store.save(_token);
    expect(store.toString(), isNot(contains(_token)));
  });
}
