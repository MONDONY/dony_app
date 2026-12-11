import 'dart:async';

import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_search_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/address_suggestion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockService extends Mock implements AddressAutocompleteService {}

const _plateau = AddressSuggestion(
  placeId: 'p1',
  mainText: 'Plateau',
  secondaryText: 'Dakar, Sénégal',
);
const _resolved = AddressData(
  label: 'Plateau, Dakar, Sénégal',
  lat: 14.69,
  lng: -17.44,
  city: 'Dakar',
);

void main() {
  late _MockService service;
  late DateTime clock;
  var tokens = 0;

  setUp(() {
    service = _MockService();
    clock = DateTime(2026, 12, 11, 10);
    tokens = 0;
  });

  TripAddressSearchCubit build() => TripAddressSearchCubit(
    service,
    debounce: const Duration(milliseconds: 20),
    now: () => clock,
    newToken: () => 'token-${++tokens}',
  );

  Future<void> wait([int ms = 60]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  group('recherche', () {
    test('queries after the debounce with the city joined', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => [_plateau]);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      verifyNever(() => service.search(any(), any()));
      await wait();

      verify(() => service.search('Plat, Dakar', 'token-1')).called(1);
      expect(c.state.suggestions, [_plateau]);
      expect(c.state.loading, isFalse);
      expect(c.state.noResult, isFalse);
      await c.close();
    });

    test('without a city the query is sent as typed', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Plat', city: '');
      await wait();

      verify(() => service.search('Plat', any())).called(1);
      await c.close();
    });

    test('debounce keeps only the last keystroke', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Pl', city: 'Dakar');
      c.queryChanged('Pla', city: 'Dakar');
      c.queryChanged('Plat', city: 'Dakar');
      await wait();

      verify(() => service.search('Plat, Dakar', any())).called(1);
      verifyNever(() => service.search('Pl, Dakar', any()));
      await c.close();
    });

    test('fewer than 2 characters never query and clear the state', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => [_plateau]);
      final c = build();
      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      expect(c.state.suggestions, isNotEmpty);

      c.queryChanged('P', city: 'Dakar');
      await wait();
      expect(c.state, const TripAddressSearchState());

      c.queryChanged('  ', city: 'Dakar');
      await wait();
      verify(() => service.search(any(), any())).called(1);
      await c.close();
    });

    test('2 characters are enough', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Pl', city: 'Dakar');
      await wait();

      verify(() => service.search('Pl, Dakar', any())).called(1);
      await c.close();
    });

    test('empty answer flags noResult', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('zzz', city: 'Dakar');
      await wait();

      expect(c.state.noResult, isTrue);
      expect(c.state.suggestions, isEmpty);
      await c.close();
    });

    test('failure flags offline and drops the suggestions', () async {
      when(() => service.search(any(), any())).thenThrow(Exception('offline'));
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();

      expect(c.state, const TripAddressSearchState(offline: true));
      await c.close();
    });

    test('shows loading while the service answers', () async {
      final answer = Completer<List<AddressSuggestion>>();
      when(() => service.search(any(), any())).thenAnswer((_) => answer.future);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      expect(c.state.loading, isTrue);

      answer.complete([_plateau]);
      await wait(10);
      expect(c.state.loading, isFalse);
      await c.close();
    });

    test('an outdated answer is discarded', () async {
      final slow = Completer<List<AddressSuggestion>>();
      when(
        () => service.search('Plat, Dakar', any()),
      ).thenAnswer((_) => slow.future);
      when(
        () => service.search('Plateau, Dakar', any()),
      ).thenAnswer((_) async => [_plateau]);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      c.queryChanged('Plateau', city: 'Dakar');
      await wait();
      expect(c.state.suggestions, [_plateau]);

      // La réponse tardive de « Plat » n'écrase rien.
      slow.complete(const [
        AddressSuggestion(placeId: 'x', mainText: 'Autre', secondaryText: ''),
      ]);
      await wait(10);
      expect(c.state.suggestions, [_plateau]);
      await c.close();
    });

    test('an answer after clearing the field is discarded', () async {
      final slow = Completer<List<AddressSuggestion>>();
      when(() => service.search(any(), any())).thenAnswer((_) => slow.future);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      c.queryChanged('', city: 'Dakar');
      slow.complete([_plateau]);
      await wait(10);

      expect(c.state, const TripAddressSearchState());
      await c.close();
    });

    test('closing cancels a pending query and stays silent', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await c.close();
      await wait();

      verifyNever(() => service.search(any(), any()));
    });

    test('a late answer after close does not emit', () async {
      final slow = Completer<List<AddressSuggestion>>();
      when(() => service.search(any(), any())).thenAnswer((_) => slow.future);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      await c.close();
      slow.complete([_plateau]);
      await wait(10);

      expect(c.state.suggestions, isEmpty);
    });

    test('a late failure after close does not emit', () async {
      final slow = Completer<List<AddressSuggestion>>();
      when(() => service.search(any(), any())).thenAnswer((_) => slow.future);
      final c = build();

      c.queryChanged('Plat', city: 'Dakar');
      await wait();
      await c.close();
      slow.completeError(Exception('boom'));
      await wait(10);

      expect(c.state.offline, isFalse);
    });
  });

  group('jeton de session', () {
    test('one token for a whole typing session', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Pl', city: 'Dakar');
      await wait();
      clock = clock.add(const Duration(minutes: 2));
      c.queryChanged('Pla', city: 'Dakar');
      await wait();

      verify(() => service.search('Pl, Dakar', 'token-1')).called(1);
      verify(() => service.search('Pla, Dakar', 'token-1')).called(1);
      await c.close();
    });

    test('renewed after 3 minutes', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      final c = build();

      c.queryChanged('Pl', city: 'Dakar');
      await wait();
      clock = clock.add(const Duration(minutes: 3, seconds: 1));
      c.queryChanged('Pla', city: 'Dakar');
      await wait();

      verify(() => service.search('Pla, Dakar', 'token-2')).called(1);
      await c.close();
    });

    test('reset after the place is resolved', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => [_plateau]);
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenAnswer((_) async => _resolved);
      final c = build();
      c.queryChanged('Plat', city: 'Dakar');
      await wait();

      final address = await c.select(_plateau);

      expect(address, _resolved);
      verify(
        () => service.resolvePlace('p1', 'token-1', placeName: 'Plateau'),
      ).called(1);
      expect(c.state, const TripAddressSearchState());

      c.queryChanged('Alm', city: 'Dakar');
      await wait();
      verify(() => service.search('Alm, Dakar', 'token-2')).called(1);
      await c.close();
    });

    test('reset after a failed resolution too', () async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => [_plateau]);
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenThrow(Exception('boom'));
      final c = build();
      c.queryChanged('Plat', city: 'Dakar');
      await wait();

      final address = await c.select(_plateau);

      expect(address, isNull);
      expect(c.state.offline, isTrue);
      // Les suggestions restent pour un nouvel essai.
      expect(c.state.suggestions, [_plateau]);

      c.queryChanged('Plate', city: 'Dakar');
      await wait();
      verify(() => service.search('Plate, Dakar', 'token-2')).called(1);
      await c.close();
    });

    test('select shows loading while resolving', () async {
      final answer = Completer<AddressData>();
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenAnswer((_) => answer.future);
      final c = build();

      final future = c.select(_plateau);
      expect(c.state.loading, isTrue);

      answer.complete(_resolved);
      expect(await future, _resolved);
      expect(c.state.loading, isFalse);
      await c.close();
    });

    test('select after close still hands the address back, silently', () async {
      final answer = Completer<AddressData>();
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenAnswer((_) => answer.future);
      final c = build();

      final future = c.select(_plateau);
      await c.close();
      answer.complete(_resolved);

      expect(await future, _resolved);
    });

    test('select failure after close does not emit', () async {
      final answer = Completer<AddressData>();
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenAnswer((_) => answer.future);
      final c = build();

      final future = c.select(_plateau);
      await c.close();
      answer.completeError(Exception('boom'));

      expect(await future, isNull);
      expect(c.state.offline, isFalse);
    });
  });
}
