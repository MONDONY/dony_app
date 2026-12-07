import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

const _share = ExternalParcelShare(
  trackingUrl: 'https://yadony.com/t/abc',
  appUrl: 'https://yadony.com/app',
  senderMessage: 'Bonjour Awa, votre colis est parti.',
  recipientArrivalMessage: 'Bonjour Moussa, votre colis est arrivé.',
  senderPhone: '+33612345678',
  recipientPhone: '+221771234567',
);

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
  });

  ExternalParcelShareCubit build({bool arrival = false}) {
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    return ExternalParcelShareCubit(
      repository,
      analytics,
      parcelId: 'p-1',
      arrival: arrival,
    );
  }

  group('load', () {
    blocTest<ExternalParcelShareCubit, ExternalParcelShareState>(
      'lit les messages et passe à loaded',
      build: () {
        when(() => repository.share('p-1')).thenAnswer((_) async => _share);
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const ExternalParcelShareState(
          status: ExternalParcelShareStatus.loaded,
          share: _share,
        ),
      ],
    );

    blocTest<ExternalParcelShareCubit, ExternalParcelShareState>(
      '410 external-parcel-anonymized : état gone, sans erreur à présenter',
      build: () {
        when(() => repository.share('p-1')).thenThrow(
          const NetworkException(
            'Gone',
            code: ExternalParcelShareCubit.anonymizedCode,
          ),
        );
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        const ExternalParcelShareState(status: ExternalParcelShareStatus.gone),
      ],
    );

    blocTest<ExternalParcelShareCubit, ExternalParcelShareState>(
      'erreur réseau : failure avec l\'erreur, puis « Réessayer » recharge',
      build: () {
        var calls = 0;
        when(() => repository.share('p-1')).thenAnswer((_) async {
          calls++;
          if (calls == 1) throw const OfflineException();
          return _share;
        });
        return build();
      },
      act: (c) async {
        await c.load();
        await c.load();
      },
      expect: () => [
        const ExternalParcelShareState(
          status: ExternalParcelShareStatus.failure,
          error: OfflineException(),
        ),
        const ExternalParcelShareState(),
        const ExternalParcelShareState(
          status: ExternalParcelShareStatus.loaded,
          share: _share,
        ),
      ],
    );

    blocTest<ExternalParcelShareCubit, ExternalParcelShareState>(
      'réponse illisible (ServerException) : failure',
      build: () {
        when(() => repository.share('p-1')).thenThrow(
          const ServerException(
            'x',
            ExternalParcelRepository.invalidPayloadCode,
          ),
        );
        return build();
      },
      act: (c) => c.load(),
      expect: () => [
        isA<ExternalParcelShareState>().having(
          (s) => s.status,
          'status',
          ExternalParcelShareStatus.failure,
        ),
      ],
    );
  });

  group('shared', () {
    for (final (channel, name) in [
      (ExternalParcelShareChannel.whatsapp, 'whatsapp'),
      (ExternalParcelShareChannel.whatsappShare, 'whatsapp_share'),
      (ExternalParcelShareChannel.sms, 'sms'),
      (ExternalParcelShareChannel.copy, 'copy'),
    ]) {
      test('$name : external_parcel_shared, moment creation', () {
        final cubit = build()..shared(channel);
        verify(
          () => backend.capture(AnalyticsEvents.externalParcelShared, {
            'channel': name,
            'moment': 'creation',
          }),
        ).called(1);
        cubit.close();
      });
    }

    test('moment arrival quand le colis est arrivé', () {
      final cubit = build(arrival: true)
        ..shared(ExternalParcelShareChannel.sms);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelShared, {
          'channel': 'sms',
          'moment': 'arrival',
        }),
      ).called(1);
      cubit.close();
    });
  });
}
