// « Voyageur du trajet » dans « Gérer mon trajet » : entrée du menu ⋮ et
// ligne de l'écran, seulement pour un trajet de société quand le serveur sert
// l'état du porteur (`carrierState`, drapeau `carrier-ui`).
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_carrier_row.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_owner_options_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _l = lookupAppLocalizations(AppL10n.fr);

AnnouncementModel _trip({
  String status = 'ACTIVE',
  String? carrierState,
  Map<String, dynamic>? carrier,
}) => AnnouncementModel.fromJson({
  'id': 'trip-1',
  'travelerId': 'co-1',
  'departureCity': 'Paris',
  'arrivalCity': 'Abidjan',
  'departureDate': '2026-12-04',
  'availableKg': 20,
  'totalKg': 20,
  'status': status,
  'createdAt': '2026-12-01T00:00:00Z',
  'updatedAt': '2026-12-01T00:00:00Z',
  'carrierState': ?carrierState,
  'carrier': ?carrier,
});

void main() {
  group('tripMenuEntriesFor : Voyageur du trajet', () {
    List<TripMenuEntry> entries(AnnouncementModel trip) =>
        tripMenuEntriesFor(trip: trip, bids: const [], isOwner: true);

    test('trajet ordinaire (ou ancien back) : pas d’entrée', () {
      expect(entries(_trip()), isNot(contains(TripMenuEntry.carrier)));
    });

    for (final status in ['DRAFT', 'ACTIVE', 'FULL']) {
      test('trajet de société $status : entrée juste après Modifier', () {
        final list = entries(_trip(status: status, carrierState: 'PENDING'));
        expect(list, contains(TripMenuEntry.carrier));
        if (list.contains(TripMenuEntry.edit)) {
          expect(list.indexOf(TripMenuEntry.carrier), 1);
        } else {
          expect(list.first, TripMenuEntry.carrier);
        }
      });
    }

    for (final status in ['IN_PROGRESS', 'COMPLETED', 'CANCELLED']) {
      test('trajet $status : plus d’entrée, le voyageur ne change plus', () {
        expect(
          entries(_trip(status: status, carrierState: 'ASSIGNED')),
          isNot(contains(TripMenuEntry.carrier)),
        );
      });
    }

    test('visiteur : rien', () {
      expect(
        tripMenuEntriesFor(
          trip: _trip(carrierState: 'PENDING'),
          bids: const [],
          isOwner: false,
        ),
        isEmpty,
      );
    });
  });

  group('TripCarrierRow', () {
    Future<void> pump(WidgetTester tester, AnnouncementModel trip) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TripCarrierRow(trip: trip, onTap: () {}),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('trajet ordinaire : rien', (tester) async {
      await pump(tester, _trip());
      expect(find.text(_l.tripCarrierTitle), findsNothing);
    });

    testWidgets('voyageur associé : son nom et ses initiales', (tester) async {
      await pump(
        tester,
        _trip(
          carrierState: 'ASSIGNED',
          carrier: {'id': 'u1', 'displayName': 'Moussa D.'},
        ),
      );
      expect(find.text(_l.tripCarrierTitle), findsOneWidget);
      expect(find.text('Moussa D.'), findsOneWidget);
      expect(find.text('MD'), findsOneWidget);
    });

    testWidgets('pas encore choisi : « À choisir »', (tester) async {
      await pump(tester, _trip(carrierState: 'PENDING'));
      expect(find.text(_l.tripCarrierPending), findsOneWidget);
    });

    testWidgets('la société transporte : « Vous transportez les colis »', (
      tester,
    ) async {
      await pump(tester, _trip(carrierState: 'COMPANY_FALLBACK'));
      expect(find.text(_l.tripCarrierSelf), findsOneWidget);
    });
  });
}
