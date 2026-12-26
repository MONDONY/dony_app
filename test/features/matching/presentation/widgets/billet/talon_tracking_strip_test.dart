import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/tracking_actions.dart';
import 'package:dony/features/matching/presentation/widgets/billet/talon_tracking_strip.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/app_fonts.dart';
import '../../../../../helpers/l10n_test_helpers.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(
        body: TalonTrackingStrip(trackingNumber: 'DON-3TSTR9VH'),
      ),
    ),
  );
}

void main() {
  testWidgets('affiche le numéro de suivi', (tester) async {
    await _pump(tester);
    expect(find.text('DON-3TSTR9VH'), findsOneWidget);
  });

  testWidgets('aucun trait au-dessus du numéro : la bande est seule dans sa '
      'carte', (tester) async {
    await _pump(tester);
    final borders = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(TalonTrackingStrip),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.border)
        .whereType<Border>()
        .where((border) => border.top.width > 0 && border.top != border.bottom);
    expect(borders, isEmpty);
  });

  testWidgets('le bouton Copier place le numéro dans le presse-papier', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _pump(tester);
    await tester.tap(find.byKey(const Key('talon-copy-button')));
    await tester.pump();
    expect(copied, 'DON-3TSTR9VH');
  });

  testWidgets('le bouton Partager est présent', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('talon-share-button')), findsOneWidget);
  });

  group('partage', () {
    late List<Map<Object?, Object?>> shares;

    setUp(() {
      shares = [];
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            shares.add(call.arguments as Map<Object?, Object?>);
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });
    });

    testWidgets('avec un jeton, le texte partagé porte le lien de suivi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: TalonTrackingStrip(
              trackingNumber: 'DON-3TSTR9VH',
              trackingToken: 'tok-talon',
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('talon-share-button')));
      await tester.pump();

      expect(shares, hasLength(1));
      final text = shares.single['text'] as String;
      expect(text, contains('DON-3TSTR9VH'));
      expect(text, contains(trackingPublicUrl('tok-talon')));
    });

    testWidgets('sans jeton, le numéro seul est partagé', (tester) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('talon-share-button')));
      await tester.pump();

      expect(shares, hasLength(1));
      expect(shares.single['text'], 'Suivez mon colis Yadony #DON-3TSTR9VH');
    });

    testWidgets('en anglais : sans jeton, texte partagé traduit', (
      tester,
    ) async {
      useEnglish();
      await _pump(tester);

      await tester.tap(find.byKey(const Key('talon-share-button')));
      await tester.pump();

      expect(shares, hasLength(1));
      expect(shares.single['text'], 'Track my Yadony parcel #DON-3TSTR9VH');
    });
  });

  group('traductions', () {
    testWidgets('en anglais : étiquette "TRACKING NUMBER"', (tester) async {
      useEnglish();
      await _pump(tester);
      expect(find.text('Tracking number'), findsOneWidget);
      expect(find.text('Numéro de suivi'), findsNothing);
    });
  });

  // Recette « remise et livraison confirmées » (Redmi, 360 dp) : le numéro
  // s'affichait « DON-MZ3DWW… ». Vraies polices, largeur réelle du talon sur
  // la fiche du colis à 360 dp : 360 - 2 x 20 (marges de la page) - 2 x 16
  // (marge intérieure du talon) - 2 (bordure de la carte).
  group('numéro complet à 360 dp', () {
    const stripWidthAt360 = 286.0;

    setUpAll(loadAppFonts);

    Future<void> pumpAt360(
      WidgetTester tester, {
      required Locale locale,
      required String number,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(textScale),
            ),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: stripWidthAt360,
                  child: TalonTrackingStrip(trackingNumber: number),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Lignes occupées par le numéro (tops distincts de ses boîtes).
    int numberLines(WidgetTester tester, String number) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('talon-tracking-number')),
          matching: find.byType(RichText),
        ),
      );
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: number.length),
      );
      return boxes.map((b) => b.top.round()).toSet().length;
    }

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final number in ['DON-MZ3DWWWF', 'DON-3TSTR9VH']) {
        testWidgets('${locale.languageCode} : $number en entier, sur une '
            'ligne', (tester) async {
          await pumpAt360(tester, locale: locale, number: number);

          expect(tester.takeException(), isNull);
          final text = tester.widget<Text>(
            find.byKey(const Key('talon-tracking-number')),
          );
          expect(text.data, number);
          expect(text.maxLines, isNull);
          expect(text.overflow, isNot(TextOverflow.ellipsis));
          expect(numberLines(tester, number), 1);
        });
      }

      testWidgets('${locale.languageCode} : en grand texte, le numéro passe '
          'à la ligne sans se couper', (tester) async {
        await pumpAt360(
          tester,
          locale: locale,
          number: 'DON-MZ3DWWWF',
          textScale: 1.6,
        );

        expect(tester.takeException(), isNull);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('talon-tracking-number')),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(find.byKey(const Key('talon-copy-button')), findsOneWidget);
        expect(find.byKey(const Key('talon-share-button')), findsOneWidget);
      });
    }
  });

  testWidgets('libellé « Numéro de suivi » et aide : public, pas un code de '
      'remise (FLUTTER-J2)', (tester) async {
    await _pump(tester);
    expect(find.text('Numéro de suivi'), findsOneWidget);
    expect(
      find.text(
        'Identifiant public du colis, ce n\'est pas un code de remise.',
      ),
      findsOneWidget,
    );
  });
}
