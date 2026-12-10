import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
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

// Valeur estimée du colis et carte douane de l'écran 3 du parcours « Faire une
// demande » (yadony-back #810). Harnais copié de create_bid_fee_notice_test.dart (helpers
// privés, non partageables entre fichiers de test).

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

class _MockBidPhotosCubit extends MockCubit<List<BidPhotoUpload>>
    implements BidPhotosCubit {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _MockNegotiationBloc
    extends MockBloc<BidNegotiationEvent, BidNegotiationState>
    implements BidNegotiationBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

late _MockBidBloc _currentBidBloc;
late _MockPaymentBloc _currentPaymentBloc;
late _MockWalletBloc _currentWalletBloc;
late _MockBidPhotosCubit _currentPhotosCubit;
late _MockRecipientBloc _currentRecipientBloc;
late _MockNegotiationBloc _currentNegotiationBloc;

AnnouncementModel _announcement({
  String currency = 'EUR',
  Set<BidPaymentMethod> methods = const {BidPaymentMethod.stripe},
  bool negotiable = false,
}) => AnnouncementModel(
  id: 'ann-value',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 8, 15),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 8,
  status: 'ACTIVE',
  currency: currency,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedPaymentMethods: methods,
  negotiable: negotiable,
);

const _kSize = Size(800, 5000);

final _valueField = find.byKey(const Key('recipient-step-value-field'));
final _card = find.byType(CustomsNoticeCard);
final _cardCheckbox = find.descendant(
  of: find.byType(CustomsNoticeCard),
  matching: find.byType(Checkbox),
);

/// Texte de l'encart sous le seuil : le risque de saisie s'affiche à toute
/// valeur (demande du propriétaire, 10/12), avec la même case que la grande
/// valeur.
const _lowValueText = 'quelle que soit sa valeur';
const _longLabel =
    'J\'ai pris connaissance du risque de saisie douanière, je signe & '
    'j\'accepte';

String _norm(String s) => s.replaceAll(RegExp(r'[\s  ]+'), ' ');

