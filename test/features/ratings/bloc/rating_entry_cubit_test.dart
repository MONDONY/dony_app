import 'dart:async';

import 'package:dony/features/ratings/bloc/rating_entry_cubit.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockResolver extends Mock implements RatingEntryResolver {}

void main() {
  test('double appui pendant la lecture : le second est ignoré', () async {
    final resolver = _MockResolver();
    final gate = Completer<RatingEntry>();
    when(() => resolver.forBid('b1')).thenAnswer((_) => gate.future);
    final cubit = RatingEntryCubit(resolver);

    final first = cubit.resolve('b1');
    expect(cubit.isBusy('b1'), isTrue);
    expect(await cubit.resolve('b1'), isNull);
    // Un autre colis n'est pas bloqué.
    when(
      () => resolver.forBid('b2'),
    ).thenAnswer((_) async => RatingEntry.legacy);
    expect(await cubit.resolve('b2'), RatingEntry.legacy);

    gate.complete(RatingEntry.queue);
    expect(await first, RatingEntry.queue);
    expect(cubit.isBusy('b1'), isFalse);
    verify(() => resolver.forBid('b1')).called(1);
    await cubit.close();
  });
}
