import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/trip_capacity_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/widgets/bid_accept_dispatch.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/matching/presentation/widgets/trip_capacity_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

BidModel _bid({double? weightKg = 5, String announcementId = 'ann-1'}) =>
    BidModel(
      id: 'bid-1',
      announcementId: announcementId,
      senderId: 'sender-1',
      weightKg: weightKg,
      status: 'PENDING',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

AnnouncementModel _trip({
  double available = 0,
  double total = 10,
  String capacityUnit = 'KG_EXACT',
}) => AnnouncementModel(
  id: 'ann-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 20),
  availableKg: available,
  totalKg: total,
  capacityUnit: capacityUnit,
  status: available > 0 ? 'ACTIVE' : 'FULL',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockAnnouncementRepository repository;
  bool? result;

  setUp(() {
    repository = _MockAnnouncementRepository();
    result = null;
    final backend = MockAnalyticsBackend();
    getIt.registerFactory<TripCapacityCubit>(
      () => TripCapacityCubit(
        repository,
        makeEnabledAnalytics(backend)..onConfigured(),
      ),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  Future<void> open(WidgetTester tester, BidModel bid) async {
    await tester.pumpWidget(
      localizedApp(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async =>
                  result = await ensureTripCapacity(context, bid),
              child: const Text('Accepter'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Accepter'));
    await tester.pumpAndSettle();
  }

  group('ensureTripCapacity', () {
    testWidgets('la demande tient dans les kilos restants → true, aucune '
        'feuille', (tester) async {
      when(
        () => repository.getAnnouncementDetail('ann-1'),
      ).thenAnswer((_) async => _trip(available: 6));

      await open(tester, _bid());

      expect(result, isTrue);
      expect(find.text('Augmenter la capacité'), findsNothing);
    });

    testWidgets('colis sans poids ou sans trajet → true sans rien lire', (
      tester,
    ) async {
      await open(tester, _bid(weightKg: null));
      expect(result, isTrue);

      await open(tester, _bid(announcementId: ''));
      expect(result, isTrue);

      verifyNever(() => repository.getAnnouncementDetail(any()));
    });

    testWidgets('cubit non enregistré → true', (tester) async {
      await getIt.reset();
      await open(tester, _bid());
      expect(result, isTrue);
    });

    testWidgets('trop lourd : la feuille propose le total minimal, + / − '
        'bornés, puis enregistre et rend true', (tester) async {
      when(
        () => repository.getAnnouncementDetail('ann-1'),
      ).thenAnswer((_) async => _trip());
      when(
        () => repository.increaseCapacity('ann-1', 16),
      ).thenAnswer((_) async => _trip(available: 6, total: 16));

      await open(tester, _bid());

      expect(find.text('Augmenter la capacité'), findsWidgets);
      expect(
        find.textContaining('Cette demande pèse 5 kg et il reste 0 kg'),
        findsOneWidget,
      );
      // Départ : 10 kg de capacité + 5 kg qui manquent.
      expect(find.text('15 kg'), findsOneWidget);
      expect(
        tester
            .widget<RoundStepButton>(
              find.byKey(const Key('trip-capacity-decrement')),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('trip-capacity-increment')));
      await tester.pump();
      expect(find.text('16 kg'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip-capacity-increase-button')));
      await tester.pumpAndSettle();

      verify(() => repository.increaseCapacity('ann-1', 16)).called(1);
      expect(result, isTrue);
      expect(find.byKey(const Key('trip-capacity-value')), findsNothing);
    });

    testWidgets('refus du serveur : le message s\'affiche, la feuille reste '
        'ouverte, on peut refermer → false', (tester) async {
      when(
        () => repository.getAnnouncementDetail('ann-1'),
      ).thenAnswer((_) async => _trip());
      when(() => repository.increaseCapacity('ann-1', 15)).thenThrow(
        const ValidationException('plafond', code: 'trip-capacity-too-high'),
      );

      await open(tester, _bid());
      await tester.tap(find.byKey(const Key('trip-capacity-increase-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trip-capacity-error')), findsOneWidget);
      expect(result, isNull);

      Navigator.of(
        tester.element(find.byKey(const Key('trip-capacity-value'))),
      ).pop();
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('anglais : textes traduits', (tester) async {
      when(
        () => repository.getAnnouncementDetail('ann-1'),
      ).thenAnswer((_) async => _trip());
      enableEnglish();

      await tester.pumpWidget(
        localizedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => ensureTripCapacity(context, _bid()),
              child: const Text('Go'),
            ),
          ),
          locale: AppL10n.en,
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.text('Increase capacity'), findsWidgets);
      expect(find.text('New trip capacity'), findsOneWidget);
    });
  });

  testWidgets('confirmBidAccept passe par la garde de capacité', (
    tester,
  ) async {
    when(
      () => repository.getAnnouncementDetail('ann-1'),
    ).thenAnswer((_) async => _trip());
    bool? accepted;

    await tester.pumpWidget(
      localizedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                accepted = await confirmBidAccept(context, _bid()),
            child: const Text('Go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();

    // La feuille attend le voyageur : l'acceptation n'est pas encore partie.
    expect(find.byKey(const Key('trip-capacity-value')), findsOneWidget);
    expect(accepted, isNull);
  });
}
