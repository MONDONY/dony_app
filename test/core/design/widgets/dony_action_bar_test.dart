import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

void main() {
  Widget host(
    Widget child, {
    double width = 320,
    double scale = 1,
    ThemeData? theme,
  }) => MaterialApp(
    theme: theme ?? AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );

  final taps = <String>[];
  setUp(taps.clear);

  DonyActionRow pending({
    String ask = 'Poser une question',
    String refuse = 'Refuser',
    String accept = 'Accepter',
  }) => DonyActionRow(
    secondaryFlex: 2,
    primaryFlex: 3,
    lead: DonyBarAction(
      key: const Key('ask'),
      label: ask,
      iconAsset: 'message-circle',
      onPressed: () => taps.add('ask'),
    ),
    secondary: DonyBarAction(
      key: const Key('refuse'),
      label: refuse,
      variant: DonyButtonVariant.destructiveGhost,
      onPressed: () => taps.add('refuse'),
    ),
    primary: DonyBarAction(
      key: const Key('accept'),
      label: accept,
      iconAsset: 'check',
      variant: DonyButtonVariant.success,
      onPressed: () => taps.add('accept'),
    ),
  );

  double top(WidgetTester t, String key) =>
      t.getTopLeft(find.byKey(Key(key))).dy;
  final row = find.byType(DonyActionRow);

  group('DonyLayout.actionBarGap', () {
    test('iPhone et barre de gestes : 24, plus de marges additionnées', () {
      expect(DonyLayout.actionBarGap(34), 24);
      expect(DonyLayout.actionBarGap(16), 24);
    });
    test('trois boutons Android : toujours au-dessus', () {
      expect(DonyLayout.actionBarGap(48), 56);
    });
    test('sans marge système, ou clavier ouvert : 12', () {
      expect(DonyLayout.actionBarGap(0), 12);
    });
  });

  testWidgets('DonyActionBar : 88 px sur un iPhone, remonte avec le clavier', (
    tester,
  ) async {
    Future<double> height({double padding = 34, double keyboard = 0}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              padding: EdgeInsets.only(bottom: padding),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: DonyActionBar(
                aboveKeyboard: true,
                child: DonyButton(label: 'Payer', onPressed: () {}),
              ),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(DonyActionBar)).height;
    }

    // Filet d'un pixel compris.
    expect(await height(), closeTo(88, 1));
    expect(await height(padding: 0, keyboard: 300), closeTo(376, 1));
  });

  for (final (lang, action) in [
    ('fr', pending()),
    ('en', pending(ask: 'Ask a question', refuse: 'Decline', accept: 'Accept')),
  ]) {
    testWidgets(
      '360 dp, $lang : trois actions sur une ligne, libellés entiers',
      (tester) async {
        await loadAppFonts();
        await tester.pumpWidget(host(action));
        expect(tester.getSize(row).height, 54);
        expectDonyButtonLabelsFit(tester, row);
        await tester.tap(find.byTooltip(action.lead!.label));
        await tester.tap(find.byKey(const Key('refuse')));
        await tester.tap(find.byKey(const Key('accept')));
        expect(taps, ['ask', 'refuse', 'accept']);
      },
    );
  }

  testWidgets('petit écran ou texte agrandi : la question passe dessous avec '
      'son texte, sur deux lignes', (tester) async {
    await loadAppFonts();
    await tester.pumpWidget(host(pending(), scale: 1.3));
    expect(tester.takeException(), isNull);
    expect(find.text('Poser une question'), findsOneWidget);
    expect(top(tester, 'refuse'), top(tester, 'accept'));
    expect(top(tester, 'ask'), greaterThan(top(tester, 'accept')));
    expectDonyButtonLabelsFit(tester, row);
    await tester.tap(find.text('Poser une question'));
    expect(taps, ['ask']);
  });

  testWidgets('très petit écran : chacun sa ligne, le principal en haut', (
    tester,
  ) async {
    await loadAppFonts();
    await tester.pumpWidget(host(pending(), width: 240, scale: 1.3));
    expect(tester.takeException(), isNull);
    expect(top(tester, 'accept'), lessThan(top(tester, 'refuse')));
    expect(top(tester, 'refuse'), lessThan(top(tester, 'ask')));
    expectDonyButtonLabelsFit(tester, row);
  });

  testWidgets("l'icône part avant de changer la disposition", (tester) async {
    await loadAppFonts();
    DonyActionRow two() => DonyActionRow(
      primaryFlex: 1,
      secondary: DonyBarAction(
        label: 'Modifier',
        iconAsset: 'square-pen',
        variant: DonyButtonVariant.secondary,
        onPressed: () {},
      ),
      primary: DonyBarAction(
        label: 'Partager',
        iconAsset: 'share-2',
        onPressed: () {},
      ),
    );
    await tester.pumpWidget(host(two()));
    expect(
      tester.widgetList<DonyButton>(find.byType(DonyButton)).first.iconAsset,
      isNotNull,
    );
    await tester.pumpWidget(host(two(), width: 212));
    expect(tester.getSize(row).height, 54);
    expect(
      tester.widgetList<DonyButton>(find.byType(DonyButton)).first.iconAsset,
      isNull,
    );
    expectDonyButtonLabelsFit(tester, row);
  });

  testWidgets('action éteinte ou en cours : le rond ne répond pas, thème '
      'sombre compris', (tester) async {
    await loadAppFonts();
    await tester.pumpWidget(
      host(
        const DonyActionRow(
          lead: DonyBarAction(
            key: Key('lead'),
            label: 'Précédent',
            iconAsset: 'arrow-left',
            onPressed: null,
          ),
          primary: DonyBarAction(
            label: 'Envoyer',
            onPressed: null,
            isLoading: true,
          ),
        ),
        theme: AppTheme.dark(),
      ),
    );
    expect(
      tester.widget<IconButton>(find.byKey(const Key('lead'))).onPressed,
      isNull,
    );
    expect(tester.getSize(find.byKey(const Key('lead'))), const Size(54, 54));
  });

  testWidgets('wrap enveloppe le bouton construit', (tester) async {
    await tester.pumpWidget(
      host(
        DonyActionRow(
          primary: DonyBarAction(
            label: 'OK',
            onPressed: () {},
            wrap: (button) => KeyedSubtree(key: const Key('w'), child: button),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('w')),
        matching: find.byType(DonyButton),
      ),
      findsOneWidget,
    );
  });
}
