import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/complete_details_bloc.dart';
import 'package:dony/features/package_request/data/models/linked_trip_summary.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/presentation/package_request_labels.dart';
import 'package:dony/features/package_request/presentation/screens/sender/complete_details_screen.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_gap_notice.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/l10n_test_helpers.dart';

/// Task 10 — wiring test for `RecipientSection` inside `CompleteDetailsScreen`.
///
/// The deep behaviour of `RecipientSection` (3-state picker, toggle
/// visibility, manual-entry save payload) is already covered by Task 9's
/// `recipient_section_test.dart`. Here we only assert the WIRING: the section
/// renders on the loaded form, `fallbackCity` comes from
/// `state.request?.arrivalCity`, and `RecipientSectionController
/// .maybeSaveManualEntry()` fires on a successful submission (dispatching
/// `RecipientCreated` on the section's own bloc) before the screen pops.
class _MockCompleteDetailsBloc
    extends MockBloc<CompleteDetailsEvent, CompleteDetailsState>
    implements CompleteDetailsBloc {}

// CompleteDetailsEvent is sealed and can't be Fake-implemented outside its
// library — use one of its concrete subclasses as the mocktail fallback.
const _fallbackCompleteDetailsEvent = CompleteDetailsStarted('fallback');

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

PackageRequest _fakeRequest({
  Set<PaymentMethod> acceptedPaymentMethods = const {PaymentMethod.stripe},
}) => PackageRequest(
  id: 'pr-1',
  senderId: 'sender-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  desiredDate: DateTime(2026, 8, 15),
  dateToleranceDays: 3,
  weightKg: 5,
  parcelSize: ParcelSize.medium,
  transportMode: TransportMode.plane,
  categories: const ['Vêtements'],
  status: PackageRequestStatus.negotiating,
  createdAt: DateTime(2026),
  acceptedPaymentMethods: acceptedPaymentMethods,
);

Widget _buildApp() {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: '/complete/:id',
        builder: (ctx, state) => CompleteDetailsScreen(
          requestId: state.pathParameters['id']!,
          // Mirrors the real router (lib/app/router.dart): the thread rides
          // as `extra`, exactly like `/package-requests/:id/complete-details`.
          thread: state.extra as NegotiationThread?,
        ),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
}

/// Fake thread carrying the server-computed SET (Task 6). `paymentMethod` is
/// left null so `_resolveDefaultMethod` doesn't short-circuit on a stale
/// trip-linking choice and instead falls through to the SET-derived default.
/// Pass `availablePaymentMethods: null` to simulate a legacy thread (created
/// before trip-linking computed the SET).
NegotiationThread _fakeThread({
  Set<PaymentMethod>? availablePaymentMethods,
  bool cashCommissionAvailable = true,
  LinkedTripSummary? linkedTrip,
}) => NegotiationThread(
  id: 'thread-1',
  packageRequestId: 'pr-1',
  travelerId: 'traveler-1',
  travelerTravelDate: DateTime(2026, 8, 15),
  travelerAvailableKg: 20,
  status: NegotiationThreadStatus.awaitingPayment,
  currentPriceEur: 25,
  roundsCount: 1,
  lastActivityAt: DateTime(2026),
  createdAt: DateTime(2026),
  messages: const [],
  availablePaymentMethods: availablePaymentMethods,
  cashCommissionAvailable: cashCommissionAvailable,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  linkedTrip: linkedTrip,
);

