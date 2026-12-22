import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/recipient_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'create_bid_wizard_test_helpers.dart';

// ── Mocks ──────────────────────────────────────────────────────────────────────

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

class _MockBidPhotosCubit extends MockCubit<List<BidPhotoUpload>>
    implements BidPhotosCubit {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

// ── GetIt captures ─────────────────────────────────────────────────────────────
//
// CreateBidBottomSheet.show() calls getIt<BidBloc>(), getIt<PaymentBloc>(),
// getIt<WalletBloc>() and getIt<BidPhotosCubit>(). We register factories that
// return the _current_ mock (set in setUp) so each test controls its own bloc.

late _MockBidBloc _currentBidBloc;
late _MockPaymentBloc _currentPaymentBloc;
late _MockWalletBloc _currentWalletBloc;
late _MockBidPhotosCubit _currentPhotosCubit;
late _MockRecipientBloc _currentRecipientBloc;

// ── Fixtures ───────────────────────────────────────────────────────────────────

AnnouncementModel _announcement({bool cashEnabled = false}) {
  final methods = cashEnabled
      ? const {BidPaymentMethod.stripe, BidPaymentMethod.cash}
      : const {BidPaymentMethod.stripe};
  return AnnouncementModel(
    id: 'ann-1',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 10,
    totalKg: 10,
    pricePerKg: 8,
    status: 'ACTIVE',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    acceptedPaymentMethods: methods,
  );
}

// Trajet cash-only (publié sans Stripe Connect — Task 5) : acceptedPaymentMethods
// ne contient que `cash`. La chip Stripe doit disparaître et le mode par
// défaut doit basculer sur cash (D5).
AnnouncementModel _cashOnlyAnnouncement() {
  return AnnouncementModel(
    id: 'ann-cash-only',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 10,
    totalKg: 10,
    pricePerKg: 8,
    status: 'ACTIVE',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    acceptedPaymentMethods: const {BidPaymentMethod.cash},
  );
}

AnnouncementModel _kgFreeAnnouncement() {
  // KG_FREE: availableKg=1 but capacityUnit=KG_FREE → must NOT block
  return AnnouncementModel(
    id: 'ann-kgfree',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 1,
    totalKg: 1,
    pricePerKg: 8,
    status: 'ACTIVE',
    capacityUnit: 'KG_FREE',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

AnnouncementModel _mixedGridOnlyAnnouncement() {
  return AnnouncementModel(
    id: 'ann-grid-only',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 10,
    totalKg: 10,
    pricePerKg: 0, // pas de tarif kg
    status: 'ACTIVE',
    pricingMode: 'MIXED',
    priceGridItems: const [
      AnnouncementGridItemModel(
        id: 'item-1',
        label: 'Valise cabine',
        unitPriceNet: 20.0,
        unitPriceDisplay: 22.4,
      ),
    ],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

AnnouncementModel _mixedAnnouncement() {
  return AnnouncementModel(
    id: 'ann-mixed',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 10,
    totalKg: 10,
    pricePerKg: 8,
    status: 'ACTIVE',
    pricingMode: 'MIXED',
    priceGridItems: const [
      AnnouncementGridItemModel(
        id: 'item-1',
        label: 'Téléphone',
        unitPriceNet: 10,
        unitPriceDisplay: 11.20,
      ),
    ],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

// ── Harness ────────────────────────────────────────────────────────────────────

// 800×5000 px: all sheet content visible without scrolling.
const _kSize = Size(800, 5000);

Widget _buildHarness(AnnouncementModel announcement) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, state) => Scaffold(
          body: Builder(
            builder: (inner) => TextButton(
              onPressed: () =>
                  CreateBidBottomSheet.show(inner, announcement: announcement),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
      // CreateBidBottomSheet.show() delegates to context.push('/bids/new')
      // (post-06a9a2bc refactor, PR #126 : CreateBidScreen est un écran
      // GoRouter plein écran, plus une modal) — reflète la vraie route de
      // lib/app/router.dart.
      GoRoute(
        path: '/bids/new',
        builder: (_, state) => CreateBidScreen(
          announcement: (state.extra! as CreateBidArgs).announcement,
          negotiation: (state.extra! as CreateBidArgs).negotiation,
        ),
      ),
      GoRoute(
        path: '/bids/:id',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('Bid détail'))),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    theme: AppTheme.light(),
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
  );
}

/// Opens the bottom sheet. Uses pumpAndSettle to drain all flutter_animate
/// timers (non-periodic, so pumpAndSettle eventually settles).
Future<void> _openSheet(
  WidgetTester tester,
  AnnouncementModel announcement,
) async {
  tester.view.physicalSize = _kSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_buildHarness(announcement));
  await tester.tap(find.text('Ouvrir'));
  // pumpAndSettle drains all flutter_animate initial timers (0-duration start
  // timers + delay timers). Works because all animations are non-periodic.
  await tester.pumpAndSettle();
}

/// Écrans 1 à 3 remplis (poids, premier contenu, destinataire, valeur,
/// douane) : le récapitulatif et son choix de paiement. Les paramètres sont
/// ceux de [goToStep].
Future<void> _goToPaymentPicker(
  WidgetTester tester, {
  num? weightKg = 5,
  Future<void> Function(WidgetTester)? fillWeight,
  Future<void> Function(WidgetTester)? fillParcel,
}) => goToStep(
  tester,
  CreateBidStep.summary,
  weightKg: weightKg,
  fillWeight: fillWeight,
  fillParcel: fillParcel,
  recipientName: 'Amadou Diallo',
  recipientPhone: '+221 77 000 00 00',
);

// ── Tests ──────────────────────────────────────────────────────────────────────

/// Bouton final en espèces ou mobile money : rien n'est payé dans l'app.
const _sendCta = 'Envoyer ma demande';

/// Bouton final par carte : « Payer » suivi du total affiché au récapitulatif.
String _payLabel(WidgetTester tester) {
  final total = tester
      .widget<Text>(find.byKey(const Key('summary-total-amount')))
      .data!;
  return 'Payer $total';
}

DonyButton _payButton(WidgetTester tester) =>
    tester.widget<DonyButton>(find.byKey(const Key('summary-pay-button')));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(BidInitial());
    registerFallbackValue(const PaymentInitial());
    registerFallbackValue(
      BidCreateRequested(
        parcelValue: 120,
        customsRiskAcknowledged: false,
        announcementId: '',
        weightKg: 0,
        description: '',
        contentCategory: '',
        recipientName: '',
        recipientPhone: '',
      ),
    );
    registerFallbackValue(
      BidCheckoutRequested(
        parcelValue: 120,
        customsRiskAcknowledged: false,
        announcementId: '',
        weightKg: 0,
        description: '',
        contentCategory: '',
        recipientName: '',
        recipientPhone: '',
      ),
    );

    // Register GetIt factories that always return the current test-level mock.
    // The factory captures _current* by reference (Dart closure semantics), so
    // each test's setUp can swap the mock before the sheet is opened.
    if (!getIt.isRegistered<BidBloc>()) {
      getIt.registerFactory<BidBloc>(() => _currentBidBloc);
    }
    if (!getIt.isRegistered<PaymentBloc>()) {
      getIt.registerFactory<PaymentBloc>(() => _currentPaymentBloc);
    }
    if (!getIt.isRegistered<WalletBloc>()) {
      getIt.registerFactory<WalletBloc>(() => _currentWalletBloc);
    }
    if (!getIt.isRegistered<BidPhotosCubit>()) {
      getIt.registerFactory<BidPhotosCubit>(() => _currentPhotosCubit);
    }
    if (!getIt.isRegistered<RecipientBloc>()) {
      getIt.registerFactory<RecipientBloc>(() => _currentRecipientBloc);
    }
    if (!getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.registerFactory<IContentCategoryRepository>(
        _FakeContentCategoryRepository.new,
      );
    }
    registerFallbackValue(_FakeRecipientEvent());
  });

  setUp(() {
    _currentBidBloc = _MockBidBloc();
    when(() => _currentBidBloc.state).thenReturn(BidInitial());
    when(() => _currentBidBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => _currentBidBloc.close()).thenAnswer((_) async {});

    _currentPaymentBloc = _MockPaymentBloc();
    when(() => _currentPaymentBloc.state).thenReturn(const PaymentInitial());
    when(
      () => _currentPaymentBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentPaymentBloc.close()).thenAnswer((_) async {});

    _currentWalletBloc = _MockWalletBloc();
    when(() => _currentWalletBloc.state).thenReturn(WalletInitial());
    when(
      () => _currentWalletBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentWalletBloc.close()).thenAnswer((_) async {});

    _currentPhotosCubit = _MockBidPhotosCubit();
    when(() => _currentPhotosCubit.state).thenReturn(const <BidPhotoUpload>[]);
    when(
      () => _currentPhotosCubit.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentPhotosCubit.close()).thenAnswer((_) async {});
    stubReadyPhoto(_currentPhotosCubit);

    _currentRecipientBloc = _MockRecipientBloc();
    when(() => _currentRecipientBloc.state).thenReturn(const RecipientState());
    when(
      () => _currentRecipientBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentRecipientBloc.close()).thenAnswer((_) async {});
    when(() => _currentRecipientBloc.add(any())).thenReturn(null);
  });

  // ── 1. Visibilité du choix de paiement (récapitulatif) ──────────────────────

  group('Politique de remboursement', () {
    testWidgets('aucun champ « valeur déclarée », la vérification à la remise '
        '(remboursement) est annoncée au récapitulatif', (tester) async {
      await _openSheet(tester, _announcement());
      expect(find.text('VALEUR DÉCLARÉE (€)'), findsNothing);

      await _goToPaymentPicker(tester);
      expect(find.text('VALEUR DÉCLARÉE (€)'), findsNothing);
      expect(find.byKey(const Key('summary-notice-handover')), findsOneWidget);
    });
  });

  group('Visibilité du choix de paiement', () {
    testWidgets('annonce Stripe-only → pas de choix à l\'écran 1, carte seule '
        'au récapitulatif', (tester) async {
      await _openSheet(tester, _announcement());

      expect(find.text('Comment voulez-vous payer ?'), findsNothing);
      expect(find.byKey(const Key('summary-pay-cash')), findsNothing);

      await _goToPaymentPicker(tester);
      expect(find.byKey(const Key('summary-pay-stripe')), findsOneWidget);
      expect(find.byKey(const Key('summary-pay-cash')), findsNothing);
    });

    testWidgets('annonce CASH+STRIPE → récapitulatif avec 2 cartes', (
      tester,
    ) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      expect(find.text('Comment voulez-vous payer ?'), findsOneWidget);
      expect(find.byKey(const Key('summary-pay-stripe')), findsOneWidget);
      expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
    });

    testWidgets('Stripe sélectionné par défaut → bouton « Payer {total} »', (
      tester,
    ) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      expect(find.text(_payLabel(tester)), findsOneWidget);
      expect(find.text(_sendCta), findsNothing);
    });
  });

  // ── 2. Changement de mode ──────────────────────────────────────────────────

  group('Changement de mode de paiement', () {
    testWidgets('taper CASH → bouton « Envoyer ma demande »', (tester) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      await wizardChoosePayment(tester, 'cash');

      expect(find.text(_sendCta), findsOneWidget);
      expect(find.textContaining('Payer '), findsNothing);
      expect(find.text('Total en espèces'), findsOneWidget);
    });

    testWidgets('taper STRIPE après CASH → le bouton revient à « Payer »', (
      tester,
    ) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      await wizardChoosePayment(tester, 'cash');
      await wizardChoosePayment(tester, 'stripe');

      expect(find.text(_payLabel(tester)), findsOneWidget);
      expect(find.text(_sendCta), findsNothing);
    });
  });

  // ── 2b. Trajet cash-only + avertissement séquestre (D5) ───────────────────

  group('Trajet cash-only — Stripe indisponible', () {
    testWidgets(
      'carte Stripe absente, cash sélectionné par défaut, note séquestre '
      'visible',
      (tester) async {
        await _openSheet(tester, _cashOnlyAnnouncement());
        await _goToPaymentPicker(tester);

        expect(find.byKey(const Key('summary-pay-stripe')), findsNothing);
        expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
        expect(find.byKey(const Key('summary-pay-check')), findsOneWidget);

        // Cash est le mode par défaut (Stripe indisponible) : le bouton
        // n'annonce aucun paiement dans l'app.
        expect(find.text(_sendCta), findsOneWidget);
        expect(find.textContaining('Payer '), findsNothing);

        // Note D5 : absence de séquestre en paiement cash.
        expect(
          find.textContaining(
            'Paiement en espèces : pas de séquestre, vous payez le voyageur '
            'directement, sans garantie de remboursement par Yadony.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'soumission cash-only → BidCreateRequested paymentMethod=cash',
      (tester) async {
        await _openSheet(tester, _cashOnlyAnnouncement());
        await _goToPaymentPicker(tester);

        await wizardPay(tester);

        verify(
          () => _currentBidBloc.add(
            any(
              that: predicate<BidEvent>(
                (e) =>
                    e is BidCreateRequested &&
                    e.paymentMethod == BidPaymentMethod.cash,
              ),
            ),
          ),
        ).called(1);
        verifyNever(
          () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
        );
      },
    );
  });

  group('Trajet mixte (Stripe + cash) — note séquestre selon sélection', () {
    testWidgets('Stripe sélectionné par défaut → pas de note séquestre', (
      tester,
    ) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      expect(find.textContaining('pas de séquestre'), findsNothing);
      expect(find.byType(CashEscrowWarning), findsNothing);
    });

    testWidgets('tap sur CASH → note séquestre apparaît', (tester) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      await wizardChoosePayment(tester, 'cash');

      expect(find.textContaining('pas de séquestre'), findsOneWidget);
      expect(find.byType(CashEscrowWarning), findsOneWidget);
    });

    testWidgets('retour à STRIPE après CASH → note séquestre disparaît', (
      tester,
    ) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _goToPaymentPicker(tester);

      await wizardChoosePayment(tester, 'cash');
      expect(find.textContaining('pas de séquestre'), findsOneWidget);

      await wizardChoosePayment(tester, 'stripe');
      expect(find.textContaining('pas de séquestre'), findsNothing);
    });
  });

  // ── 3. Soumission ──────────────────────────────────────────────────────────

  group('Soumission du formulaire', () {
    testWidgets(
      'mode CASH + parcours complet → BidCreateRequested paymentMethod=cash',
      (tester) async {
        await _openSheet(tester, _announcement(cashEnabled: true));
        await _goToPaymentPicker(tester);

        await wizardChoosePayment(tester, 'cash');
        await wizardPay(tester);

        verify(
          () => _currentBidBloc.add(
            any(
              that: predicate<BidEvent>(
                (e) =>
                    e is BidCreateRequested &&
                    e.paymentMethod == BidPaymentMethod.cash,
              ),
            ),
          ),
        ).called(1);
        verifyNever(
          () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
        );
      },
    );

    testWidgets(
      'mode STRIPE (défaut) + parcours complet → BidCheckoutRequested dispatché',
      (tester) async {
        await _openSheet(tester, _announcement(cashEnabled: true));
        await _goToPaymentPicker(tester);

        await wizardPay(tester);

        verify(
          () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
        ).called(1);
        verifyNever(
          () => _currentBidBloc.add(any(that: isA<BidCreateRequested>())),
        );
      },
    );
  });

  // ── 4. Navigation sur BidCreated ──────────────────────────────────────────

  group('Navigation après BidCreated', () {
    testWidgets('BidCreated → écran fermé, DonySuccessScreen affiché, '
        'CTA « Voir mon envoi » navigue vers /bids/{id}', (tester) async {
      final stateController = StreamController<BidState>.broadcast();
      addTearDown(stateController.close);

      when(
        () => _currentBidBloc.stream,
      ).thenAnswer((_) => stateController.stream);

      await _openSheet(tester, _announcement(cashEnabled: true));

      // L'écran est ouvert.
      expect(find.byType(CreateBidScreen), findsOneWidget);

      // Simulate successful bid creation.
      stateController.add(BidCreated(BidModel.skeleton('bid-xyz')));
      await tester.pump();
      await tester.pumpAndSettle();

      // Depuis PR #141 (écrans de succès unifiés) : l'écran de création est
      // fermé et DonySuccessScreen « Offre envoyée ! » s'affiche — la
      // navigation vers le détail du bid n'a lieu qu'après le CTA.
      expect(find.byType(CreateBidScreen), findsNothing);
      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.text('Offre envoyée !'), findsOneWidget);
      expect(find.text('Bid détail'), findsNothing);

      // CTA → navigation vers /bids/{id} (règle métier conservée).
      await tester.tap(find.text('Voir mon envoi'));
      await tester.pumpAndSettle();
      expect(find.text('Bid détail'), findsOneWidget);
    });
  });

  // ── 5. Mode MIXED — poids ou articles ─────────────────────────────────────

  group('Mode MIXED — poids ou articles', () {
    testWidgets('annonce MIXED → le poids, puis « Articles à prix '
        'fixe »', (tester) async {
      await _openSheet(tester, _mixedAnnouncement());

      expect(find.byKey(const Key('weight-field')), findsOneWidget);
      expect(find.text('Articles à prix fixe'), findsOneWidget);
      expect(find.byKey(const Key('grid-item-add-item-1')), findsOneWidget);
    });

    testWidgets('annonce KG → le poids seul, pas de liste d\'articles', (
      tester,
    ) async {
      await _openSheet(tester, _announcement());

      expect(find.byKey(const Key('weight-field')), findsOneWidget);
      expect(find.text('Articles à prix fixe'), findsNothing);
      expect(find.byKey(const Key('grid-item-add-item-1')), findsNothing);
    });

    testWidgets('annonce MIXED + poids > 0 (5 kg) → soumission possible', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await _goToPaymentPicker(tester);
      await wizardPay(tester);

      verify(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      ).called(1);
    });

    testWidgets(
      'annonce MIXED + poids > 0 sans articles → soumission via le poids seul',
      (tester) async {
        await _openSheet(tester, _mixedAnnouncement());
        await _goToPaymentPicker(tester);
        await wizardPay(tester);

        final event =
            verify(
                  () => _currentBidBloc.add(
                    captureAny(that: isA<BidCheckoutRequested>()),
                  ),
                ).captured.single
                as BidCheckoutRequested;
        expect(event.weightKg, 5);
        expect(event.gridItems, anyOf(isNull, isEmpty));
      },
    );

    testWidgets('annonce KG + poids = 0 → « Suivant » refusé ; 1 kg (le '
        'minimum) → soumission possible', (tester) async {
      await _openSheet(tester, _announcement());

      await wizardNext(tester);
      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsOneWidget,
      );
      expect(find.byType(WeightStep), findsOneWidget);

      await _goToPaymentPicker(tester, weightKg: 1);
      await wizardPay(tester);

      final event =
          verify(
                () => _currentBidBloc.add(
                  captureAny(that: isA<BidCheckoutRequested>()),
                ),
              ).captured.single
              as BidCheckoutRequested;
      expect(event.weightKg, 1);
    });
  });

  // ── 5b. Champs obligatoires ───────────────────────────────────────────────

  group('Champs obligatoires (« Suivant » refusé)', () {
    testWidgets('aucun contenu coché → message à l\'écran 2', (tester) async {
      await _openSheet(tester, _announcement());
      await goToStep(tester, CreateBidStep.parcel);

      await wizardNext(tester);

      expect(find.text('Touchez au moins un contenu'), findsOneWidget);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('nom destinataire vide → « Indiquez le prénom et le nom »', (
      tester,
    ) async {
      await _openSheet(tester, _announcement());
      await goToStep(tester, CreateBidStep.recipient);
      // Laisser nom et téléphone vides.
      await fillRecipientStep(tester, name: null, phone: null);

      await wizardNext(tester);

      expect(find.text('Indiquez le prénom et le nom'), findsOneWidget);
      expect(find.byType(RecipientStep), findsOneWidget);
    });

    testWidgets(
      'téléphone destinataire vide → « Indiquez le numéro de téléphone »',
      (tester) async {
        await _openSheet(tester, _announcement());
        await goToStep(tester, CreateBidStep.recipient);
        // Laisser le téléphone vide.
        await fillRecipientStep(tester, name: 'Amadou', phone: null);

        await wizardNext(tester);

        expect(find.text('Indiquez le numéro de téléphone'), findsOneWidget);
        expect(find.text('Indiquez le prénom et le nom'), findsNothing);
        expect(find.byType(RecipientStep), findsOneWidget);
      },
    );
  });

  // ── 5c. BLoC state listeners ──────────────────────────────────────────────

  group('BLoC state listeners', () {
    testWidgets(
      'BidCheckoutReady → dispatche BidCheckoutPaymentRequested au PaymentBloc',
      (tester) async {
        registerFallbackValue(
          const BidCheckoutPaymentRequested(
            clientSecret: '',
            publishableKey: '',
            bidId: '',
            amountEur: 0,
          ),
        );
        when(() => _currentPaymentBloc.add(any())).thenReturn(null);

        final ctrl = StreamController<BidState>.broadcast();
        addTearDown(ctrl.close);
        when(() => _currentBidBloc.stream).thenAnswer((_) => ctrl.stream);

        await _openSheet(tester, _announcement());

        ctrl.add(
          BidCheckoutReady(
            BidCheckoutResponseModel(
              bidId: 'bid-1',
              clientSecret: 'cs_test',
              publishableKey: 'pk_test',
              expiresAt: DateTime.utc(2026, 12, 31),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        verify(
          () => _currentPaymentBloc.add(
            any(that: isA<BidCheckoutPaymentRequested>()),
          ),
        ).called(1);
      },
    );

    testWidgets('BidError → affiche un snackbar via ErrorPresenter', (
      tester,
    ) async {
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      when(() => _currentBidBloc.stream).thenAnswer((_) => ctrl.stream);

      await _openSheet(tester, _announcement());

      ctrl.add(BidError(const NetworkException('Erreur réseau')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Un SnackBar ou texte d'erreur doit apparaître.
      expect(find.textContaining('réseau', findRichText: true), findsWidgets);
    });

    testWidgets('BidError après le bouton final → le bouton revient', (
      tester,
    ) async {
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      when(() => _currentBidBloc.stream).thenAnswer((_) => ctrl.stream);

      await _openSheet(tester, _announcement());
      await _goToPaymentPicker(tester);
      await wizardPay(tester);
      expect(_payButton(tester).isLoading, isTrue);

      ctrl.add(BidError(const NetworkException('Erreur réseau')));
      await tester.pumpAndSettle();

      expect(_payButton(tester).isLoading, isFalse);
      expect(_payButton(tester).onPressed, isNotNull);
    });
  });

  // ── 6. Capacité initiale — branches availableKg ───────────────────────────

  group('Capacité initiale', () {
    AnnouncementModel withCapacity(double kg, {double? total}) =>
        AnnouncementModel(
          id: 'ann-cap',
          travelerId: 'trav-1',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 8, 15),
          availableKg: kg,
          totalKg: total ?? kg,
          pricePerKg: 8,
          status: 'ACTIVE',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );

    testWidgets('availableKg = 0 (KG mode) → message « Plus de kilos libres », '
        '− / + gardés, « Suivant » refusé tant que le poids est à 0', (
      tester,
    ) async {
      await _openSheet(tester, withCapacity(0, total: 10));

      expect(find.textContaining('Plus de kilos libres'), findsOneWidget);
      expect(find.textContaining('Il reste'), findsNothing);
      expect(find.byKey(const Key('weight-increment')), findsOneWidget);
      await wizardNext(tester);
      expect(find.byType(WeightStep), findsOneWidget);
    });

    testWidgets('trajet mixte à 0 kg → un article suffit pour avancer (R21)', (
      tester,
    ) async {
      final full = AnnouncementModel(
        id: 'ann-mixed-full',
        travelerId: 'trav-1',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 8, 15),
        availableKg: 0,
        totalKg: 10,
        pricePerKg: 8,
        status: 'ACTIVE',
        pricingMode: 'MIXED',
        priceGridItems: const [
          AnnouncementGridItemModel(
            id: 'item-1',
            label: 'Téléphone',
            unitPriceNet: 10,
            unitPriceDisplay: 11.20,
          ),
        ],
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      await _openSheet(tester, full);
      expect(find.textContaining('Plus de kilos libres'), findsOneWidget);

      await wizardTap(tester, find.byKey(const Key('grid-item-add-item-1')));
      await wizardNext(tester);

      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('availableKg = 1 (KG mode) → poids choisi de 0 à 1 kg', (
      tester,
    ) async {
      await _openSheet(tester, withCapacity(1));

      expect(find.byKey(const Key('weight-chip-1')), findsOneWidget);
      expect(find.byKey(const Key('weight-chip-3')), findsNothing);
      await wizardTap(tester, find.byKey(const Key('weight-chip-1')));
      await wizardNext(tester);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('availableKg = 3 (< 5, KG mode) → écran ouvert sans erreur', (
      tester,
    ) async {
      await _openSheet(tester, withCapacity(3));
      expect(find.byType(WeightStep), findsOneWidget);
      expect(find.byKey(const Key('weight-chip-3')), findsOneWidget);
      expect(find.byKey(const Key('weight-chip-5')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  // ── 7. Sélection d'articles grille ───────────────────────────────────────

  group('Sélection d\'articles grille', () {
    testWidgets('ajouter un article → ligne « Articles » au détail du prix', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await _goToPaymentPicker(
        tester,
        fillWeight: (tester) =>
            wizardTap(tester, find.byKey(const Key('grid-item-add-item-1'))),
      );

      await wizardTap(tester, find.byKey(const Key('summary-detail-link')));
      // Le breakdown de prix affiche la ligne « Articles » (grille > 0).
      expect(find.text('Articles'), findsOneWidget);
    });
  });

  // ── 7b. KG_FREE — capacité non bloquée ───────────────────────────────────

  group('KG_FREE — pas de blocage capacité', () {
    testWidgets('annonce KG_FREE (availableKg=1) → toutes les puces, pas de '
        'plafond', (tester) async {
      await _openSheet(tester, _kgFreeAnnouncement());

      expect(find.byKey(const Key('weight-chip-32')), findsOneWidget);
      await wizardTap(tester, find.byKey(const Key('weight-chip-23')));
      await wizardNext(tester);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('annonce KG_FREE → saisie libre (stepper) au lieu du slider', (
      tester,
    ) async {
      await _openSheet(tester, _kgFreeAnnouncement());

      // Kilo libre : capacité non bornée → stepper/saisie, pas de slider.
      expect(find.byType(Slider), findsNothing);
      expect(find.byKey(const Key('weight-increment')), findsOneWidget);
      expect(find.byKey(const Key('weight-decrement')), findsOneWidget);
      expect(find.byKey(const Key('weight-field')), findsOneWidget);
    });

    testWidgets('annonce KG_FREE → écran ouvert normalement (titre visible)', (
      tester,
    ) async {
      await _openSheet(tester, _kgFreeAnnouncement());

      expect(
        find.text('Combien de kilos voulez-vous envoyer ?'),
        findsOneWidget,
      );
    });
  });

  // ── 8. hasGridPricing / hasKgPricing flags ────────────────────────────────

  group('hasGridPricing / hasKgPricing flags', () {
    Future<void> addGridItem(WidgetTester tester) =>
        wizardTap(tester, find.byKey(const Key('grid-item-add-item-1')));

    testWidgets('liste d\'articles visible si hasGridPricing', (tester) async {
      await _openSheet(tester, _mixedGridOnlyAnnouncement());
      expect(find.byKey(const Key('grid-item-add-item-1')), findsOneWidget);
    });

    testWidgets('poids absent si !hasKgPricing', (tester) async {
      await _openSheet(tester, _mixedGridOnlyAnnouncement());
      expect(find.byType(Slider), findsNothing);
      expect(find.byKey(const Key('weight-field')), findsNothing);
    });

    testWidgets('sans article choisi → « Suivant » refusé', (tester) async {
      await _openSheet(tester, _mixedGridOnlyAnnouncement());

      await wizardNext(tester);

      expect(find.text('Choisissez au moins un article'), findsOneWidget);
      expect(find.byType(WeightStep), findsOneWidget);
    });

    testWidgets('grille pure : l\'article choisi part avec le contenu coché', (
      tester,
    ) async {
      await _openSheet(tester, _mixedGridOnlyAnnouncement());
      await addGridItem(tester);
      await _goToPaymentPicker(tester, weightKg: null);
      await wizardPay(tester);

      final event =
          verify(
                () => _currentBidBloc.add(
                  captureAny(that: isA<BidCheckoutRequested>()),
                ),
              ).captured.single
              as BidCheckoutRequested;
      expect(event.contentCategory, contains('Valise cabine'));
      expect(event.contentCategory, contains(event.description));
      expect(event.description, isNotEmpty);
      expect(event.gridItems, hasLength(1));
    });

    testWidgets('articles de grille seuls : un contenu reste exigé', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await addGridItem(tester);
      await goToStep(tester, CreateBidStep.parcel, weightKg: null);

      await wizardNext(tester);

      expect(find.text('Touchez au moins un contenu'), findsOneWidget);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('total frais inclus au-dessus de « Suivant », dès le premier '
        'choix', (tester) async {
      await _openSheet(tester, _mixedAnnouncement());
      expect(find.byKey(const Key('selection-total')), findsNothing);

      await addGridItem(tester);
      expect(find.text('1 article, frais inclus'), findsOneWidget);

      await enterWeight(tester, 5);
      expect(find.text('5 kg + 1 article, frais inclus'), findsOneWidget);
      expect(find.byKey(const Key('selection-total')), findsOneWidget);
    });

    testWidgets('trajet au kilo seul : pas de total dans la barre du bas', (
      tester,
    ) async {
      await _openSheet(tester, _announcement());
      await enterWeight(tester, 5);

      expect(find.byKey(const Key('selection-total')), findsNothing);
      expect(find.byKey(const Key('weight-price-card')), findsOneWidget);
    });

    testWidgets('« Autre » du catalogue : une seule puce', (tester) async {
      await _openSheet(tester, _mixedAnnouncement());
      await goToStep(tester, CreateBidStep.parcel);

      expect(find.text('Autre'), findsOneWidget);
    });

    // FLUTTER-ET : en mixte, des articles de grille cochés avec un poids
    // comptent comme contenu.
    group('poids + articles de grille (FLUTTER-ET)', () {
      testWidgets('contenu coché et article → les deux partent en contenu', (
        tester,
      ) async {
        await _openSheet(tester, _mixedAnnouncement());
        await addGridItem(tester);
        await _goToPaymentPicker(tester);
        await wizardPay(tester);

        final event =
            verify(
                  () => _currentBidBloc.add(
                    captureAny(that: isA<BidCheckoutRequested>()),
                  ),
                ).captured.single
                as BidCheckoutRequested;
        expect(event.description, isNotEmpty);
        expect(event.contentCategory, contains(event.description));
        expect(event.contentCategory, contains('Téléphone'));
        expect(event.weightKg, 5);
      });

      testWidgets('poids seul, ni catégorie ni article → écran 2 refusé', (
        tester,
      ) async {
        await _openSheet(tester, _mixedAnnouncement());
        await goToStep(tester, CreateBidStep.parcel);

        await wizardNext(tester);

        expect(find.text('Touchez au moins un contenu'), findsOneWidget);
        expect(find.byType(ParcelStep), findsOneWidget);
      });

      testWidgets('poids + catégorie → écran 2 complet', (tester) async {
        await _openSheet(tester, _mixedAnnouncement());
        await goToStep(tester, CreateBidStep.recipient);

        expect(find.text('Touchez au moins un contenu'), findsNothing);
      });

      testWidgets('trajet au kilo seul : pas de message de contenu à '
          'l\'écran 1', (tester) async {
        await _openSheet(tester, _announcement());
        await enterWeight(tester, 5);
        await wizardNext(tester);

        expect(find.text('Touchez au moins un contenu'), findsNothing);
        expect(find.byType(ParcelStep), findsOneWidget);
      });
    });
  });

  group('Article de grille à confirmer et photo obligatoire (lot 3)', () {
    /// Poids 5 kg, puis à l'écran 2 la catégorie électronique.
    Future<void> declarePhoneByKg(WidgetTester tester) async {
      await goToStep(tester, CreateBidStep.parcel);
      await pickContent(tester, label: 'Téléphone & électronique');
    }

    Finder banner() => find.textContaining(
      'Ce voyageur facture « Téléphone » à l\'article',
      findRichText: true,
    );

    testWidgets('électronique au kilo : bandeau et « Suivant » refusé', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await declarePhoneByKg(tester);

      expect(banner(), findsOneWidget);
      await wizardNext(tester);
      expect(
        find.text('Indiquez si votre colis contient « Téléphone ».'),
        findsOneWidget,
      );
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('« Ajouter » coche l\'article et débloque l\'écran', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await declarePhoneByKg(tester);

      await wizardTap(tester, find.text('Ajouter « Téléphone »'));

      expect(banner(), findsNothing);
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
    });

    testWidgets('« Mon colis n\'en contient pas » écarte le bandeau', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await declarePhoneByKg(tester);

      await wizardTap(tester, find.text('Mon colis n\'en contient pas'));

      expect(banner(), findsNothing);
      await wizardNext(tester);
      expect(find.byType(RecipientStep), findsOneWidget);
    });

    testWidgets('« Autre » : « Un iPhone 13 » sans catégorie électronique', (
      tester,
    ) async {
      await _openSheet(tester, _mixedAnnouncement());
      await goToStep(tester, CreateBidStep.parcel);
      expect(banner(), findsNothing);

      await wizardTap(
        tester,
        find.byKey(const Key('parcel-content-chip-other')),
      );
      await tester.enterText(
        find.byKey(const Key('parcel-other-field')),
        'Un iPhone 13',
      );
      await tester.pumpAndSettle();

      expect(banner(), findsOneWidget);
      await wizardNext(tester);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('sans photo prête : message et « Suivant » refusé', (
      tester,
    ) async {
      when(
        () => _currentPhotosCubit.state,
      ).thenReturn(const <BidPhotoUpload>[]);
      when(() => _currentPhotosCubit.readyKeys).thenReturn(const <String>[]);
      await _openSheet(tester, _announcement());
      await goToStep(tester, CreateBidStep.parcel);
      await pickContent(tester);

      await wizardNext(tester);

      expect(find.text('Ajoutez une photo du colis'), findsOneWidget);
      expect(find.byType(ParcelStep), findsOneWidget);
    });

    testWidgets('mention de la vérification à la remise', (tester) async {
      await _openSheet(tester, _announcement());
      await _goToPaymentPicker(tester);

      expect(
        find.textContaining(
          'À la remise, le voyageur vérifie le colis. S\'il ne correspond pas '
          'à votre déclaration, il peut le refuser : vous êtes alors remboursé.',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });
  });
}
