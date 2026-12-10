import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/package_request/bloc/package_request_form_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_form_event.dart';
import 'package:dony/features/package_request/bloc/package_request_form_state.dart';
import 'package:dony/features/package_request/bloc/package_request_photos_cubit.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/presentation/screens/sender/create_wizard/steps/step_2_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../../helpers/l10n_test_helpers.dart';
import '../../../../../../../helpers/mock_analytics_backend.dart';

// Valeur estimée du colis et carte douane à l'étape 2 de la demande d'envoi
// (yadony-back #810). Même harnais que step_2_details_test.dart.

class _MockRepo extends Mock implements PackageRequestRepository {}

class _MockFormBloc
    extends MockBloc<PackageRequestFormEvent, PackageRequestFormState>
    implements PackageRequestFormBloc {}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

final _weightField = find.byType(TextFormField).first;
final _valueField = find.byKey(const Key('request-parcel-value-field'));
final _valueSection = find.byKey(const Key('request-parcel-value-section'));
final _contentField = find.byKey(const Key('package-content-field'));
final _card = find.byType(CustomsNoticeCard);
final _cardCheckbox = find.descendant(
  of: find.byType(CustomsNoticeCard),
  matching: find.byType(Checkbox),
);

const _longLabel =
    'J\'ai pris connaissance du risque de saisie douanière, je signe & '
    'j\'accepte';
const _requiredError = 'Indiquez la valeur estimée du colis.';
const _ackError = 'Cochez la case pour continuer.';

/// Espaces fines et insécables du formatage ramenées à une espace simple.
String _norm(String s) => s.replaceAll(RegExp('[\\s  ]+'), ' ');

Finder _textMatching(String expected) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      _norm(w.data ?? w.textSpan?.toPlainText() ?? '').contains(expected),
);