void main() {
  setUpAll(() {
    initializeDateFormatting('fr');
    registerFallbackValue(_fallbackCompleteDetailsEvent);
    registerFallbackValue(_FakeRecipientEvent());
  });

  late _MockCompleteDetailsBloc completeDetailsBloc;
  late _MockRecipientBloc recipientBloc;

  setUp(() {
    completeDetailsBloc = _MockCompleteDetailsBloc();
    recipientBloc = _MockRecipientBloc();
    when(
      () => recipientBloc.state,
    ).thenReturn(const RecipientState(loaded: true));

    if (getIt.isRegistered<CompleteDetailsBloc>()) {
      getIt.unregister<CompleteDetailsBloc>();
    }
    getIt.registerFactory<CompleteDetailsBloc>(() => completeDetailsBloc);

    if (getIt.isRegistered<RecipientBloc>()) {
      getIt.unregister<RecipientBloc>();
    }
    getIt.registerFactory<RecipientBloc>(() => recipientBloc);
  });

  tearDown(() {
    if (getIt.isRegistered<CompleteDetailsBloc>()) {
      getIt.unregister<CompleteDetailsBloc>();
    }
    if (getIt.isRegistered<RecipientBloc>()) {
      getIt.unregister<RecipientBloc>();
    }
  });

  Future<void> pumpLoaded(
    WidgetTester tester, {
    NegotiationThread? thread,
  }) async {
    final loadedState = CompleteDetailsState(
      loaded: true,
      request: _fakeRequest(),
    );
    when(() => completeDetailsBloc.state).thenReturn(loadedState);
    whenListen(
      completeDetailsBloc,
      const Stream<CompleteDetailsState>.empty(),
      initialState: loadedState,
    );

    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Navigate to the screen under test (initial route is a plain home stub
    // so a successful pop() has somewhere to land).
    final context = tester.element(find.text('HOME'));
    unawaited(GoRouter.of(context).push('/complete/pr-1', extra: thread));
    await tester.pumpAndSettle();
  }

  LinkedTripSummary tripTo(String arrival) => LinkedTripSummary(
    announcementId: 'ann-1',
    departureCity: 'Paris',
    arrivalCity: arrival,
    availableKg: 20,
  );

  testWidgets('trajet proche : le récap et la ville du destinataire suivent le '
      'trajet, avec l\'avertissement', (tester) async {
    await pumpLoaded(tester, thread: _fakeThread(linkedTrip: tripTo('Thiès')));

    expect(find.text('Paris → Thiès'), findsOneWidget);
    expect(find.text('Paris → Dakar'), findsNothing);
    expect(
      find.text(
        'Ce trajet arrive à Thiès, pas à Dakar. '
        'Votre colis sera livré à Thiès.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<RecipientSection>(find.byType(RecipientSection))
          .fallbackCity,
      'Thiès',
    );
  });

  testWidgets('trajet aux deux villes identiques : récap inchangé, sans '
      'avertissement', (tester) async {
    await pumpLoaded(tester, thread: _fakeThread(linkedTrip: tripTo('Dakar')));

    expect(find.text('Paris → Dakar'), findsOneWidget);
    expect(find.byType(TripGapNotice), findsNothing);
  });

  testWidgets('renders the recipient picker button on the loaded form', (
    tester,
  ) async {
    await pumpLoaded(tester);

    expect(find.text('Destinataire'), findsOneWidget);
    expect(find.text('Choisir un destinataire'), findsOneWidget);
    // The 3 raw fields are still there, unchanged, as RecipientSection's
    // children.
    expect(find.byType(TextFormField), findsNWidgets(3));
  });

  testWidgets(
    'successful submission saves the manual recipient (fallbackCity wired) '
    'then pops',
    (tester) async {
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(),
      );
      final successState = loadedState.copyWith(
        status: CompleteDetailsStatus.success,
      );
      final stateController = StreamController<CompleteDetailsState>();
      addTearDown(stateController.close);

      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      whenListen(
        completeDetailsBloc,
        stateController.stream,
        initialState: loadedState,
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final homeContext = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(homeContext).push('/complete/pr-1'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Fatou Ndiaye'); // recipient name
      await tester.enterText(fields.at(1), '+221771112233'); // recipient phone
      // City left empty on purpose: maybeSave must fall back to
      // state.request!.arrivalCity ('Dakar').
      await tester.pump();

      // Toggle "Enregistrer ce destinataire" appears once the phone is a
      // valid, unknown E.164 number.
      expect(find.byType(SwitchListTile), findsOneWidget);

      await tester.tap(find.text('Continuer vers le paiement'));
      await tester.pump();

      final submittedEvents = verify(
        () => completeDetailsBloc.add(captureAny()),
      ).captured.whereType<CompleteDetailsSubmitted>();
      expect(submittedEvents, hasLength(1));
      expect(submittedEvents.single.recipientName, 'Fatou Ndiaye');
      expect(submittedEvents.single.recipientPhone, '+221771112233');

      // Simulate the backend confirming success — this is when the listener
      // must call RecipientSectionController.maybeSaveManualEntry() BEFORE
      // popping.
      stateController.add(successState);
      await tester.pump();
      await tester.pump();

      final createdEvents = verify(
        () => recipientBloc.add(captureAny()),
      ).captured.whereType<RecipientCreated>();
      expect(createdEvents, hasLength(1));
      expect(createdEvents.single.fullName, 'Fatou Ndiaye');
      expect(createdEvents.single.phoneE164, '+221771112233');
      // fallbackCity came from state.request!.arrivalCity, not a hardcoded
      // value.
      expect(createdEvents.single.city, 'Dakar');

      // The screen popped back to the caller.
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
    },
  );

  testWidgets('does not save a recipient when the submission errors', (
    tester,
  ) async {
    final loadedState = CompleteDetailsState(
      loaded: true,
      request: _fakeRequest(),
    );
    final errorState = loadedState.copyWith(
      status: CompleteDetailsStatus.error,
      errorMessage: 'Erreur réseau',
    );
    final stateController = StreamController<CompleteDetailsState>();
    addTearDown(stateController.close);

    when(() => completeDetailsBloc.state).thenReturn(loadedState);
    whenListen(
      completeDetailsBloc,
      stateController.stream,
      initialState: loadedState,
    );

    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final homeContext = tester.element(find.text('HOME'));
    unawaited(GoRouter.of(homeContext).push('/complete/pr-1'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Fatou Ndiaye');
    await tester.enterText(fields.at(1), '+221771112233');
    await tester.pump();

    await tester.tap(find.text('Continuer vers le paiement'));
    await tester.pump();

    stateController.add(errorState);
    await tester.pump();
    await tester.pump();

    verifyNever(() => recipientBloc.add(any(that: isA<RecipientCreated>())));
    // Still on the form — no pop on error.
    expect(find.text('Continuer vers le paiement'), findsOneWidget);
  });

  testWidgets(
    'anglais : erreur réseau affiche le texte du catalogue, jamais le '
    'message brut',
    (tester) async {
      useEnglish();
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(),
      );
      final errorState = loadedState.copyWith(
        status: CompleteDetailsStatus.error,
        errorMessage: const NetworkException('raw technical detail'),
      );
      final stateController = StreamController<CompleteDetailsState>();
      addTearDown(stateController.close);

      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      whenListen(
        completeDetailsBloc,
        stateController.stream,
        initialState: loadedState,
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final homeContext = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(homeContext).push('/complete/pr-1'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Fatou Ndiaye');
      await tester.enterText(fields.at(1), '+221771112233');
      await tester.pump();

      await tester.tap(find.text('Continue to payment'));
      await tester.pump();

      stateController.add(errorState);
      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Check your connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('raw technical detail'), findsNothing);
    },
  );

  testWidgets(
    'FLUTTER-F9 — 409 request/not-yet-accepted (offre retirée) : message '
    'clair et retour au fil',
    (tester) async {
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(),
      );
      final errorState = loadedState.copyWith(
        status: CompleteDetailsStatus.error,
        errorMessage: const ConflictException(
          'request/not-yet-accepted',
          code: 'request/not-yet-accepted',
        ),
      );
      final stateController = StreamController<CompleteDetailsState>();
      addTearDown(stateController.close);

      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      whenListen(
        completeDetailsBloc,
        stateController.stream,
        initialState: loadedState,
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final homeContext = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(homeContext).push('/complete/pr-1'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Fatou Ndiaye');
      await tester.enterText(fields.at(1), '+221771112233');
      await tester.pump();
      await tester.tap(find.text('Continuer vers le paiement'));
      await tester.pump();

      stateController.add(errorState);
      await tester.pumpAndSettle();

      expect(find.text('Continuer vers le paiement'), findsNothing);
      expect(find.text('HOME'), findsOneWidget);
      expect(
        find.textContaining('Le voyageur a retiré son offre'),
        findsOneWidget,
      );
    },
  );

  group('payment method picker constrained to the SET (Task 8)', () {
    Future<void> pumpLoadedWithThread(
      WidgetTester tester, {
      required NegotiationThread thread,
      Set<PaymentMethod> acceptedPaymentMethods = const {
        PaymentMethod.stripe,
        PaymentMethod.cash,
      },
    }) async {
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(acceptedPaymentMethods: acceptedPaymentMethods),
      );
      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      whenListen(
        completeDetailsBloc,
        const Stream<CompleteDetailsState>.empty(),
        initialState: loadedState,
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final context = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(context).push('/complete/pr-1', extra: thread));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'SET={cash} narrows the picker even though the request also accepts '
      'card (STRIPE absent, CASH present)',
      (tester) async {
        await pumpLoadedWithThread(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {PaymentMethod.cash},
          ),
        );

        // Request accepted both STRIPE and CASH, but the server-computed SET
        // for this thread only carries CASH — the picker must follow the SET.
        expect(
          find.text(
            PaymentMethod.cash.label(lookupAppLocalizations(AppL10n.fr)),
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            PaymentMethod.stripe.label(lookupAppLocalizations(AppL10n.fr)),
          ),
          findsNothing,
        );
        expect(find.byKey(const Key('complete-pay-cash')), findsOneWidget);
        expect(find.byKey(const Key('complete-pay-stripe')), findsNothing);
      },
    );

    testWidgets(
      'a SET with a single method renders as a non-interactive (collapsed) '
      'choice, already checked',
      (tester) async {
        await pumpLoadedWithThread(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {PaymentMethod.cash},
          ),
        );

        final chip = find.byKey(const Key('complete-pay-cash'));
        expect(chip, findsOneWidget);
        final gesture = tester.widget<GestureDetector>(
          find.descendant(of: chip, matching: find.byType(GestureDetector)),
        );
        // Single option = preselected and not tappable (no choice to make).
        expect(gesture.onTap, isNull);
      },
    );

    testWidgets('legacy thread (availablePaymentMethods null) falls back to '
        'request.acceptedPaymentMethods', (tester) async {
      await pumpLoadedWithThread(
        tester,
        thread: _fakeThread(), // availablePaymentMethods left null
        acceptedPaymentMethods: const {PaymentMethod.cash},
      );

      // No server-computed SET on this thread — the picker falls back to
      // the request's acceptedPaymentMethods (single method here, so it
      // renders as the collapsed, preselected choice).
      expect(
        find.text(PaymentMethod.cash.label(lookupAppLocalizations(AppL10n.fr))),
        findsOneWidget,
      );
      expect(
        find.text(
          PaymentMethod.stripe.label(lookupAppLocalizations(AppL10n.fr)),
        ),
        findsNothing,
      );
    });
  });

  group('voyageur sans fonds pour la commission cash', () {
    Future<void> pumpLoadedWithThread(
      WidgetTester tester, {
      required NegotiationThread thread,
      required Set<PaymentMethod> acceptedPaymentMethods,
    }) async {
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(acceptedPaymentMethods: acceptedPaymentMethods),
      );
      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      whenListen(
        completeDetailsBloc,
        const Stream<CompleteDetailsState>.empty(),
        initialState: loadedState,
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final context = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(context).push('/complete/pr-1', extra: thread));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'cashCommissionAvailable=false ne bloque plus le formulaire : le picker '
      'garde toutes les méthodes du SET, espèces comprises',
      (tester) async {
        // Le solde du voyageur n'est pas une capacité : l'expéditeur choisit
        // librement, et c'est le voyageur qui règle (ou recharge) la
        // commission à l'étape AWAITING_COMMISSION. Aucun écran d'attente ici.
        await pumpLoadedWithThread(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {
              PaymentMethod.cash,
              PaymentMethod.mobileMoney,
            },
            cashCommissionAvailable: false,
          ),
          acceptedPaymentMethods: const {
            PaymentMethod.cash,
            PaymentMethod.mobileMoney,
          },
        );

        expect(find.text('En attente du voyageur'), findsNothing);
        expect(find.byKey(const Key('complete-pay-cash')), findsOneWidget);
        expect(
          find.byKey(const Key('complete-pay-mobile_money')),
          findsOneWidget,
        );
        expect(find.byType(TextFormField), findsWidgets);
      },
    );

    testWidgets(
      'SET={cash} seul + cashCommissionAvailable=false : espèces toujours '
      'proposées, pas d\'écran d\'attente',
      (tester) async {
        await pumpLoadedWithThread(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {PaymentMethod.cash},
            cashCommissionAvailable: false,
          ),
          acceptedPaymentMethods: const {PaymentMethod.cash},
        );

        expect(find.text('En attente du voyageur'), findsNothing);
        expect(find.byKey(const Key('complete-pay-cash')), findsOneWidget);
      },
    );

    testWidgets(
      'écran traduit en anglais : titre et moyens de paiement (Card, Cash)',
      (tester) async {
        useEnglish();
        await pumpLoadedWithThread(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {
              PaymentMethod.stripe,
              PaymentMethod.cash,
            },
          ),
          acceptedPaymentMethods: const {
            PaymentMethod.stripe,
            PaymentMethod.cash,
          },
        );

        expect(find.text('Check & complete'), findsOneWidget);
        expect(find.text('Card'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
        expect(find.text('Carte'), findsNothing);
        expect(find.text('Espèces'), findsNothing);
      },
    );
  });

  group('mobile money dans le picker (Tâche 10, lot 2)', () {
    /// Monte l'écran en faisant TRANSITER le bloc d'un état vide vers l'état
    /// chargé : `_resolveDefaultMethod` n'est appelé que par le listener du
    /// `BlocConsumer` (changement de `request`), jamais sur l'état initial.
    /// C'est le seul moyen d'observer la sélection par défaut.
    Future<void> pumpLoadedWithTransition(
      WidgetTester tester, {
      required NegotiationThread thread,
    }) async {
      final loadedState = CompleteDetailsState(
        loaded: true,
        request: _fakeRequest(
          acceptedPaymentMethods: const {
            PaymentMethod.stripe,
            PaymentMethod.mobileMoney,
            PaymentMethod.cash,
          },
        ),
      );
      final stateController = StreamController<CompleteDetailsState>();
      addTearDown(stateController.close);
      when(
        () => completeDetailsBloc.state,
      ).thenReturn(const CompleteDetailsState());
      whenListen(
        completeDetailsBloc,
        stateController.stream,
        initialState: const CompleteDetailsState(),
      );

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      final context = tester.element(find.text('HOME'));
      unawaited(GoRouter.of(context).push('/complete/pr-1', extra: thread));
      // Pas de pumpAndSettle ici : l'état initial affiche un spinner infini.
      await tester.pump();
      await tester.pump();

      when(() => completeDetailsBloc.state).thenReturn(loadedState);
      stateController.add(loadedState);
      await tester.pumpAndSettle();
    }

    /// Ordre d'affichage des puces = ordre des enfants du `Wrap`.
    List<Key?> chipKeysInOrder(WidgetTester tester) {
      final wrap = tester.widget<Wrap>(
        find.ancestor(
          of: find.byKey(const Key('complete-pay-cash')),
          matching: find.byType(Wrap),
        ),
      );
      return wrap.children.map((c) => c.key).toList();
    }

    /// Une puce sélectionnée est peinte en bleu nuit (filtre commun, lot 3b).
    bool isChipSelected(WidgetTester tester, Key key) {
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final deco = container.decoration! as BoxDecoration;
      expect(deco.border, isNull);
      return deco.color == AppTheme.light().colorScheme.inverseSurface;
    }

    testWidgets(
      'SET={mobileMoney, cash} → deux puces, mobile money avant espèces, '
      'mobile money sélectionné par défaut',
      (tester) async {
        await pumpLoadedWithTransition(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {
              PaymentMethod.cash,
              PaymentMethod.mobileMoney,
            },
          ),
        );

        expect(chipKeysInOrder(tester), const [
          Key('complete-pay-mobile_money'),
          Key('complete-pay-cash'),
        ]);
        expect(
          isChipSelected(tester, const Key('complete-pay-mobile_money')),
          isTrue,
        );
        expect(isChipSelected(tester, const Key('complete-pay-cash')), isFalse);
      },
    );

    testWidgets(
      'SET={stripe, mobileMoney, cash} → ordre carte, mobile money, espèces, '
      'carte sélectionnée par défaut',
      (tester) async {
        await pumpLoadedWithTransition(
          tester,
          thread: _fakeThread(
            availablePaymentMethods: const {
              PaymentMethod.cash,
              PaymentMethod.mobileMoney,
              PaymentMethod.stripe,
            },
          ),
        );

        expect(chipKeysInOrder(tester), const [
          Key('complete-pay-stripe'),
          Key('complete-pay-mobile_money'),
          Key('complete-pay-cash'),
        ]);
        expect(
          isChipSelected(tester, const Key('complete-pay-stripe')),
          isTrue,
        );
        expect(
          isChipSelected(tester, const Key('complete-pay-mobile_money')),
          isFalse,
        );
      },
    );
  });
}
