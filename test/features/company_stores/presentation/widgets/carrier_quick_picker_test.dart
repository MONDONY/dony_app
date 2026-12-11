import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_quick_picker.dart';
import 'package:dony/features/company_stores/presentation/widgets/carrier_search_sheet.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip(
  String id, {
  String from = 'Paris',
  String to = 'Dakar',
  String? carrierId,
  required DateTime date,
}) => AnnouncementModel(
  id: id,
  travelerId: 'co',
  departureCity: from,
  arrivalCity: to,
  departureDate: date,
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 5,
  status: 'ACTIVE',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  carrier: carrierId == null
      ? null
      : TripCarrierModel(id: carrierId, displayName: carrierId),
);

CarrierCandidateModel _c(String id, String name, [String username = '']) =>
    CarrierCandidateModel(id: id, name: name, username: username);

/// 30 membres, dont deux prénoms accentués.
List<CarrierCandidateModel> _team() => [
  _c('u-eleo', 'Éléonore', 'eleonore.k'),
  _c('u-hamed', 'Hamed', 'h.diallo'),
  for (var i = 0; i < 28; i++)
    _c('u$i', 'Membre${i.toString().padLeft(2, '0')}'),
];

void main() {
  group('recentCarrierIds', () {
    test('recent ids max 2 same route newest first', () {
      final trips = [
        _trip('t1', carrierId: 'a', date: DateTime(2026)),
        _trip('t2', carrierId: 'b', date: DateTime(2026, 3)),
        _trip('t3', carrierId: 'a', date: DateTime(2026, 2)),
        _trip('t4', carrierId: 'c', date: DateTime(2025, 12)),
        // autre route, autre sens, sans porteur : ignorés
        _trip('t5', to: 'Abidjan', carrierId: 'z', date: DateTime(2026, 4)),
        _trip(
          't6',
          from: 'Dakar',
          to: 'Paris',
          carrierId: 'y',
          date: DateTime(2026, 4, 2),
        ),
        _trip('t7', date: DateTime(2026, 4, 3)),
      ];
      expect(
        recentCarrierIds(trips, departureCity: 'Paris', arrivalCity: 'Dakar'),
        ['b', 'a'],
      );
      expect(
        recentCarrierIds(
          trips,
          departureCity: 'paris, France',
          arrivalCity: 'DAKAR',
          max: 3,
        ),
        ['b', 'a', 'c'],
      );
    });

    test('no cities or no trips gives nothing', () {
      expect(
        recentCarrierIds(const [], departureCity: 'Paris', arrivalCity: 'x'),
        isEmpty,
      );
      expect(
        recentCarrierIds(
          [_trip('t', carrierId: 'a', date: DateTime(2026))],
          departureCity: ' ',
          arrivalCity: 'Dakar',
        ),
        isEmpty,
      );
    });
  });

  group('filterCarrierCandidates', () {
    test('search filters 30 members by name ignoring accents', () {
      final team = _team();
      expect(team, hasLength(30));
      expect(filterCarrierCandidates(team, 'ELEONORE').map((c) => c.id), [
        'u-eleo',
      ]);
      expect(filterCarrierCandidates(team, 'éléo').map((c) => c.id), [
        'u-eleo',
      ]);
      expect(filterCarrierCandidates(team, 'membre'), hasLength(28));
      expect(filterCarrierCandidates(team, '   '), hasLength(30));
      expect(filterCarrierCandidates(team, 'zzz'), isEmpty);
    });

    test('matches the username too, with or without @', () {
      final team = _team();
      expect(filterCarrierCandidates(team, 'diallo').single.id, 'u-hamed');
      expect(filterCarrierCandidates(team, '@h.dial').single.id, 'u-hamed');
    });
  });

  test('shortCarrierName cuts long names to one line', () {
    expect(shortCarrierName('Awa'), 'Awa');
    expect(shortCarrierName('Maximilienne-Aurélie'), hasLength(14));
    expect(shortCarrierName('Maximilienne-Aurélie'), endsWith('…'));
  });

  group('CarrierQuickPicker', () {
    Future<void> pump(
      WidgetTester tester, {
      required List<CarrierCandidateModel> candidates,
      List<String> recentIds = const [],
      String? selectedId,
      required ValueChanged<String?> onChanged,
      Locale locale = AppL10n.fr,
      double width = 360,
    }) async {
      tester.view.physicalSize = Size(width * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: CarrierQuickPicker(
                candidates: candidates,
                recentIds: recentIds,
                selectedId: selectedId,
                onChanged: onChanged,
                routeLabel: 'Paris → Dakar',
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('big team: company, two recents, team chip', (tester) async {
      String? picked = 'unset';
      await pump(
        tester,
        candidates: _team(),
        recentIds: const ['u-hamed', 'u-eleo', 'u3'],
        onChanged: (id) => picked = id,
      );
      expect(find.text('La société'), findsOneWidget);
      expect(find.text('Hamed'), findsOneWidget);
      expect(find.text('Éléonore'), findsOneWidget);
      expect(find.text('Membre03'), findsNothing);
      expect(find.text("Toute l'équipe (30)"), findsOneWidget);

      await tester.tap(find.byKey(const Key('carrier-chip-u-hamed')));
      expect(picked, 'u-hamed');
      await tester.tap(find.byKey(const Key('carrier-chip-company')));
      expect(picked, isNull);
    });

    testWidgets('small team: everyone as a chip, no team chip', (tester) async {
      await pump(
        tester,
        candidates: [_c('a', 'Awa'), _c('b', 'Bakary'), _c('c', 'Cheick')],
        recentIds: const ['c'],
        onChanged: (_) {},
      );
      expect(find.text('Awa'), findsOneWidget);
      expect(find.text('Bakary'), findsOneWidget);
      expect(find.text('Cheick'), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-team')), findsNothing);
      // Le récent passe en premier.
      double order(String t) {
        final p = tester.getTopLeft(find.text(t));
        return p.dy * 1000 + p.dx;
      }

      expect(order('Cheick'), lessThan(order('Awa')));
    });

    testWidgets('a chosen member outside the recents stays visible', (
      tester,
    ) async {
      await pump(
        tester,
        candidates: _team(),
        recentIds: const ['u-hamed'],
        selectedId: 'u7',
        onChanged: (_) {},
      );
      expect(find.text('Membre07'), findsOneWidget);
      expect(find.text('Hamed'), findsOneWidget);
      // Au plus deux personnes en puces.
      expect(find.text('Éléonore'), findsNothing);
    });

    testWidgets('recents unknown to the team are ignored', (tester) async {
      await pump(
        tester,
        candidates: _team(),
        recentIds: const ['ghost'],
        onChanged: (_) {},
      );
      expect(find.byKey(const Key('carrier-chip-ghost')), findsNothing);
      expect(find.byKey(const Key('carrier-chip-company')), findsOneWidget);
    });

    testWidgets('team chip opens the sheet and returns the choice', (
      tester,
    ) async {
      String? picked = 'unset';
      await pump(
        tester,
        candidates: _team(),
        recentIds: const ['u-hamed'],
        onChanged: (id) => picked = id,
      );
      await tester.tap(find.byKey(const Key('carrier-chip-team')));
      await tester.pumpAndSettle();
      expect(find.text('Qui fait ce voyage ?'), findsOneWidget);
      expect(find.text('Récents sur Paris → Dakar'), findsOneWidget);
      expect(find.text('Toute l\'équipe · 30 personnes'), findsOneWidget);
      // Rien de choisi : bouton grisé.
      final disabled = tester.widget<DonyButton>(
        find.byKey(const Key('carrier-sheet-choose')),
      );
      expect(disabled.onPressed, isNull);
      expect(find.text('Choisir'), findsOneWidget);

      await tester.tap(find.byKey(const Key('carrier-row-u-eleo')));
      await tester.pump();
      expect(find.text('Choisir Éléonore'), findsOneWidget);
      await tester.tap(find.byKey(const Key('carrier-sheet-choose')));
      await tester.pumpAndSettle();
      expect(picked, 'u-eleo');
      expect(find.text('Qui fait ce voyage ?'), findsNothing);
    });

    testWidgets('closing the sheet without a choice changes nothing', (
      tester,
    ) async {
      String? picked = 'unset';
      await pump(tester, candidates: _team(), onChanged: (id) => picked = id);
      await tester.tap(find.byKey(const Key('carrier-chip-team')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(picked, 'unset');
    });

    testWidgets('team chip fits on one line in EN at 360 dp', (tester) async {
      await pump(
        tester,
        candidates: _team(),
        locale: AppL10n.en,
        onChanged: (_) {},
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Whole team (30)'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('carrier-chip-team'))).height,
        44,
      );
    });
  });

  group('CarrierSearchSheet', () {
    Future<void> open(
      WidgetTester tester, {
      required List<CarrierCandidateModel> candidates,
      List<String> recentIds = const [],
      String? selectedId,
      String? routeLabel,
      ValueChanged<String?>? onResult,
    }) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final r = await CarrierSearchSheet.show(
                    context,
                    candidates: candidates,
                    recentIds: recentIds,
                    selectedId: selectedId,
                    routeLabel: routeLabel,
                  );
                  onResult?.call(r);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('search filters 30 members by name ignoring accents', (
      tester,
    ) async {
      await open(tester, candidates: _team());
      expect(find.text('Toute l\'équipe · 30 personnes'), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('carrier-sheet-search')),
          matching: find.byType(TextField),
        ),
        'eleonore',
      );
      await tester.pump();
      expect(find.text('Toute l\'équipe · 1 personne'), findsOneWidget);
      expect(find.byKey(const Key('carrier-row-u-eleo')), findsOneWidget);
      expect(find.byKey(const Key('carrier-row-u1')), findsNothing);
      expect(find.text('@eleonore.k'), findsOneWidget);
    });

    testWidgets('no match says so; clearing the search brings the list back', (
      tester,
    ) async {
      await open(tester, candidates: _team(), recentIds: const ['u-hamed']);
      final field = find.descendant(
        of: find.byKey(const Key('carrier-sheet-search')),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'zzz');
      await tester.pump();
      expect(find.byKey(const Key('carrier-sheet-empty')), findsOneWidget);
      expect(find.text('Personne ne correspond à « zzz ».'), findsOneWidget);
      // Les récents se taisent pendant une recherche.
      expect(find.text('Récents'), findsNothing);

      await tester.enterText(field, '');
      await tester.pump();
      expect(find.byKey(const Key('carrier-sheet-empty')), findsNothing);
      expect(find.text('Récents'), findsOneWidget);
      expect(find.byKey(const Key('carrier-recent-u-hamed')), findsOneWidget);
    });

    testWidgets('team is sorted alphabetically without accents', (
      tester,
    ) async {
      await open(
        tester,
        candidates: [_c('z', 'Zoé'), _c('e', 'Élodie'), _c('a', 'Awa')],
      );
      final awa = tester.getTopLeft(find.byKey(const Key('carrier-row-a'))).dy;
      final elo = tester.getTopLeft(find.byKey(const Key('carrier-row-e'))).dy;
      final zoe = tester.getTopLeft(find.byKey(const Key('carrier-row-z'))).dy;
      expect(awa, lessThan(elo));
      expect(elo, lessThan(zoe));
    });

    testWidgets('opens on the current choice and returns the new one', (
      tester,
    ) async {
      String? result = 'unset';
      await open(
        tester,
        candidates: _team(),
        selectedId: 'u-hamed',
        onResult: (r) => result = r,
      );
      expect(find.text('Choisir Hamed'), findsOneWidget);
      await tester.tap(find.byKey(const Key('carrier-row-u2')));
      await tester.pump();
      expect(find.text('Choisir Membre02'), findsOneWidget);
      await tester.tap(find.byKey(const Key('carrier-sheet-choose')));
      await tester.pumpAndSettle();
      expect(result, 'u2');
    });

    testWidgets('a long name is cut so the button stays on one line', (
      tester,
    ) async {
      await open(
        tester,
        candidates: [_c('l', 'Maximilienne-Aurélie')],
        selectedId: 'l',
      );
      expect(find.text('Choisir Maximilienne-…'), findsOneWidget);
    });

    testWidgets('recents without route label use the plain title', (
      tester,
    ) async {
      await open(
        tester,
        candidates: _team(),
        recentIds: const ['u-hamed', 'ghost'],
      );
      expect(find.text('Récents'), findsOneWidget);
      expect(find.byKey(const Key('carrier-recent-u-hamed')), findsOneWidget);
    });
  });
}
