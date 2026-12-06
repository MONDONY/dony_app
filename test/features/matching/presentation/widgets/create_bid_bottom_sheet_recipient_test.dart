import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/models/recipient_invitation.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'create_bid_wizard_test_helpers.dart';

/// Câblage de `RecipientSection` dans `CreateBidScreen`, écran 3 du parcours
/// en quatre écrans (`create_bid_bottom_sheet.dart`).
///
/// Le comportement propre de `RecipientSection` (choix, bascule, contenu
/// enregistré) est couvert par `recipient_section_test.dart`. Ici, seulement
/// le CÂBLAGE : le récapitulatif (écran 4) démonte `RecipientSection` avant
/// `BidCreated`/`BidCheckoutReady`, donc l'enregistrement du destinataire
/// saisi part en quittant l'écran 3 (`_onNext`), tant que la section est
/// encore montée. Les tests couvrent la carte seule et la carte + espèces.

// ── Mocks ────────────────────────────────────────────────────────────────────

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

class _MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

// ── GetIt captures ─────────────────────────────────────────────────────────────
//
// CreateBidBottomSheet.show() calls getIt<BidBloc>(), getIt<PaymentBloc>(),
// getIt<WalletBloc>(), getIt<BidPhotosCubit>() and RecipientSection calls
// getIt<RecipientBloc>(). We register factories that return the _current_
// mock (set in setUp) so each test controls its own bloc.

late _MockBidBloc _currentBidBloc;
late _MockPaymentBloc _currentPaymentBloc;
late _MockWalletBloc _currentWalletBloc;
late _MockBidPhotosCubit _currentPhotosCubit;
late _MockRecipientBloc _currentRecipientBloc;

// ── Fixtures ───────────────────────────────────────────────────────────────────

// Deliberately different from the country the phone prefix (+221) would
// resolve to (SN) — proves fallbackCountry comes from the announcement, not
// from `countryFromPhone`.
AnnouncementModel _announcement({
  bool cashEnabled = false,
  DateTime? handoverDeadline,
}) {
  final methods = cashEnabled
      ? const {BidPaymentMethod.stripe, BidPaymentMethod.cash}
      : const {BidPaymentMethod.stripe};
  return AnnouncementModel(
    id: 'ann-1',
    travelerId: 'trav-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    arrivalCountryCode: 'CI',
    departureDate: DateTime(2026, 8, 15),
    availableKg: 10,
    totalKg: 10,
    pricePerKg: 8,
    status: 'ACTIVE',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    acceptedPaymentMethods: methods,
    handoverDeadline: handoverDeadline,
  );
}

// ── Harness ────────────────────────────────────────────────────────────────────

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
      // CreateBidBottomSheet.show() now delegates to context.push('/bids/new')
      // (post-06a9a2bc refactor: CreateBidScreen is a full GoRouter screen, no
      // longer a modal bottom sheet) — mirrors the real registration in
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

Future<void> _openSheet(
  WidgetTester tester,
  AnnouncementModel announcement,
) async {
  tester.view.physicalSize = _kSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_buildHarness(announcement));
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

/// Écrans 1 et 2 remplis (5 kg, premier contenu) : l'écran 3 s'affiche.
Future<void> _toRecipientStep(WidgetTester tester) =>
    goToStep(tester, CreateBidStep.recipient);

/// Remplit l'écran 3 (nom, numéro, valeur, douane). Le numéro est saisi en
/// dernier : il garde le focus.
Future<void> _fillMandatoryFields(
  WidgetTester tester, {
  String phone = '+221771112233',
}) async {
  await fillRecipientStep(tester, name: 'Amadou Diallo', phone: null);
  await tester.enterText(_phoneField, phone);
  await tester.pump();
}

final _phoneField = find.byKey(const Key('recipient-step-phone-field'));

/// Tout rempli, « Suivant » jusqu'au récapitulatif.
Future<void> _toSummary(
  WidgetTester tester, {
  String phone = '+221771112233',
}) async {
  await _toRecipientStep(tester);
  await _fillMandatoryFields(tester, phone: phone);
  await wizardNext(tester);
  expect(find.text('Tout est bon ?'), findsOneWidget);
}

