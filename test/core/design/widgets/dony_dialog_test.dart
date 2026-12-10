import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/l10n_test_helpers.dart';

Widget _harness({
  String? cancelLabel,
  bool showCancel = true,
  required void Function(bool?) onResult,
}) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          final r = await DonyDialog.show(
            context,
            title: 'Titre',
            message: 'Message',
            confirmLabel: 'Oui',
            cancelLabel: cancelLabel,
            showCancel: showCancel,
          );
          onResult(r);
        },
        child: const Text('ouvrir'),
      ),
    ),
  ),
);

/// Harness sans aucun libellé : vérifie les défauts résolus par [DonyDialog]
/// lui-même (`commonConfirm`/`commonCancel`), jamais surchargés ici.
Widget _defaultsHarness({required void Function(bool?) onResult}) =>
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final r = await DonyDialog.show(
                context,
                title: 'Titre',
                message: 'Message',
              );
              onResult(r);
            },
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('fenêtre arrondie comme les cartes', (tester) async {
    await tester.pumpWidget(_harness(onResult: (_) {}));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    final shape =
        tester.widget<Dialog>(find.byType(Dialog)).shape!
            as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(DonyRadius.card));
  });

  testWidgets('deux boutons par défaut : le secondaire rend false', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      _harness(cancelLabel: 'Non', onResult: (r) => result = r),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    // Nouveau style (lot 3a) : le secondaire est un FilledButton bleu clair,
    // sans contour, plus un OutlinedButton.
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsNWidgets(2));
    final cancel = find.widgetWithText(FilledButton, 'Non');
    final cs = Theme.of(tester.element(cancel)).colorScheme;
    final style = tester.widget<FilledButton>(cancel).style!;
    expect(style.backgroundColor!.resolve({}), cs.primaryContainer);
    expect(style.foregroundColor!.resolve({}), cs.primary);
    expect(style.side?.resolve({}), isNull);

    await tester.tap(find.text('Non'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('showCancel: false : un seul bouton, qui rend true', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      _harness(showCancel: false, onResult: (r) => result = r),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.text('Oui'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets(
    'sans confirmLabel/cancelLabel : les défauts français sont affichés',
    (tester) async {
      await tester.pumpWidget(_defaultsHarness(onResult: (_) {}));
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Confirmer'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    },
  );

  testWidgets(
    'sans confirmLabel/cancelLabel, en anglais : les défauts sont traduits',
    (tester) async {
      useEnglish();
      await tester.pumpWidget(_defaultsHarness(onResult: (_) {}));
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    },
  );

  testWidgets('confirmDiscard affiche le texte français par défaut', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await DonyDialog.confirmDiscard(context);
              },
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
    expect(find.text('Quitter'), findsOneWidget);
    expect(find.text('Continuer la saisie'), findsOneWidget);

    await tester.tap(find.text('Quitter'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('confirmDiscard en anglais', (tester) async {
    useEnglish();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => DonyDialog.confirmDiscard(context),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Leave without saving?'), findsOneWidget);
    expect(find.text('Leave'), findsOneWidget);
    expect(find.text('Keep editing'), findsOneWidget);
  });

  group('confirmExitWithDraft', () {
    Future<DraftExitChoice?> open(WidgetTester tester, String tap) async {
      DraftExitChoice? result;
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await DonyDialog.confirmExitWithDraft(context);
                  done = true;
                },
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(tap)));
      await tester.pumpAndSettle();
      expect(done, isTrue);
      return result;
    }

    testWidgets('textes français et trois issues', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => DonyDialog.confirmExitWithDraft(context),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Garder votre saisie ?'), findsOneWidget);
      expect(find.text('Enregistrer le brouillon'), findsOneWidget);
      expect(find.text('Quitter sans enregistrer'), findsOneWidget);
      expect(find.text('Continuer la saisie'), findsOneWidget);
    });

    testWidgets('Enregistrer rend save', (tester) async {
      expect(await open(tester, 'draft-exit-save'), DraftExitChoice.save);
    });

    testWidgets('Quitter sans enregistrer rend discard', (tester) async {
      expect(await open(tester, 'draft-exit-discard'), DraftExitChoice.discard);
    });

    testWidgets('Continuer la saisie rend null', (tester) async {
      expect(await open(tester, 'draft-exit-stay'), isNull);
    });

    testWidgets('en anglais', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => DonyDialog.confirmExitWithDraft(context),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('Keep what you entered?'), findsOneWidget);
      expect(find.text('Save draft'), findsOneWidget);
      expect(find.text('Leave without saving'), findsOneWidget);
    });
  });

  group('360 dp : libellés sur une ligne, boutons empilés si trop longs', () {
    Future<void> open360(
      WidgetTester tester, {
      required String confirm,
      required String cancel,
    }) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => DonyDialog.show(
                  context,
                  title: 'Titre',
                  confirmLabel: confirm,
                  cancelLabel: cancel,
                  variant: DonyDialogVariant.destructive,
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
    }

    double height(WidgetTester tester, String label) => tester
        .getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        )
        .height;

    for (final (confirm, cancel) in [
      ('Se déconnecter', 'Annuler'),
      ('Sign out', 'Cancel'),
      ('Se déconnecter de tous mes appareils', 'Annuler'),
    ]) {
      testWidgets('« $confirm » / « $cancel » : une ligne, sans exception', (
        tester,
      ) async {
        await open360(tester, confirm: confirm, cancel: cancel);
        expect(tester.takeException(), isNull);
        final text = tester.widget<Text>(find.text(confirm));
        expect(text.maxLines, 1);
        expect(text.style?.fontSize, isNull);
        // Hauteur normale : pas de libellé sur plusieurs lignes.
        expect(height(tester, confirm), lessThan(60));
        expect(height(tester, cancel), lessThan(60));
      });
    }

    testWidgets('libellé long : empilés, principal en haut, pleine largeur', (
      tester,
    ) async {
      await open360(
        tester,
        confirm: 'Se déconnecter de tous mes appareils',
        cancel: 'Annuler',
      );
      final confirmRect = tester.getRect(
        find.widgetWithText(
          FilledButton,
          'Se déconnecter de tous mes appareils',
        ),
      );
      final cancelRect = tester.getRect(
        find.widgetWithText(FilledButton, 'Annuler'),
      );
      expect(confirmRect.bottom, lessThanOrEqualTo(cancelRect.top));
      expect(confirmRect.width, cancelRect.width);
    });

    testWidgets('libellés courts : côte à côte', (tester) async {
      await open360(tester, confirm: 'Oui', cancel: 'Non');
      final confirmRect = tester.getRect(
        find.widgetWithText(FilledButton, 'Oui'),
      );
      final cancelRect = tester.getRect(
        find.widgetWithText(FilledButton, 'Non'),
      );
      expect(confirmRect.top, cancelRect.top);
    });
  });
}
