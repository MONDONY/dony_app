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
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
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

// Valeur estimée du colis et carte douane du formulaire « Faire une demande »
// (yadony-back #810). Harnais copié de create_bid_fee_notice_test.dart (helpers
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

final _valueField = find.byKey(const Key('bid-parcel-value-field'));
final _valueSection = find.byKey(const Key('bid-parcel-value-section'));
final _card = find.byType(CustomsNoticeCard);
final _cardCheckbox = find.descendant(
  of: find.byType(CustomsNoticeCard),
  matching: find.byType(Checkbox),
);
final _submit = find.byKey(const Key('bid-submit-btn'));

const _shortLabel = 'Je signe & j\'accepte';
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
}

/// Remplit tout le formulaire sauf la valeur et la case : poids, contenu,
/// description, destinataire (la photo est prête dans le cubit simulé).
Future<void> _fillForm(WidgetTester tester) async {
  tester.widget<Slider>(find.byType(Slider).first).onChanged!(5);
  await tester.pump();
  await tester.tap(find.byKey(const Key('bid-content-field')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const Key('bid-content-item-Vêtements & tissus')),
  );
  await tester.pumpAndSettle();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('bid-description-field')),
    'Deux pagnes',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Prénom et nom du destinataire'),
    'Awa Diop',
  );
  await tester.enterText(
    find.byKey(const Key('bid-recipient-phone-field')),
    '+221700000000',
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
  await tester.tap(_cardCheckbox);
  await tester.pump();
}

bool _boxChecked(WidgetTester tester) =>
    tester.widget<Checkbox>(_cardCheckbox).value ?? false;