// ── Tests ────────────────────────────────────────────────────────────────────

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(BidInitial());
    registerFallbackValue(const PaymentInitial());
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
    registerFallbackValue(_FakeRecipientEvent());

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
        () => _FakeContentCategoryRepository(),
      );
    }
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
    when(
      () => _currentRecipientBloc.state,
    ).thenReturn(const RecipientState(loaded: true));
    when(
      () => _currentRecipientBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentRecipientBloc.close()).thenAnswer((_) async {});
    when(() => _currentRecipientBloc.add(any())).thenReturn(null);
  });

  group('Rendu — RecipientSection', () {
    testWidgets('écran 3 : « Choisir dans mes destinataires » et les deux '
        'champs du contact', (tester) async {
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);

      expect(find.text('Choisir dans mes destinataires'), findsOneWidget);
      expect(find.text('Prénom et nom'), findsOneWidget);
      expect(
        find.text('Téléphone, il recevra le code de retrait'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('recipient-step-name-field')),
        findsOneWidget,
      );
      expect(_phoneField, findsOneWidget);
    });
  });

  group('Sauvegarde destinataire — carte seule', () {
    testWidgets('quitter l\'écran 3 complet → RecipientCreated dispatché avec '
        'fallbackCity/fallbackCountry de l\'annonce', (tester) async {
      await _openSheet(tester, _announcement());
      await _toSummary(tester);

      // Enregistré en quittant l'écran 3, avant tout envoi.
      final createdEvents = verify(
        () => _currentRecipientBloc.add(captureAny()),
      ).captured.whereType<RecipientCreated>();
      expect(createdEvents, hasLength(1));
      expect(createdEvents.single.fullName, 'Amadou Diallo');
      expect(createdEvents.single.phoneE164, '+221771112233');
      // fallbackCity/fallbackCountry come from widget.announcement, not a
      // hardcoded value nor countryFromPhone (which would give 'SN' for
      // +221).
      expect(createdEvents.single.city, 'Dakar');
      expect(createdEvents.single.country, 'CI');
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      );

      // L'envoi suit, sans nouvel enregistrement.
      await wizardPay(tester);
      verify(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      ).called(1);
      verifyNever(
        () => _currentRecipientBloc.add(any(that: isA<RecipientCreated>())),
      );
    });
  });

  group('Sauvegarde destinataire — carte + espèces', () {
    testWidgets('annonce avec cash → récapitulatif avec le choix du paiement '
        'ET destinataire déjà enregistré (section démontée)', (tester) async {
      await _openSheet(tester, _announcement(cashEnabled: true));
      await _toSummary(tester);

      // Récapitulatif : le choix du moyen de paiement.
      expect(find.text('Comment voulez-vous payer ?'), findsOneWidget);
      expect(find.byKey(const Key('summary-pay-cash')), findsOneWidget);
      expect(find.byKey(const Key('recipient-step-name-field')), findsNothing);

      final createdEvents = verify(
        () => _currentRecipientBloc.add(captureAny()),
      ).captured.whereType<RecipientCreated>();
      expect(createdEvents, hasLength(1));
      expect(createdEvents.single.city, 'Dakar');
      expect(createdEvents.single.country, 'CI');

      // Rien n'est envoyé tant que le bouton final n'est pas touché.
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      );
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCreateRequested>())),
      );
    });
  });

  group('Destinataire désigné par identifiant', () {
    late _MockInvitationRepo repo;

    setUp(() {
      repo = _MockInvitationRepo();
      when(() => repo.parcelDesignationOffered).thenReturn(true);
      when(() => repo.usernameChannelUnsupported).thenReturn(false);
      when(() => repo.parcelDesignationUnavailable).thenReturn(false);
      when(() => repo.lookupUsername(any())).thenAnswer(
        (_) async => const UsernameLookup(
          username: 'awa.diallo',
          initial: 'A',
          parcelDesignation: true,
        ),
      );
      final analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      if (getIt.isRegistered<RecipientInvitationRepository>()) {
        getIt.unregister<RecipientInvitationRepository>();
      }
      getIt.registerSingleton<RecipientInvitationRepository>(repo);
      if (getIt.isRegistered<DesignateYadonyUserCubit>()) {
        getIt.unregister<DesignateYadonyUserCubit>();
      }
      getIt.registerFactory<DesignateYadonyUserCubit>(
        () => DesignateYadonyUserCubit(repo, analytics),
      );
    });

    tearDown(() {
      getIt.unregister<RecipientInvitationRepository>();
      getIt.unregister<DesignateYadonyUserCubit>();
    });

    /// Case « Le destinataire a un compte Yadony », recherche, « Choisir ».
    Future<void> designate(WidgetTester tester) async {
      await wizardTap(tester, find.byKey(const Key('recipient-yadony-card')));
      await tester.enterText(
        find.byKey(const Key('designate-yadony-user-field')),
        'awa.diallo',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('designate-yadony-user-choose')));
      await tester.pumpAndSettle();
    }

    testWidgets('identifiant choisi : l\'événement porte recipientUsername, '
        'nom et numéro à null', (tester) async {
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);
      await designate(tester);

      expect(find.text('@awa.diallo'), findsOneWidget);
      expect(find.text('En attente de confirmation'), findsOneWidget);
      // Ni nom ni numéro à saisir : les champs du contact ont disparu.
      expect(find.byKey(const Key('recipient-step-name-field')), findsNothing);

      await fillRecipientStep(tester, name: null, phone: null);
      await wizardNext(tester);
      expect(find.text('Indiquez le prénom et le nom'), findsNothing);
      expect(find.text('Tout est bon ?'), findsOneWidget);
      await wizardPay(tester);

      final event =
          verify(
                () => _currentBidBloc.add(
                  captureAny(that: isA<BidCheckoutRequested>()),
                ),
              ).captured.single
              as BidCheckoutRequested;
      expect(event.recipientUsername, 'awa.diallo');
      expect(event.recipientName, isNull);
      expect(event.recipientPhone, isNull);
      verifyNever(
        () => _currentRecipientBloc.add(any(that: isA<RecipientCreated>())),
      );
    });

    testWidgets('back sans désignation de colis : pas de choix', (
      tester,
    ) async {
      when(() => repo.parcelDesignationOffered).thenReturn(false);
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);
      expect(find.byKey(const Key('recipient-yadony-card')), findsNothing);
      expect(
        find.byKey(const Key('recipient-section-yadony-user')),
        findsNothing,
      );
    });
  });

  group('Pas de sauvegarde sur échec de validation', () {
    testWidgets('nom destinataire vide → « Suivant » refusé, aucun dispatch '
        'RecipientCreated', (tester) async {
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);
      // Nom et téléphone laissés vides.
      await fillRecipientStep(tester, name: null, phone: null);

      await wizardNext(tester);

      expect(find.text('Indiquez le prénom et le nom'), findsOneWidget);
      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
      verifyNever(
        () => _currentRecipientBloc.add(any(that: isA<RecipientCreated>())),
      );
    });

    testWidgets('date limite passée formulaire ouvert → le bouton final '
        'affiche un message clair, aucune demande envoyée (PROD-1R)', (
      tester,
    ) async {
      await _openSheet(
        tester,
        _announcement(
          handoverDeadline: DateTime.now().toUtc().subtract(
            const Duration(minutes: 1),
          ),
        ),
      );
      await _toSummary(tester);

      await wizardPay(tester);

      expect(
        find.text(
          'La date limite de remise des colis de ce trajet est passée. '
          'La demande ne peut plus être acceptée, payée ni renégociée.',
        ),
        findsOneWidget,
      );
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      );
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCreateRequested>())),
      );
    });

    testWidgets('BidError après soumission → pas de nouveau dispatch', (
      tester,
    ) async {
      final ctrl = StreamController<BidState>.broadcast();
      addTearDown(ctrl.close);
      when(() => _currentBidBloc.stream).thenAnswer((_) => ctrl.stream);

      await _openSheet(tester, _announcement());
      await _toSummary(tester);
      await wizardPay(tester);

      // Clear the interaction from the valid submission above so we can
      // assert no *additional* dispatch happens on error.
      clearInteractions(_currentRecipientBloc);

      ctrl.add(BidError(const NetworkException('Erreur réseau')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      verifyNever(
        () => _currentRecipientBloc.add(any(that: isA<RecipientCreated>())),
      );
    });
  });

  group('Numéro du destinataire au format international (lot 4)', () {
    String phoneText(WidgetTester tester) =>
        tester.widget<TextField>(_phoneField).controller!.text;

    testWidgets("perte de focus : l'indicatif du pays d'arrivée est ajouté", (
      tester,
    ) async {
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);
      // Côte d'Ivoire : le zéro initial fait partie du numéro.
      await tester.enterText(_phoneField, '07 48 84 08 74');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(phoneText(tester), '+2250748840874');
    });

    testWidgets('envoi sans perte de focus : numéro préfixé envoyé', (
      tester,
    ) async {
      await _openSheet(tester, _announcement());
      await _toSummary(tester, phone: '07 48 84 08 74');
      await wizardPay(tester);

      final checkout = verify(
        () => _currentBidBloc.add(captureAny()),
      ).captured.whereType<BidCheckoutRequested>().single;
      expect(checkout.recipientPhone, '+2250748840874');
      final created = verify(
        () => _currentRecipientBloc.add(captureAny()),
      ).captured.whereType<RecipientCreated>().single;
      expect(created.phoneE164, '+2250748840874');
    });

    testWidgets('00 devient + avant envoi', (tester) async {
      await _openSheet(tester, _announcement());
      await _toSummary(tester, phone: '00221 77 111 22 33');
      await wizardPay(tester);

      final checkout = verify(
        () => _currentBidBloc.add(captureAny()),
      ).captured.whereType<BidCheckoutRequested>().single;
      expect(checkout.recipientPhone, '+221771112233');
    });

    testWidgets('numéro invalide : « Suivant » refusé avec l\'erreur, puis '
        'corrigé, l\'écran avance', (tester) async {
      await _openSheet(tester, _announcement());
      await _toRecipientStep(tester);
      await _fillMandatoryFields(tester, phone: '12');

      await wizardNext(tester);

      expect(
        find.text(
          "Numéro invalide : ajoutez l'indicatif du pays "
          '(ex. +221 77 123 45 67).',
        ),
        findsOneWidget,
      );
      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);

      // Corrigé : l'erreur disparaît et l'écran avance.
      await tester.enterText(_phoneField, '+221771112233');
      await tester.pumpAndSettle();
      expect(find.textContaining('Numéro invalide'), findsNothing);
      await wizardNext(tester);
      expect(find.text('Tout est bon ?'), findsOneWidget);
    });
  });
}
