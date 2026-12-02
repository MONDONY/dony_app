// Livraison au destinataire au magasin (passage 4, maquettes 19, 26, 27) et
// « Prévenir par WhatsApp » (maquette 18).
import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_recipient_notify.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTracking extends Mock implements TrackingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockLauncher extends Mock implements ContactLinkLauncher {}

const _args = StoreDeliveryArgs(
  storeId: 's1',
  bidId: 'bid-1',
  number: 'DON-4X7K2',
  recipientShortName: 'Mariam K.',
  canNotifyRecipient: true,
);

final _delivered = TrackingEventModel(
  id: 'e1',
  bidId: 'bid-1',
  eventType: 'ARRIVEE',
  scannedAt: DateTime.utc(2026, 12, 1, 10),
  createdAt: DateTime.utc(2026, 12, 1, 10),
);

ValidationException _incorrect(String detail) =>
    ValidationException(detail, code: 'code-incorrect');

void main() {
  late _MockTracking tracking;
  late _MockAnalytics analytics;
  late _MockLauncher launcher;

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    tracking = _MockTracking();
    analytics = _MockAnalytics();
    launcher = _MockLauncher();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  StoreDeliveryCubit build([StoreDeliveryArgs args = _args]) =>
      StoreDeliveryCubit(tracking, analytics, args, launcher: launcher);

  void type(StoreDeliveryCubit c, String code) {
    for (final d in code.split('')) {
      c.addDigit(d);
    }
  }

  group('code à 6 chiffres', () {
    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'six chiffres au plus, effacer retire le dernier',
      build: build,
      act: (c) {
        type(c, '1234567');
        c.removeDigit();
      },
      verify: (c) {
        expect(c.state.code, '12345');
        expect(c.state.canSubmit, isFalse);
      },
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'code incomplet : rien n’est envoyé',
      build: build,
      act: (c) async {
        type(c, '123');
        await c.submit();
      },
      verify: (_) => verifyNever(
        () => tracking.confirmDelivery(
          bidId: any(named: 'bidId'),
          code: any(named: 'code'),
        ),
      ),
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'bon code : colis livré, événement sans numéro ni code',
      setUp: () => when(
        () => tracking.confirmDelivery(bidId: 'bid-1', code: '482193'),
      ).thenAnswer((_) async => _delivered),
      build: build,
      act: (c) async {
        type(c, '482193');
        await c.submit();
      },
      verify: (c) {
        expect(c.state.status, StoreDeliveryStatus.delivered);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelDelivered,
            properties: {'attempt': 1},
          ),
        ).called(1);
      },
    );
  });

  blocTest<StoreDeliveryCubit, StoreDeliveryState>(
    'delivery_wrong_code_shows_remaining_tries_and_blocks_after_third',
    setUp: () {
      var call = 0;
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async {
        call++;
        throw switch (call) {
          1 => _incorrect('Code incorrect — 2 tentative(s) restante(s)'),
          2 => _incorrect('Incorrect code: 1 attempt(s) left'),
          _ => const ValidationException('bloqué', code: 'code-blocked'),
        };
      });
    },
    build: build,
    act: (c) async {
      type(c, '111111');
      await c.submit();
      expect(c.state.status, StoreDeliveryStatus.wrongCode);
      expect(c.state.remainingTries, 2);

      // Un nouveau chiffre recommence la saisie.
      type(c, '222222');
      expect(c.state.code, '222222');
      expect(c.state.status, StoreDeliveryStatus.editing);
      await c.submit();
      expect(c.state.remainingTries, 1);

      type(c, '333333');
      await c.submit();
    },
    verify: (c) {
      expect(c.state.status, StoreDeliveryStatus.blocked);
      expect(c.state.canSubmit, isFalse);
      // Code bloqué : plus aucune saisie.
      c.addDigit('4');
      expect(c.state.code, '333333');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeDeliveryFailed,
          properties: {'error_code': 'code-incorrect', 'remaining': 2},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeDeliveryFailed,
          properties: {'error_code': 'code-blocked', 'remaining': 0},
        ),
      ).called(1);
    },
  );

  blocTest<StoreDeliveryCubit, StoreDeliveryState>(
    'essais restants absents du message : décompte local (3 essais)',
    setUp: () => when(
      () => tracking.confirmDelivery(
        bidId: 'bid-1',
        code: any(named: 'code'),
      ),
    ).thenThrow(_incorrect('Code incorrect')),
    build: build,
    act: (c) async {
      type(c, '111111');
      await c.submit();
    },
    verify: (c) => expect(c.state.remainingTries, 2),
  );

  blocTest<StoreDeliveryCubit, StoreDeliveryState>(
    'essais restants en extension du back : priment sur le texte',
    setUp: () =>
        when(
          () => tracking.confirmDelivery(
            bidId: 'bid-1',
            code: any(named: 'code'),
          ),
        ).thenThrow(
          const ValidationException(
            'Code incorrect — 2 tentative(s) restante(s)',
            code: 'code-incorrect',
            extensions: {'remainingAttempts': 1},
          ),
        ),
    build: build,
    act: (c) async {
      type(c, '111111');
      await c.submit();
    },
    verify: (c) => expect(c.state.remainingTries, 1),
  );

  blocTest<StoreDeliveryCubit, StoreDeliveryState>(
    'sans réseau : jamais en file, il faut du réseau, le code reste saisi',
    setUp: () =>
        when(
          () => tracking.confirmDelivery(
            bidId: 'bid-1',
            code: any(named: 'code'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(
              path: '/tracking/bid-1/confirm-delivery',
            ),
            error: const OfflineException(),
          ),
        ),
    build: build,
    act: (c) async {
      type(c, '482193');
      await c.submit();
    },
    verify: (c) {
      expect(c.state.status, StoreDeliveryStatus.offline);
      expect(c.state.code, '482193');
      expect(c.state.canSubmit, isTrue);
      verify(
        () => tracking.confirmDelivery(
          bidId: any(named: 'bidId'),
          code: any(named: 'code'),
        ),
      ).called(1);
    },
  );

  group('Prévenir par WhatsApp', () {
    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'notify_requests_link_on_tap_only_and_opens_wa_me',
      setUp: () {
        when(
          () => tracking.notifyLink(storeId: 's1', bidId: 'bid-1'),
        ).thenAnswer((_) async => 'https://wa.me/2250700000000?text=Bonjour');
        when(() => launcher.open(any())).thenAnswer((_) async => true);
      },
      build: build,
      act: (c) async {
        // Rien n'est demandé tant qu'on ne touche pas le bouton.
        type(c, '12');
        verifyNever(
          () => tracking.notifyLink(
            storeId: any(named: 'storeId'),
            bidId: any(named: 'bidId'),
          ),
        );
        await c.notifyRecipient();
      },
      verify: (c) {
        expect(c.state.notifyOutcome, StoreNotifyOutcome.opened);
        final uri =
            verify(() => launcher.open(captureAny())).captured.single as Uri;
        expect(uri.host, 'wa.me');
        final props =
            verify(
                  () => analytics.logEvent(
                    AnalyticsEvents.recipientNotified,
                    properties: captureAny(named: 'properties'),
                  ),
                ).captured.single
                as Map<String, Object>;
        expect(props, {
          'source': 'store',
          'channel': 'whatsapp',
          'with_code': false,
          'status': 'ARRIVED',
        });
        // Vie privée : ni URL, ni numéro dans l'événement.
        expect(props.values.join(' '), isNot(contains('wa.me')));
        expect(props.values.join(' '), isNot(contains('0700000000')));
      },
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'WhatsApp ne s’ouvre pas : issue notOpened, événement d’échec',
      setUp: () {
        when(
          () => tracking.notifyLink(storeId: 's1', bidId: 'bid-1'),
        ).thenAnswer((_) async => 'https://wa.me/2250700000000?text=Bonjour');
        when(() => launcher.open(any())).thenAnswer((_) async => false);
      },
      build: build,
      act: (c) => c.notifyRecipient(),
      verify: (c) {
        expect(c.state.notifyOutcome, StoreNotifyOutcome.notOpened);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeRecipientNotifyFailed,
            properties: {'reason': 'not_opened', 'error_code': 'none'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      '422 recipient-not-notifiable : issue unavailable, rien d’ouvert',
      setUp: () =>
          when(
            () => tracking.notifyLink(storeId: 's1', bidId: 'bid-1'),
          ).thenThrow(
            const ValidationException('x', code: 'recipient-not-notifiable'),
          ),
      build: build,
      act: (c) => c.notifyRecipient(),
      verify: (c) {
        expect(c.state.notifyOutcome, StoreNotifyOutcome.unavailable);
        verifyNever(() => launcher.open(any()));
      },
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      'destinataire non joignable : aucun appel',
      build: () => build(
        const StoreDeliveryArgs(storeId: 's1', bidId: 'bid-1', number: 'D'),
      ),
      act: (c) => c.notifyRecipient(),
      expect: () => const <StoreDeliveryState>[],
      verify: (_) => verifyNever(
        () => tracking.notifyLink(
          storeId: any(named: 'storeId'),
          bidId: any(named: 'bidId'),
        ),
      ),
    );
  });

  group('reprises de la relecture T9', () {
    void codeRefused(AppException error) => when(
      () => tracking.confirmDelivery(
        bidId: 'bid-1',
        code: any(named: 'code'),
      ),
    ).thenThrow(error);

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      '(a) chiffre du message borné à 3 essais',
      setUp: () => codeRefused(_incorrect('Code incorrect, 2026 essais')),
      build: build,
      act: (c) async {
        type(c, '111111');
        await c.submit();
      },
      verify: (c) =>
          expect(c.state.remainingTries, StoreDeliveryCubit.maxTries),
    );

    blocTest<StoreDeliveryCubit, StoreDeliveryState>(
      '(a) extension du back bornée aussi (jamais négatif ni au-delà de 3)',
      setUp: () => codeRefused(
        const ValidationException(
          'Code incorrect',
          code: 'code-incorrect',
          extensions: {'remainingAttempts': 9},
        ),
      ),
      build: build,
      act: (c) async {
        type(c, '111111');
        await c.submit();
      },
      verify: (c) =>
          expect(c.state.remainingTries, StoreDeliveryCubit.maxTries),
    );

    group('(b) délai dépassé sur confirm-delivery', () {
      setUp(() => codeRefused(const TimeoutException()));

      blocTest<StoreDeliveryCubit, StoreDeliveryState>(
        'étapes relues : colis livré → succès, pas d’erreur',
        setUp: () => when(
          () => tracking.getEvents('bid-1'),
        ).thenAnswer((_) async => [_delivered]),
        build: build,
        act: (c) async {
          type(c, '482193');
          await c.submit();
        },
        verify: (c) {
          expect(c.state.status, StoreDeliveryStatus.delivered);
          verify(
            () => analytics.logEvent(
              AnalyticsEvents.storeParcelDelivered,
              properties: any(named: 'properties'),
            ),
          ).called(1);
        },
      );

      blocTest<StoreDeliveryCubit, StoreDeliveryState>(
        'étapes relues : pas livré → message « réseau », code gardé',
        setUp: () =>
            when(() => tracking.getEvents('bid-1')).thenAnswer((_) async => []),
        build: build,
        act: (c) async {
          type(c, '482193');
          await c.submit();
        },
        verify: (c) {
          expect(c.state.status, StoreDeliveryStatus.offline);
          expect(c.state.code, '482193');
        },
      );

      blocTest<StoreDeliveryCubit, StoreDeliveryState>(
        'relecture en échec → message « réseau »',
        setUp: () => when(
          () => tracking.getEvents('bid-1'),
        ).thenThrow(const OfflineException()),
        build: build,
        act: (c) async {
          type(c, '482193');
          await c.submit();
        },
        verify: (c) => expect(c.state.status, StoreDeliveryStatus.offline),
      );
    });
  });

  // Contrat back (correctif f) : 422 `code-incorrect` avec l'extension
  // `remainingAttempts`, passé par la conversion de l'intercepteur.
  blocTest<StoreDeliveryCubit, StoreDeliveryState>(
    'remaining_attempts_from_back_body : extension du corps 422 lue, bornée',
    setUp: () {
      final options = RequestOptions(path: '/tracking/bid-1/confirm-delivery');
      final raw = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 422,
          data: const {
            'status': 422,
            'detail': 'Code incorrect, 2 tentative(s) restante(s).',
            'code': 'code-incorrect',
            'remainingAttempts': 1,
          },
        ),
      );
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(raw.copyWith(error: mapHttpError(raw)));
    },
    build: build,
    act: (c) async {
      type(c, '111111');
      await c.submit();
    },
    verify: (c) {
      expect(c.state.status, StoreDeliveryStatus.wrongCode);
      expect(c.state.remainingTries, 1);
    },
  );
}
