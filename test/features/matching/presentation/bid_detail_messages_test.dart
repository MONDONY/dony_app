// Couvre les messages ajoutés à la tâche D1 (i18n) : les trois formats de
// date des cartes principales du détail d'offre (sender_hero_card.dart,
// traveler_hero_card.dart), et un test anglais par carte migrée (dont
// traveler_gain_card.dart).

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_gain_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_hero_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/l10n_test_helpers.dart';

class _MockCancelBloc extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _FakeCancellationEvent extends Fake implements CancellationEvent {}

BidModel _bid({
  required String status,
  double? total = 48,
  DateTime? handoverDeadline,
  String? handoverLocation,
  String? travelerName,
  DateTime? departureDate,
  String? departureTime,
  bool voyageurConfirmed = false,
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
}) => BidModel(
  paymentMethod: paymentMethod,
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: 'sender-001',
  status: status,
  totalAmountEur: total,
  handoverDeadline: handoverDeadline,
  handoverLocation: handoverLocation,
  travelerName: travelerName,
  departureDate: departureDate,
  departureTime: departureTime,
  voyageurConfirmed: voyageurConfirmed,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// La bannière d'information du hero a disparu : son résumé d'état est
/// `SenderHeroCard.statusLine`, affiché ici tel quel.
Future<void> _pumpSender(WidgetTester tester, BidModel bid) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) =>
              Text(SenderHeroCard.statusLine(context, bid) ?? ''),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpTraveler(WidgetTester tester, BidModel bid) async {
  final cancel = _MockCancelBloc();
  when(() => cancel.state).thenReturn(CancellationInitial());
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: BlocProvider<CancellationBloc>.value(
          value: cancel,
          child: TravelerHeroCard(bid: bid),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    registerFallbackValue(_FakeCancellationEvent());
  });

  // Date fixe lointaine (mar. 7 oct. 2036 / 14:05) : une date passée change le
  // message affiché (départ dépassé) et cassait ces tests le lendemain.
  final fixedDate = DateTime(2036, 10, 7, 14, 5);

  group('Formats de date (bidDetailUntil, commonDateAtTime)', () {
    testWidgets(
      'bidDetailUntil avec DateFormat.MMMEd(fr) — égalité avec l\'ancien motif "EEE d MMM"',
      (tester) async {
        await _pumpSender(
          tester,
          _bid(status: 'ACCEPTED', handoverDeadline: fixedDate),
        );

        expect(find.textContaining("jusqu'au mar. 7 oct."), findsOneWidget);
      },
    );

    test(
      'DateFormat.Md(fr) (repli de bidDetailUntil) — égalité avec l\'ancien motif "dd/MM"',
      () {
        // Le repli n'est atteint que quand les données de locale manquent
        // (isolat de test) : impossible à déclencher depuis un widget test
        // normal (déjà vrai avant cette tâche). On protège directement
        // l'équivalence du squelette utilisé dans le catch.
        expect(DateFormat.Md('fr').format(fixedDate), '07/10');
      },
    );

    testWidgets(
      'commonDateAtTime avec MMMEd + jm(fr) — égalité avec l\'ancien motif "EEE d MMM à HH:mm"',
      (tester) async {
        await _pumpSender(
          tester,
          _bid(
            status: 'HANDED_OVER',
            travelerName: 'Mamadou',
            // Le back envoie la date sans heure, et l'heure à part.
            departureDate: DateUtils.dateOnly(fixedDate),
            departureTime: '14:05',
          ),
        );

        expect(
          find.textContaining('Embarquement prévu le mar. 7 oct. à 14:05.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Anglais — un test par carte migrée', () {
    testWidgets(
      'sender_hero_card.dart — PENDING carte non payé en anglais (FLUTTER-G7)',
      (tester) async {
        useEnglish();
        await _pumpSender(tester, _bid(status: 'PENDING'));

        expect(
          find.textContaining('will be held until delivery'),
          findsOneWidget,
        );
        expect(find.textContaining("You'll be notified"), findsNothing);
      },
    );

    testWidgets('sender_hero_card.dart — PENDING en anglais', (tester) async {
      useEnglish();
      await _pumpSender(
        tester,
        _bid(status: 'PENDING', paymentMethod: BidPaymentMethod.cash),
      );

      expect(
        find.textContaining("You'll be notified as soon as they reply."),
        findsOneWidget,
      );
      expect(find.textContaining('held until delivery'), findsNothing);
    });

    testWidgets('traveler_hero_card.dart — PENDING en anglais', (tester) async {
      useEnglish();
      await _pumpTraveler(tester, _bid(status: 'PENDING'));

      expect(
        find.textContaining('wants you to carry their parcel'),
        findsOneWidget,
      );
      expect(find.textContaining('You earn '), findsOneWidget);
      expect(find.textContaining('then accept or decline.'), findsOneWidget);
    });

    testWidgets('traveler_gain_card.dart — ACCEPTED carte en anglais', (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TravelerGainCard(bid: _bid(status: 'ACCEPTED')),
          ),
        ),
      );

      expect(find.text('You receive'), findsOneWidget);
      expect(find.textContaining('on hold'), findsOneWidget);
    });

    testWidgets('traveler_gain_card.dart — espèces en anglais : en cours puis '
        'colis clos', (tester) async {
      useEnglish();
      Future<void> pumpGain(String status) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TravelerGainCard(
              bid: _bid(status: status, paymentMethod: BidPaymentMethod.cash),
            ),
          ),
        ),
      );

      await pumpGain('ACCEPTED');
      expect(find.text('You collect'), findsOneWidget);

      for (final status in ['CANCELLED', 'REJECTED', 'PARCEL_REFUSED']) {
        await pumpGain(status);
        expect(find.text('Payment'), findsOneWidget, reason: status);
        expect(find.text('Payment canceled.'), findsOneWidget);
        expect(find.text('You collect'), findsNothing);
      }
    });
  });
}
