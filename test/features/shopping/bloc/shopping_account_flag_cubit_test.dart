import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/features/shopping/bloc/shopping_account_flag/shopping_account_flag_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockFlagBackend extends Mock implements FeatureFlagBackend {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Drapeau PostHog `shopping-achat-en-ligne` : le Shopping n'est visible que
/// pour les comptes choisis dans PostHog, en plus de l'interrupteur du back.
/// Éteint par défaut, relu à chaque rechargement des flags, remis à zéro à la
/// déconnexion.
void main() {
  late _MockFlagBackend flags;
  late FeatureFlagsService service;
  late StreamController<void> consent;
  ShoppingAccountFlagCubit? cubit;

  ShoppingAccountFlagCubit build() =>
      cubit = ShoppingAccountFlagCubit(service, consentChanges: consent.stream);

  setUp(() async {
    flags = _MockFlagBackend();
    consent = StreamController<void>.broadcast();
    final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    service = FeatureFlagsService(analytics, backend: flags);
    // L'interrupteur global du back est allumé, comme en prod.
    setShoppingConfig(const ShoppingConfig(enabled: true));
  });

  tearDown(() async {
    await cubit?.close();
    cubit = null;
    await consent.close();
    resetShoppingFlagForTest();
  });

  test('le drapeau lu s’appelle shopping-achat-en-ligne', () async {
    when(() => flags.flag(any())).thenAnswer((_) async => true);

    await build().load();

    expect(kShoppingAccountFlag, 'shopping-achat-en-ligne');
    verify(() => flags.flag('shopping-achat-en-ligne')).called(1);
  });

  test(
    'rien n’est lu à la création : éteint tant que load n’a pas répondu',
    () {
      when(() => flags.flag(any())).thenAnswer((_) async => true);

      build();

      expect(cubit!.state, isFalse);
      expect(shoppingAccountFlag(), isFalse);
      expect(shoppingVisible(), isFalse);
      verifyNever(() => flags.flag(any()));
    },
  );

  test(
    'drapeau vrai + back allumé : Shopping visible pour ce compte',
    () async {
      when(
        () => flags.flag(kShoppingAccountFlag),
      ).thenAnswer((_) async => true);

      await build().load();

      expect(cubit!.state, isTrue);
      expect(shoppingAccountFlag(), isTrue);
      expect(shoppingVisible(), isTrue);
    },
  );

  test('drapeau vrai mais back éteint : Shopping invisible', () async {
    setShoppingConfig(const ShoppingConfig.off());
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => true);

    await build().load();

    expect(cubit!.state, isTrue);
    expect(shoppingVisible(), isFalse);
  });

  for (final (label, Object? value) in [
    ('inconnu (null)', null),
    ('faux', false),
    ('variante control', 'control'),
  ]) {
    test('drapeau $label : Shopping invisible', () async {
      when(
        () => flags.flag(kShoppingAccountFlag),
      ).thenAnswer((_) async => value);

      await build().load();

      expect(cubit!.state, isFalse);
      expect(shoppingVisible(), isFalse);
    });
  }

  test('PostHog en erreur ou injoignable : Shopping invisible', () async {
    when(() => flags.flag(kShoppingAccountFlag)).thenThrow(StateError('sdk'));

    await build().load();

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
  });

  test('PostHog trop lent : Shopping invisible (délai du service)', () async {
    final slow = Completer<Object?>();
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) => slow.future);
    final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    service = FeatureFlagsService(
      analytics,
      backend: flags,
      timeout: const Duration(milliseconds: 10),
    );

    await build().load();

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
  });

  group('réponse après le délai (téléphone lent au démarrage)', () {
    late List<Completer<Object?>> reads;

    setUp(() async {
      reads = [];
      when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) {
        final read = Completer<Object?>();
        reads.add(read);
        return read.future;
      });
      final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
      await analytics.onConfigured();
      service = FeatureFlagsService(
        analytics,
        backend: flags,
        timeout: const Duration(milliseconds: 10),
      );
    });

    // Redmi, 23/12 : réponse en 4 s environ, délai de 2 s ; la tuile Shopping
    // restait cachée jusqu'à la prochaine ouverture de l'app.
    test('le Shopping apparaît dès qu’elle arrive', () async {
      await build().load();
      expect(shoppingVisible(), isFalse);

      reads.single.complete(true);
      await pumpEventQueue();

      expect(cubit!.state, isTrue);
      expect(shoppingVisible(), isTrue);
    });

    test('ignorée après une déconnexion', () async {
      await build().load();
      cubit!.reset();

      reads.single.complete(true);
      await pumpEventQueue();

      expect(cubit!.state, isFalse);
      expect(shoppingVisible(), isFalse);
    });

    test('ignorée si une lecture plus récente a répondu', () async {
      await build().load();
      final newer = cubit!.load();
      reads.last.complete(false);
      await newer;

      reads.first.complete(true);
      await pumpEventQueue();

      expect(cubit!.state, isFalse);
    });

    test('ignorée une fois le cubit fermé', () async {
      await build().load();
      await cubit!.close();

      reads.single.complete(true);
      await pumpEventQueue();

      expect(shoppingAccountFlag(), isFalse);
    });
  });

  test('consentement analytics refusé : le flag n’est pas lu, Shopping '
      'invisible même pour un compte de la liste', () async {
    final analytics = _MockAnalytics();
    when(() => analytics.isEnabled).thenReturn(false);
    service = FeatureFlagsService(analytics, backend: flags);
    when(() => flags.flag(any())).thenAnswer((_) async => true);

    await build().load();

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
    verifyNever(() => flags.flag(any()));
  });

  test('visiteur anonyme qui se connecte : relu au rappel onFeatureFlags, '
      'jamais figé', () async {
    // Avant la connexion, PostHog répond pour un visiteur anonyme : faux.
    var value = false;
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => value);
    await build().load();
    expect(shoppingVisible(), isFalse);

    // Identification : PostHog recharge les flags, le compte est testeur.
    value = true;
    service.notifyReloaded();
    await pumpEventQueue();

    expect(cubit!.state, isTrue);
    expect(shoppingVisible(), isTrue);
  });

  test('compte retiré de la liste dans PostHog : relu au rechargement, '
      'Shopping masqué', () async {
    var value = true;
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => value);
    await build().load();
    expect(shoppingVisible(), isTrue);

    value = false;
    service.notifyReloaded();
    await pumpEventQueue();

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
  });

  test('chaque rechargement relit le flag, même déjà connu', () async {
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => true);
    await build().load();

    service.notifyReloaded();
    await pumpEventQueue();
    service.notifyReloaded();
    await pumpEventQueue();

    verify(() => flags.flag(kShoppingAccountFlag)).called(3);
  });

  test('consentement donné en cours de session : relu aussitôt', () async {
    final analytics = _MockAnalytics();
    var granted = false;
    when(() => analytics.isEnabled).thenAnswer((_) => granted);
    service = FeatureFlagsService(analytics, backend: flags);
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => true);
    await build().load();
    expect(shoppingVisible(), isFalse);

    granted = true;
    consent.add(null);
    await pumpEventQueue();

    expect(cubit!.state, isTrue);
    expect(shoppingVisible(), isTrue);

    // Retiré dans les Réglages : masqué aussitôt.
    granted = false;
    consent.add(null);
    await pumpEventQueue();
    expect(shoppingVisible(), isFalse);
  });

  test('déconnexion ou changement de compte : remis à zéro, le compte '
      'suivant relit le sien', () async {
    var value = true;
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => value);
    await build().load();
    expect(shoppingVisible(), isTrue);

    cubit!.reset();
    expect(cubit!.state, isFalse);
    expect(shoppingAccountFlag(), isFalse);
    expect(shoppingVisible(), isFalse);

    // Compte suivant, hors de la liste.
    value = false;
    await cubit!.load();
    expect(shoppingVisible(), isFalse);

    // Compte suivant, dans la liste.
    value = true;
    await cubit!.load();
    expect(shoppingVisible(), isTrue);
  });

  test('réponse de l’ancien compte arrivée après la remise à zéro : '
      'ignorée', () async {
    final slow = Completer<Object?>();
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) => slow.future);
    build();
    final pending = cubit!.load();

    cubit!.reset();
    slow.complete(true);
    await pending;

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
  });

  test('deux lectures croisées : la plus récente l’emporte', () async {
    final first = Completer<Object?>();
    final second = Completer<Object?>();
    final answers = [first, second];
    when(
      () => flags.flag(kShoppingAccountFlag),
    ).thenAnswer((_) => answers.removeAt(0).future);
    build();
    final older = cubit!.load();
    final newer = cubit!.load();

    second.complete(false);
    await newer;
    first.complete(true);
    await older;

    expect(cubit!.state, isFalse);
    expect(shoppingVisible(), isFalse);
  });

  test('fermé avant la réponse : rien n’est émis, aucune erreur', () async {
    final slow = Completer<Object?>();
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) => slow.future);
    build();
    final pending = cubit!.load();

    await cubit!.close();
    slow.complete(true);
    await pending;

    expect(cubit!.isClosed, isTrue);
    expect(shoppingAccountFlag(), isFalse);
  });

  test('fermé : plus aucun rechargement ni consentement écouté', () async {
    when(() => flags.flag(kShoppingAccountFlag)).thenAnswer((_) async => true);
    build();
    await cubit!.close();

    service.notifyReloaded();
    consent.add(null);
    await pumpEventQueue();

    verifyNever(() => flags.flag(any()));
    expect(shoppingAccountFlag(), isFalse);
  });
}
