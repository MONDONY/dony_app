import 'package:dony/core/design/widgets/dony_chat_composer.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Micro de la barre de saisie (messages vocaux, YADO-2249) : il remplace le
/// bouton d'envoi tant que le champ est vide.
void main() {
  const mic = Key('chat-mic-button');
  const send = Key('chat-send-button');
  const camera = Key('chat-camera-button');

  Widget wrap(Widget child, {Locale locale = AppL10n.fr, double width = 360}) =>
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A6B3C)),
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(width: width, child: child),
          ),
        ),
      );

  late TextEditingController controller;
  late int micTaps;
  late int lockedTaps;
  late int sent;

  setUp(() {
    controller = TextEditingController();
    micTaps = 0;
    lockedTaps = 0;
    sent = 0;
  });

  tearDown(() => controller.dispose());

  Widget composer({bool locked = false, bool withMic = true}) =>
      DonyChatComposer(
        controller: controller,
        hintText: 'Votre message…',
        onSend: () => sent++,
        canSend: (draft) => draft.trim().isNotEmpty,
        attach: DonyComposerAttach(
          onPlus: () {},
          onCamera: () {},
          onLocked: () {},
        ),
        mic: withMic
            ? DonyComposerMic(
                onTap: () => micTaps++,
                onLocked: () => lockedTaps++,
                locked: locked,
              )
            : null,
      );

  testWidgets('champ vide : le micro prend la place du bouton d’envoi', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(composer()));

    expect(find.byKey(mic), findsOneWidget);
    expect(find.byKey(send), findsNothing);
    expect(find.bySemanticsLabel('Message vocal'), findsOneWidget);
  });

  testWidgets('un texte saisi ramène l’envoi, effacé le micro revient', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(composer()));

    await tester.enterText(
      find.byKey(const Key('chat-composer-field')),
      'Salut',
    );
    await tester.pump();
    expect(find.byKey(send), findsOneWidget);
    expect(find.byKey(mic), findsNothing);

    await tester.enterText(find.byKey(const Key('chat-composer-field')), '');
    await tester.pump();
    expect(find.byKey(mic), findsOneWidget);
    expect(find.byKey(send), findsNothing);
  });

  testWidgets('le tap sur le micro lance l’enregistrement', (tester) async {
    await tester.pumpWidget(wrap(composer()));

    await tester.tap(find.byKey(mic));

    expect(micTaps, 1);
    expect(lockedTaps, 0);
  });

  testWidgets('micro grisé : le tap explique au lieu d’enregistrer', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(composer(locked: true)));

    expect(
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byKey(mic),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      0.4,
    );
    expect(
      find.bySemanticsLabel('Messages vocaux indisponibles pour le moment'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(mic));

    expect(micTaps, 0);
    expect(lockedTaps, 1);
  });

  testWidgets('sans micro (support, fonction éteinte) : l’envoi reste seul', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(composer(withMic: false)));

    expect(find.byKey(mic), findsNothing);
    expect(find.byKey(send), findsOneWidget);
  });

  testWidgets('l’appareil photo reste à droite du champ avec le micro', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(composer()));

    expect(find.byKey(camera), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(camera)).dx,
      lessThan(tester.getCenter(find.byKey(mic)).dx),
    );
  });

  for (final lang in [AppL10n.fr, AppL10n.en]) {
    testWidgets(
      '360 dp en ${lang.languageCode} : aucun débordement, zone 44 pt',
      (tester) async {
        await tester.pumpWidget(wrap(composer(), locale: lang));

        expect(tester.takeException(), isNull);
        final size = tester.getSize(find.byKey(mic));
        expect(size.width, 44);
        expect(size.height, 44);
      },
    );
  }
}
