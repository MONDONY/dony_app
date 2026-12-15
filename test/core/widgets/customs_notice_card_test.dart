import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../helpers/l10n_test_helpers.dart';

void main() {
  setUp(() {
    ActiveRates.resetForTest();
    ActiveRates.setServerRates({'XOF': 655.957});
  });
  tearDown(() {
    ActiveRates.resetForTest();
    Intl.defaultLocale = null;
  });

  Widget host({
    required bool highValue,
    bool accepted = false,
    bool showError = false,
    ValueChanged<bool>? onChanged,
    Locale locale = AppL10n.fr,
    SupportedCurrency currency = SupportedCurrency.eur,
  }) => localizedApp(
    locale: locale,
    Scaffold(
      body: SingleChildScrollView(
        child: CustomsNoticeCard(
          highValue: highValue,
          currency: currency,
          accepted: accepted,
          onChanged: onChanged ?? (_) {},
          showError: showError,
        ),
      ),
    ),
  );

  // Demande du propriétaire (10/12) : l'avertissement de saisie et sa case
  // s'affichent quelle que soit la valeur, même 20 €.
  testWidgets('shows_seizure_text_and_seizure_label_when_not_high_value', (
    tester,
  ) async {
    await tester.pumpWidget(host(highValue: false));
    // Recette du 15/12 (E4) : plus de mot anglais ni de point final.
    expect(find.text('Attention : contrôle douanier'), findsOneWidget);
    expect(find.text('Disclaimer douane.'), findsNothing);
    expect(
      find.textContaining(
        "contrôle douanier et, dans certains cas, d'une saisie, quelle que soit sa valeur",
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Sont interdits : armes, drogues, liquides inflammables et espèces.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        "J'ai pris connaissance du risque de saisie douanière, je signe & j'accepte",
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Colis de grande valeur.'), findsNothing);
  });

  testWidgets('shows_long_text_and_long_label_when_high_value', (tester) async {
    await tester.pumpWidget(
      host(highValue: true, currency: SupportedCurrency.xof),
    );
    expect(find.textContaining('Colis de grande valeur.'), findsOneWidget);
    expect(find.textContaining('Au-delà de 328'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'\(environ 500[\s\u00A0\u202F]€\)')),
      findsOneWidget,
    );
    expect(find.textContaining('Sont interdits : armes'), findsOneWidget);
    expect(
      find.text(
        "J'ai pris connaissance du risque de saisie douanière, je signe & j'accepte",
      ),
      findsOneWidget,
    );
    expect(find.textContaining('quelle que soit sa valeur'), findsNothing);
  });

  testWidgets('tap_on_checkbox_calls_onChanged', (tester) async {
    bool? value;
    await tester.pumpWidget(
      host(highValue: false, onChanged: (v) => value = v),
    );
    await tester.tap(find.byType(Checkbox));
    expect(value, isTrue);
    value = null;
    await tester.tap(find.textContaining("J'ai pris connaissance"));
    expect(value, isTrue);
  });

  testWidgets('showError_displays_required_message', (tester) async {
    await tester.pumpWidget(host(highValue: false));
    expect(find.text('Cochez la case pour continuer.'), findsNothing);
    await tester.pumpWidget(host(highValue: false, showError: true));
    expect(find.text('Cochez la case pour continuer.'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.isError, isTrue);
  });

  testWidgets('english_title_is_a_plain_warning', (tester) async {
    await tester.pumpWidget(host(highValue: false, locale: AppL10n.en));
    expect(find.text('Warning: customs check'), findsOneWidget);
    expect(find.text('Customs disclaimer.'), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets(
      'long_label_does_not_overflow_at_360dp_${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Intl.defaultLocale = locale.languageCode;
        await tester.pumpWidget(
          host(
            highValue: true,
            showError: true,
            locale: locale,
            currency: SupportedCurrency.xof,
          ),
        );
        expect(tester.takeException(), isNull);
        final label = find.textContaining(
          locale == AppL10n.fr ? "J'ai pris connaissance" : 'I am aware',
        );
        expect(label, findsOneWidget);
        expect(tester.getSize(label).height, greaterThan(20));
      },
    );
  }
}
