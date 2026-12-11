import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/rating_events_service.dart';
import 'package:dony/core/services/store_review_service.dart';
import 'package:dony/features/ratings/bloc/rating_queue_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepo extends Mock implements RatingQueueRepository {}

class _MockStoreReview extends Mock implements StoreReviewService {}

RatingRequest _request(
  String id, {
  List<String> bidIds = const ['bid-default'],
  RaterRole role = RaterRole.sender,
  DateTime? lastDeliveredAt,
}) => RatingRequest(
  id: id,
  raterRole: role,
  otherPartyId: 'u-$id',
  otherPartyName: 'Awa $id',
  identityVerified: true,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12),
  parcelCount: 1,
  totalWeightKg: 2,
  lastDeliveredAt: lastDeliveredAt ?? DateTime.utc(2026, 12),
  expiresAt: DateTime.utc(2026, 12, 20),
  bidIds: bidIds,
);

void main() {
  late _MockRepo repo;
  late _MockStoreReview storeReview;
  late MockAnalyticsBackend backend;
  final now = DateTime.utc(2026, 12, 10, 12);
  late RatingEventsService events;
  late List<String> notified;

  setUp(() {
    repo = _MockRepo();
    storeReview = _MockStoreReview();
    backend = MockAnalyticsBackend();
    events = RatingEventsService();
    notified = [];
    events.rated.listen(notified.add);
    addTearDown(events.dispose);
    when(
      () => storeReview.requestAfterRating(
        stars: any(named: 'stars'),
        roleRated: any(named: 'roleRated'),
      ),
    ).thenAnswer((_) async => true);
  });

  RatingQueueBloc makeBloc() {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return RatingQueueBloc(
      repo,
      analytics,
      storeReview: storeReview,
      ratingEvents: events,
      clock: () => now,
    );
  }

  void stubQueue(List<RatingRequest> items) {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => RatingQueueLoaded(items));
  }

  void stubSubmit({Object? error, bool published = false}) {
    if (error != null) {
      when(
        () => repo.submit(
          any(),
          stars: any(named: 'stars'),
          tags: any(named: 'tags'),
          comment: any(named: 'comment'),
        ),
      ).thenThrow(error);
    } else {
      when(
        () => repo.submit(
          any(),
          stars: any(named: 'stars'),
          tags: any(named: 'tags'),
          comment: any(named: 'comment'),
        ),
      ).thenAnswer((_) async => published);
    }
  }

  group('chargement', () {
    blocTest<RatingQueueBloc, RatingQueueState>(
      'le focusBidId place en tête l\'élément qui le contient',
      build: () {
        stubQueue([
          _request('a', bidIds: ['b1']),
          _request('b', bidIds: ['b2', 'b3']),
          _request('c', bidIds: ['b4']),
        ]);
        return makeBloc();
      },
      act: (bloc) => bloc.add(
        const RatingQueueLoadRequested(focusBidId: 'b3', source: 'detail'),
      ),
      expect: () => [
        isA<RatingQueueLoading>(),
        isA<RatingQueueReady>()
            .having((s) => s.items.map((i) => i.id), 'ids', ['b', 'a', 'c'])
            .having((s) => s.index, 'index', 0)
            .having((s) => s.stars, 'stars', 0),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'focus inconnu : ordre inchangé',
      build: () {
        stubQueue([_request('a'), _request('b')]);
        return makeBloc();
      },
      act: (bloc) => bloc.add(
        const RatingQueueLoadRequested(focusBidId: 'zzz', source: 'detail'),
      ),
      expect: () => [
        isA<RatingQueueLoading>(),
        isA<RatingQueueReady>().having((s) => s.items.map((i) => i.id), 'ids', [
          'a',
          'b',
        ]),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'route absente (404) : Unavailable',
      build: () {
        when(
          () => repo.fetchQueue(),
        ).thenAnswer((_) async => const RatingQueueNotSupported());
        return makeBloc();
      },
      act: (bloc) =>
          bloc.add(const RatingQueueLoadRequested(source: 'pending_sheet')),
      expect: () => [isA<RatingQueueLoading>(), isA<RatingQueueUnavailable>()],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'liste vide : Empty, sans rating_queue_shown',
      build: () {
        stubQueue([]);
        return makeBloc();
      },
      act: (bloc) =>
          bloc.add(const RatingQueueLoadRequested(source: 'pending_sheet')),
      expect: () => [isA<RatingQueueLoading>(), isA<RatingQueueEmpty>()],
      verify: (_) {
        verifyNever(
          () => backend.capture(AnalyticsEvents.ratingQueueShown, any()),
        );
      },
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'erreur réseau : Failure',
      build: () {
        when(() => repo.fetchQueue()).thenThrow(const OfflineException());
        return makeBloc();
      },
      act: (bloc) =>
          bloc.add(const RatingQueueLoadRequested(source: 'pending_sheet')),
      expect: () => [isA<RatingQueueLoading>(), isA<RatingQueueFailure>()],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'chargement non vide : rating_queue_shown{source, count}',
      build: () {
        stubQueue([_request('a'), _request('b')]);
        return makeBloc();
      },
      act: (bloc) =>
          bloc.add(const RatingQueueLoadRequested(source: 'pending_sheet')),
      wait: const Duration(milliseconds: 10),
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.ratingQueueShown, {
            'source': 'pending_sheet',
            'count': 2,
          }),
        ).called(1);
      },
    );
  });

  group('étoiles et cases', () {
    blocTest<RatingQueueBloc, RatingQueueState>(
      '2 étoiles sans case : canSubmit faux ; avec UNREACHABLE : vrai',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(2));
        bloc.add(const RatingQueueTagToggled('UNREACHABLE'));
      },
      skip: 2,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.stars, 'stars', 2)
            .having((s) => s.canSubmit, 'canSubmit', false),
        isA<RatingQueueReady>()
            .having((s) => s.tags, 'tags', {'UNREACHABLE'})
            .having((s) => s.canSubmit, 'canSubmit', true),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '3 étoiles : canSubmit sans case ; 0 étoile : faux',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(3));
      },
      skip: 2,
      expect: () => [
        isA<RatingQueueReady>().having((s) => s.canSubmit, 'canSubmit', true),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'une case négative cochée à 2 étoiles ne compte pas à 4 (cases vidées)',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(2));
        bloc.add(const RatingQueueTagToggled('UNREACHABLE'));
        bloc.add(const RatingQueueStarsChanged(4));
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.stars, 'stars', 4)
            .having((s) => s.tags, 'tags', isEmpty),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'même polarité (1 puis 2 étoiles) : cases gardées',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(1));
        bloc.add(const RatingQueueTagToggled('UNREACHABLE'));
        bloc.add(const RatingQueueStarsChanged(2));
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>().having((s) => s.tags, 'tags', {'UNREACHABLE'}),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'une case décochée au second toucher',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueTagToggled('ON_TIME'));
        bloc.add(const RatingQueueTagToggled('ON_TIME'));
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>().having((s) => s.tags, 'tags', isEmpty),
      ],
    );
  });

  group('colis notés signalés aux écrans', () {
    Future<void> submitOne(RatingQueueBloc bloc) async {
      bloc.add(const RatingQueueLoadRequested(source: 's'));
      await bloc.stream.firstWhere((s) => s is RatingQueueReady);
      bloc.add(const RatingQueueStarsChanged(5));
      bloc.add(const RatingQueueSubmitRequested());
    }

    blocTest<RatingQueueBloc, RatingQueueState>(
      'envoi réussi : chaque colis de l\'avis',
      build: () {
        stubQueue([
          _request('a', bidIds: ['b1', 'b2']),
        ]);
        stubSubmit();
        return makeBloc();
      },
      act: submitOne,
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(notified, ['b1', 'b2']),
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '409 rating-request-closed : les colis sont relus aussi',
      build: () {
        stubQueue([
          _request('a', bidIds: ['b1', 'b2']),
        ]);
        stubSubmit(
          error: const ConflictException('clos', code: 'rating-request-closed'),
        );
        return makeBloc();
      },
      act: submitOne,
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(notified, ['b1', 'b2']),
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'échec d\'envoi : rien n\'est signalé',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit(error: const OfflineException());
        return makeBloc();
      },
      act: submitOne,
      wait: const Duration(milliseconds: 10),
      verify: (_) => expect(notified, isEmpty),
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'published rendu par le serveur : reporté sur l\'écran de fin',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit(published: true);
        return makeBloc();
      },
      act: submitOne,
      wait: const Duration(milliseconds: 10),
      verify: (bloc) =>
          expect((bloc.state as RatingQueueDone).rated.single.published, true),
    );
  });

  group('soumission', () {
    blocTest<RatingQueueBloc, RatingQueueState>(
      'envoi : élément suivant, étoiles remises à zéro ; dernier : Done(2)',
      build: () {
        stubQueue([_request('a'), _request('b')]);
        stubSubmit();
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested(comment: 'top'));
        await bloc.stream.firstWhere(
          (s) => s is RatingQueueReady && s.index == 1,
        );
        bloc.add(const RatingQueueStarsChanged(3));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 2,
      expect: () => [
        isA<RatingQueueReady>().having((s) => s.stars, 'stars', 5),
        isA<RatingQueueReady>().having((s) => s.submitting, 'submitting', true),
        isA<RatingQueueReady>()
            .having((s) => s.index, 'index', 1)
            .having((s) => s.stars, 'stars', 0)
            .having((s) => s.tags, 'tags', isEmpty)
            .having((s) => s.submitting, 'submitting', false),
        isA<RatingQueueReady>().having((s) => s.stars, 'stars', 3),
        isA<RatingQueueReady>().having((s) => s.submitting, 'submitting', true),
        isA<RatingQueueDone>().having((s) => s.submitted, 'submitted', 2)
        // Pour l'écran de fin : qui a été noté, et combien.
        .having((s) => s.rated, 'rated', const [
          RatingQueueRated(name: 'Awa a', stars: 5),
          RatingQueueRated(name: 'Awa b', stars: 3),
        ]),
      ],
      verify: (_) {
        verify(
          () => repo.submit('a', stars: 5, tags: <String>[], comment: 'top'),
        ).called(1);
        verify(() => repo.submit('b', stars: 3, tags: <String>[])).called(1);
      },
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'sans étoiles : envoi ignoré',
      build: () {
        stubQueue([_request('a')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 2,
      expect: () => <Matcher>[],
      verify: (_) {
        verifyNever(
          () => repo.submit(
            any(),
            stars: any(named: 'stars'),
            tags: any(named: 'tags'),
            comment: any(named: 'comment'),
          ),
        );
      },
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '409 : élément suivant avec notice, sans compter l\'avis',
      build: () {
        stubQueue([_request('a'), _request('b')]);
        stubSubmit(
          error: const ConflictException('x', code: 'rating-request-closed'),
        );
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.index, 'index', 1)
            .having((s) => s.stars, 'stars', 0)
            .having((s) => s.submitting, 'submitting', false)
            .having((s) => s.notice, 'notice', RatingQueueNotice.closed),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '409 sur le dernier élément : Done avec 0 avis envoyé',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit(
          error: const ConflictException('x', code: 'rating-request-closed'),
        );
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueDone>()
            .having((s) => s.submitted, 'submitted', 0)
            .having((s) => s.rated, 'rated', isEmpty),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '422 : reste sur l\'élément avec notice',
      build: () {
        stubQueue([_request('a'), _request('b')]);
        stubSubmit(
          error: const ValidationException('x', code: 'rating-tags-invalid'),
        );
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.index, 'index', 0)
            .having((s) => s.stars, 'stars', 5)
            .having((s) => s.submitting, 'submitting', false)
            .having((s) => s.notice, 'notice', RatingQueueNotice.tagsInvalid),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'autre erreur (réseau, 500) : reste sur l\'élément, notice sendFailed, envoi rouvert',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit(error: const OfflineException());
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.index, 'index', 0)
            .having((s) => s.submitting, 'submitting', false)
            .having((s) => s.notice, 'notice', RatingQueueNotice.sendFailed),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'erreur serveur 500 : notice sendFailed, bouton réactivé',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit(error: const ServerException('boom'));
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(5));
        bloc.add(const RatingQueueSubmitRequested());
      },
      skip: 4,
      expect: () => [
        isA<RatingQueueReady>()
            .having((s) => s.submitting, 'submitting', false)
            .having((s) => s.canSubmit, 'canSubmit', true)
            .having((s) => s.notice, 'notice', RatingQueueNotice.sendFailed),
      ],
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'delay_hours jamais négatif (horloge en retard sur la livraison)',
      build: () {
        stubQueue([_request('a', lastDeliveredAt: DateTime.utc(2026, 12, 11))]);
        stubSubmit();
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(3));
        bloc.add(const RatingQueueSubmitRequested());
        await bloc.stream.firstWhere((s) => s is RatingQueueDone);
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.ratingSubmitted, {
            'stars': 3,
            'tags_count': 0,
            'role': 'sender',
            'delay_hours': 0,
          }),
        ).called(1);
      },
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      'rating_submitted{stars, tags_count, role, delay_hours} + demande d\'avis Store à 4 étoiles',
      build: () {
        stubQueue([
          _request(
            'a',
            role: RaterRole.traveler,
            lastDeliveredAt: DateTime.utc(2026, 12, 8, 6),
          ),
        ]);
        stubSubmit();
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(4));
        bloc.add(const RatingQueueTagToggled('ON_TIME'));
        bloc.add(const RatingQueueTagToggled('PLEASANT'));
        bloc.add(const RatingQueueSubmitRequested());
        await bloc.stream.firstWhere((s) => s is RatingQueueDone);
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) {
        verify(
          () => backend.capture(AnalyticsEvents.ratingSubmitted, {
            'stars': 4,
            'tags_count': 2,
            'role': 'traveler',
            'delay_hours': 54,
          }),
        ).called(1);
        verify(
          () => storeReview.requestAfterRating(stars: 4, roleRated: 'sender'),
        ).called(1);
      },
    );

    blocTest<RatingQueueBloc, RatingQueueState>(
      '3 étoiles : pas de demande d\'avis Store',
      build: () {
        stubQueue([_request('a')]);
        stubSubmit();
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueStarsChanged(3));
        bloc.add(const RatingQueueSubmitRequested());
        await bloc.stream.firstWhere((s) => s is RatingQueueDone);
      },
      verify: (_) {
        verifyNever(
          () => storeReview.requestAfterRating(
            stars: any(named: 'stars'),
            roleRated: any(named: 'roleRated'),
          ),
        );
      },
    );
  });

  group('plus tard', () {
    blocTest<RatingQueueBloc, RatingQueueState>(
      'rating_snoozed{remaining} : avis restants à donner',
      build: () {
        stubQueue([_request('a'), _request('b'), _request('c')]);
        return makeBloc();
      },
      act: (bloc) async {
        bloc.add(const RatingQueueLoadRequested(source: 's'));
        await bloc.stream.firstWhere((s) => s is RatingQueueReady);
        bloc.add(const RatingQueueSnoozed());
      },
      wait: const Duration(milliseconds: 10),
      verify: (_) {
        verify(
          () =>
              backend.capture(AnalyticsEvents.ratingSnoozed, {'remaining': 3}),
        ).called(1);
      },
    );
  });
}
