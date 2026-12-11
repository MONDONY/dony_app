import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/ratings/bloc/delivery_rating_cubit.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBids extends Mock implements BidRepository {}

class _MockResolver extends Mock implements RatingEntryResolver {}

BidModel _bid({String? travelerId}) => BidModel(
  id: 'b1',
  announcementId: 'a1',
  senderId: 's1',
  travelerId: travelerId,
  status: 'DELIVERED',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

void main() {
  late _MockBids bids;
  late _MockResolver resolver;

  setUp(() {
    bids = _MockBids();
    resolver = _MockResolver();
  });

  DeliveryRatingCubit build() => DeliveryRatingCubit(bids, resolver);

  test('titulaire, colis dans la file : la file', () async {
    when(
      () => bids.getBidById('b1'),
    ).thenAnswer((_) async => _bid(travelerId: 'me'));
    when(
      () => resolver.forBid('b1'),
    ).thenAnswer((_) async => RatingEntry.queue);
    final cubit = build()..prepare(bidId: 'b1', userId: 'me');

    expect(
      await cubit.targetFor(bidId: 'b1', userId: 'me'),
      DeliveryRatingTarget.queue,
    );
    expect(cubit.state.holder, isTrue);
    verify(() => bids.getBidById('b1')).called(1);
    await cubit.close();
  });

  test(
    'titulaire, colis hors file ou ancien back : l\'ancienne feuille',
    () async {
      when(
        () => bids.getBidById('b1'),
      ).thenAnswer((_) async => _bid(travelerId: 'me'));
      when(
        () => resolver.forBid('b1'),
      ).thenAnswer((_) async => RatingEntry.legacy);
      final cubit = build();
      expect(
        await cubit.targetFor(bidId: 'b1', userId: 'me'),
        DeliveryRatingTarget.legacy,
      );
      await cubit.close();
    },
  );

  test('porteur de société ou magasinier : aucune notation', () async {
    when(
      () => bids.getBidById('b1'),
    ).thenAnswer((_) async => _bid(travelerId: 'societe'));
    final cubit = build();
    expect(
      await cubit.targetFor(bidId: 'b1', userId: 'porteur'),
      DeliveryRatingTarget.none,
    );
    expect(cubit.state.holder, isFalse);
    verifyNever(() => resolver.forBid(any()));
    await cubit.close();
  });

  test('colis illisible : aucune notation', () async {
    when(
      () => bids.getBidById('b1'),
    ).thenThrow(const ForbiddenException('interdit'));
    final cubit = build();
    expect(
      await cubit.targetFor(bidId: 'b1', userId: 'me'),
      DeliveryRatingTarget.none,
    );
    await cubit.close();
  });

  test('sans compte connu : aucune notation, aucune lecture', () async {
    final cubit = build();
    expect(
      await cubit.targetFor(bidId: 'b1', userId: null),
      DeliveryRatingTarget.none,
    );
    verifyNever(() => bids.getBidById(any()));
    await cubit.close();
  });

  test('écran déjà fermé : « Terminer » ne fait rien, sans erreur', () async {
    final cubit = build();
    await cubit.close();
    expect(await cubit.targetFor(bidId: 'b1', userId: 'me'), isNull);
    verifyNever(() => bids.getBidById(any()));
  });

  test('double appui sur « Terminer » : le second est ignoré', () async {
    when(
      () => bids.getBidById('b1'),
    ).thenAnswer((_) async => _bid(travelerId: 'me'));
    final gate = Completer<RatingEntry>();
    when(() => resolver.forBid('b1')).thenAnswer((_) => gate.future);
    final cubit = build();

    final first = cubit.targetFor(bidId: 'b1', userId: 'me');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.busy, isTrue);
    expect(await cubit.targetFor(bidId: 'b1', userId: 'me'), isNull);

    gate.complete(RatingEntry.queue);
    expect(await first, DeliveryRatingTarget.queue);
    expect(cubit.state.busy, isFalse);
    verify(() => resolver.forBid('b1')).called(1);
    await cubit.close();
  });

  test('échec réseau sur le colis : relu au prochain appui', () async {
    var calls = 0;
    when(() => bids.getBidById('b1')).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const NetworkException('hors ligne');
      return _bid(travelerId: 'me');
    });
    when(
      () => resolver.forBid('b1'),
    ).thenAnswer((_) async => RatingEntry.queue);
    final cubit = build();

    expect(
      await cubit.targetFor(bidId: 'b1', userId: 'me'),
      DeliveryRatingTarget.none,
    );
    expect(
      await cubit.targetFor(bidId: 'b1', userId: 'me'),
      DeliveryRatingTarget.queue,
    );
    await cubit.close();
  });
}