bool _submitEnabled(WidgetTester tester) =>
    tester.widget<DonyButton>(_submit).onPressed != null;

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
    when(
      () => _currentPhotosCubit.readyKeys,
    ).thenReturn(const <String>['bids/photo-1.jpg']);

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

  testWidgets('value_field_sits_just_above_disclaimer_card', (tester) async {
    await _open(tester, _announcement());

    final phone = tester.getRect(
      find.byKey(const Key('bid-recipient-phone-field')),
    );
    final section = tester.getRect(_valueSection);
    final card = tester.getRect(_card);
    // Après le destinataire, juste au-dessus de la carte : rien entre les deux
    // que l'espacement de la section.
    expect(section.top, greaterThan(phone.bottom));
    expect(card.top - section.bottom, closeTo(DonySpacing.md, 0.5));
    expect(find.text('Valeur estimée du colis'), findsOneWidget);
    expect(
      find.text('Prix d\'achat ou valeur de remplacement.'),
      findsOneWidget,
    );
    // Unité de la devise du trajet en suffixe.
    expect(
      find.descendant(of: _valueField, matching: find.text('€')),
      findsOneWidget,
    );
  });

  testWidgets('button_disabled_when_value_empty', (tester) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _tickBox(tester);

    expect(_boxChecked(tester), isTrue);
    expect(_submitEnabled(tester), isFalse);

    await _typeValue(tester, '120');
    expect(_submitEnabled(tester), isTrue);

    await _typeValue(tester, '');
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('value_500_keeps_short_card_and_button_enabled_after_accept', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _typeValue(tester, '500');

    expect(find.text(_shortLabel), findsOneWidget);
    expect(find.text(_longLabel), findsNothing);
    expect(find.text('Colis de grande valeur, voir ci-dessous.'), findsNothing);
    expect(_submitEnabled(tester), isFalse);

    await _tickBox(tester);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets(
    'value_above_threshold_shows_long_card_and_disables_button_until_checked',
    (tester) async {
      await _open(tester, _announcement());
      await _fillForm(tester);
      await _typeValue(tester, '500,01');

      expect(find.text(_longLabel), findsOneWidget);
      expect(find.text(_shortLabel), findsNothing);
      // Aide ambre sous le champ à la place de l'aide habituelle.
      expect(
        find.text('Colis de grande valeur, voir ci-dessous.'),
        findsOneWidget,
      );
      expect(
        find.text('Prix d\'achat ou valeur de remplacement.'),
        findsNothing,
      );
      expect(_submitEnabled(tester), isFalse);

      await _tickBox(tester);
      expect(_boxChecked(tester), isTrue);
      expect(_submitEnabled(tester), isTrue);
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
    expect(_submitEnabled(tester), isFalse);

    await _tickBox(tester);
    expect(_boxChecked(tester), isTrue);
    await _typeValue(tester, '1 000');
    expect(_boxChecked(tester), isTrue);

    // Redescendre : décochée aussi.
    await _typeValue(tester, '300');
    expect(_boxChecked(tester), isFalse);
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('tap_on_disabled_button_scrolls_to_card_and_shows_error', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _typeValue(tester, '800');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // Écran de téléphone : la carte sort de l'écran une fois remonté en haut.
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    Scrollable.of(tester.element(_card)).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(_card).top, greaterThan(800));
    expect(find.text('Cochez la case pour continuer.'), findsNothing);

    await tester.tap(_submit);
    await tester.pumpAndSettle();

    final card = tester.getRect(_card);
    expect(card.top, greaterThanOrEqualTo(0));
    expect(card.top, lessThan(800));
    expect(find.text('Cochez la case pour continuer.'), findsOneWidget);
    expect(tester.widget<Checkbox>(_cardCheckbox).isError, isTrue);
    // Rien n'est envoyé.
    verifyNever(
      () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
    );

    // Cocher efface l'erreur et débloque le bouton.
    await _tickBox(tester);
    expect(find.text('Cochez la case pour continuer.'), findsNothing);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets(
    'tap_on_disabled_button_without_value_shows_value_required_error',
    (tester) async {
      await _open(tester, _announcement());
      await _fillForm(tester);
      await _tickBox(tester);
      expect(find.text('Indiquez la valeur estimée du colis.'), findsNothing);

      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(find.text('Indiquez la valeur estimée du colis.'), findsOneWidget);
      verifyNever(
        () => _currentBidBloc.add(any(that: isA<BidCheckoutRequested>())),
      );
    },
  );

  testWidgets(
    'disabled_button_tap_does_nothing_while_another_field_is_missing',
    (tester) async {
      await _open(tester, _announcement());
      // Ni poids ni contenu : la carte n'est pas le seul blocage.
      await _typeValue(tester, '800');

      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(find.text('Cochez la case pour continuer.'), findsNothing);
    },
  );

  testWidgets('xof_announcement_shows_threshold_328000_fcfa_in_text', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    // Suffixe dans la devise du trajet.
    expect(
      find.descendant(of: _valueField, matching: find.text('F CFA')),
      findsOneWidget,
    );

    await _typeValue(tester, '327 000');
    expect(find.text(_shortLabel), findsOneWidget);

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
    expect(find.text(_shortLabel), findsOneWidget);

    await _typeValue(tester, '1 200,50');
    expect(find.text(_longLabel), findsOneWidget);
    await _tickBox(tester);

    // L'envoi met le bouton en chargement (indicateur sans fin) : pas de
    // pumpAndSettle après lui.
    await tester.tap(_submit);
    await tester.pump();

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCheckoutRequested>().single;
    expect(event.parcelValue, 1200.5);
    expect(event.customsRiskAcknowledged, isTrue);
  });

  testWidgets('empty_value_shows_required_error_after_leaving_field', (
    tester,
  ) async {
    await _open(tester, _announcement());
    await _fillForm(tester);
    await _tickBox(tester);

    // Lettres refusées à la saisie.
    await _typeValue(tester, 'abc');
    expect(_valueEditable(tester).controller.text, isEmpty);

    // Séparateur de milliers en point puis virgule : refusé d'un bloc, rien
    // n'est lu, bouton grisé.
    await tester.tap(_valueField);
    await _typeValue(tester, '1.200,50');
    expect(_valueEditable(tester).controller.text, isEmpty);
    expect(find.text('Indiquez la valeur estimée du colis.'), findsNothing);
    expect(_submitEnabled(tester), isFalse);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('Indiquez la valeur estimée du colis.'), findsOneWidget);

    await _typeValue(tester, '1200,50');
    expect(find.text('Indiquez la valeur estimée du colis.'), findsNothing);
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
    expect(find.text(_shortLabel), findsNothing);

    await _tickBox(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    // Étape paiement : espèces, seul moyen du trajet.
    await tester.tap(_submit);
    await tester.pump();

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
    expect(find.text(_shortLabel), findsOneWidget);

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

  testWidgets('cash_create_sends_parcel_value_without_ack_below_threshold', (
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
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    // Étape « Comment veux-tu payer ? » : espèces.
    await tester.tap(find.byKey(const Key('payment-method-cash')));
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.pump();

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCreateRequested>().single;
    expect(event.paymentMethod, BidPaymentMethod.cash);
    expect(event.parcelValue, 120);
    expect(event.customsRiskAcknowledged, isFalse);
  });

  testWidgets('ack_never_true_for_a_short_card_even_if_rates_change_later', (
    tester,
  ) async {
    await _open(
      tester,
      _announcement(currency: 'XOF', methods: const {BidPaymentMethod.cash}),
    );
    await _fillForm(tester);
    // 300 000 F CFA = 457 € : carte courte, signée.
    await _typeValue(tester, '300 000');
    expect(find.text(_shortLabel), findsOneWidget);
    await _tickBox(tester);

    // Le taux serveur bouge après la signature : la valeur passe au-dessus de
    // 500 € sans que la carte montrée (courte) ait changé de sens.
    ActiveRates.setServerRates({'XOF': 400});

    await tester.tap(_submit);
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.pump();

    final event = verify(
      () => _currentBidBloc.add(captureAny()),
    ).captured.whereType<BidCreateRequested>().single;
    expect(event.parcelValue, 300000);
    expect(event.customsRiskAcknowledged, isFalse);
  });

  testWidgets('negotiation_propose_sends_parcel_value_and_ack', (tester) async {
    await _open(tester, _announcement(negotiable: true), negotiation: true);
    await _fillForm(tester);
    await _typeValue(tester, '900');
    await _tickBox(tester);
    await tester.tap(_submit);
    await tester.pump();

    final event = verify(
      () => _currentNegotiationBloc.add(captureAny()),
    ).captured.whereType<BidNegotiationProposeRequested>().single;
    expect(event.parcelValue, 900);
    expect(event.customsRiskAcknowledged, isTrue);
  });
}
