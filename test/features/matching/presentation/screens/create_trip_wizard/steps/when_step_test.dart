import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/when_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Jeudi 18 déc. 2025 est la veille du vendredi 19 : « jeudi 18 déc. ».
final _fixedNow = DateTime(2025, 12, 10, 10);
final _friday = DateTime(2025, 12, 19);

void main() {
  late _MockAnalytics analytics;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  late TripWizardCubit wizard;
  late TripRecurrenceCubit recurrence;

  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 400));

  Future<void> pump(
    WidgetTester tester, {
    TripWizardData data = const TripWizardData(),
    DateTime? now,
    Locale locale = AppL10n.fr,
    double width = 360,
    TripLegsCubit? legs,
  }) async {
    tester.view.physicalSize = Size(width * 3, 1800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    wizard =
        TripWizardCubit(
            null,
            isCompany: false,
            isGpPro: false,
            now: now == null ? null : () => now,
          )
          // Par `update` : la date limite par défaut se calcule comme à l'usage.
          ..update((_) => data)
          ..goTo(TripWizardStep.when);
    recurrence = TripRecurrenceCubit(
      analytics,
      now: now == null ? null : () => now,
    );
    addTearDown(wizard.close);
    addTearDown(recurrence.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: wizard),
              BlocProvider.value(value: recurrence),
              if (legs case final l?)
                BlocProvider<TripLegsCubit>.value(value: l),
            ],
            child: const SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: WhenStep(),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await settle(tester);
  }

  Future<void> tapOk(WidgetTester tester) async {
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder richText(String text) => find.text(text, findRichText: true);

  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('more-options-toggle')));
    await settle(tester);
  }

  final dated = TripWizardData(
    departureDate: _friday,
    departureTime: const TimeOfDay(hour: 10, minute: 0),
  );

  group('récurrence et étapes ajoutées', () {
    testWidgets('avec des étapes ajoutées, l explication remplace les puces', (
      tester,
    ) async {
      final legs = TripLegsCubit(analytics)
        ..add(
          TripLegDraft(
            arrivalCity: 'Abidjan',
            departureDate: DateTime(2025, 12, 22),
            departureTime: '09:00',
            deliveryAddress: const AddressData(
              label: 'Plateau',
              lat: 5.32,
              lng: -4.02,
            ),
            availableKg: 10,
            pricePerKg: 8,
            currency: 'EUR',
          ),
        );
      addTearDown(legs.close);
      await pump(tester, data: dated, now: _fixedNow, legs: legs);
      await openMore(tester);

      expect(
        find.byKey(const Key('trip-recurrence-multileg-hint')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('trip-recurrence-weekly')), findsNothing);
      expect(find.byKey(const Key('trip-recurrence-none')), findsNothing);
    });

    testWidgets('un rythme gardé avec des étapes ajoutées n est pas repris', (
      tester,
    ) async {
      final legs = TripLegsCubit(analytics)
        ..add(
          TripLegDraft(
            arrivalCity: 'Abidjan',
            departureDate: DateTime(2025, 12, 22),
            departureTime: '09:00',
            deliveryAddress: const AddressData(
              label: 'Plateau',
              lat: 5.32,
              lng: -4.02,
            ),
            availableKg: 10,
            pricePerKg: 8,
            currency: 'EUR',
          ),
        );
      addTearDown(legs.close);
      await pump(
        tester,
        data: dated.copyWith(recurrence: TripRecurrenceFrequency.weekly),
        now: _fixedNow,
        legs: legs,
      );

      expect(recurrence.state.enabled, isFalse);
      expect(wizard.state.data.recurrence, isNull);
    });

    testWidgets('sans étape ajoutée, les puces restent', (tester) async {
      final legs = TripLegsCubit(analytics);
      addTearDown(legs.close);
      await pump(tester, data: dated, now: _fixedNow, legs: legs);
      await openMore(tester);

      expect(find.byKey(const Key('trip-recurrence-weekly')), findsOneWidget);
      expect(
        find.byKey(const Key('trip-recurrence-multileg-hint')),
        findsNothing,
      );
    });
  });

  group('départ', () {
    testWidgets('shows title and both rows with « Choisir » when empty', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Quand partez-vous ?'), findsOneWidget);
      expect(find.text('Date de départ'), findsOneWidget);
      expect(find.text('Heure de départ'), findsOneWidget);
      expect(find.text('Choisir'), findsNWidgets(2));
      // Pas de date, donc pas de date limite à montrer.
      expect(find.byKey(const Key('handover-deadline-card')), findsNothing);
    });

    testWidgets('picking the date stores the day and shows it', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('departureDateField')));
      await settle(tester);
      await tapOk(tester);

      final today = DateUtils.dateOnly(DateTime.now());
      final expected = today.add(const Duration(days: 1));
      expect(wizard.state.data.departureDate, expected);
      expect(
        find.text(DateFormat('EEEE d MMMM', 'fr').format(expected)),
        findsOneWidget,
      );
      // La date limite préremplie apparaît.
      expect(find.byKey(const Key('handover-deadline-card')), findsOneWidget);
    });

    testWidgets('cancelling the date picker changes nothing', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('departureDateField')));
      await settle(tester);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(wizard.state.data.departureDate, isNull);
    });

    testWidgets('picking the time stores it as HH:mm', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('departureTimeField')));
      await settle(tester);
      await tapOk(tester);
      expect(
        wizard.state.data.departureTime,
        const TimeOfDay(hour: 8, minute: 0),
      );
      expect(find.text('08:00'), findsOneWidget);
    });

    testWidgets('cancelling the time picker changes nothing', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('departureTimeField')));
      await settle(tester);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(wizard.state.data.departureTime, isNull);
    });
  });

  group('date limite', () {
    testWidgets('deadline card shows eve 20:00 after picking date', (
      tester,
    ) async {
      await pump(tester, now: _fixedNow);
      wizard.update((d) => d.copyWith(departureDate: _friday));
      await settle(tester);

      expect(
        richText('Colis remis au plus tard le jeudi 18 déc. à 20:00'),
        findsOneWidget,
      );
      expect(
        find.text('Choisi pour vous : la veille du départ.'),
        findsOneWidget,
      );
      expect(find.text('Modifier'), findsOneWidget);
      expect(wizard.state.data.handoverEdited, isFalse);
    });

    testWidgets('deadline follows the departure date until edited', (
      tester,
    ) async {
      await pump(tester, data: dated, now: _fixedNow);
      wizard.update((d) => d.copyWith(departureDate: DateTime(2025, 12, 24)));
      await settle(tester);
      expect(
        richText('Colis remis au plus tard le mardi 23 déc. à 20:00'),
        findsOneWidget,
      );
    });

    testWidgets(
      'departure tomorrow past 20:00 falls back to before departure',
      (tester) async {
        await pump(tester, now: DateTime(2025, 12, 18, 21));
        wizard.update((d) => d.copyWith(departureDate: _friday));
        await settle(tester);
        expect(
          find.text('Choisi pour vous : avant le départ.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('modifier opens deadline picker and marks edited', (
      tester,
    ) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final departure = today.add(const Duration(days: 10));
      await pump(
        tester,
        data: TripWizardData(
          departureDate: departure,
          departureTime: const TimeOfDay(hour: 10, minute: 0),
        ),
      );
      final before = wizard.state.data.handoverDeadline!;
      expect(wizard.state.data.handoverEdited, isFalse);

      await tester.tap(find.text('Modifier'));
      await settle(tester);
      // Jour (celui déjà proposé), puis heure (20:00 proposée).
      await tapOk(tester);
      await tapOk(tester);

      final d = wizard.state.data;
      expect(d.handoverEdited, isTrue);
      expect(
        d.handoverDeadline,
        DateTime(before.year, before.month, before.day, 20),
      );
      expect(find.text('Choisie par vous.'), findsOneWidget);
    });

    testWidgets(
      'cancelling the deadline time keeps the day with a fallback hour',
      (tester) async {
        final today = DateUtils.dateOnly(DateTime.now());
        final departure = today.add(const Duration(days: 10));
        const time = TimeOfDay(hour: 10, minute: 0);
        await pump(
          tester,
          data: TripWizardData(departureDate: departure, departureTime: time),
        );
        final before = wizard.state.data.handoverDeadline!;

        await tester.tap(find.text('Modifier'));
        await settle(tester);
        await tapOk(tester);
        await tester.tap(find.text('Annuler'));
        await settle(tester);

        final d = wizard.state.data;
        expect(d.handoverEdited, isTrue);
        expect(
          d.handoverDeadline,
          fallbackHandoverDeadline(
            DateUtils.dateOnly(before),
            departureDate: departure,
            departureTime: time,
          ),
        );
      },
    );

    testWidgets('cancelling the deadline calendar changes nothing', (
      tester,
    ) async {
      final departure = DateUtils.dateOnly(
        DateTime.now(),
      ).add(const Duration(days: 10));
      await pump(tester, data: TripWizardData(departureDate: departure));
      final before = wizard.state.data;
      await tester.tap(find.text('Modifier'));
      await settle(tester);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(wizard.state.data, before);
    });

    testWidgets('edited deadline is kept when the date changes', (
      tester,
    ) async {
      final edited = DateTime(2025, 12, 15, 18, 30);
      await pump(
        tester,
        data: dated.copyWith(handoverDeadline: edited, handoverEdited: true),
        now: _fixedNow,
      );
      wizard.update((d) => d.copyWith(departureDate: DateTime(2025, 12, 24)));
      await settle(tester);
      expect(wizard.state.data.handoverDeadline, edited);
      expect(
        richText('Colis remis au plus tard le lundi 15 déc. à 18:30'),
        findsOneWidget,
      );
    });

    testWidgets('deadline after departure shows existing invalid message', (
      tester,
    ) async {
      await pump(
        tester,
        data: dated.copyWith(
          handoverDeadline: DateTime(2025, 12, 19, 18),
          handoverEdited: true,
        ),
        now: _fixedNow,
      );
      expect(
        find.text('La date limite doit précéder le départ.'),
        findsNothing,
      );

      final moved = wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);

      expect(moved, isFalse);
      expect(wizard.state.highlighted, {TripWizardField.handoverDeadline});
      expect(
        find.text('La date limite doit précéder le départ.'),
        findsOneWidget,
      );
      final frame = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(MissingFieldFrame),
              matching: find.byKey(const Key('missing-field-border')),
            )
            .last,
      );
      expect(
        (frame.decoration as BoxDecoration).border!.top.color,
        DonyColors.terra500,
      );

      // Corriger l'heure retire le message.
      wizard.update(
        (d) => d.copyWith(handoverDeadline: DateTime(2025, 12, 18, 20)),
      );
      await settle(tester);
      expect(
        find.text('La date limite doit précéder le départ.'),
        findsNothing,
      );
    });
  });

  group('champs manquants', () {
    testWidgets('missing date and time highlighted on next', (tester) async {
      await pump(tester);
      final moved = wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);

      expect(moved, isFalse);
      expect(wizard.state.highlighted, {
        TripWizardField.departureDate,
        TripWizardField.departureTime,
      });
      expect(
        find.text('Choisissez la date et l\'heure de départ'),
        findsOneWidget,
      );
      // Une seule carte encadrée, pas de cadre sur la date limite.
      expect(find.byKey(const Key('handover-deadline-card')), findsNothing);
    });

    testWidgets('only the date missing', (tester) async {
      await pump(
        tester,
        data: const TripWizardData(
          departureTime: TimeOfDay(hour: 9, minute: 0),
        ),
      );
      wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      expect(find.text('Choisissez la date de départ'), findsOneWidget);
    });

    testWidgets('only the time missing', (tester) async {
      await pump(
        tester,
        data: TripWizardData(departureDate: _friday),
        now: _fixedNow,
      );
      wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      expect(find.text('Choisissez l\'heure de départ'), findsOneWidget);
    });

    testWidgets('message goes away once the field is filled', (tester) async {
      await pump(
        tester,
        data: TripWizardData(departureDate: _friday),
        now: _fixedNow,
      );
      wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      wizard.update(
        (d) => d.copyWith(departureTime: const TimeOfDay(hour: 9, minute: 0)),
      );
      await settle(tester);
      expect(find.text('Choisissez l\'heure de départ'), findsNothing);
    });
  });

  group('plus d\'options', () {
    testWidgets('more options collapsed by default', (tester) async {
      await pump(tester);
      expect(find.text('Plus d\'options'), findsOneWidget);
      expect(
        find.text('Heure d\'arrivée, escales, trajet régulier'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('more-options-body')), findsNothing);
      expect(find.byKey(const Key('arrivalTimeField')), findsNothing);
      expect(find.byKey(const Key('recurrence-block')), findsNothing);
    });

    testWidgets('opened shows arrival time, stops, recurrence', (tester) async {
      await pump(tester);
      await openMore(tester);

      expect(find.byKey(const Key('arrivalTimeField')), findsOneWidget);
      expect(richText('Heure d\'arrivée · facultatif'), findsOneWidget);
      expect(richText('Escales · facultatif'), findsOneWidget);
      expect(find.text('+ Ajouter'), findsOneWidget);
      expect(find.text('Vous faites ce trajet souvent ?'), findsOneWidget);
      for (final label in [
        'Non',
        'Chaque semaine',
        'Toutes les 2 semaines',
        'Chaque mois',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      // Se referme.
      await openMore(tester);
      expect(find.byKey(const Key('more-options-body')), findsNothing);
    });

    testWidgets('starts open when options were already filled', (tester) async {
      await pump(tester, data: const TripWizardData(stops: TripStops.one));
      expect(find.byKey(const Key('more-options-body')), findsOneWidget);
      // Les puces d'escales sont déjà ouvertes, « 1 escale » choisie.
      expect(find.byKey(const Key('stops-chips')), findsOneWidget);
      expect(find.text('+ Ajouter'), findsNothing);
    });

    testWidgets('arrival time: pick, overnight day, clear', (tester) async {
      await pump(
        tester,
        data: const TripWizardData(
          departureTime: TimeOfDay(hour: 22, minute: 0),
        ),
      );
      await openMore(tester);
      expect(find.byKey(const Key('arrival-day-chips')), findsNothing);

      await tester.tap(find.byKey(const Key('arrivalTimeField')));
      await settle(tester);
      await tapOk(tester);

      // 12:00 le jour même est avant 22:00 : le lendemain est proposé.
      var d = wizard.state.data;
      expect(d.arrivalTime, const TimeOfDay(hour: 12, minute: 0));
      expect(d.arrivalDayOffset, 1);
      expect(find.text('12:00'), findsOneWidget);
      expect(find.byKey(const Key('arrival-day-chips')), findsOneWidget);

      await tester.tap(find.byKey(const Key('arrival-day-2')));
      await settle(tester);
      expect(wizard.state.data.arrivalDayOffset, 2);

      await tester.tap(find.byKey(const Key('arrival-time-clear')));
      await settle(tester);
      d = wizard.state.data;
      expect(d.arrivalTime, isNull);
      expect(d.arrivalDayOffset, 0);
      expect(find.byKey(const Key('arrival-day-chips')), findsNothing);
    });

    testWidgets('arrival later the same day keeps day 0', (tester) async {
      await pump(
        tester,
        data: const TripWizardData(
          departureTime: TimeOfDay(hour: 8, minute: 0),
        ),
      );
      await openMore(tester);
      await tester.tap(find.byKey(const Key('arrivalTimeField')));
      await settle(tester);
      await tapOk(tester);
      expect(wizard.state.data.arrivalDayOffset, 0);
    });

    testWidgets('cancelling the arrival picker changes nothing', (
      tester,
    ) async {
      await pump(tester);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('arrivalTimeField')));
      await settle(tester);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(wizard.state.data.arrivalTime, isNull);
    });

    testWidgets('stops: add, choose, toggle off', (tester) async {
      await pump(tester);
      await openMore(tester);
      expect(find.byKey(const Key('stops-chips')), findsNothing);

      await tester.tap(find.byKey(const Key('stops-add')));
      await settle(tester);
      expect(find.byKey(const Key('stops-chips')), findsOneWidget);
      expect(find.text('Direct'), findsOneWidget);
      expect(find.text('1 escale'), findsOneWidget);
      expect(find.text('2 escales ou plus'), findsOneWidget);

      await tester.tap(find.byKey(const Key('stops-one')));
      await settle(tester);
      expect(wizard.state.data.stops, TripStops.one);

      await tester.tap(find.byKey(const Key('stops-twoOrMore')));
      await settle(tester);
      expect(wizard.state.data.stops, TripStops.twoOrMore);

      // Retoucher la puce choisie la retire.
      await tester.tap(find.byKey(const Key('stops-twoOrMore')));
      await settle(tester);
      expect(wizard.state.data.stops, isNull);
    });
  });

  group('trajet régulier', () {
    testWidgets('Non is selected by default and rhythm is null', (
      tester,
    ) async {
      await pump(tester);
      await openMore(tester);
      expect(recurrence.state.enabled, isFalse);
      expect(wizard.state.data.recurrence, isNull);
      expect(
        tester
            .widget<Material>(
              find
                  .descendant(
                    of: find.byKey(const Key('trip-recurrence-none')),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color,
        AppTheme.light().colorScheme.inverseSurface,
      );
    });

    testWidgets('choosing a rhythm turns the cubit on and mirrors it', (
      tester,
    ) async {
      await pump(tester, data: dated, now: _fixedNow);
      await openMore(tester);

      await tester.tap(find.byKey(const Key('trip-recurrence-weekly')));
      await settle(tester);
      expect(recurrence.state.enabled, isTrue);
      expect(recurrence.state.frequency, TripRecurrenceFrequency.weekly);
      expect(wizard.state.data.recurrence, TripRecurrenceFrequency.weekly);
      // Départ + 4 dates.
      expect(find.text('5 trajets seront publiés'), findsOneWidget);
      expect(recurrence.state.seriesDates.length, 4);

      await tester.tap(find.byKey(const Key('trip-recurrence-biweekly')));
      await settle(tester);
      expect(wizard.state.data.recurrence, TripRecurrenceFrequency.biweekly);
      expect(find.text('4 trajets seront publiés'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip-recurrence-none')));
      await settle(tester);
      expect(recurrence.state.enabled, isFalse);
      expect(wizard.state.data.recurrence, isNull);
      expect(find.byKey(const Key('trip-recurrence-count')), findsNothing);
    });

    testWidgets('without a date it asks for the date first', (tester) async {
      await pump(tester);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('trip-recurrence-monthly')));
      await settle(tester);
      expect(
        find.byKey(const Key('trip-recurrence-pick-date-first')),
        findsOneWidget,
      );

      // La date arrive : les dates de la série suivent.
      wizard.update((d) => d.copyWith(departureDate: _friday));
      await settle(tester);
      expect(recurrence.state.departureDate, _friday);
      expect(find.text('4 trajets seront publiés'), findsOneWidget);
    });

    testWidgets('« Choisir les dates » opens the calendar sheet', (
      tester,
    ) async {
      await pump(tester, data: dated, now: _fixedNow);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('trip-recurrence-monthly')));
      await settle(tester);

      await tester.tap(find.byKey(const Key('trip-recurrence-choose-dates')));
      await settle(tester);
      await settle(tester);
      expect(find.text('Dates de vos trajets'), findsOneWidget);
      expect(find.text('Valider'), findsOneWidget);
    });

    testWidgets('a rhythm kept in the data is restored into the cubit', (
      tester,
    ) async {
      await pump(
        tester,
        data: dated.copyWith(recurrence: TripRecurrenceFrequency.biweekly),
        now: _fixedNow,
      );
      expect(recurrence.state.enabled, isTrue);
      expect(recurrence.state.frequency, TripRecurrenceFrequency.biweekly);
      expect(recurrence.state.departureDate, _friday);
      // Les options renseignées restent ouvertes.
      expect(find.byKey(const Key('recurrence-block')), findsOneWidget);
    });

    testWidgets('a cubit already on is mirrored into the data', (tester) async {
      // Retour sur l'écran : le cubit (niveau écran) a gardé le choix.
      tester.view.physicalSize = const Size(360 * 3, 1800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      wizard = TripWizardCubit(
        null,
        isCompany: false,
        isGpPro: false,
        initialData: dated,
        now: () => _fixedNow,
      )..goTo(TripWizardStep.when);
      recurrence = TripRecurrenceCubit(analytics, now: () => _fixedNow)
        ..setEnabled(true)
        ..chooseFrequency(TripRecurrenceFrequency.weekly);
      addTearDown(wizard.close);
      addTearDown(recurrence.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: wizard),
                BlocProvider.value(value: recurrence),
              ],
              child: const SingleChildScrollView(child: WhenStep()),
            ),
          ),
        ),
      );
      await settle(tester);
      await settle(tester);
      expect(wizard.state.data.recurrence, TripRecurrenceFrequency.weekly);
      expect(find.byKey(const Key('recurrence-block')), findsOneWidget);
    });
  });

  group('langues et largeur', () {
    testWidgets('works in English at 360 dp without overflow', (tester) async {
      await pump(tester, data: dated, now: _fixedNow, locale: AppL10n.en);
      expect(find.text('When are you leaving?'), findsOneWidget);
      expect(
        richText('Parcels handed over by Thursday 18 Dec at 20:00'),
        findsOneWidget,
      );
      expect(find.text('Edit'), findsOneWidget);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('stops-add')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('trip-recurrence-biweekly')));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('French long labels stay on one line at 320 dp', (
      tester,
    ) async {
      await pump(tester, data: dated, now: _fixedNow, width: 320);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('stops-add')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('arrivalTimeField')));
      await settle(tester);
      await tapOk(tester);
      expect(tester.takeException(), isNull);
      for (final key in const [
        'trip-recurrence-biweekly',
        'stops-twoOrMore',
        'handover-deadline-edit',
      ]) {
        final h = tester.getSize(find.byKey(Key(key))).height;
        expect(h, kDonyMinTapTarget, reason: key);
      }
    });
  });
}
