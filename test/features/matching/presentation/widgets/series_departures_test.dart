import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/features/matching/presentation/widgets/series_departures.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:dony/l10n/generated/app_localizations_en.dart';
import 'package:dony/l10n/generated/app_localizations_fr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

AnnouncementModel _series({int others = 8}) => AnnouncementModel(
  id: 'a0',
  travelerId: 't1',
  departureCity: 'Lyon',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 14),
  availableKg: 8,
  totalKg: 20,
  pricePerKg: 17,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 11),
  updatedAt: DateTime(2026, 11),
  otherDates: [
    for (var i = 1; i <= others; i++)
      SeriesDateModel(
        announcementId: 'a$i',
        departureDate: DateTime(2026, 12, 14).add(Duration(days: 2 * i)),
        availableKg: 12,
        status: i == 2 ? 'FULL' : 'ACTIVE',
      ),
  ],
);

Widget _app(Widget child, {Locale locale = const Locale('fr')}) =>
    MaterialApp.router(
      locale: locale,
      theme: AppTheme.light(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: Center(child: SizedBox(width: 360, child: child)),
            ),
          ),
        ],
      ),
    );

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  group('seriesDatesPhrase', () {
    final fr = AppLocalizationsFr();
    final en = AppLocalizationsEn();

    test('même mois : le mois une seule fois, à la fin', () {
      final dates = [
        DateTime(2026, 12, 16),
        DateTime(2026, 12, 18),
        DateTime(2026, 12, 21),
      ];
      expect(seriesDatesPhrase(fr, dates), '16, 18 et 21 déc.');
      expect(seriesDatesPhrase(en, dates), '16, 18, and 21 Dec');
    });

    test('changement de mois : le mois après chaque groupe', () {
      expect(
        seriesDatesPhrase(fr, [DateTime(2026, 12, 28), DateTime(2027, 1, 4)]),
        '28 déc. et 4 janv.',
      );
    });

    test('une seule date', () {
      expect(seriesDatesPhrase(fr, [DateTime(2026, 12, 16)]), '16 déc.');
    });
  });

  group('SeriesBanner', () {
    testWidgets('trois dates écrites, les autres comptées, toucher appelle '
        'onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(SeriesBanner(announcement: _series(), onTap: () => taps++)),
      );

      expect(
        find.textContaining('Aussi les 16, 18 et 20 déc.'),
        findsOneWidget,
      );
      expect(find.textContaining('+ 5 autres'), findsOneWidget);

      await tester.tap(find.byKey(const Key('series-banner')));
      expect(taps, 1);
    });

    testWidgets('trois autres départs ou moins : pas de compteur', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(SeriesBanner(announcement: _series(others: 2))),
      );

      expect(find.textContaining('autre'), findsNothing);
    });

    testWidgets('en anglais', (tester) async {
      await tester.pumpWidget(
        _app(SeriesBanner(announcement: _series()), locale: const Locale('en')),
      );

      expect(find.textContaining('Also on 16, 18, and 20 Dec'), findsOneWidget);
      expect(find.textContaining('+ 5 more'), findsOneWidget);
    });
  });

  group('showSeriesDeparturesSheet', () {
    testWidgets('une carte par départ, « Ce départ », « Complet », le départ '
        'touché est rendu', (tester) async {
      String? picked = 'aucun';
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                picked = await showSeriesDeparturesSheet(
                  context,
                  announcement: _series(others: 3),
                  travelerName: 'Aminata S.',
                );
              },
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Les 4 départs de Aminata S.'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Ce départ'), findsOneWidget);
      expect(find.text('Complet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('series-departure-a3')));
      await tester.pumpAndSettle();

      expect(picked, 'a3');
    });
  });
}
