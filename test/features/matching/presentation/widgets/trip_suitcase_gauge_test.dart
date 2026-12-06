import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/utils/trip_capacity.dart';
import 'package:dony/features/matching/presentation/widgets/trip_suitcase_gauge.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../a11y/contrast_helpers.dart';

TripCapacity _capacity({
  required double total,
  required double available,
  double? externalKg,
}) => TripCapacity.fromAnnouncement(
  AnnouncementModel(
    id: 'a1',
    travelerId: 't1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 6, 15),
    availableKg: available,
    totalKg: total,
    capacityUnit: 'SUITCASE_23KG',
    pricePerKg: 12,
    status: 'ACTIVE',
    externalParcelKg: externalKg,
    createdAt: DateTime(2026, 5),
    updatedAt: DateTime(2026, 5),
  ),
)!;

void main() {
  Future<void> pump(WidgetTester tester, TripCapacity capacity) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TripSuitcaseGauge(capacity: capacity)),
        ),
      );

  testWidgets('une ligne par valise avec ses kilos restants', (tester) async {
    await pump(tester, _capacity(total: 46, available: 32));
    await tester.pumpAndSettle();

    expect(find.text('V1'), findsOneWidget);
    expect(find.text('V2'), findsOneWidget);
    expect(find.text('9 / 23 kg'), findsOneWidget);
    expect(find.text('23 / 23 kg'), findsOneWidget);
    expect(find.text('Restant'), findsOneWidget);
    expect(find.text('Réservé'), findsOneWidget);
  });

  testWidgets('une valise sans kilo libre est « pleine »', (tester) async {
    await pump(tester, _capacity(total: 46, available: 16));
    await tester.pumpAndSettle();

    expect(find.text('pleine'), findsOneWidget);
    expect(find.text('16 / 23 kg'), findsOneWidget);
  });

  group('barre bleue des kilos libres réellement peinte', () {
    Size track(WidgetTester tester, int i) =>
        tester.getSize(find.byKey(Key('trip-suitcase-track-$i')));
    Size free(WidgetTester tester, int i) =>
        tester.getSize(find.byKey(Key('trip-suitcase-free-$i')));
    Color freeColor(WidgetTester tester, int i) => tester
        .widget<ColoredBox>(find.byKey(Key('trip-suitcase-free-$i')))
        .color;

    testWidgets('largeur = kilos libres / taille de la valise, toute la '
        'hauteur de la piste, calée à gauche', (tester) async {
      // V1 : 9 kg libres sur 23 ; V2 : entièrement libre.
      await pump(tester, _capacity(total: 46, available: 32));
      await tester.pumpAndSettle();
      final w = track(tester, 1).width;
      expect(w, greaterThan(0));
      expect(free(tester, 1).height, 12);
      expect(free(tester, 1).width, closeTo(w * 9 / 23, 0.01));
      expect(
        tester.getTopLeft(find.byKey(const Key('trip-suitcase-free-1'))).dx,
        tester.getTopLeft(find.byKey(const Key('trip-suitcase-track-1'))).dx,
      );
      // Valise entièrement libre : toute la piste en bleu.
      expect(free(tester, 2).height, 12);
      expect(free(tester, 2).width, closeTo(track(tester, 2).width, 0.01));
      final context = tester.element(
        find.byKey(const Key('trip-suitcase-free-1')),
      );
      expect(freeColor(tester, 1), Theme.of(context).colorScheme.primary);
    });

    testWidgets('valise pleine : aucune largeur bleue', (tester) async {
      // V1 pleine, V2 16 / 23.
      await pump(tester, _capacity(total: 46, available: 16));
      await tester.pumpAndSettle();
      expect(free(tester, 1).width, 0);
      expect(free(tester, 2).height, 12);
      expect(
        free(tester, 2).width,
        closeTo(track(tester, 2).width * 16 / 23, 0.01),
      );
    });

    test('bleu lisible sur la piste grise, thèmes clair et sombre', () {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        final cs = theme.colorScheme;
        // Élément graphique (WCAG 1.4.11) : 3:1 au moins.
        expectContrast(cs.primary, cs.outline, 3, '${theme.brightness}');
      }
    });
  });
  group('part « Hors Yadony »', () {
    testWidgets('sans kilo hors Yadony : légende inchangée', (tester) async {
      await pump(tester, _capacity(total: 46, available: 32));
      await tester.pumpAndSettle();
      expect(find.text('Hors Yadony'), findsNothing);
      expect(find.byKey(const Key('trip-suitcase-external-1')), findsNothing);
      expect(find.text('Restant'), findsOneWidget);
      expect(find.text('Réservé'), findsOneWidget);
    });

    testWidgets('kilos hors Yadony à zéro : légende inchangée', (tester) async {
      await pump(tester, _capacity(total: 46, available: 32, externalKg: 0));
      await tester.pumpAndSettle();
      expect(find.text('Hors Yadony'), findsNothing);
    });

    testWidgets('légende Restant, Hors Yadony, Réservé', (tester) async {
      await pump(tester, _capacity(total: 46, available: 32, externalKg: 6));
      await tester.pumpAndSettle();
      expect(find.text('Restant'), findsOneWidget);
      expect(find.text('Hors Yadony'), findsOneWidget);
      expect(find.text('Réservé'), findsOneWidget);
    });

    testWidgets('segment orange uni, entre le bleu et le gris', (tester) async {
      // V1 : 9 libres, 6 hors Yadony, 8 réservés Yadony.
      await pump(tester, _capacity(total: 46, available: 32, externalKg: 6));
      await tester.pumpAndSettle();
      final w = tester.getSize(find.byKey(const Key('trip-suitcase-track-1')));
      final external = find.byKey(const Key('trip-suitcase-external-1'));
      expect(tester.getSize(external).height, 12);
      expect(tester.getSize(external).width, closeTo(w.width * 15 / 23, 0.01));
      final box = tester.widget<ColoredBox>(external);
      expect(box.color, DonyColors.terra600);
      // Deuxième valise : aucun kilo hors Yadony.
      expect(find.byKey(const Key('trip-suitcase-external-2')), findsNothing);
    });

    testWidgets('thème sombre : orange du thème sombre', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: TripSuitcaseGauge(
              capacity: _capacity(total: 46, available: 32, externalKg: 6),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final box = tester.widget<ColoredBox>(
        find.byKey(const Key('trip-suitcase-external-1')),
      );
      expect(box.color, DonyColors.terraDark500);
    });

    test('orange lisible sur la piste grise, à 3:1 (WCAG 1.4.11)', () {
      // `terra500` (accent) ne fait que 2,75:1 sur la piste : `terra600`.
      expectContrast(
        DonyColors.terra600,
        AppTheme.light().colorScheme.outline,
        3,
        'clair',
      );
      expectContrast(
        DonyColors.terraDark500,
        AppTheme.dark().colorScheme.outline,
        3,
        'sombre',
      );
    });

    testWidgets('lecteur d\'écran : kilos hors Yadony lus après les libres', (
      tester,
    ) async {
      // V1 : 9 libres sur 23, 6 hors Yadony ; V2 : sans kilo hors Yadony.
      await pump(tester, _capacity(total: 46, available: 32, externalKg: 6));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('9 / 23 kg. 6 kg hors Yadony'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('23 / 23 kg'), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('hors Yadony')), findsOneWidget);
    });

    for (final locale in const [Locale('fr'), Locale('en')]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          '${locale.languageCode} à 360 dp × $scale : légende sans débordement',
          (tester) async {
            tester.view.physicalSize = const Size(360, 800);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              MaterialApp(
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TripSuitcaseGauge(
                      capacity: _capacity(
                        total: 46,
                        available: 32,
                        externalKg: 6,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final external = locale.languageCode == 'en'
                ? 'Outside Yadony'
                : 'Hors Yadony';
            expect(find.text(external), findsOneWidget);
            final gauge = tester.getRect(
              find.byKey(const Key('trip-suitcase-gauge')),
            );
            expect(
              tester.getRect(find.text(external)).right,
              lessThanOrEqualTo(gauge.right),
            );
          },
        );
      }
    }
  });
}