void main() {
  late _MockRepo repo;
  late _MockFormBloc mockBloc;

  setUpAll(() {
    registerFallbackValue(ParcelSize.small);
    registerFallbackValue(
      const FormStep2Submitted(
        weightKg: 1,
        parcelSize: ParcelSize.small,
        parcelValue: 1,
        parcelValueCurrency: SupportedCurrency.eur,
        customsRiskAcknowledged: false,
      ),
    );
  });

  setUp(() {
    ActiveRates.resetForTest();
    ActiveRates.setServerRates({'XOF': 655.957, 'XAF': 655.957});
    repo = _MockRepo();
    mockBloc = _MockFormBloc();
    when(() => mockBloc.state).thenReturn(const PackageRequestFormState());
    when(
      () => mockBloc.stream,
    ).thenAnswer((_) => const Stream<PackageRequestFormState>.empty());

    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
    getIt.registerFactory<IContentCategoryRepository>(
      _FakeContentCategoryRepository.new,
    );
  });

  tearDown(() {
    ActiveRates.resetForTest();
    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
  });

  /// Assez haut pour tout afficher (et l'overlay du combo catégories).
  void tallViewport(WidgetTester tester, {double width = 1000}) {
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<GlobalKey<Step2DetailsState>> pumpStep(
    WidgetTester tester, {
    ValueNotifier<bool>? gate,
    PackageRequestFormBloc? bloc,
    SupportedCurrency? fallbackCurrency,
    double width = 1000,
  }) async {
    tallViewport(tester, width: width);
    final key = GlobalKey<Step2DetailsState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<PackageRequestFormBloc>.value(
              value:
                  bloc ??
                  PackageRequestFormBloc(
                    repo,
                    analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
                  ),
            ),
            BlocProvider<PackageRequestPhotosCubit>(
              create: (_) => PackageRequestPhotosCubit(
                repo,
                makeDisabledAnalytics(MockAnalyticsBackend()),
              ),
            ),
          ],
          child: Scaffold(
            body: Step2Details(
              key: key,
              canContinueNotifier: gate,
              fallbackCurrency: fallbackCurrency,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return key;
  }

  Future<void> fillWeightAndCategory(WidgetTester tester) async {
    await tester.enterText(_weightField, '5');
    await tester.tap(_contentField);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('package-content-item-Vêtements & tissus')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> typeValue(WidgetTester tester, String value) async {
    await tester.enterText(_valueField, value);
    await tester.pump();
  }

  Future<void> tickBox(WidgetTester tester) async {
    await tester.tap(_cardCheckbox);
    await tester.pump();
  }

  bool boxChecked(WidgetTester tester) =>
      tester.widget<Checkbox>(_cardCheckbox).value ?? false;

  testWidgets('field_sits_between_weight_and_content', (tester) async {
    await pumpStep(tester);

    final weight = tester.getRect(_weightField);
    final section = tester.getRect(_valueSection);
    final content = tester.getRect(_contentField);
    expect(section.top, greaterThan(weight.bottom));
    expect(section.bottom, lessThan(content.top));
    expect(find.text('Valeur estimée du colis'), findsOneWidget);
    expect(
      find.text('Prix d\'achat ou valeur de remplacement.'),
      findsOneWidget,
    );
    // Unité de la devise en suffixe, et pas de carte tant que rien n'est saisi.
    expect(
      find.descendant(of: _valueField, matching: find.text('€')),
      findsOneWidget,
    );
    // L'encart douane suit toujours le champ, même sans valeur saisie.
    expect(_card, findsOneWidget);
  });

  testWidgets('continue_disabled_until_weight_categories_and_value_filled', (
    tester,
  ) async {
    final gate = ValueNotifier<bool>(true);
    addTearDown(gate.dispose);
    await pumpStep(tester, gate: gate);
    expect(gate.value, isFalse);

    await fillWeightAndCategory(tester);
    // Poids et contenu ne suffisent plus : la valeur manque.
    expect(gate.value, isFalse);

    await typeValue(tester, '120');
    // Valeur sans la case douane : toujours grisé.
    expect(gate.value, isFalse);
    await tickBox(tester);
    expect(gate.value, isTrue);

    await typeValue(tester, '');
    expect(gate.value, isFalse);

    // Valeur seule, sans poids : toujours grisé.
    await typeValue(tester, '120');
    await tester.enterText(_weightField, '');
    await tester.pump();
    expect(gate.value, isFalse);
  });

  testWidgets('value_500_shows_seizure_card_and_requires_the_box', (
    tester,
  ) async {
    final gate = ValueNotifier<bool>(false);
    addTearDown(gate.dispose);
    await pumpStep(tester, gate: gate);
    await fillWeightAndCategory(tester);

    await typeValue(tester, '500');

    // 500 € pile n'est pas « grande valeur », mais le risque de saisie et sa
    // case s'affichent quelle que soit la valeur.
    expect(_card, findsOneWidget);
    expect(find.text(_longLabel), findsOneWidget);
    expect(find.textContaining('Colis de grande valeur.'), findsNothing);
    expect(find.textContaining('quelle que soit sa valeur'), findsOneWidget);
    expect(
      find.text('Prix d\'achat ou valeur de remplacement.'),
      findsOneWidget,
    );
    expect(gate.value, isFalse);
    await tickBox(tester);
    expect(gate.value, isTrue);
  });

  testWidgets(
    'value_above_threshold_shows_long_card_and_disables_continue_until_checked',
    (tester) async {
      final gate = ValueNotifier<bool>(false);
      addTearDown(gate.dispose);
      await pumpStep(tester, gate: gate);
      await fillWeightAndCategory(tester);

      await typeValue(tester, '500,01');

      expect(_card, findsOneWidget);
      expect(find.text(_longLabel), findsOneWidget);
      expect(find.textContaining('Colis de grande valeur.'), findsOneWidget);
      expect(
        find.text('Colis de grande valeur, voir ci-dessous.'),
        findsOneWidget,
      );
      // Carte juste sous le champ.
      final section = tester.getRect(_valueSection);
      final card = tester.getRect(_card);
      expect(card.top - section.bottom, closeTo(DonySpacing.md, 0.5));
      expect(boxChecked(tester), isFalse);
      expect(gate.value, isFalse);

      await tickBox(tester);
      expect(boxChecked(tester), isTrue);
      expect(gate.value, isTrue);

      await tickBox(tester);
      expect(gate.value, isFalse);
    },
  );

  testWidgets('crossing_threshold_unchecks_the_box', (tester) async {
    final gate = ValueNotifier<bool>(false);
    addTearDown(gate.dispose);
    await pumpStep(tester, gate: gate);
    await fillWeightAndCategory(tester);

    await typeValue(tester, '900');
    await tickBox(tester);
    expect(gate.value, isTrue);

    // Rester au-dessus du seuil garde la signature.
    await typeValue(tester, '950');
    expect(boxChecked(tester), isTrue);
    expect(gate.value, isTrue);

    // Sous le seuil : le texte change, la case retombe et est à recocher.
    await typeValue(tester, '400');
    expect(_card, findsOneWidget);
    expect(boxChecked(tester), isFalse);
    expect(gate.value, isFalse);
    await tickBox(tester);
    expect(gate.value, isTrue);

    // De nouveau au-dessus : la case est à recocher.
    await typeValue(tester, '900');
    expect(_card, findsOneWidget);
    expect(boxChecked(tester), isFalse);
    expect(gate.value, isFalse);
  });

  testWidgets('eur_wizard_shows_au_dela_de_500_euros', (tester) async {
    await pumpStep(tester);
    await typeValue(tester, '900');

    expect(_textMatching('Au-delà de 500 €,'), findsOneWidget);
    expect(_textMatching('environ'), findsNothing);
  });

  testWidgets('xof_wizard_shows_threshold_in_cfa_with_euro_equivalent', (
    tester,
  ) async {
    when(() => mockBloc.state).thenReturn(
      const PackageRequestFormState(currency: SupportedCurrency.xof),
    );
    await pumpStep(tester, bloc: mockBloc);

    expect(
      find.descendant(of: _valueField, matching: find.text('F CFA')),
      findsOneWidget,
    );
    // 400 000 F CFA ≈ 610 € : au-delà du seuil.
    await typeValue(tester, '400000');

    expect(
      _textMatching('Au-delà de 328 000 F CFA (environ 500 €),'),
      findsOneWidget,
    );
  });

  testWidgets('fallback currency used when the request has none yet', (
    tester,
  ) async {
    await pumpStep(tester, fallbackCurrency: SupportedCurrency.xaf);

    expect(
      find.descendant(of: _valueField, matching: find.text('FCFA')),
      findsOneWidget,
    );
  });

  testWidgets('submit sends value, its currency and the acknowledgement', (
    tester,
  ) async {
    final key = await pumpStep(tester, bloc: mockBloc);
    await fillWeightAndCategory(tester);
    await typeValue(tester, '900');
    await tickBox(tester);

    key.currentState!.submit();
    await tester.pump();

    verify(
      () => mockBloc.add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements & tissus'],
          parcelValue: 900,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: true,
        ),
      ),
    ).called(1);
  });

  testWidgets('submit below the threshold sends the acknowledgement true', (
    tester,
  ) async {
    final key = await pumpStep(tester, bloc: mockBloc);
    await fillWeightAndCategory(tester);
    await typeValue(tester, '120,50');
    await tickBox(tester);

    key.currentState!.submit();
    await tester.pump();

    verify(
      () => mockBloc.add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements & tissus'],
          parcelValue: 120.5,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: true,
        ),
      ),
    ).called(1);
  });

  testWidgets('submit without value: nothing sent, required error shown', (
    tester,
  ) async {
    final key = await pumpStep(tester, bloc: mockBloc);
    await fillWeightAndCategory(tester);
    expect(find.text(_requiredError), findsNothing);

    key.currentState!.submit();
    await tester.pump();

    expect(find.text(_requiredError), findsOneWidget);
    verifyNever(() => mockBloc.add(any(that: isA<FormStep2Submitted>())));
  });

  testWidgets('submit above the threshold, box unchecked: red box, no send', (
    tester,
  ) async {
    final key = await pumpStep(tester, bloc: mockBloc);
    await fillWeightAndCategory(tester);
    await typeValue(tester, '900');
    expect(find.text(_ackError), findsNothing);

    key.currentState!.submit();
    await tester.pump();

    expect(find.text(_ackError), findsOneWidget);
    expect(tester.widget<Checkbox>(_cardCheckbox).isError, isTrue);
    verifyNever(() => mockBloc.add(any(that: isA<FormStep2Submitted>())));

    // Cocher efface le message.
    await tickBox(tester);
    expect(find.text(_ackError), findsNothing);
  });

  testWidgets(
    'revealMissingRequirement: value first, then the box, never before '
    'weight and content',
    (tester) async {
      final key = await pumpStep(tester);

      // Poids et contenu manquent : rien n'est montré (le bouton grisé
      // ne parle que de la valeur et de la case).
      key.currentState!.revealMissingRequirement();
      await tester.pump();
      expect(find.text(_requiredError), findsNothing);

      await fillWeightAndCategory(tester);
      key.currentState!.revealMissingRequirement();
      await tester.pumpAndSettle();
      expect(find.text(_requiredError), findsOneWidget);

      await typeValue(tester, '900');
      key.currentState!.revealMissingRequirement();
      await tester.pumpAndSettle();
      expect(find.text(_ackError), findsOneWidget);
    },
  );

  testWidgets('required error waits for the field to be left', (tester) async {
    await pumpStep(tester);
    await tester.tap(_valueField);
    await tester.pump();
    expect(find.text(_requiredError), findsNothing);

    // Le champ perd le focus, vide : l'erreur s'affiche.
    await tester.tap(_weightField);
    await tester.pump();
    expect(find.text(_requiredError), findsOneWidget);
  });

  testWidgets('value_keeps_its_own_currency (prefill from the bloc)', (
    tester,
  ) async {
    final gate = ValueNotifier<bool>(false);
    addTearDown(gate.dispose);
    // Budget en euros, valeur saisie en F CFA : la valeur ne suit pas.
    when(() => mockBloc.state).thenReturn(
      const PackageRequestFormState(
        currency: SupportedCurrency.eur,
        weightKg: 5,
        categories: ['Vêtements & tissus'],
        parcelValue: 450000,
        parcelValueCurrency: SupportedCurrency.xof,
        customsRiskAcknowledged: true,
      ),
    );
    final key = await pumpStep(tester, bloc: mockBloc, gate: gate);
    await tester.pump();

    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: _valueField,
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '450 000',
    );
    expect(
      find.descendant(of: _valueField, matching: find.text('F CFA')),
      findsOneWidget,
    );
    // Édition d'une demande publiée signée : carte affichée, case cochée.
    expect(_card, findsOneWidget);
    expect(boxChecked(tester), isTrue);
    expect(gate.value, isTrue);
    expect(key.currentState!.hasUnsubmittedInput, isFalse);

    key.currentState!.submit();
    await tester.pump();
    verify(
      () => mockBloc.add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements & tissus'],
          parcelValue: 450000,
          parcelValueCurrency: SupportedCurrency.xof,
          customsRiskAcknowledged: true,
        ),
      ),
    ).called(1);
  });

  testWidgets(
    'edit of a published high-value request: ack kept while value unchanged, '
    'even if the app now computes "not high"',
    (tester) async {
      final gate = ValueNotifier<bool>(false);
      addTearDown(gate.dispose);
      // 327 978 F CFA = 499,9993 € avec les taux actuels : l'app la juge
      // ordinaire, mais le back l'avait jugée grande (taux d'alors) et a
      // enregistré l'accusé.
      when(() => mockBloc.state).thenReturn(
        const PackageRequestFormState(
          currency: SupportedCurrency.xof,
          weightKg: 5,
          categories: ['Vêtements & tissus'],
          parcelValue: 327978,
          parcelValueCurrency: SupportedCurrency.xof,
          customsRiskAcknowledged: true,
        ),
      );
      final key = await pumpStep(tester, bloc: mockBloc, gate: gate);
      await tester.pump();

      // L'encart s'affiche à toute valeur, case déjà cochée.
      expect(_card, findsOneWidget);
      expect(boxChecked(tester), isTrue);
      expect(gate.value, isTrue);
      // Aucune fausse modification : pas de dialogue de sortie.
      expect(key.currentState!.hasUnsubmittedInput, isFalse);
      expect(key.currentState!.draftInput['customsRiskAcknowledged'], isTrue);

      key.currentState!.submit();
      await tester.pump();
      verify(
        () => mockBloc.add(
          const FormStep2Submitted(
            weightKg: 5,
            parcelSize: ParcelSize.medium,
            categories: ['Vêtements & tissus'],
            parcelValue: 327978,
            parcelValueCurrency: SupportedCurrency.xof,
            customsRiskAcknowledged: true,
          ),
        ),
      ).called(1);
    },
  );

  // L'avertissement de saisie est le même à toute valeur sous le seuil : un
  // changement de valeur qui ne franchit pas 500 € garde la case cochée.
  testWidgets('edit of a published request: ack kept when the new value '
      'stays on the same side of the threshold', (tester) async {
    when(() => mockBloc.state).thenReturn(
      const PackageRequestFormState(
        currency: SupportedCurrency.xof,
        weightKg: 5,
        categories: ['Vêtements & tissus'],
        parcelValue: 327978,
        parcelValueCurrency: SupportedCurrency.xof,
        customsRiskAcknowledged: true,
      ),
    );
    final key = await pumpStep(tester, bloc: mockBloc);
    await typeValue(tester, '300 000');

    expect(key.currentState!.draftInput['customsRiskAcknowledged'], isTrue);
    expect(key.currentState!.hasUnsubmittedInput, isTrue);
  });

  testWidgets('prefill of a draft: high value, box to tick again', (
    tester,
  ) async {
    final gate = ValueNotifier<bool>(true);
    addTearDown(gate.dispose);
    when(() => mockBloc.state).thenReturn(
      const PackageRequestFormState(
        weightKg: 5,
        categories: ['Vêtements & tissus'],
        parcelValue: 820.5,
        parcelValueCurrency: SupportedCurrency.eur,
      ),
    );
    await pumpStep(tester, bloc: mockBloc, gate: gate);
    await tester.pump();

    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: _valueField,
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '820.5',
    );
    expect(_card, findsOneWidget);
    expect(boxChecked(tester), isFalse);
    expect(gate.value, isFalse);
  });

  testWidgets('draftInput carries the value, its currency and the box', (
    tester,
  ) async {
    final key = await pumpStep(tester);
    expect(key.currentState!.draftInput['parcelValue'], isNull);
    expect(key.currentState!.draftInput['parcelValueCurrency'], isNull);
    expect(key.currentState!.draftInput['customsRiskAcknowledged'], isFalse);

    await typeValue(tester, '900');
    await tickBox(tester);

    final input = key.currentState!.draftInput;
    expect(input['parcelValue'], 900.0);
    expect(input['parcelValueCurrency'], 'EUR');
    expect(input['customsRiskAcknowledged'], isTrue);
  });

  testWidgets('hasUnsubmittedInput detects a typed value or a ticked box', (
    tester,
  ) async {
    final key = await pumpStep(tester);
    expect(key.currentState!.hasUnsubmittedInput, isFalse);

    await typeValue(tester, '120');
    expect(key.currentState!.hasUnsubmittedInput, isTrue);
  });

  testWidgets('en anglais, 360 dp : champ et carte traduits, sans erreur', (
    tester,
  ) async {
    useEnglish();
    await pumpStep(tester, width: 360);

    await typeValue(tester, '900');
    expect(find.text('Estimated parcel value'), findsOneWidget);
    expect(find.text('High-value parcel, see below.'), findsOneWidget);
    expect(
      find.text('I am aware of the risk of customs seizure, I sign & accept'),
      findsOneWidget,
    );
    // Montant formaté dans la locale de sa devise, comme partout dans l'app.
    expect(_textMatching('Above 500 €,'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
