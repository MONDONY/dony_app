import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements RatingQueueRepository {}

RatingRequest _request(List<String> bidIds) => RatingRequest(
  id: 'r1',
  raterRole: RaterRole.sender,
  otherPartyId: 'u1',
  otherPartyName: 'Fatou',
  identityVerified: true,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12, 12),
  parcelCount: 1,
  totalWeightKg: 4,
  lastDeliveredAt: DateTime.utc(2026, 12, 14),
  expiresAt: DateTime.utc(2026, 12, 28),
  bidIds: bidIds,
);

void main() {
  late _MockRepo repo;
  late RatingEntryResolver resolver;

  setUp(() {
    repo = _MockRepo();
    resolver = RatingEntryResolver(repo);
  });

  group('forBid', () {
    test('bid dans la file : la file', () async {
      when(() => repo.fetchQueue()).thenAnswer(
        (_) async => RatingQueueLoaded([
          _request(['b1', 'b2']),
        ]),
      );
      expect(await resolver.forBid('b2'), RatingEntry.queue);
    });

    test(
      'bid hors de la file (retour, absence) : l\'ancienne feuille',
      () async {
        when(() => repo.fetchQueue()).thenAnswer(
          (_) async => RatingQueueLoaded([
            _request(['b1']),
          ]),
        );
        expect(await resolver.forBid('b9'), RatingEntry.legacy);
      },
    );

    test('ancien back (404) : l\'ancienne feuille', () async {
      when(
        () => repo.fetchQueue(),
      ).thenAnswer((_) async => const RatingQueueNotSupported());
      expect(await resolver.forBid('b1'), RatingEntry.legacy);
    });

    test('erreur réseau : l\'ancienne feuille', () async {
      when(
        () => repo.fetchQueue(),
      ).thenThrow(const NetworkException('hors ligne'));
      expect(await resolver.forBid('b1'), RatingEntry.legacy);
    });
  });

  group('queueAvailable', () {
    test('file lue, même vide : oui', () async {
      when(
        () => repo.fetchQueue(),
      ).thenAnswer((_) async => const RatingQueueLoaded([]));
      expect(await resolver.queueAvailable(), isTrue);
    });

    test('ancien back : non', () async {
      when(
        () => repo.fetchQueue(),
      ).thenAnswer((_) async => const RatingQueueNotSupported());
      expect(await resolver.queueAvailable(), isFalse);
    });

    test('erreur : non', () async {
      when(
        () => repo.fetchQueue(),
      ).thenThrow(const NetworkException('hors ligne'));
      expect(await resolver.queueAvailable(), isFalse);
    });
  });
}
