// Menu ⋮ de l'écran du trajet vu par son voyageur : entrées par état (table
// explicite), verrou du report, actions (dialogues Mettre en brouillon et Supprimer
// confirmés, annulation avec les colis remis, instructions de retrait,
// trajet récurrent et modèle), bouton de la barre d'application, FR / EN,
// 360 dp × 1,3.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/cancellation/bloc/cancellation_bloc.dart';
import 'package:dony/features/cancellation/bloc/cancellation_event.dart';
import 'package:dony/features/cancellation/bloc/cancellation_state.dart';
import 'package:dony/features/cancellation/presentation/widgets/cancellation_bottom_sheet.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/trip_group_cubit.dart';
import 'package:dony/features/matching/bloc/trip_series_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/trip_legs_info.dart';
import 'package:dony/features/matching/data/models/trip_parcels_summary.dart';
import 'package:dony/features/matching/data/models/trip_series_result.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_owner_actions.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_owner_options_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/trip_reschedule_bottom_sheet.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/mock_analytics_backend.dart';
import 'trip_owner_harness.dart';

class _MockCancellationBloc
    extends MockBloc<CancellationEvent, CancellationState>
    implements CancellationBloc {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockTemplates extends Mock implements TripTemplateRepository {}

class _MockTripGroupCubit extends MockCubit<TripGroupState>
    implements TripGroupCubit {}

List<TripMenuEntry> _entries(
  AnnouncementModel trip,
  List<BidModel>? bids, {
  bool isOwner = true,
}) => tripMenuEntriesFor(trip: trip, bids: bids, isOwner: isOwner);

void main() {
  group('tripMenuEntriesFor', () {
    const edit = TripMenuEntry.edit;
    const addParcel = TripMenuEntry.addExternalParcel;
    const reschedule = TripMenuEntry.reschedule;
    const unpublish = TripMenuEntry.unpublish;
    const hide = TripMenuEntry.hide;
    const show = TripMenuEntry.show;
    const poster = TripMenuEntry.sharePoster;
    const arrival = TripMenuEntry.arrivalInstructions;
    const recurring = TripMenuEntry.makeRecurring;
    const template = TripMenuEntry.saveTemplate;
    const cancel = TripMenuEntry.cancelTrip;
    const delete = TripMenuEntry.delete;

    final pending = [ownerBid('b1', 'PENDING')];
    final accepted = [ownerBid('b1', 'ACCEPTED')];
    final handedOver = [ownerBid('b1', 'HANDED_OVER')];
    final arrived = [ownerBid('b1', 'ARRIVED')];
    final delivered = [ownerBid('b1', 'COMPLETED')];

    test('addExternalParcel : si et seulement si canAddExternalParcel', () {
      for (final status in kTripStatuses) {
        for (final count in <int?>[null, 0, 2]) {
          final trip = ownerTrip(status: status, externalParcelCount: count);
          expect(
            _entries(trip, const []).contains(addParcel),
            canAddExternalParcel(trip),
            reason: '$status / $count',
          );
        }
      }
      expect(
        _entries(ownerTrip(externalParcelCount: 0), const []),
        contains(addParcel),
      );
      expect(
        _entries(
          ownerTrip(status: 'COMPLETED', externalParcelCount: 0),
          const [],
        ),
        isNot(contains(addParcel)),
      );
      expect(_entries(ownerTrip(), const []), isNot(contains(addParcel)));
      // Demandes à traiter ou action « À traiter » au pied : l'entrée reste.
      expect(
        _entries(ownerTrip(externalParcelCount: 0), [
          ownerBid('b1', 'PAYMENT_ESCROWED'),
        ]),
        contains(addParcel),
      );
      expect(
        _entries(ownerTrip(status: 'FULL', externalParcelCount: 0), [
          ownerBid('b1', 'ACCEPTED'),
        ]),
        contains(addParcel),
      );
      // Pas au-dessus de « Modifier » : juste après lui.
      expect(_entries(ownerTrip(externalParcelCount: 0), const []).take(2), [
        edit,
        addParcel,
      ]);
      // Trajet dédié : pas d'entrée.
      expect(
        _entries(ownerTrip(externalParcelCount: 0, reservedKg: 5), const []),
        isNot(contains(addParcel)),
      );
    });

    test('colis hors Yadony sans demande : se cache, jamais en brouillon', () {
      final withExternal = _entries(
        ownerTrip(externalParcelCount: 1),
        const [],
      );
      expect(withExternal, isNot(contains(unpublish)));
      expect(withExternal, contains(hide));
      final without = _entries(ownerTrip(externalParcelCount: 0), const []);
      expect(without, contains(unpublish));
      expect(without, isNot(contains(hide)));
    });

    // Table explicite : (cas, trajet, colis chargés, entrées attendues).
    final table = <(String, AnnouncementModel, List<BidModel>?, List)>[
      ('DRAFT vide', ownerTrip(status: 'DRAFT'), const [], [edit, delete]),
      (
        'DRAFT étape d’un voyage',
        ownerTrip(status: 'DRAFT', tripGroupId: 'g1'),
        const [],
        [edit, delete],
      ),
      (
        'ACTIVE sans demande',
        ownerTrip(),
        const [],
        [edit, unpublish, poster, recurring, template, delete],
      ),
      (
        'ACTIVE étape d’un voyage, sans demande',
        ownerTrip(tripGroupId: 'g1'),
        const [],
        [edit, unpublish, poster, template, delete],
      ),
      (
        'ACTIVE avec une demande',
        ownerTrip(),
        pending,
        [reschedule, hide, poster, recurring, template, cancel],
      ),
      (
        'ACTIVE avec un colis accepté',
        ownerTrip(),
        accepted,
        [reschedule, hide, poster, recurring, template, cancel],
      ),
      (
        'ACTIVE avec un colis remis',
        ownerTrip(),
        handedOver,
        [reschedule, hide, poster, recurring, template, cancel],
      ),
      (
        'ACTIVE avec un colis arrivé',
        ownerTrip(),
        arrived,
        [reschedule, hide, poster, arrival, recurring, template, cancel],
      ),
      (
        'ACTIVE, colis pas chargés, demande au modèle',
        ownerTrip(pendingBidCount: 1),
        null,
        [reschedule, hide, poster, recurring, template, cancel],
      ),
      (
        'ACTIVE, colis pas chargés, bidsCount au modèle',
        ownerTrip(bidsCount: 2),
        null,
        [reschedule, hide, poster, recurring, template, cancel],
      ),
      (
        'FULL avec un colis accepté',
        ownerTrip(status: 'FULL'),
        accepted,
        [reschedule, hide],
      ),
      (
        'FULL avec un colis arrivé',
        ownerTrip(status: 'FULL'),
        arrived,
        [reschedule, hide, arrival],
      ),
      ('FULL sans colis', ownerTrip(status: 'FULL'), const [], const []),
      (
        'ACTIVE caché sans colis : Afficher, jamais avec Mettre en brouillon',
        ownerTrip(hidden: true),
        const [],
        [edit, show, poster, recurring, template, delete],
      ),
      (
        'ACTIVE caché avec un colis : Afficher, plus Cacher',
        ownerTrip(hidden: true),
        accepted,
        [reschedule, show, poster, recurring, template, cancel],
      ),
      (
        'FULL caché avec un colis : Afficher',
        ownerTrip(status: 'FULL', hidden: true),
        accepted,
        [reschedule, show],
      ),
      (
        'FULL caché, colis pas chargés : Afficher',
        ownerTrip(status: 'FULL', hidden: true),
        null,
        [show],
      ),
      (
        'IN_PROGRESS avec colis : ni Cacher ni Afficher',
        ownerTrip(status: 'IN_PROGRESS', hidden: true),
        handedOver,
        [reschedule],
      ),
      (
        'COMPLETED avec colis, caché : ni Cacher ni Afficher',
        ownerTrip(status: 'COMPLETED', hidden: true),
        delivered,
        [recurring, template],
      ),
      (
        'DRAFT avec demande : ni Cacher ni Afficher',
        ownerTrip(status: 'DRAFT'),
        pending,
        const [],
      ),
      (
        'IN_PROGRESS avec un colis remis',
        ownerTrip(status: 'IN_PROGRESS'),
        handedOver,
        [reschedule],
      ),
      (
        'IN_PROGRESS avec instructions et colis arrivé',
        ownerTrip(status: 'IN_PROGRESS', arrivalInstructions: 'Rue 10'),
        arrived,
        [reschedule, arrival],
      ),
      (
        'COMPLETED sans colis',
        ownerTrip(status: 'COMPLETED'),
        const [],
        [recurring, template],
      ),
      (
        'COMPLETED livré avec instructions',
        ownerTrip(status: 'COMPLETED', arrivalInstructions: 'Rue 10'),
        delivered,
        [arrival, recurring, template],
      ),
      (
        'COMPLETED étape d’un voyage',
        ownerTrip(status: 'COMPLETED', tripGroupId: 'g1'),
        delivered,
        [template],
      ),
      (
        'CANCELLED sans colis',
        ownerTrip(status: 'CANCELLED'),
        const [],
        [delete],
      ),
      (
        'CANCELLED avec des colis',
        ownerTrip(status: 'CANCELLED'),
        accepted,
        [delete],
      ),
      (
        'REMOVED_BY_ADMIN',
        ownerTrip(status: 'REMOVED_BY_ADMIN'),
        accepted,
        const [],
      ),
      (
        'REMOVED_BY_ADMIN avec instructions',
        ownerTrip(status: 'REMOVED_BY_ADMIN', arrivalInstructions: 'Rue 10'),
        const [],
        [arrival],
      ),
      (
        'statut inconnu',
        ownerTrip(status: 'SOMETHING_NEW'),
        const [],
        const [],
      ),
    ];

    for (final (name, trip, bids, expected) in table) {
      test(name, () => expect(_entries(trip, bids), expected));
    }

    test('« Modifier » grisé n’existe plus : absent dès qu’on est engagé', () {
      expect(_entries(ownerTrip(), pending), isNot(contains(edit)));
    });

    test('FULL : ni annuler ni supprimer, quels que soient les colis', () {
      for (final bids in [const <BidModel>[], pending, accepted, arrived]) {
        final entries = _entries(ownerTrip(status: 'FULL'), bids);
        expect(entries, isNot(contains(cancel)));
        expect(entries, isNot(contains(delete)));
      }
    });

    test('Mettre en brouillon, Cacher et Afficher ne coexistent jamais', () {
      final bidSets = <List<BidModel>?>[
        null,
        const [],
        pending,
        accepted,
        handedOver,
        arrived,
        delivered,
      ];
      for (final status in kTripStatuses) {
        for (final hidden in [false, true]) {
          for (final bids in bidSets) {
            final entries = _entries(
              ownerTrip(status: status, hidden: hidden),
              bids,
            );
            final shown = [unpublish, hide, show].where(entries.contains);
            expect(
              shown.length,
              lessThanOrEqualTo(1),
              reason: '$status hidden=$hidden bids=${bids?.length}: $shown',
            );
          }
        }
      }
    });

    test('un colis accepté retire Mettre en brouillon au profit de Cacher', () {
      expect(_entries(ownerTrip(), const []), contains(unpublish));
      final after = _entries(ownerTrip(), accepted);
      expect(after, isNot(contains(unpublish)));
      expect(after, contains(hide));
    });

    test('visiteur : aucune entrée', () {
      for (final status in kTripStatuses) {
        expect(
          _entries(ownerTrip(status: status), arrived, isOwner: false),
          isEmpty,
        );
      }
    });
  });

  group('tripHasCommittedParcel', () {
    test('colis engagés : accepté, remis, en transit, arrivé', () {
      for (final s in ['ACCEPTED', 'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED']) {
        expect(
          tripHasCommittedParcel(ownerTrip(), [ownerBid('b1', s)]),
          isTrue,
          reason: s,
        );
      }
    });

    test(
      'demandes en attente, refusées, annulées, livrées : ne bloquent pas',
      () {
        for (final s in [
          'PENDING',
          'PAYMENT_ESCROWED',
          'REJECTED',
          'CANCELLED',
          'COMPLETED',
        ]) {
          expect(
            tripHasCommittedParcel(ownerTrip(), [ownerBid('b1', s)]),
            isFalse,
            reason: s,
          );
        }
        expect(tripHasCommittedParcel(ownerTrip(), const []), isFalse);
      },
    );

    test('liste chargée : elle prime sur les compteurs du modèle', () {
      expect(
        tripHasCommittedParcel(ownerTrip(confirmedParcelCount: 2), const []),
        isFalse,
      );
    });

    test('liste pas chargée : compteurs du modèle', () {
      expect(tripHasCommittedParcel(ownerTrip(), null), isFalse);
      expect(
        tripHasCommittedParcel(ownerTrip(pendingBidCount: 3), null),
        isFalse,
      );
      expect(
        tripHasCommittedParcel(ownerTrip(confirmedParcelCount: 1), null),
        isTrue,
      );
      expect(
        tripHasCommittedParcel(
          ownerTrip(
            parcelsSummary: const TripParcelsSummary(
              count: 1,
              totalKg: 2,
              netAmount: 10,
              currency: 'EUR',
            ),
          ),
          null,
        ),
        isTrue,
      );
    });
  });

  group('tripRescheduleBlockFor', () {
    test('colis en route, arrivé ou livré : verrouillé (FLUTTER-BD)', () {
      for (final s in ['IN_TRANSIT', 'ARRIVED', 'COMPLETED']) {
        expect(
          tripRescheduleBlockFor(ownerTrip(), [ownerBid('b1', s)]),
          TripRescheduleBlock.parcelOnTheWay,
          reason: s,
        );
      }
    });

    test('deux reports faits : verrouillé ; le colis en route prime', () {
      expect(
        tripRescheduleBlockFor(ownerTrip(remainingReschedules: 0), const []),
        TripRescheduleBlock.limitReached,
      );
      expect(
        tripRescheduleBlockFor(ownerTrip(remainingReschedules: 0), [
          ownerBid('b1', 'ARRIVED'),
        ]),
        TripRescheduleBlock.parcelOnTheWay,
      );
    });

    test('colis remis, reports restants, back ancien : ouvert', () {
      expect(
        tripRescheduleBlockFor(ownerTrip(remainingReschedules: 1), [
          ownerBid('b1', 'HANDED_OVER'),
        ]),
        isNull,
      );
      expect(tripRescheduleBlockFor(ownerTrip(), null), isNull);
    });

    test('tripCanReschedule : engagé et ACTIVE, FULL ou IN_PROGRESS', () {
      for (final status in kTripStatuses) {
        expect(
          tripCanReschedule(ownerTrip(status: status), true),
          const {'ACTIVE', 'FULL', 'IN_PROGRESS'}.contains(status),
          reason: status,
        );
        expect(tripCanReschedule(ownerTrip(status: status), false), isFalse);
      }
    });
  });

  group('menu', () {
    late MockAnnouncementBloc annBloc;
    late MockBidBloc bidBloc;
    late _MockCancellationBloc cancelBloc;
    late MockAnalyticsBackend backend;
    late _MockTemplates templates;
    late _MockAnnouncements announcements;
    late List<TripSeriesCubit> cubits;

    setUpAll(() async {
      registerFallbackValue(AnnouncementDetailRequested('fallback'));
      registerFallbackValue(<String, dynamic>{});
      await initializeDateFormatting('fr');
      await initializeDateFormatting('en');
      await loadAppFonts();
    });

    setUp(() async {
      annBloc = MockAnnouncementBloc();
      bidBloc = MockBidBloc();
      cancelBloc = _MockCancellationBloc();
      whenListen(
        annBloc,
        const Stream<AnnouncementState>.empty(),
        initialState: AnnouncementInitial(),
      );
      whenListen(
        bidBloc,
        const Stream<BidState>.empty(),
        initialState: BidInitial(),
      );
      whenListen(
        cancelBloc,
        const Stream<CancellationState>.empty(),
        initialState: CancellationInitial(),
      );
      backend = MockAnalyticsBackend();
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      templates = _MockTemplates();
      announcements = _MockAnnouncements();
      cubits = [];
      await getIt.reset();
      getIt
        ..registerSingleton<AnalyticsService>(analytics)
        ..registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>((
          a,
          _,
        ) {
          final cubit = TripSeriesCubit(
            a,
            announcements,
            templates,
            analytics,
            now: () => DateTime(2026, 10, 15),
          );
          cubits.add(cubit);
          return cubit;
        });
      DonySnackbar.clearDedup();
    });

    tearDown(() async => getIt.reset());

    Future<List<PushedRoute>> openMenu(
      WidgetTester tester, {
      required AnnouncementModel trip,
      List<BidModel>? bids = const [],
      Locale locale = const Locale('fr'),
      double textScale = 1,
      Size size = const Size(360, 800),
      TripGroupCubit? group,
    }) async {
      final pushed = await pumpTripOwnerScreen(
        tester,
        announcement: annBloc,
        bids: bidBloc,
        cancellation: cancelBloc,
        group: group,
        locale: locale,
        textScale: textScale,
        size: size,
        body: (context) => TextButton(
          onPressed: () =>
              showTripOwnerOptionsSheet(context, trip: trip, bids: bids),
          child: const Text('open-menu'),
        ),
      );
      await tester.tap(find.text('open-menu'));
      await tester.pumpAndSettle();
      return pushed;
    }

    Finder entry(TripMenuEntry e) => find.byKey(Key('trip-menu-${e.name}'));

    testWidgets('entrées dans l’ordre, libellés et sous-titres FR', (
      tester,
    ) async {
      await openMenu(tester, trip: ownerTrip());
      expect(find.text('Options'), findsOneWidget);
      final expected = {
        TripMenuEntry.edit: (
          'Modifier',
          'Villes, dates, kilos, prix et conditions',
        ),
        TripMenuEntry.unpublish: (
          'Mettre en brouillon',
          'Le trajet repassera en brouillon : il ne sera plus visible. '
              'Vous pourrez le republier.',
        ),
        TripMenuEntry.sharePoster: ("Partager l'affiche", 'Partager le trajet'),
        TripMenuEntry.makeRecurring: (
          'Rendre ce trajet récurrent',
          "Le même trajet à d'autres dates",
        ),
        TripMenuEntry.saveTemplate: (
          'Enregistrer en modèle',
          'Pour le republier en quelques gestes',
        ),
        TripMenuEntry.delete: (
          'Supprimer',
          'Le trajet disparaît de vos trajets',
        ),
      };
      double? lastTop;
      for (final MapEntry(key: e, value: (label, subtitle))
          in expected.entries) {
        expect(
          find.descendant(of: entry(e), matching: find.text(label)),
          findsOneWidget,
          reason: e.name,
        );
        expect(
          find.descendant(of: entry(e), matching: find.text(subtitle)),
          findsOneWidget,
          reason: e.name,
        );
        final top = tester.getTopLeft(entry(e)).dy;
        if (lastTop != null) expect(top, greaterThan(lastTop));
        lastTop = top;
      }
      for (final e in [
        TripMenuEntry.reschedule,
        TripMenuEntry.arrivalInstructions,
        TripMenuEntry.cancelTrip,
      ]) {
        expect(entry(e), findsNothing, reason: e.name);
      }
    });

    testWidgets('Ajouter un colis : entrée FR et EN, sous-titre court', (
      tester,
    ) async {
      await openMenu(tester, trip: ownerTrip(externalParcelCount: 0));
      expect(
        find.descendant(
          of: entry(TripMenuEntry.addExternalParcel),
          matching: find.text('Ajouter un colis'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.addExternalParcel),
          matching: find.text('Colis confié en main propre'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(entry(TripMenuEntry.addExternalParcel)).dy,
        greaterThan(tester.getTopLeft(entry(TripMenuEntry.edit)).dy),
      );
      await openMenu(
        tester,
        trip: ownerTrip(externalParcelCount: 0),
        locale: const Locale('en'),
      );
      expect(find.text('Add a parcel'), findsOneWidget);
      expect(find.text('Parcel handed to you directly'), findsOneWidget);
    });

    testWidgets('Ajouter un colis : ouvre le formulaire puis relit si '
        'enregistré', (tester) async {
      final pushed = await openMenu(
        tester,
        trip: ownerTrip(externalParcelCount: 0),
      );
      await tester.tap(entry(TripMenuEntry.addExternalParcel));
      await tester.pumpAndSettle();
      expect(
        pushed.single.location,
        '/announcements/trip-1/external-parcels/new',
      );
      verifyNever(() => annBloc.add(any()));
      await tester.tap(find.text('saved'));
      await tester.pumpAndSettle();
      final reload = verify(() => annBloc.add(captureAny())).captured.single;
      expect(reload, isA<AnnouncementDetailRequested>());
    });

    testWidgets('Ajouter un colis : sans entrée sur un trajet au kilo sans '
        'kilo libre, avec une entrée en capacité libre', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(externalParcelCount: 0, availableKg: 0),
      );
      expect(entry(TripMenuEntry.addExternalParcel), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await openMenu(
        tester,
        trip: ownerTrip(
          externalParcelCount: 0,
          availableKg: 0,
          capacityUnit: 'KG_FREE',
        ),
      );
      expect(entry(TripMenuEntry.addExternalParcel), findsOneWidget);
    });

    testWidgets('Ajouter un colis : sans entrée si la fonction est éteinte', (
      tester,
    ) async {
      await openMenu(tester, trip: ownerTrip());
      expect(entry(TripMenuEntry.addExternalParcel), findsNothing);
    });

    testWidgets('libellés EN', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(arrivalInstructions: 'Gate 2'),
        bids: [ownerBid('b1', 'ARRIVED')],
        locale: const Locale('en'),
      );
      for (final text in [
        'Reschedule',
        'Share the poster',
        'Pickup instructions',
        'Make this trip recurring',
        'Save as template',
        'Cancel the trip',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    // Le sheet n'a « Modifier les instructions » qu'après l'arrivée (un
    // colis ARRIVED) : avant, ou sur un trajet terminé ou annulé, l'entrée
    // n'annonce pas de saisie.
    group('Instructions de retrait : sous-titre', () {
      Finder subtitle(String text) => find.descendant(
        of: entry(TripMenuEntry.arrivalInstructions),
        matching: find.text(text),
      );

      testWidgets('colis arrivé : saisie annoncée', (tester) async {
        await openMenu(
          tester,
          trip: ownerTrip(status: 'IN_PROGRESS', arrivalInstructions: 'Rue 10'),
          bids: [ownerBid('b1', 'ARRIVED')],
        );
        expect(
          subtitle('Indiquez où et comment récupérer le colis'),
          findsOneWidget,
        );
        expect(subtitle('Ce que voient les destinataires'), findsNothing);
      });

      for (final (status, bids) in [
        ('COMPLETED', [ownerBid('b1', 'COMPLETED')]),
        ('CANCELLED', <BidModel>[]),
        ('IN_PROGRESS', [ownerBid('b1', 'IN_TRANSIT')]),
      ]) {
        testWidgets('$status sans colis arrivé : lecture seule', (
          tester,
        ) async {
          await openMenu(
            tester,
            trip: ownerTrip(status: status, arrivalInstructions: 'Rue 10'),
            bids: bids,
          );
          expect(subtitle('Ce que voient les destinataires'), findsOneWidget);
          expect(
            subtitle('Indiquez où et comment récupérer le colis'),
            findsNothing,
          );
        });
      }

      testWidgets('anglais', (tester) async {
        await openMenu(
          tester,
          trip: ownerTrip(status: 'COMPLETED', arrivalInstructions: 'Rue 10'),
          locale: const Locale('en'),
        );
        expect(subtitle('What recipients see'), findsOneWidget);
        await openMenu(
          tester,
          trip: ownerTrip(status: 'IN_PROGRESS', arrivalInstructions: 'Rue 10'),
          bids: [ownerBid('b1', 'ARRIVED')],
          locale: const Locale('en'),
        );
        expect(
          subtitle('Say where and how to pick up the parcel'),
          findsOneWidget,
        );
      });
    });

    testWidgets('Reporter verrouillé : la vraie raison, aucun effet', (
      tester,
    ) async {
      await openMenu(
        tester,
        trip: ownerTrip(status: 'IN_PROGRESS'),
        bids: [ownerBid('b1', 'IN_TRANSIT')],
      );
      expect(
        find.text(
          'Un colis est déjà en route, arrivé ou livré : le trajet ne peut '
          'plus être reporté.',
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.reschedule));
      await tester.pumpAndSettle();
      expect(entry(TripMenuEntry.reschedule), findsOneWidget);
      expect(find.byType(TripRescheduleBottomSheet), findsNothing);

      await openMenu(
        tester,
        trip: ownerTrip(remainingReschedules: 0),
        bids: [ownerBid('b1', 'ACCEPTED')],
      );
      expect(
        find.text('Déjà reporté 2 fois : annulez et publiez un nouveau trajet'),
        findsOneWidget,
      );
    });

    testWidgets('Reporter ouvert : feuille du report nommée', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(status: 'FULL', remainingReschedules: 2),
        bids: [ownerBid('b1', 'ACCEPTED')],
      );
      expect(
        find.text(
          'Vol annulé ou voyage repoussé : choisissez la nouvelle date.',
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.reschedule));
      await tester.pumpAndSettle();
      expect(entry(TripMenuEntry.reschedule), findsNothing);
      final sheet = find.byType(TripRescheduleBottomSheet);
      expect(sheet, findsOneWidget);
      expect(sheetRouteName(tester, sheet), '/sheet/trip-owner/reschedule');
    });

    testWidgets('Modifier ouvre l’édition du trajet', (tester) async {
      final pushed = await openMenu(tester, trip: ownerTrip(status: 'DRAFT'));
      await tester.tap(entry(TripMenuEntry.edit));
      await tester.pumpAndSettle();
      expect(pushed.single.location, '/trips/create');
      expect(
        (pushed.single.extra! as CreateTripArgs).announcement?.id,
        'trip-1',
      );
    });

    testWidgets('Partager l’affiche ouvre l’affiche', (tester) async {
      final pushed = await openMenu(tester, trip: ownerTrip());
      await tester.tap(entry(TripMenuEntry.sharePoster));
      await tester.pumpAndSettle();
      expect(pushed.single.location, '/announcements/trip-1/affiche');
    });

    testWidgets(
      'Mettre en brouillon : confirmé, AnnouncementUnpublishRequested',
      (tester) async {
        await openMenu(tester, trip: ownerTrip());
        await tester.tap(entry(TripMenuEntry.unpublish));
        await tester.pumpAndSettle();
        expect(find.text('Mettre ce trajet en brouillon ?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Mettre en brouillon'),
          ),
        );
        await tester.pumpAndSettle();
        final added = verify(() => annBloc.add(captureAny())).captured;
        expect(added.single, isA<AnnouncementUnpublishRequested>());
        expect((added.single as AnnouncementUnpublishRequested).id, 'trip-1');
      },
    );

    testWidgets('Mettre en brouillon : renoncer ne fait rien', (tester) async {
      await openMenu(tester, trip: ownerTrip());
      await tester.tap(entry(TripMenuEntry.unpublish));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      verifyNever(() => annBloc.add(any()));
    });

    testWidgets('Cacher : libellé, sous-titre, confirmation, HideRequested', (
      tester,
    ) async {
      await openMenu(
        tester,
        trip: ownerTrip(),
        bids: [ownerBid('b1', 'ACCEPTED')],
      );
      expect(entry(TripMenuEntry.unpublish), findsNothing);
      expect(
        find.descendant(
          of: entry(TripMenuEntry.hide),
          matching: find.text('Cacher le trajet'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.hide),
          matching: find.text(
            'Le trajet n’apparaîtra plus dans les recherches. '
            'Vos colis en cours ne changent pas.',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.hide));
      await tester.pumpAndSettle();
      expect(find.text('Cacher ce trajet ?'), findsOneWidget);
      verifyNever(() => annBloc.add(any()));
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Cacher le trajet'),
        ),
      );
      await tester.pumpAndSettle();
      final added = verify(() => annBloc.add(captureAny())).captured;
      expect(added.single, isA<AnnouncementHideRequested>());
      expect((added.single as AnnouncementHideRequested).id, 'trip-1');
    });

    testWidgets('Cacher : renoncer ne fait rien', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(status: 'FULL'),
        bids: [ownerBid('b1', 'ACCEPTED')],
      );
      await tester.tap(entry(TripMenuEntry.hide));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      verifyNever(() => annBloc.add(any()));
    });

    testWidgets('Afficher : confirmation, ShowRequested', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(hidden: true),
        bids: [ownerBid('b1', 'ACCEPTED')],
      );
      expect(entry(TripMenuEntry.hide), findsNothing);
      expect(
        find.descendant(
          of: entry(TripMenuEntry.show),
          matching: find.text('Le trajet réapparaîtra dans les recherches.'),
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.show));
      await tester.pumpAndSettle();
      expect(find.text('Afficher ce trajet ?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Afficher le trajet'),
        ),
      );
      await tester.pumpAndSettle();
      final added = verify(() => annBloc.add(captureAny())).captured;
      expect(added.single, isA<AnnouncementShowRequested>());
      expect((added.single as AnnouncementShowRequested).id, 'trip-1');
    });

    testWidgets('Afficher : renoncer ne fait rien', (tester) async {
      await openMenu(tester, trip: ownerTrip(hidden: true));
      await tester.tap(entry(TripMenuEntry.show));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      verifyNever(() => annBloc.add(any()));
    });

    testWidgets('Cacher et Afficher en anglais', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(),
        bids: [ownerBid('b1', 'ACCEPTED')],
        locale: const Locale('en'),
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.hide),
          matching: find.text('Hide trip'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.hide),
          matching: find.text(
            'The trip will no longer appear in searches. '
            'Your current parcels are not affected.',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.hide));
      await tester.pumpAndSettle();
      expect(find.text('Hide this trip?'), findsOneWidget);
    });

    testWidgets('Afficher en anglais', (tester) async {
      await openMenu(
        tester,
        trip: ownerTrip(hidden: true),
        locale: const Locale('en'),
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.show),
          matching: find.text('Show trip'),
        ),
        findsOneWidget,
      );
      await tester.tap(entry(TripMenuEntry.show));
      await tester.pumpAndSettle();
      expect(find.text('Show this trip?'), findsOneWidget);
      expect(
        find.text('The trip will appear in searches again.'),
        findsWidgets,
      );
    });

    for (final locale in const [Locale('fr'), Locale('en')]) {
      for (final hidden in [false, true]) {
        testWidgets('Cacher / Afficher à 360 dp × 1,3 (${locale.languageCode}, '
            'hidden=$hidden)', (tester) async {
          await openMenu(
            tester,
            trip: ownerTrip(hidden: hidden),
            bids: [ownerBid('b1', 'ACCEPTED')],
            locale: locale,
            textScale: 1.3,
            size: const Size(360, 640),
          );
          expect(tester.takeException(), isNull);
          final e = entry(hidden ? TripMenuEntry.show : TripMenuEntry.hide);
          expect(e, findsOneWidget);
          // Le libellé tient sur une ligne : hauteur du texte du libellé.
          final label = find.descendant(
            of: e,
            matching: find.text(
              hidden
                  ? (locale.languageCode == 'fr'
                        ? 'Afficher le trajet'
                        : 'Show trip')
                  : (locale.languageCode == 'fr'
                        ? 'Cacher le trajet'
                        : 'Hide trip'),
            ),
          );
          expect(label, findsOneWidget);
          final lineHeight = tester.getSize(label).height;
          expect(lineHeight, lessThan(32));
        });
      }
    }

    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets('Mettre en brouillon : menu et confirmation à 360 dp × 1,3 '
          '(${locale.languageCode})', (tester) async {
        await openMenu(
          tester,
          trip: ownerTrip(),
          locale: locale,
          textScale: 1.3,
          size: const Size(360, 640),
        );
        final fr = locale.languageCode == 'fr';
        final label = fr ? 'Mettre en brouillon' : 'Move to drafts';
        final tile = find.descendant(
          of: entry(TripMenuEntry.unpublish),
          matching: find.text(label),
        );
        expect(tile, findsOneWidget);
        expect(tester.getSize(tile).height, lessThan(32));
        await tester.tap(entry(TripMenuEntry.unpublish));
        await tester.pumpAndSettle();
        final button = find.descendant(
          of: find.byType(Dialog),
          matching: find.text(label),
        );
        expect(button, findsOneWidget);
        expect(tester.getSize(button).height, lessThan(32));
        expect(tester.takeException(), isNull);
      });
    }

    for (final (status, message) in const [
      (
        'ACTIVE',
        'Cette action est irréversible. Le trajet ne sera plus visible pour '
            'les expéditeurs.',
      ),
      (
        'CANCELLED',
        'Cette action est irréversible. Le trajet annulé et toutes les '
            'demandes associées seront définitivement retirés de la '
            'plateforme.',
      ),
    ]) {
      testWidgets('Supprimer ($status) : confirmé, DeleteRequested', (
        tester,
      ) async {
        await openMenu(tester, trip: ownerTrip(status: status));
        await tester.tap(entry(TripMenuEntry.delete));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Supprimer'),
          ),
        );
        await tester.pumpAndSettle();
        final added = verify(() => annBloc.add(captureAny())).captured;
        final event = added.single as AnnouncementDeleteRequested;
        expect(event.id, 'trip-1');
        // Trajet isolé : aucune étape suivante à annuler.
        expect(event.followingLegIds, isEmpty);
      });
    }

    testWidgets('Supprimer : renoncer ne fait rien', (tester) async {
      await openMenu(tester, trip: ownerTrip(status: 'DRAFT'));
      await tester.tap(entry(TripMenuEntry.delete));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      verifyNever(() => annBloc.add(any()));
    });

    testWidgets('Annuler le voyage, demandes seules : feuille nommée', (
      tester,
    ) async {
      await openMenu(
        tester,
        trip: ownerTrip(),
        bids: [ownerBid('b1', 'PENDING'), ownerBid('b2', 'PAYMENT_ESCROWED')],
      );
      await tester.tap(entry(TripMenuEntry.cancelTrip));
      await tester.pumpAndSettle();
      final sheet = find.byType(CancellationBottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.byKey(const Key('cancellation-handed-over-notice')),
        findsNothing,
      );
      expect(sheetRouteName(tester, sheet), '/sheet/trip-owner/cancel');
    });

    for (final status in const [
      'ACCEPTED',
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
    ]) {
      testWidgets('Annuler le voyage verrouillé par un colis $status (FR)', (
        tester,
      ) async {
        await openMenu(
          tester,
          trip: ownerTrip(),
          bids: [ownerBid('b1', status), ownerBid('b2', 'PENDING')],
        );
        expect(
          find.descendant(
            of: entry(TripMenuEntry.cancelTrip),
            matching: find.text("Annulez d'abord les colis"),
          ),
          findsOneWidget,
        );
        expect(find.text('Cette action est irréversible'), findsNothing);
        await tester.tap(entry(TripMenuEntry.cancelTrip));
        await tester.pumpAndSettle();
        expect(entry(TripMenuEntry.cancelTrip), findsOneWidget);
        expect(find.byType(CancellationBottomSheet), findsNothing);
      });
    }

    testWidgets('Annuler le voyage verrouillé, EN et sémantique', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openMenu(
        tester,
        trip: ownerTrip(),
        bids: [ownerBid('b1', 'ACCEPTED')],
        locale: const Locale('en'),
      );
      expect(
        find.descendant(
          of: entry(TripMenuEntry.cancelTrip),
          matching: find.text('Cancel the parcels first'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(entry(TripMenuEntry.cancelTrip)),
        matchesSemantics(
          label: 'Cancel the trip\nCancel the parcels first',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'colis pas chargés : les compteurs verrouillent l\'annulation',
      (tester) async {
        await openMenu(
          tester,
          trip: ownerTrip(confirmedParcelCount: 1),
          bids: null,
        );
        await tester.tap(entry(TripMenuEntry.cancelTrip));
        await tester.pumpAndSettle();
        expect(find.byType(CancellationBottomSheet), findsNothing);
      },
    );

    testWidgets('Instructions de retrait : sheet « Arrivée », source menu', (
      tester,
    ) async {
      await openMenu(
        tester,
        trip: ownerTrip(status: 'IN_PROGRESS', arrivalInstructions: 'Rue 10'),
        bids: [ownerBid('b1', 'ARRIVED')],
      );
      verifyNever(() => backend.capture(any(), any()));
      await tester.tap(entry(TripMenuEntry.arrivalInstructions));
      await tester.pumpAndSettle();
      expect(find.text('Rue 10'), findsOneWidget);
      expect(
        sheetRouteName(tester, find.text('Rue 10')),
        '/sheet/trip-owner/arrival',
      );
      verify(
        () => backend.capture(AnalyticsEvents.bidDetailTileOpened, {
          'tile': 'arrival',
          'role': 'trip_owner',
          'source': 'menu',
        }),
      ).called(1);
    });

    testWidgets('Rendre récurrent : calendrier, trip_series_opened', (
      tester,
    ) async {
      await openMenu(tester, trip: ownerTrip(status: 'COMPLETED'));
      await tester.tap(entry(TripMenuEntry.makeRecurring));
      await tester.pumpAndSettle();
      expect(find.text('Quand refaites-vous ce trajet ?'), findsOneWidget);
      expect(cubits, hasLength(1));
      expect(cubits.single.announcement.id, 'trip-1');
      verify(
        () => backend.capture(AnalyticsEvents.tripSeriesOpened, any()),
      ).called(1);

      // Fermé sans rien créer : le cubit du parcours est fermé.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(cubits.single.isClosed, isTrue);
    });

    testWidgets('Enregistrer en modèle : feuille seule, enregistrement', (
      tester,
    ) async {
      when(() => templates.create(any())).thenAnswer(
        (_) async => const TripTemplate(
          id: 'tpl',
          label: 'Paris → Dakar',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          transportMode: 'PLANE',
          capacityUnit: 'KG',
          availableKg: 20,
          pricePerKg: 7,
          acceptedCategories: [],
        ),
      );
      await openMenu(tester, trip: ownerTrip());
      await tester.tap(entry(TripMenuEntry.saveTemplate));
      await tester.pumpAndSettle();
      expect(find.text('En faire un modèle de trajet ?'), findsOneWidget);
      // Pas de série : ni pastille de trajets publiés, ni « Non merci ».
      expect(find.byKey(const Key('trip-series-badge')), findsNothing);
      expect(find.byKey(const Key('trip-template-skip')), findsNothing);
      verifyNever(
        () => backend.capture(AnalyticsEvents.tripSeriesOpened, any()),
      );

      await tester.tap(find.byKey(const Key('trip-template-save')));
      await tester.pumpAndSettle();
      final payload =
          verify(() => templates.create(captureAny())).captured.single
              as Map<String, dynamic>;
      expect(payload['label'], 'Paris → Dakar');
      expect(find.text('Modèle enregistré'), findsOneWidget);
      verify(
        () => backend.capture(AnalyticsEvents.tripSeriesTemplateSaved, any()),
      ).called(1);
      expect(cubits.single.isClosed, isTrue);
      await tester.pump(const Duration(seconds: 5));
    });

    group('Supprimer une étape d\'un voyage (FLUTTER-4D)', () {
      final legs = TripLegsInfo.fromJson(const {
        'tripGroupId': 'g',
        'legCount': 3,
        'legs': [
          {'id': 'trip-1', 'legIndex': 1, 'departureDate': '2026-11-12'},
          {'id': 'leg-2', 'legIndex': 2, 'departureDate': '2026-11-14'},
          {'id': 'leg-3', 'legIndex': 3, 'departureDate': '2026-11-20'},
        ],
      });

      TripGroupCubit groupCubit() {
        final cubit = _MockTripGroupCubit();
        whenListen(
          cubit,
          const Stream<TripGroupState>.empty(),
          initialState: TripGroupState(
            status: TripGroupStatus.loaded,
            info: legs,
          ),
        );
        return cubit;
      }

      Future<void> deleteAndConfirm(WidgetTester tester) async {
        await openMenu(
          tester,
          trip: ownerTrip(tripGroupId: 'g'),
          group: groupCubit(),
        );
        await tester.tap(entry(TripMenuEntry.delete));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Supprimer'),
          ),
        );
        await tester.pumpAndSettle();
        // Puis la question des étapes suivantes, après la confirmation.
        expect(
          find.text('Annuler aussi les étapes suivantes ?'),
          findsOneWidget,
        );
        verifyNever(() => annBloc.add(any()));
      }

      testWidgets('« Annuler les suivantes » : leurs identifiants', (
        tester,
      ) async {
        await deleteAndConfirm(tester);
        await tester.tap(find.text('Annuler les suivantes'));
        await tester.pumpAndSettle();
        final event =
            verify(() => annBloc.add(captureAny())).captured.single
                as AnnouncementDeleteRequested;
        expect(event.id, 'trip-1');
        expect(event.followingLegIds, ['leg-2', 'leg-3']);
      });

      testWidgets('« Les garder » : aucune étape en plus', (tester) async {
        await deleteAndConfirm(tester);
        await tester.tap(find.text('Les garder'));
        await tester.pumpAndSettle();
        final event =
            verify(() => annBloc.add(captureAny())).captured.single
                as AnnouncementDeleteRequested;
        expect(event.followingLegIds, isEmpty);
      });

      testWidgets('question fermée sans choisir : rien n\'est supprimé', (
        tester,
      ) async {
        await deleteAndConfirm(tester);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        verifyNever(() => annBloc.add(any()));
      });
    });

    group('trajet récurrent : la réponse n\'est jamais perdue', () {
      final created = TripSeriesResult(
        seriesId: 's1',
        created: [ownerTrip(), ownerTrip()],
        failed: const [],
      );

      void stubSeries(Future<TripSeriesResult> Function() answer) => when(
        () => announcements.createSeries(
          any(),
          dates: any(named: 'dates'),
          saveAsDraft: any(named: 'saveAsDraft'),
        ),
      ).thenAnswer((_) => answer());

      Future<void> pickDateAndPublish(WidgetTester tester) async {
        await openMenu(tester, trip: ownerTrip());
        await tester.tap(entry(TripMenuEntry.makeRecurring));
        await tester.pumpAndSettle();
        expect(
          sheetRouteName(
            tester,
            find.text(
              'Quand refaites-vous ce '
              'trajet ?',
            ),
          ),
          '/sheet/trip-series/calendar',
        );
        await tester.tap(find.byKey(const Key('trip-series-day-2026-11-20')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('trip-series-publish')));
        await tester.pump();
      }

      testWidgets('calendrier fermé pendant l\'envoi : trip_series_created, '
          'confirmation sur l\'écran, cubit fermé ensuite', (tester) async {
        final reply = Completer<TripSeriesResult>();
        stubSeries(() => reply.future);
        await pickDateAndPublish(tester);

        // Le voyageur ferme la feuille d'un geste, réponse encore en vol.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.text('Quand refaites-vous ce trajet ?'), findsNothing);
        expect(cubits.single.isClosed, isFalse);

        reply.complete(created);
        await tester.pumpAndSettle();
        verify(
          () => backend.capture(AnalyticsEvents.tripSeriesCreated, {
            'count': 2,
            'failed': 0,
            'draft': false,
          }),
        ).called(1);
        expect(find.text('2 trajets publiés'), findsOneWidget);
        expect(cubits.single.isClosed, isTrue);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('calendrier fermé pendant l\'envoi refusé : le motif', (
        tester,
      ) async {
        final reply = Completer<TripSeriesResult>();
        stubSeries(() => reply.future);
        await pickDateAndPublish(tester);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        reply.completeError(Exception('offline'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            "Impossible d'ajouter ces dates pour le moment. Réessayez.",
          ),
          findsOneWidget,
        );
        expect(cubits.single.isClosed, isTrue);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('« Non merci » au modèle : les trajets créés restent dits', (
        tester,
      ) async {
        stubSeries(() async => created);
        await pickDateAndPublish(tester);
        await tester.pumpAndSettle();
        expect(find.text('En faire un modèle de trajet ?'), findsOneWidget);
        expect(
          sheetRouteName(tester, find.text('En faire un modèle de trajet ?')),
          '/sheet/trip-series/template',
        );

        await tester.tap(find.byKey(const Key('trip-template-skip')));
        await tester.pumpAndSettle();
        expect(find.text('En faire un modèle de trajet ?'), findsNothing);
        expect(find.text('2 trajets publiés'), findsOneWidget);
        expect(cubits.single.isClosed, isTrue);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('offre du modèle fermée d\'un geste : idem', (tester) async {
        stubSeries(() async => created);
        await pickDateAndPublish(tester);
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.text('2 trajets publiés'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('modèle enregistré après la série : une seule confirmation', (
        tester,
      ) async {
        stubSeries(() async => created);
        when(() => templates.create(any())).thenAnswer((_) async => _tpl);
        await pickDateAndPublish(tester);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('trip-template-save')));
        await tester.pumpAndSettle();
        expect(find.text('Modèle enregistré'), findsOneWidget);
        expect(find.text('2 trajets publiés'), findsNothing);
        await tester.pump(const Duration(seconds: 5));
      });
    });

    testWidgets('Enregistrer en modèle : feuille fermée pendant l\'envoi, '
        'confirmation sur l\'écran', (tester) async {
      final reply = Completer<TripTemplate>();
      when(() => templates.create(any())).thenAnswer((_) => reply.future);
      await openMenu(tester, trip: ownerTrip());
      await tester.tap(entry(TripMenuEntry.saveTemplate));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-template-save')));
      await tester.pump();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(cubits.single.isClosed, isFalse);

      reply.complete(_tpl);
      await tester.pumpAndSettle();
      expect(find.text('Modèle enregistré'), findsOneWidget);
      verify(
        () => backend.capture(AnalyticsEvents.tripSeriesTemplateSaved, any()),
      ).called(1);
      expect(cubits.single.isClosed, isTrue);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('entrée verrouillée : raison à contraste normal, lue d\'un '
        'trait, annoncée désactivée', (tester) async {
      final handle = tester.ensureSemantics();
      await openMenu(
        tester,
        trip: ownerTrip(status: 'IN_PROGRESS'),
        bids: [ownerBid('b1', 'IN_TRANSIT')],
      );
      const reason =
          'Un colis est déjà en route, arrivé ou livré : le trajet ne peut '
          'plus être reporté.';
      // Ni la raison ni aucun de ses parents n'est estompé.
      expect(
        find.ancestor(of: find.text(reason), matching: find.byType(Opacity)),
        findsNothing,
      );
      // Le libellé, lui, l'est.
      final labelOpacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Reporter'),
          matching: find.byType(Opacity),
        ),
      );
      expect(labelOpacity.opacity, 0.4);
      expect(
        tester.getSemantics(entry(TripMenuEntry.reschedule)),
        matchesSemantics(
          label: 'Reporter\n$reason',
          isButton: true,
          hasEnabledState: true,
          // isEnabled faux par défaut : annoncée désactivée.
        ),
      );
      await openMenu(tester, trip: ownerTrip());
      expect(
        tester.getSemantics(entry(TripMenuEntry.saveTemplate)),
        matchesSemantics(
          label: 'Enregistrer en modèle\nPour le republier en quelques gestes',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('le menu lui-même n’émet aucun événement', (tester) async {
      await openMenu(tester, trip: ownerTrip());
      verifyNever(() => backend.capture(any(), any()));
    });

    for (final locale in const [Locale('fr'), Locale('en')]) {
      testWidgets(
        'toutes les entrées à 360 dp × 1,3 (${locale.languageCode})',
        (tester) async {
          await openMenu(
            tester,
            trip: ownerTrip(arrivalInstructions: 'Rue 10'),
            bids: [ownerBid('b1', 'ARRIVED'), ownerBid('b2', 'PENDING')],
            locale: locale,
            textScale: 1.3,
            size: const Size(360, 640),
          );
          expect(tester.takeException(), isNull);
          expect(entry(TripMenuEntry.cancelTrip), findsOneWidget);
          await tester.drag(
            find.byType(SingleChildScrollView).last,
            const Offset(0, -600),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('bouton ⋮', () {
    setUpAll(() async {
      await initializeDateFormatting('fr');
    });

    setUp(() async {
      await getIt.reset();
      getIt.registerSingleton<AnalyticsService>(
        makeEnabledAnalytics(MockAnalyticsBackend()),
      );
    });

    tearDown(() async => getIt.reset());

    Future<void> pumpBar(
      WidgetTester tester,
      AnnouncementModel trip, {
      bool isOwner = true,
      Locale locale = const Locale('fr'),
    }) => pumpTripOwnerScreen(
      tester,
      locale: locale,
      appBar: DonyAppBar(
        title: 'Trajet',
        actions: [
          TripOwnerOptionsButton(trip: trip, bids: const [], isOwner: isOwner),
        ],
      ),
    );

    const button = Key('trip-owner-menu-button');

    testWidgets('avant le scarabée, cible ≥ 44 px, nom accessible', (
      tester,
    ) async {
      await pumpBar(tester, ownerTrip());
      final menu = find.byKey(button);
      expect(menu, findsOneWidget);
      final feedback = find.byType(DonyFeedbackButton);
      expect(feedback, findsOneWidget);
      expect(
        tester.getCenter(menu).dx,
        lessThan(tester.getCenter(feedback).dx),
      );
      final size = tester.getSize(menu);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(find.byTooltip('Options du trajet'), findsOneWidget);
    });

    testWidgets('EN : nom accessible', (tester) async {
      await pumpBar(tester, ownerTrip(), locale: const Locale('en'));
      expect(find.byTooltip('Trip options'), findsOneWidget);
    });

    testWidgets('ouvre le menu', (tester) async {
      await pumpBar(tester, ownerTrip());
      await tester.tap(find.byKey(button));
      await tester.pumpAndSettle();
      expect(find.text('Options'), findsOneWidget);
      expect(find.byKey(const Key('trip-menu-edit')), findsOneWidget);
    });

    testWidgets('absent sans entrée ou pour un visiteur', (tester) async {
      await pumpBar(tester, ownerTrip(status: 'REMOVED_BY_ADMIN'));
      expect(find.byKey(button), findsNothing);
      await pumpBar(tester, ownerTrip(), isOwner: false);
      expect(find.byKey(button), findsNothing);
    });
  });
}

const _tpl = TripTemplate(
  id: 'tpl',
  label: 'Paris → Dakar',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  transportMode: 'PLANE',
  capacityUnit: 'KG',
  availableKg: 20,
  pricePerKg: 7,
  acceptedCategories: [],
);
