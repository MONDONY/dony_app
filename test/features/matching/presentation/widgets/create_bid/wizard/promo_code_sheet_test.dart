import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/promo_code_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/l10n_test_helpers.dart';

void main() {
  late TextEditingController ctrl;
  late ValueNotifier<String?> error;
  late ValueNotifier<bool> loading;
  late ValueNotifier<String?> applied;
  late ValueNotifier<String?> info;
  late int applies;

  setUp(() {
    ctrl = TextEditingController();
    error = ValueNotifier(null);
    loading = ValueNotifier(false);
    applied = ValueNotifier(null);
    info = ValueNotifier(null);
    applies = 0;
    DonySnackbar.clearDedup();
    addTearDown(() {
      ctrl.dispose();
      error.dispose();
      loading.dispose();
      applied.dispose();
      info.dispose();
    });
  });

  Widget app({Locale locale = AppL10n.fr}) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => PromoCodeSheet.show(
            context,
            ctrl: ctrl,
            error: error,
            loading: loading,
            appliedLabel: applied,
            info: info,
            onApply: () => applies++,
          ),
          child: const Text('ouvrir'),
        ),
      ),
    ),
  );

  Future<void> open(WidgetTester tester, {Locale locale = AppL10n.fr}) async {
    await tester.pumpWidget(app(locale: locale));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  final footer = find.byKey(const Key('donyBottomSheetFooter'));

  testWidgets('« + Code promo » ouvre la sheet, « Appliquer » est dans '
      'stickyBottom', (tester) async {
    await open(tester);

    expect(find.byKey(const Key('promo-code-field')), findsOneWidget);
    expect(
      find.descendant(of: footer, matching: find.text('Appliquer')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: footer,
        matching: find.byKey(const Key('promo-code-field')),
      ),
      findsNothing,
    );

    await tester.enterText(find.byKey(const Key('promo-code-field')), 'abc');
    expect(ctrl.text, 'abc');
    await tester.tap(find.text('Appliquer'));
    await tester.pump();
    expect(applies, 1);
  });

  testWidgets('refus ou code sans effet : dit sous le champ, la feuille reste '
      'ouverte', (tester) async {
    await open(tester);

    error.value = 'Code inconnu';
    await tester.pump();
    expect(find.text('Code inconnu'), findsOneWidget);

    error.value = null;
    info.value = 'Ne change rien';
    await tester.pumpAndSettle();
    expect(find.text('Code inconnu'), findsNothing);
    expect(find.text('Ne change rien'), findsOneWidget);
    expect(find.byKey(const Key('promo-code-field')), findsOneWidget);
  });

  testWidgets('code accepté : la feuille se ferme et un message le confirme en '
      'haut', (tester) async {
    await open(tester);
    applied.value = '-5 % sur les frais';
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promo-code-field')), findsNothing);
    expect(find.text('Code promo appliqué'), findsOneWidget);
    expect(find.text('-5 % sur les frais'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Code promo appliqué'), findsNothing);
  });

  testWidgets('devis en cours : bouton en chargement, inactif', (tester) async {
    await open(tester);
    loading.value = true;
    await tester.pump();

    final button = tester.widget<DonyButton>(
      find.descendant(of: footer, matching: find.byType(DonyButton)),
    );
    expect(button.isLoading, isTrue);
    expect(button.onPressed, isNull);
  });

  testWidgets('fermer la sheet ne dispose pas le contrôleur', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const Key('promo-code-field')), 'X');
    Navigator.of(
      tester.element(find.byKey(const Key('promo-code-field'))),
    ).pop();
    await tester.pumpAndSettle();
    // Toujours utilisable : il vit dans le State de l'écran.
    ctrl.text = 'Y';
    expect(ctrl.text, 'Y');
  });

  testWidgets('en anglais : Apply', (tester) async {
    enableEnglish();
    await open(tester, locale: AppL10n.en);
    expect(find.text('Apply'), findsOneWidget);
  });
}