Future<void> _open(
  WidgetTester tester,
  AnnouncementModel announcement, {
  bool negotiation = false,
}) async {
  tester.view.physicalSize = _kSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => CreateBidScreen(
              announcement: announcement,
              negotiation: negotiation,
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Écran 3 : 5 kg et premier contenu saisis aux écrans 1 et 2 (la photo
  // est prête dans le cubit simulé).
  await goToStep(tester, CreateBidStep.recipient);
}

/// Remplit l'écran 3 sauf la valeur et la case : nom et téléphone.
Future<void> _fillForm(WidgetTester tester) async {
  await fillRecipientStep(
    tester,
    phone: '+221700000000',
    parcelValue: null,
    acceptCustoms: false,
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> _typeValue(WidgetTester tester, String value) async {
  await tester.enterText(_valueField, value);
  await tester.pump();
}

EditableText _valueEditable(WidgetTester tester) => tester.widget<EditableText>(
  find.descendant(of: _valueField, matching: find.byType(EditableText)),
);

/// Frappe touche par touche : chaque caractère s'ajoute au texte affiché et
/// passe par le filtre du champ, comme au clavier.
Future<void> _typeKeys(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.enterText(
      _valueField,
      '${_valueEditable(tester).controller.text}$key',
    );
    await tester.pump();
  }
}

Future<void> _tickBox(WidgetTester tester) async {
  await tester.ensureVisible(_cardCheckbox);
  await tester.pumpAndSettle();
  await tester.tap(_cardCheckbox);
  await tester.pumpAndSettle();
}

bool _boxChecked(WidgetTester tester) =>
    tester.widget<Checkbox>(_cardCheckbox).value ?? false;

/// « Suivant » de l'écran 3 : `true` s'il mène au récapitulatif (puis
/// « Précédent » y ramène, surlignages effacés), `false` s'il est refusé
/// (champs manquants en orange, l'écran reste).
Future<bool> _canContinue(WidgetTester tester) async {
  await wizardNext(tester);
  final advanced = find.byType(SummaryStep).evaluate().isNotEmpty;
  if (advanced) {
    await wizardTap(tester, find.byKey(const Key('summary-previous-button')));
  }
  return advanced;
}

/// « Suivant » jusqu'au récapitulatif, [method] choisi s'il est donné, puis
/// le bouton final.
Future<void> _continueAndPay(WidgetTester tester, {String? method}) async {
  await wizardNext(tester);
  expect(find.byType(SummaryStep), findsOneWidget);
  if (method != null) await wizardChoosePayment(tester, method);
  await wizardPay(tester);
}

const _valueMissing = 'Indiquez la valeur estimée du colis';
const _tickMissing = 'Cochez la case pour continuer.';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(BidInitial());
    registerFallbackValue(const PaymentInitial());
    registerFallbackValue(
      BidCreateRequested(
        announcementId: '',
        weightKg: 0,
        description: '',
        contentCategory: '',
        parcelValue: 1,
        customsRiskAcknowledged: false,
      ),
    );
    registerFallbackValue(const BidNegotiationFetchRequested('fallback'));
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
    if (!getIt.isRegistered<BidNegotiationBloc>()) {
      getIt.registerFactory<BidNegotiationBloc>(() => _currentNegotiationBloc);
    }
    if (!getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.registerFactory<IContentCategoryRepository>(
        _FakeContentCategoryRepository.new,
      );
    }
  });

  setUp(() {
    ActiveRates.resetForTest();
    ActiveRates.setServerRates({'XOF': 655.957, 'XAF': 655.957});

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

    _currentNegotiationBloc = _MockNegotiationBloc();
    when(
      () => _currentNegotiationBloc.state,
    ).thenReturn(const BidNegotiationInitial());
    when(
      () => _currentNegotiationBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => _currentNegotiationBloc.close()).thenAnswer((_) async {});
    when(() => _currentNegotiationBloc.add(any())).thenReturn(null);
  });

  tearDown(ActiveRates.resetForTest);

  testWidgets('value_field_sits_between_recipient_and_disclaimer_card', (
    tester,
  ) async {
    await _open(tester, _announcement());

    final phone = tester.getRect(
      find.byKey(const Key('recipient-step-phone-field')),
    );
    final value = tester.getRect(_valueField);
    final card = tester.getRect(_card);
    // Après le destinataire, juste au-dessus de la carte douane.
    expect(value.top, greaterThan(phone.bottom));
    expect(card.top, greaterThan(value.bottom));
    expect(find.text('Valeur estimée du colis'), findsOneWidget);
    expect(find.text('Prix d\'achat ou de remplacement'), findsOneWidget);
    // Unité de la devise du trajet en suffixe.
    expect(
      find.descendant(of: _valueField, matching: find.textContaining('€')),
      findsOneWidget,
    );
  });

  testWidgets('next_refused_when_value_empty', (tester) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _tickBox(tester);

    expect(_boxChecked(tester), isTrue);
    expect(await _canContinue(tester), isFalse);
    expect(find.text(_valueMissing), findsOneWidget);

    await _typeValue(tester, '120');
    expect(find.text(_valueMissing), findsNothing);
    expect(await _canContinue(tester), isTrue);

    await _typeValue(tester, '');
    expect(await _canContinue(tester), isFalse);
  });

  testWidgets('value_500_shows_seizure_card_and_next_allowed_after_accept', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _typeValue(tester, '500');

    expect(find.textContaining(_lowValueText), findsOneWidget);
    expect(find.text(_longLabel), findsOneWidget);
    expect(find.textContaining('Colis de grande valeur.'), findsNothing);
    expect(await _canContinue(tester), isFalse);

    await _tickBox(tester);
    expect(await _canContinue(tester), isTrue);
  });

  testWidgets(
    'value_above_threshold_shows_long_card_and_refuses_next_until_checked',
    (tester) async {
      await _open(tester, _announcement());
      await _fillForm(tester);
      await _typeValue(tester, '500,01');

      expect(find.text(_longLabel), findsOneWidget);
      expect(find.textContaining(_lowValueText), findsNothing);
      expect(await _canContinue(tester), isFalse);

      await _tickBox(tester);
      expect(_boxChecked(tester), isTrue);
      expect(await _canContinue(tester), isTrue);
    },
  );

  testWidgets('crossing_threshold_either_way_unchecks_the_box', (tester) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _typeValue(tester, '120');
    await _tickBox(tester);
    expect(_boxChecked(tester), isTrue);

    // Rester du même côté garde la signature.
    await _typeValue(tester, '450');
    expect(_boxChecked(tester), isTrue);

    // Monter au-dessus de 500 € : la signature de la version courte ne vaut
    // pas pour la longue.
    await _typeValue(tester, '800');
    expect(_boxChecked(tester), isFalse);
    expect(await _canContinue(tester), isFalse);

    await _tickBox(tester);
    expect(_boxChecked(tester), isTrue);
    await _typeValue(tester, '1 000');
    expect(_boxChecked(tester), isTrue);

    // Redescendre : décochée aussi.
    await _typeValue(tester, '300');
    expect(_boxChecked(tester), isFalse);
    expect(await _canContinue(tester), isFalse);
  });

  testWidgets('next_with_unchecked_card_scrolls_to_card_and_shows_error', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _typeValue(tester, '800');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // Écran de téléphone : la carte sort de l'écran une fois remonté en haut.
    tester.view.physicalSize = const Size(400, 600);
    await tester.pumpAndSettle();
    Scrollable.of(tester.element(_card)).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(_card).top, greaterThan(600));
    expect(find.text(_tickMissing), findsNothing);

    await tester.tap(wizardNextButton);
    await tester.pumpAndSettle();

    final card = tester.getRect(_card);
    expect(card.top, greaterThanOrEqualTo(0));
    // Visible au-dessus de la barre du bas.
    expect(card.top, lessThan(tester.getRect(wizardNextButton).top));
    expect(find.text(_tickMissing), findsOneWidget);
    // Rien n'est envoyé, l'écran reste.
    expect(find.byType(SummaryStep), findsNothing);
    verifyNever(
      () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
    );

    // Cocher efface l'erreur et débloque « Suivant ».
    await _tickBox(tester);
    expect(find.text(_tickMissing), findsNothing);
    tester.view.physicalSize = _kSize;
    await tester.pumpAndSettle();
    expect(await _canContinue(tester), isTrue);
  });

  testWidgets('next_without_value_shows_value_required_error', (tester) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _tickBox(tester);
    expect(find.text(_valueMissing), findsNothing);

    await wizardNext(tester);

    expect(find.text(_valueMissing), findsOneWidget);
    expect(find.byType(SummaryStep), findsNothing);
    verifyNever(
      () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
    );
  });

  testWidgets('next_with_several_missing_fields_flags_each_of_them', (
    tester,
  ) async {
    await _open(tester, _announcement());
    // Ni nom ni téléphone : la carte n'est pas le seul blocage, tous les
    // champs manquants sont signalés ensemble.
    await _typeValue(tester, '800');

    await wizardNext(tester);

    expect(find.text('Indiquez le prénom et le nom'), findsOneWidget);
    expect(find.text(_tickMissing), findsOneWidget);
    expect(find.byType(SummaryStep), findsNothing);
  });

  testWidgets('xof_announcement_shows_threshold_328000_fcfa_in_text', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    // Suffixe dans la devise du trajet.
    expect(
      find.descendant(of: _valueField, matching: find.textContaining('F CFA')),
      findsOneWidget,
    );

    await _typeValue(tester, '327 000');
    expect(find.textContaining(_lowValueText), findsOneWidget);

    await _typeValue(tester, '400 000');
    expect(find.text(_longLabel), findsOneWidget);
    final body = find.byWidgetPredicate(
      (w) =>
          w is RichText &&
          _norm(
            w.text.toPlainText(),
          ).contains('Au-delà de 328 000 F CFA (environ 500 €),'),
    );
    expect(body, findsOneWidget);
  });

  testWidgets('value_comma_and_spaces_are_parsed', (tester) async {
    await _open(tester, _announcement());
    await _fillForm(tester);

    await _typeValue(tester, '450,50');
    expect(find.textContaining(_lowValueText), findsOneWidget);

    await _typeValue(tester, '1 200,50');
    expect(find.text(_longLabel), findsOneWidget);
    await _tickBox(tester);

    await _continueAndPay(tester);

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCheckoutRequested>().single;
    expect(event.parcelValue, 1200.5);
    expect(event.customsRiskAcknowledged, isTrue);
  });

  testWidgets('invalid_value_input_is_filtered_and_flagged_on_next', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _tickBox(tester);

    // Lettres refusées à la saisie.
    await _typeValue(tester, 'abc');
    expect(_valueEditable(tester).controller.text, isEmpty);

    // Séparateur de milliers en point puis virgule : refusé d'un bloc, rien
    // n'est lu.
    await tester.tap(_valueField);
    await _typeValue(tester, '1.200,50');
    expect(_valueEditable(tester).controller.text, isEmpty);
    expect(find.text(_valueMissing), findsNothing);

    // Le parcours ne signale le champ qu'au « Suivant » refusé.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text(_valueMissing), findsNothing);
    await wizardNext(tester);
    expect(find.text(_valueMissing), findsOneWidget);

    await _typeValue(tester, '1200,50');
    expect(find.text(_valueMissing), findsNothing);
  });

  testWidgets('xof_dot_thousands_separator_is_dropped_never_read_as_350', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    await _fillForm(tester);

    // Notation courante à Dakar ou Abidjan : le point est refusé à la frappe,
    // les chiffres suivants s'ajoutent, groupés par trois.
    await _typeKeys(tester, '350.000');
    expect(_valueEditable(tester).controller.text, '350 000');
    // 350 000 F CFA ≈ 534 € : carte longue, jamais la courte d'un colis à 350.
    expect(find.text(_longLabel), findsOneWidget);
    expect(find.textContaining(_lowValueText), findsNothing);

    await _tickBox(tester);
    // Récapitulatif : espèces, seul moyen du trajet.
    await _continueAndPay(tester);

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCreateRequested>().single;
    expect(event.parcelValue, 350000);
    expect(event.customsRiskAcknowledged, isTrue);
  });

  testWidgets('eur_comma_thousands_is_blocked_at_two_decimals', (tester) async {
    await _open(tester, _announcement());

    // « 1,200 » tapé à l'anglaise : bloqué à deux décimales, l'utilisateur
    // voit 1,20 et non une valeur lue en silence.
    await _typeKeys(tester, '1,200');
    expect(_valueEditable(tester).controller.text, '1,20');
    expect(find.textContaining(_lowValueText), findsOneWidget);

    // Plafond du back (100 000 000) : rien au-delà.
    await _typeValue(tester, '');
    await _typeKeys(tester, '1000000000');
    expect(_valueEditable(tester).controller.text, '100000000');
  });

  testWidgets('keyboard_is_integer_for_xof', (tester) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    // Pas de centimes en F CFA : ni point ni virgule au clavier.
    expect(
      _valueEditable(tester).keyboardType,
      const TextInputType.numberWithOptions(),
    );
  });

  testWidgets('keyboard_is_decimal_for_eur', (tester) async {
    await _open(tester, _announcement());
    expect(
      _valueEditable(tester).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
  });

  testWidgets('cash_create_sends_parcel_value_and_ack_below_threshold', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(
        methods: const {BidPaymentMethod.stripe, BidPaymentMethod.cash},
      ),
    );
    await _fillForm(tester);
    await _typeValue(tester, '120');
    await _tickBox(tester);

    // Récapitulatif « Comment voulez-vous payer ? » : espèces.
    await _continueAndPay(tester, method: 'cash');

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCreateRequested>().single;
    expect(event.paymentMethod, BidPaymentMethod.cash);
    expect(event.parcelValue, 120);
    expect(event.customsRiskAcknowledged, isTrue);
  });

  testWidgets('ack_sent_for_the_seizure_card_even_if_rates_change_later', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    await _fillForm(tester);
    // 300 000 F CFA = 457 € : carte sans grande valeur, signée.
    await _typeValue(tester, '300 000');
    expect(find.textContaining(_lowValueText), findsOneWidget);
    await _tickBox(tester);

    // Le taux serveur bouge après la signature : la valeur passe au-dessus de
    // 500 € sans que la carte montrée (courte) ait changé de sens.
    ActiveRates.setServerRates({'XOF': 400});

    await _continueAndPay(tester);

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCreateRequested>().single;
    expect(event.parcelValue, 300000);
    // La case porte le risque de saisie à toute valeur : elle part cochée.
    expect(event.customsRiskAcknowledged, isTrue);
  });

  testWidgets('negotiation_propose_sends_parcel_value_and_ack', (tester) async {
    await _open(tester, _announcement(negotiable: true), negotiation: true);
    await _fillForm(tester);
    await _typeValue(tester, '900');
    await _tickBox(tester);
    await _continueAndPay(tester);

    final event = verify(
      () => _currentNegotiationBloc.add(captureAny()),
    ).captured.whereType<BidNegotiationProposeRequested>().single;
    expect(event.parcelValue, 900);
    expect(event.customsRiskAcknowledged, isTrue);
  });
}
