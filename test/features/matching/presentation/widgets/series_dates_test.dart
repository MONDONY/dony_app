import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/features/matching/presentation/widgets/series_dates_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/series_dates_strip.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

AnnouncementModel _series({int others = 29, String status = 'ACTIVE'}) =>
    AnnouncementModel(
      id: 'a0',
      travelerId: 't1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 12, 5),
      availableKg: 20,
      totalKg: 20,
      pricePerKg: 9,
      status: status,
      createdAt: DateTime(2026, 11),
      updatedAt: DateTime(2026, 11),
      traveler: const TravelerProfile(
        id: 't1',
        displayName: 'Moussa K.',
        averageRating: 4.8,
      ),
      otherDates: [
        for (var i = 1; i <= others; i++)
          SeriesDateModel(
            announcementId: 'a$i',
            departureDate: DateTime(2026, 12, 5).add(Duration(days: 7 * i)),
            availableKg: 20,
            status: i == 2 ? 'FULL' : 'ACTIVE',
          ),
      ],
    );

Widget _app(Locale locale, Widget child, {double width = 360}) => MaterialApp(
  locale: locale,
  theme: AppTheme.light(),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  group('seriesStripEntries', () {
    test('4 dates ou moins : toutes visibles, pas de +N', () {
      final r = seriesStripEntries(_series(others: 3));
      expect(r.visible, hasLength(4));
      expect(r.hidden, 0);
    });

    test('30 dates : 3 visibles et +27, la date de la carte en premier', () {
      final r = seriesStripEntries(_series());
      expect(r.visible, hasLength(3));
      expect(r.hidden, 27);
      expect(r.visible.first.isCurrent, isTrue);
      expect(r.visible.skip(1).every((e) => !e.isCurrent), isTrue);
    });

    test('5 dates : 3 visibles et +2', () {
      final r = seriesStripEntries(_series(others: 4));
      expect(r.visible, hasLength(3));
      expect(r.hidden, 2);
    });

    test('une date complète est marquée', () {
      final r = seriesStripEntries(_series(others: 3));
      expect(r.visible[2].isFull, isTrue);
    });
  });

  for (final locale in const [Locale('fr'), Locale('en')]) {
    group('SeriesDatesStrip (${locale.languageCode})', () {
      testWidgets('touchers : sa date, une autre date, +N', (tester) async {
        var own = 0;
        String? opened;
        var more = 0;
        await tester.pumpWidget(
          _app(
            locale,
            SeriesDatesStrip(
              announcement: _series(),
              onOwnDateTap: () => own++,
              onDateTap: (id) => opened = id,
              onMoreTap: () => more++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final chips = find.byType(InkWell);
        expect(chips, findsNWidgets(4));
        await tester.tap(chips.at(0));
        await tester.tap(chips.at(1));
        await tester.tap(find.byKey(const Key('series-dates-more')));
        expect(own, 1);
        expect(opened, 'a1');
        expect(more, 1);
        expect(find.text('+27'), findsOneWidget);
      });

      testWidgets('sans +N pour 3 dates, et aucun débordement à 320 dp', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            locale,
            SeriesDatesStrip(
              announcement: _series(others: 2),
              onOwnDateTap: () {},
              onDateTap: (_) {},
              onMoreTap: () {},
            ),
            width: 320,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('series-dates-more')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('callbacks absents : les pastilles ne plantent pas', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            locale,
            SeriesDatesStrip(
              announcement: _series(),
              onOwnDateTap: null,
              onDateTap: null,
              onMoreTap: null,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).at(1));
        await tester.tap(find.byKey(const Key('series-dates-more')));
        expect(tester.takeException(), isNull);
      });
    });
  }

  group('SeriesDatesStrip : tient dans la carte', () {
    testWidgets('« +N » reste dans 320 dp, même à texte ×2', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 320,
                  child: SeriesDatesStrip(
                    announcement: _series(),
                    onOwnDateTap: () {},
                    onDateTap: (_) {},
                    onMoreTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final more = tester.getRect(find.byKey(const Key('series-dates-more')));
      expect(more.right, lessThanOrEqualTo(320));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'le mois n\'est écrit que sur la première date et au changement de mois',
      (tester) async {
        // 5 déc. puis +7 j = 12 déc., 19 déc., 26 déc. : un seul mois écrit.
        await tester.pumpWidget(
          _app(
            const Locale('fr'),
            SeriesDatesStrip(
              announcement: _series(others: 3),
              onOwnDateTap: () {},
              onDateTap: (_) {},
              onMoreTap: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('déc.'), findsOneWidget);

        // Une série à cheval sur deux mois : le mois reparaît au 2 janv.
        final crossing = AnnouncementModel(
          id: 'a0',
          travelerId: 't1',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 12, 26),
          availableKg: 20,
          totalKg: 20,
          status: 'ACTIVE',
          createdAt: DateTime(2026, 11),
          updatedAt: DateTime(2026, 11),
          otherDates: [
            SeriesDateModel(
              announcementId: 'b1',
              departureDate: DateTime(2027, 1, 2),
            ),
          ],
        );
        await tester.pumpWidget(
          _app(
            const Locale('fr'),
            SeriesDatesStrip(
              announcement: crossing,
              onOwnDateTap: () {},
              onDateTap: (_) {},
              onMoreTap: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('déc.'), findsOneWidget);
        expect(find.textContaining('janv.'), findsOneWidget);
      },
    );
  });

  group('TravelerCard : bandeau de série', () {
    Widget card(AnnouncementModel a, {bool compact = true}) => TravelerCard(
      announcement: a,
      index: 0,
      isOwnAnnouncement: false,
      compact: compact,
      onTap: () {},
    );

    testWidgets('carte compacte avec autres dates : bandeau visible', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const Locale('fr'), card(_series())));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('series-dates-strip')), findsOneWidget);
    });

    testWidgets('trajet seul : pas de bandeau', (tester) async {
      await tester.pumpWidget(
        _app(const Locale('fr'), card(_series(others: 0))),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('series-dates-strip')), findsNothing);
    });

    testWidgets('carte non compacte : pas de bandeau', (tester) async {
      await tester.pumpWidget(
        _app(const Locale('fr'), card(_series(), compact: false)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('series-dates-strip')), findsNothing);
    });

    testWidgets('relayé : toucher d\'une autre date et de +N', (tester) async {
      String? opened;
      var more = 0;
      await tester.pumpWidget(
        _app(
          const Locale('fr'),
          TravelerCard(
            announcement: _series(),
            index: 0,
            isOwnAnnouncement: false,
            compact: true,
            onTap: () {},
            onSeriesDateTap: (id) => opened = id,
            onSeriesMoreTap: () => more++,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('series-dates-more')));
      expect(more, 1);
      expect(opened, isNull);
    });
  });

  group('showSeriesDatesSheet', () {
    Future<String?> open(WidgetTester tester, Locale locale) async {
      String? result = 'rien';
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showSeriesDatesSheet(
                    context,
                    announcement: _series(others: 4),
                    travelerName: 'Moussa K.',
                  );
                },
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('liste toutes les dates, titre et nombre de dates', (
      tester,
    ) async {
      await open(tester, const Locale('fr'));
      expect(find.text('Dates de Moussa K.'), findsOneWidget);
      expect(find.text('5 dates'), findsOneWidget);
      expect(find.byKey(const Key('series-date-a0')), findsOneWidget);
      expect(find.byKey(const Key('series-date-a4')), findsOneWidget);
      expect(find.text('Complet'), findsOneWidget);
    });

    testWidgets('en anglais', (tester) async {
      await open(tester, const Locale('en'));
      expect(find.text("Moussa K.'s dates"), findsOneWidget);
      expect(find.text('5 departure dates'), findsOneWidget);
    });

    testWidgets('toucher une date renvoie son identifiant', (tester) async {
      String? picked;
      await tester.pumpWidget(
        _app(
          const Locale('fr'),
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await showSeriesDatesSheet(
                context,
                announcement: _series(others: 4),
                travelerName: 'Moussa K.',
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('series-date-a3')));
      await tester.pumpAndSettle();
      expect(picked, 'a3');
    });

    testWidgets('toucher la date de la carte renvoie son propre identifiant', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        _app(
          const Locale('fr'),
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await showSeriesDatesSheet(
                context,
                announcement: _series(others: 4),
                travelerName: 'Moussa K.',
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('series-date-a0')));
      await tester.pumpAndSettle();
      expect(picked, 'a0');
    });
  });
}
