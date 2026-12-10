import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('normalize : base64url de 16 à 128 caractères, rien d’autre', () {
    expect(PendingInviteTokenStore.normalize(' $_token '), _token);
    expect(PendingInviteTokenStore.normalize('court'), isNull);
    expect(
      PendingInviteTokenStore.normalize('../../admin/aaaaaaaaaaaa'),
      isNull,
    );
    expect(PendingInviteTokenStore.normalize('a' * 129), isNull);
    expect(PendingInviteTokenStore.normalize(null), isNull);
  });

  test('token_store_expires_after_7_days_and_clears_on_accept', () async {
    var now = DateTime(2026, 12, 1, 10);
    final store = PendingInviteTokenStore(now: () => now);
    await store.ready;
    await store.save(_token);
    expect(store.current, _token);

    // Relu par une nouvelle instance (app relancée, après l'inscription).
    now = DateTime(2026, 12, 7, 10);
    final reloaded = PendingInviteTokenStore(now: () => now);
    await reloaded.ready;
    expect(reloaded.current, _token);

    // Au-delà de 7 jours : oublié, en mémoire comme sur le disque.
    now = DateTime(2026, 12, 8, 10, 1);
    expect(reloaded.current, isNull);
    final expired = PendingInviteTokenStore(now: () => now);
    await expired.ready;
    expect(expired.current, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.contains('invite')), isEmpty);

    // Effacé après l'acceptation (ou le refus).
    now = DateTime(2026, 12, 9);
    final fresh = PendingInviteTokenStore(now: () => now);
    await fresh.save(_token);
    await fresh.clear();
    expect(fresh.current, isNull);
    final again = PendingInviteTokenStore(now: () => now);
    await again.ready;
    expect(again.current, isNull);
  });

  test('toString ne montre jamais le jeton', () async {
    final store = PendingInviteTokenStore();
    await store.save(_token);
    expect(store.toString(), isNot(contains(_token)));
  });
}
