import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _input = ReceptionConsentInput(
  pickupAddressId: 'addr-1',
  recipientName: 'Moussa Koné',
);

void main() {
  late _MockShoppingRepository repository;

  setUpAll(() => registerFallbackValue(_input));

  setUp(() => repository = _MockShoppingRepository());

  blocTest<ShoppingConsentCubit, ShoppingConsentState>(
    'accord enregistré : recordConsent une fois, puis done',
    setUp: () => when(
      () => repository.recordConsent(any(), any()),
    ).thenAnswer((_) async {}),
    build: () => ShoppingConsentCubit(repository),
    act: (cubit) => cubit.submit('bid-1', _input),
    expect: () => [
      isA<ShoppingConsentSubmitting>(),
      isA<ShoppingConsentDone>(),
    ],
    verify: (_) =>
        verify(() => repository.recordConsent('bid-1', _input)).called(1),
  );

  blocTest<ShoppingConsentCubit, ShoppingConsentState>(
    '409 shopping-consent-locked : failure avec le code du back',
    setUp: () => when(() => repository.recordConsent(any(), any())).thenThrow(
      const ConflictException('locked', code: 'shopping-consent-locked'),
    ),
    build: () => ShoppingConsentCubit(repository),
    act: (cubit) => cubit.submit('bid-1', _input),
    expect: () => [
      isA<ShoppingConsentSubmitting>(),
      isA<ShoppingConsentFailure>().having(
        (s) => s.error.code,
        'code',
        'shopping-consent-locked',
      ),
    ],
  );

  test('double tap pendant l’envoi : un seul appel au back', () async {
    final pending = Completer<void>();
    when(
      () => repository.recordConsent(any(), any()),
    ).thenAnswer((_) => pending.future);
    final cubit = ShoppingConsentCubit(repository);
    addTearDown(cubit.close);

    unawaited(cubit.submit('bid-1', _input));
    unawaited(cubit.submit('bid-1', _input));
    pending.complete();
    await Future<void>.delayed(Duration.zero);

    verify(() => repository.recordConsent(any(), any())).called(1);
    expect(cubit.state, isA<ShoppingConsentDone>());
  });

  test('accord déjà enregistré : un nouvel envoi est ignoré', () async {
    when(() => repository.recordConsent(any(), any())).thenAnswer((_) async {});
    final cubit = ShoppingConsentCubit(repository);
    addTearDown(cubit.close);

    await cubit.submit('bid-1', _input);
    await cubit.submit('bid-1', _input);

    verify(() => repository.recordConsent(any(), any())).called(1);
  });

  blocTest<ShoppingConsentCubit, ShoppingConsentState>(
    'après un échec, un nouvel essai repart',
    setUp: () {
      var calls = 0;
      when(() => repository.recordConsent(any(), any())).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          throw const ValidationException(
            'address',
            code: 'shopping-reception-address-required',
          );
        }
      });
    },
    build: () => ShoppingConsentCubit(repository),
    act: (cubit) async {
      await cubit.submit('bid-1', _input);
      await cubit.submit('bid-1', _input);
    },
    expect: () => [
      isA<ShoppingConsentSubmitting>(),
      isA<ShoppingConsentFailure>(),
      isA<ShoppingConsentSubmitting>(),
      isA<ShoppingConsentDone>(),
    ],
  );
  group('mesure', () {
    late _MockAnalytics analytics;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
    });

    test('accord donné : merchant seulement, ni adresse ni nom', () async {
      when(
        () => repository.recordConsent(any(), any()),
      ).thenAnswer((_) async {});
      final cubit = ShoppingConsentCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.submit('bid-1', _input, merchant: 'zara');

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingConsentGiven,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {'merchant': 'zara'});
    });

    test('boutique libre : aucune propriété', () async {
      when(
        () => repository.recordConsent(any(), any()),
      ).thenAnswer((_) async {});
      final cubit = ShoppingConsentCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.submit('bid-1', _input);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingConsentGiven,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, isEmpty);
    });

    test('refus du back : échec mesuré avec le code, sans adresse ni nom ni '
        'message', () async {
      when(() => repository.recordConsent(any(), any())).thenThrow(
        const ConflictException(
          'Adresse 24 rue des Pyrénées refusée',
          code: 'shopping-consent-locked',
        ),
      );
      final cubit = ShoppingConsentCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.submit('bid-1', _input, merchant: 'zara');

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingConsentFailed,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {
        'merchant': 'zara',
        'error_code': 'shopping-consent-locked',
      });
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingConsentGiven,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('panne sans code, boutique libre : error_code unknown seul', () async {
      when(
        () => repository.recordConsent(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      final cubit = ShoppingConsentCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.submit('bid-1', _input);

      final props =
          verify(
                () => analytics.logEvent(
                  AnalyticsEvents.shoppingConsentFailed,
                  properties: captureAny(named: 'properties'),
                ),
              ).captured.single
              as Map<String, Object>;
      expect(props, {'error_code': 'unknown'});
    });
  });
}
