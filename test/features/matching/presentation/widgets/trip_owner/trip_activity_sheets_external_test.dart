// Sheet « Colis » du trajet avec des colis hors Yadony : carte avec badge
// après les colis Yadony, compteur et mesure qui additionnent les deux types,
// recherche (destinataire, expéditeur, numéro), puce « Hors Yadony », geste
// « J'ai livré », erreur 409, et rendu strictement inchangé quand la fonction
// est éteinte ou sans colis.
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/activity_header_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_activity_sheets.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'trip_answer_harness.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

ExternalParcel _external(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  String recipient = 'Moussa Ba',
  String sender = 'Awa Diop',
}) => ExternalParcel(
  id: id,
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-$id',
  status: status,
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: sender,
  senderPhone: '+33612345678',
  recipientName: recipient,
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late AnswerHarness h;
  late _MockRepository repository;
  TripExternalParcelsCubit? lastCubit;

  setUpAll(() async {
    AnswerHarness.registerFallbacks();
    registerFallbackValue(ExternalParcelAction.deliver);
    await loadAppFonts();
  });

  setUp(() async {
    h = AnswerHarness();
    await h.setUp();
    repository = _MockRepository();
  });

  tearDown(() => h.tearDown());

  final yadony = [
    answerBid('a1', status: 'ACCEPTED', description: 'Article A'),
    answerBid('t1', status: 'IN_TRANSIT', description: 'Article T'),
  ];

  /// Ouvre le sheet « Colis » et rend les écrans poussés. [external] : colis
  /// lus par le cubit ([null] : aucun cubit fourni, comme un écran où la
  /// fonction est éteinte).
  Future<List<AnswerPushedRoute>> open(
    WidgetTester tester, {
    List<ExternalParcel>? external,
    List<BidModel>? bids,
    int? externalCount,
    Locale locale = const Locale('fr'),
    Size size = const Size(400, 900),
    Object? listError,
    ValueChanged<ExternalParcel>? onNotifyExternal,
  }) async {
    TripExternalParcelsCubit? cubit;
    if (external != null || listError != null) {
      if (listError != null) {
        when(() => repository.listForTrip('trip-1')).thenThrow(listError);
      } else {
        when(
          () => repository.listForTrip('trip-1'),
        ).thenAnswer((_) async => external!);
      }
      cubit = TripExternalParcelsCubit(repository, h.analytics);
      addTearDown(cubit.close);
      await cubit.load('trip-1');
    }
    lastCubit = cubit;
    final trip = answerTrip(
      confirmedParcelCount: 2,
      externalParcelCount: externalCount ?? (external?.length),
    );
    final pushed = await h.pump(
      tester,
      trip: trip,
      bids: bids ?? yadony,
      locale: locale,
      size: size,
      wrap: cubit == null
          ? null
          : (child) => BlocProvider<TripExternalParcelsCubit>.value(
              value: cubit!,
              child: child,
            ),
      body: (context) => TextButton(
        onPressed: () => openTripActivitySheet(
          context,
          trip,
          TripActivity.parcels,
          bids: bids ?? yadony,
          onNotifyExternal: onNotifyExternal,
        ),
        child: const Text('open-activity'),
      ),
    );
    await tester.tap(find.text('open-activity'));
    await _settle(tester);
    return pushed;
  }

  Finder card(String id) => find.byKey(Key('trip-activity-external-$id'));
  Finder row(String id) => find.byKey(Key('trip-activity-parcel-$id'));

  testWidgets('les colis hors Yadony suivent les colis Yadony, avec leur '
      'badge ; aucun prix', (tester) async {
    await open(tester, external: [_external('e1'), _external('e2')]);
    expect(card('e1'), findsOneWidget);
    expect(card('e2'), findsOneWidget);
    expect(find.text('HORS YADONY'), findsNWidgets(2));
    expect(find.text('Remis au voyageur'), findsNWidgets(2));
    expect(
      tester.getTopLeft(card('e1')).dy,
      greaterThan(tester.getBottomLeft(row('t1')).dy),
    );
    expect(
      tester.getTopLeft(card('e2')).dy,
      greaterThan(tester.getBottomLeft(card('e1')).dy),
    );
  });

  testWidgets('trip_parcels_viewed additionne les deux types, une fois', (
    tester,
  ) async {
    await open(tester, external: [_external('e1'), _external('e2')]);
    verify(
      () => h.backend.capture(AnalyticsEvents.tripParcelsViewed, {'count': 4}),
    ).called(1);
  });

  testWidgets('colis hors Yadony seuls : pas d\'état vide, les cartes '
      's\'affichent', (tester) async {
    await open(tester, external: [_external('e1')], bids: const []);
    expect(find.byKey(const Key('trip-activity-parcels-empty')), findsNothing);
    expect(card('e1'), findsOneWidget);
    verify(
      () => h.backend.capture(AnalyticsEvents.tripParcelsViewed, {'count': 1}),
    ).called(1);
  });

  group('fonction éteinte ou sans colis : rendu d\'avant', () {
    testWidgets('aucun cubit', (tester) async {
      await open(tester);
      expect(find.text('HORS YADONY'), findsNothing);
      expect(find.text('Tous · 2'), findsOneWidget);
      expect(row('a1'), findsOneWidget);
      verify(
        () =>
            h.backend.capture(AnalyticsEvents.tripParcelsViewed, {'count': 2}),
      ).called(1);
    });

    testWidgets('cubit sans colis', (tester) async {
      await open(tester, external: const []);
      expect(find.text('HORS YADONY'), findsNothing);
      expect(find.text('Tous · 2'), findsOneWidget);
      verify(
        () =>
            h.backend.capture(AnalyticsEvents.tripParcelsViewed, {'count': 2}),
      ).called(1);
    });

    testWidgets('404 : indisponible, aucune erreur, rendu d\'avant', (
      tester,
    ) async {
      await open(
        tester,
        listError: const NotFoundException(apiCode: 'feature-disabled'),
        externalCount: 0,
      );
      expect(find.text('HORS YADONY'), findsNothing);
      expect(find.text('Tous · 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lecture en échec : les colis Yadony restent, aucun badge', (
      tester,
    ) async {
      await open(tester, listError: const OfflineException(), externalCount: 3);
      expect(find.text('HORS YADONY'), findsNothing);
      expect(row('a1'), findsOneWidget);
    });
  });

  group('puces', () {
    testWidgets('« Hors Yadony » : seulement les cartes ; un statut Yadony : '
        'seulement ses lignes', (tester) async {
      await open(tester, external: [_external('e1'), _external('e2')]);
      expect(find.text('Tous · 4'), findsOneWidget);
      final chips = find.byType(StatusChipsRow<String?>);
      final hors = find.descendant(
        of: chips,
        matching: find.textContaining('Hors'),
      );
      await tester.ensureVisible(hors);
      await tester.tap(hors);
      await _settle(tester);
      expect(card('e1'), findsOneWidget);
      expect(row('a1'), findsNothing);
      expect(row('t1'), findsNothing);
      verify(
        () => h.backend.capture(AnalyticsEvents.tripParcelsFiltered, {
          'status': 'EXTERNAL',
        }),
      ).called(1);

      final accepted = find.descendant(
        of: chips,
        matching: find.textContaining('Accepté'),
      );
      await tester.ensureVisible(accepted);
      await tester.tap(accepted);
      await _settle(tester);
      expect(row('a1'), findsOneWidget);
      expect(card('e1'), findsNothing);

      final all = find.descendant(
        of: chips,
        matching: find.textContaining('Tous'),
      );
      await tester.ensureVisible(all);
      await tester.tap(all);
      await _settle(tester);
      expect(card('e1'), findsOneWidget);
      expect(row('t1'), findsOneWidget);
    });

    testWidgets('colis hors Yadony seuls : pas de puces (un seul groupe)', (
      tester,
    ) async {
      await open(tester, external: [_external('e1')], bids: const []);
      expect(find.byType(StatusChipsRow<String?>), findsNothing);
    });
  });

  group('recherche', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('trip-activity-parcels-search')),
          matching: find.byType(TextField),
        ),
        text,
      );
      await _settle(tester);
    }

    final both = [
      _external('e1'),
      _external('e2', recipient: 'Fatou Sy', sender: 'Ibrahima Fall'),
    ];

    testWidgets('par nom du destinataire, avec compteur additionné', (
      tester,
    ) async {
      await open(tester, external: both);
      await type(tester, 'moussa');
      expect(card('e1'), findsOneWidget);
      expect(card('e2'), findsNothing);
      expect(find.text('1 colis trouvé'), findsOneWidget);
    });

    testWidgets('par nom de l\'expéditeur', (tester) async {
      await open(tester, external: both);
      await type(tester, 'fall');
      expect(card('e2'), findsOneWidget);
      expect(card('e1'), findsNothing);
    });

    testWidgets('par numéro, séparateurs ignorés', (tester) async {
      await open(tester, external: both);
      await type(tester, 'don hy e2');
      expect(card('e2'), findsOneWidget);
      expect(card('e1'), findsNothing);
    });

    testWidgets('aucun résultat nulle part : l\'état vide de la recherche', (
      tester,
    ) async {
      await open(tester, external: both);
      await type(tester, 'zzzz');
      expect(
        find.byKey(const Key('trip-activity-parcels-search-empty')),
        findsOneWidget,
      );
    });

    testWidgets('trip_parcels_searched compte les deux types, sans texte', (
      tester,
    ) async {
      await open(tester, external: both);
      await type(tester, 'moussa');
      await tester.pump(const Duration(seconds: 1));
      verify(
        () => h.backend.capture(AnalyticsEvents.tripParcelsSearched, {
          'matches': 1,
          'total': 4,
        }),
      ).called(1);
    });
  });

  group('« J\'ai livré »', () {
    testWidgets('un colis arrivé porte le bouton ; « Prévenir » reste masqué '
        'sans geste de partage', (tester) async {
      await open(
        tester,
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
      );
      expect(find.text("J'ai livré"), findsOneWidget);
      expect(find.text('Prévenir'), findsNothing);
    });

    testWidgets('un colis en route : aucun bouton', (tester) async {
      await open(tester, external: [_external('e1')]);
      expect(find.text("J'ai livré"), findsNothing);
    });

    testWidgets('« Prévenir » d\'un colis arrivé appelle le geste de partage '
        'avec ce colis', (tester) async {
      final notified = <ExternalParcel>[];
      await open(
        tester,
        external: [
          _external('e1', status: ExternalParcelStatus.arrived),
          _external('e2'),
        ],
        onNotifyExternal: notified.add,
      );
      // Seul le colis arrivé porte « Prévenir ».
      expect(find.text('Prévenir'), findsOneWidget);
      await tester.tap(find.byKey(const Key('external-parcel-notify-e1')));
      await _settle(tester);
      expect(notified.map((p) => p.id), ['e1']);
    });

    testWidgets('le tap livre : carte mise à jour, bouton retiré, événement '
        'sans donnée personnelle', (tester) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.deliver),
      ).thenAnswer(
        (_) async => _external('e1', status: ExternalParcelStatus.delivered),
      );
      await open(
        tester,
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
      );
      await tester.tap(find.byKey(const Key('external-parcel-deliver-e1')));
      await _settle(tester);
      expect(find.text("J'ai livré"), findsNothing);
      expect(find.text('Livré'), findsOneWidget);
      verify(
        () => h.backend.capture(AnalyticsEvents.externalParcelAction, {
          'action': 'deliver',
        }),
      ).called(1);
    });

    testWidgets('409 : message, liste relue et carte à jour', (tester) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.deliver),
      ).thenThrow(
        const ConflictException(
          'invalid',
          code: 'external-parcel-invalid-transition',
        ),
      );
      var reads = 0;
      when(() => repository.listForTrip('trip-1')).thenAnswer(
        (_) async => [
          _external(
            'e1',
            status: reads++ == 0
                ? ExternalParcelStatus.arrived
                : ExternalParcelStatus.delivered,
          ),
        ],
      );
      final cubit = TripExternalParcelsCubit(repository, h.analytics);
      addTearDown(cubit.close);
      await cubit.load('trip-1');
      final trip = answerTrip(confirmedParcelCount: 2, externalParcelCount: 1);
      await h.pump(
        tester,
        trip: trip,
        bids: yadony,
        wrap: (child) => BlocProvider<TripExternalParcelsCubit>.value(
          value: cubit,
          child: child,
        ),
        body: (context) => TextButton(
          onPressed: () => openTripActivitySheet(
            context,
            trip,
            TripActivity.parcels,
            bids: yadony,
          ),
          child: const Text('open-activity'),
        ),
      );
      await tester.tap(find.text('open-activity'));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('external-parcel-deliver-e1')));
      await _settle(tester);
      expect(find.text('Colis déjà mis à jour'), findsOneWidget);
      expect(find.text('Livré'), findsOneWidget);
      expect(find.text("J'ai livré"), findsNothing);
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('libellés', () {
    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('${locale.languageCode} à 360 dp : aucun débordement, '
          'boutons sur une ligne', (tester) async {
        await open(
          tester,
          external: [_external('e1', status: ExternalParcelStatus.arrived)],
          locale: locale,
          size: const Size(360, 900),
        );
        expect(tester.takeException(), isNull);
        expect(card('e1'), findsOneWidget);
        expect(
          find.text(
            locale.languageCode == 'fr' ? 'HORS YADONY' : 'OUTSIDE YADONY',
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('anglais : badge et étape traduits', (tester) async {
      await open(
        tester,
        external: [_external('e1')],
        locale: const Locale('en'),
      );
      expect(find.text('OUTSIDE YADONY'), findsOneWidget);
      expect(find.text('Handed to the traveler'), findsOneWidget);
    });
  });

  group('détail du colis (toucher la carte)', () {
    testWidgets('la carte ouvre la feuille de détail du colis', (tester) async {
      await open(tester, external: [_external('e1')]);
      await tester.tap(card('e1'));
      await _settle(tester);
      expect(find.text('Détail du colis'), findsOneWidget);
      expect(find.text('Awa Diop'), findsOneWidget);
      expect(find.text('+221771234567'), findsOneWidget);
    });

    testWidgets('trajet ACTIVE : annuler le colis, le trajet est relu', (
      tester,
    ) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.cancel),
      ).thenAnswer(
        (_) async => _external('e1', status: ExternalParcelStatus.cancelled),
      );
      await open(tester, external: [_external('e1')]);
      await tester.tap(card('e1'));
      await _settle(tester);
      expect(
        find.byKey(const Key('external-parcel-owner-cancel')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('external-parcel-owner-cancel')));
      await _settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Annuler le colis'));
      await _settle(tester);

      verify(
        () => repository.transition('e1', ExternalParcelAction.cancel),
      ).called(1);
      expect(find.text('Détail du colis'), findsNothing);
      expect(find.text('Annulé'), findsOneWidget);
      verify(
        () => h.annBloc.add(any(that: isA<AnnouncementDetailRequested>())),
      ).called(greaterThanOrEqualTo(1));
    });

    testWidgets('rendre le colis : le trajet est relu', (tester) async {
      when(
        () => repository.transition('e1', ExternalParcelAction.returnToSender),
      ).thenAnswer(
        (_) async => _external('e1', status: ExternalParcelStatus.returned),
      );
      await open(tester, external: [_external('e1')]);
      await tester.tap(card('e1'));
      await _settle(tester);

      await tester.tap(find.byKey(const Key('external-parcel-owner-return')));
      await _settle(tester);
      await tester.tap(find.text('Oui, rendu'));
      await _settle(tester);

      expect(find.text('Rendu à l\'expéditeur'), findsOneWidget);
      verify(
        () => h.annBloc.add(any(that: isA<AnnouncementDetailRequested>())),
      ).called(greaterThanOrEqualTo(1));
    });

    testWidgets('trajet parti (IN_PROGRESS) : pas d\'annulation, la note '
        'l\'explique', (tester) async {
      TripExternalParcelsCubit? cubit;
      when(
        () => repository.listForTrip('trip-1'),
      ).thenAnswer((_) async => [_external('e1')]);
      cubit = TripExternalParcelsCubit(repository, h.analytics);
      addTearDown(cubit.close);
      await cubit.load('trip-1');
      final trip = answerTrip(
        status: 'IN_PROGRESS',
        confirmedParcelCount: 2,
        externalParcelCount: 1,
      );
      await h.pump(
        tester,
        trip: trip,
        bids: yadony,
        wrap: (child) => BlocProvider<TripExternalParcelsCubit>.value(
          value: cubit!,
          child: child,
        ),
        body: (context) => TextButton(
          onPressed: () => openTripActivitySheet(
            context,
            trip,
            TripActivity.parcels,
            bids: yadony,
          ),
          child: const Text('open-activity'),
        ),
      );
      await tester.tap(find.text('open-activity'));
      await _settle(tester);
      await tester.tap(card('e1'));
      await _settle(tester);

      expect(
        find.byKey(const Key('external-parcel-owner-cancel')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('external-parcel-owner-cancel-unavailable')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('external-parcel-owner-return')),
        findsOneWidget,
      );
    });

    testWidgets('sans cubit (fonction éteinte) : aucune carte à toucher', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(ExternalParcelCard), findsNothing);
    });
  });

  group('« Ouvrir la liste des colis »', () {
    testWidgets('fonction allumée : la liste est prévenue', (tester) async {
      final pushed = await open(tester, external: [_external('e1')]);
      await tester.tap(
        find.byKey(const Key('trip-activity-parcels-open-list')),
      );
      await _settle(tester);
      expect(pushed.single.location, '/announcements/trip-1/bids');
      // Le statut du trajet part avec la liste : le détail d'un colis hors
      // Yadony n'y propose l'annulation qu'avant le départ.
      expect(pushed.single.extra, {
        'title': 'Colis',
        'externalParcels': true,
        'tripStatus': 'ACTIVE',
      });
    });

    testWidgets('fonction éteinte : extra inchangé', (tester) async {
      final pushed = await open(tester);
      await tester.tap(
        find.byKey(const Key('trip-activity-parcels-open-list')),
      );
      await _settle(tester);
      expect(pushed.single.extra, {'title': 'Colis'});
    });
  });

  group('fraîcheur du cubit de l\'écran du trajet', () {
    void listNowReturns(ExternalParcelStatus status) => when(
      () => repository.listForTrip('trip-1'),
    ).thenAnswer((_) async => [_external('e1', status: status)]);

    testWidgets('retour de la liste des colis : la liste est relue, la '
        'livraison faite là-bas est vue', (tester) async {
      await open(
        tester,
        external: [_external('e1', status: ExternalParcelStatus.arrived)],
      );
      clearInteractions(repository);
      listNowReturns(ExternalParcelStatus.delivered);

      await tester.tap(
        find.byKey(const Key('trip-activity-parcels-open-list')),
      );
      await _settle(tester);
      await tester.tap(find.text('back'));
      await _settle(tester);

      verify(() => repository.listForTrip('trip-1')).called(1);
      expect(
        lastCubit!.state.parcels.single.status,
        ExternalParcelStatus.delivered,
      );
    });

    testWidgets('fonction éteinte : le retour de la liste ne lit rien', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(
        find.byKey(const Key('trip-activity-parcels-open-list')),
      );
      await _settle(tester);
      await tester.tap(find.text('back'));
      await _settle(tester);
      verifyNever(() => repository.listForTrip(any()));
    });

    Future<void> pumpForm(WidgetTester tester) async {
      when(
        () => repository.listForTrip('trip-1'),
      ).thenAnswer((_) async => [_external('e1')]);
      final cubit = TripExternalParcelsCubit(repository, h.analytics);
      addTearDown(cubit.close);
      await cubit.load('trip-1');
      clearInteractions(repository);
      final trip = answerTrip(externalParcelCount: 1);
      await h.pump(
        tester,
        trip: trip,
        bids: yadony,
        wrap: (child) => BlocProvider<TripExternalParcelsCubit>.value(
          value: cubit,
          child: child,
        ),
        body: (context) => TextButton(
          onPressed: () => openTripAddExternalParcel(context, trip),
          child: const Text('open-form'),
        ),
      );
      await tester.tap(find.text('open-form'));
      await _settle(tester);
    }

    testWidgets('retour « colis enregistré » du formulaire : relit', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.tap(find.text('back-true'));
      await _settle(tester);
      verify(() => repository.listForTrip('trip-1')).called(1);
    });

    testWidgets('retour sans enregistrement : ne relit pas', (tester) async {
      await pumpForm(tester);
      await tester.tap(find.text('back'));
      await _settle(tester);
      verifyNever(() => repository.listForTrip(any()));
    });
  });

  testWidgets('le pied du sheet reste « Ouvrir la liste des colis », '
      'aucun bouton de carte n\'y est', (tester) async {
    await open(
      tester,
      external: [_external('e1', status: ExternalParcelStatus.arrived)],
    );
    final footer = find.byKey(const Key('donyBottomSheetFooter'));
    expect(
      find.descendant(
        of: footer,
        matching: find.byKey(const Key('trip-activity-parcels-open-list')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: footer,
        matching: find.byKey(const Key('external-parcel-deliver-e1')),
      ),
      findsNothing,
    );
  });
}
