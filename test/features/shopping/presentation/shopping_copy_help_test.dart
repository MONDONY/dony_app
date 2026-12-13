import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_help.dart';
import 'package:dony/features/support/bloc/support_contact_cubit.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';

class _MockSupportCubit extends MockCubit<SupportContactState>
    implements SupportContactCubit {}

const _number = '+33612345678';

void main() {
  setUpAll(loadAppFonts);

  late _MockSupportCubit cubit;

  setUp(() {
    cubit = _MockSupportCubit();
    whenListen(
      cubit,
      const Stream<SupportContactState>.empty(),
      initialState: const SupportContactState(
        status: SupportContactStatus.ready,
        whatsappNumber: _number,
      ),
    );
    when(
      () => cubit.openWhatsApp(
        message: any(named: 'message'),
        source: any(named: 'source'),
      ),
    ).thenAnswer((_) async => true);
  });

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 1800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            // Même retrait qu'une carte de la fiche : page + carte.
            padding: const EdgeInsets.all(DonySpacing.base * 2),
            child: ShoppingCopyHelp(cubit: cubit),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('consigne, schéma des champs et « Besoin d’aide ? »', (
    tester,
  ) async {
    await pump(tester);

    expect(
      find.text(
        'Collez chaque ligne dans le champ de même nom chez le marchand.',
      ),
      findsOneWidget,
    );
    for (final field in ['Nom', 'Adresse', 'Code postal', 'Ville']) {
      // Une fois côté Yadony, une fois côté marchand.
      expect(find.text(field), findsNWidgets(2), reason: field);
    }
    expect(find.text('Téléphone'), findsNWidgets(2));
    expect(find.text('Sur Yadony'), findsOneWidget);
    expect(find.text('Chez le marchand'), findsOneWidget);
    expect(find.text("Besoin d'aide ?"), findsOneWidget);
    // Le numéro du support n'est jamais affiché.
    expect(find.textContaining('+33'), findsNothing);
    expect(find.textContaining('612345678'), findsNothing);
  });

  testWidgets('« Besoin d’aide ? » ouvre le support WhatsApp existant', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text("Besoin d'aide ?"));
    await tester.pump();

    final message =
        verify(
              () => cubit.openWhatsApp(
                message: captureAny(named: 'message'),
                source: 'shopping_copy_help',
              ),
            ).captured.single
            as String;
    // Message pré-rempli sans adresse ni nom.
    expect(message, contains("j'ai besoin d'aide"));
  });

  testWidgets('numéro du support non réglé : pas de lien, la consigne reste', (
    tester,
  ) async {
    whenListen(
      cubit,
      const Stream<SupportContactState>.empty(),
      initialState: const SupportContactState(
        status: SupportContactStatus.hidden,
      ),
    );
    await pump(tester);
    expect(find.text("Besoin d'aide ?"), findsNothing);
    expect(
      find.text(
        'Collez chaque ligne dans le champ de même nom chez le marchand.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sans support enregistré dans l’app : aucun plantage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ShoppingCopyHelp()),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text("Besoin d'aide ?"), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : rien ne déborde', (
      tester,
    ) async {
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
    });

    testWidgets('360 dp ${locale.languageCode}, largeur réelle de la carte '
        '« Livrer chez » : chaque champ du schéma tient sur une ligne', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360 * 3, 1800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              // Marge de la fiche à 360 dp (DonyLayout.hPadding = 20) puis
              // retrait de la carte « Livrer chez » (DonySpacing.base).
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.lg + DonySpacing.base,
              ),
              child: ShoppingCopyHelp(cubit: cubit),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(locale);
      final fields = [
        l.shoppingCopyFieldName,
        l.shoppingCopyFieldAddress,
        l.shoppingCopyFieldPostalCode,
        l.shoppingCopyFieldCity,
        l.shoppingPhoneLabel,
      ];
      // Hauteur d'une ligne de la même police : celle du champ le plus court.
      final oneLine = tester.getSize(find.text(l.shoppingCopyFieldCity).first);
      for (final field in fields) {
        for (final element in find.text(field).evaluate()) {
          final size = (element.renderObject! as RenderBox).size;
          expect(size.height, oneLine.height, reason: '« $field » coupé');
        }
      }
    });
  }
}
