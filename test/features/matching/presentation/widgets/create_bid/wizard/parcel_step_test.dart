import 'dart:ui' show Tristate;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/parcel_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/mock_analytics_backend.dart';

class _MockRepo extends Mock implements BidRepository {}

const _suggestion = AnnouncementGridItemModel(
  id: 'phone',
  label: 'Téléphone',
  unitPriceNet: 10,
  unitPriceDisplay: 10,
);

void main() {
  late BidPhotosCubit photos;
  late ValueNotifier<Set<String>> contents;
  late ValueNotifier<bool> otherSelected;
  late TextEditingController otherCtrl;
  late List<String> haptics;

  setUp(() {
    photos = BidPhotosCubit(
      _MockRepo(),
      makeDisabledAnalytics(MockAnalyticsBackend()),
    );
    contents = ValueNotifier<Set<String>>(<String>{});
    otherSelected = ValueNotifier<bool>(false);
    otherCtrl = TextEditingController();
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        });
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      await photos.close();
      contents.dispose();
      otherSelected.dispose();
      otherCtrl.dispose();
    });
  });

  Widget step({
    List<String> accepted = const ['Vêtements & tissus', 'Documents'],
    List<String> refused = const [],
    List<AnnouncementGridItemModel> suggestions = const [],
    void Function(AnnouncementGridItemModel)? onAdd,
    void Function(AnnouncementGridItemModel)? onDismiss,
    Set<CreateBidField> highlighted = const {},
    int attempt = 0,
    String? otherMessage,
    Locale locale = AppL10n.fr,
    double width = 360,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: BlocProvider<BidPhotosCubit>.value(
            value: photos,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ParcelStep(
                acceptedContents: accepted,
                refusedContents: refused,
                contents: contents,
                otherSelected: otherSelected,
                otherCtrl: otherCtrl,
                gridSuggestions: suggestions,
                currency: 'EUR',
                onAddSuggestion: onAdd ?? (_) {},
                onDismissSuggestion: onDismiss ?? (_) {},
                highlighted: highlighted,
                attempt: attempt,
                otherMessage: otherMessage,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    // flutter_animate (carte de suggestion) : plusieurs images.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Finder chip(String label) => find.byKey(Key('parcel-content-chip-$label'));
  final otherChip = find.byKey(const Key('parcel-content-chip-other'));
  final otherField = find.byKey(const Key('parcel-other-field'));

  group('puces de contenu', () {
    testWidgets('les puces = contenus acceptés puis « Autre »', (tester) async {
      await pump(tester, step());

      expect(find.text('Montrez-nous votre colis'), findsOneWidget);
      expect(find.text("Qu'y a-t-il dedans ?"), findsOneWidget);

      final labels = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'parcel-content-chip-',
            ),
      );
      final keys = tester
          .widgetList(labels)
          .map((w) => (w.key! as ValueKey<String>).value)
          .toList();
      expect(keys, [
        'parcel-content-chip-Vêtements & tissus',
        'parcel-content-chip-Documents',
        'parcel-content-chip-other',
      ]);
      // Libellé traduit pour un type du catalogue, texte libre tel quel.
      expect(find.text('Vêtements & tissus'), findsOneWidget);
      expect(find.text('Autre'), findsOneWidget);
    });

    testWidgets('un libellé libre accepté par le voyageur reste affiché tel '
        'quel', (tester) async {
      await pump(tester, step(accepted: const ['Épices maison']));

      expect(chip('Épices maison'), findsOneWidget);
      expect(find.text('Épices maison'), findsOneWidget);
    });

    testWidgets('toucher une puce la coche (coche visible, état sélectionné '
        'lu), retoucher la décoche', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, step());

      expect(
        find.descendant(
          of: chip('Documents'),
          matching: find.byKey(const Key('parcel-chip-check')),
        ),
        findsNothing,
      );

      await tester.tap(chip('Documents'));
      await tester.pump();

      expect(contents.value, {'Documents'});
      expect(
        find.descendant(
          of: chip('Documents'),
          matching: find.byKey(const Key('parcel-chip-check')),
        ),
        findsOneWidget,
      );
      final selected = tester
          .getSemantics(chip('Documents'))
          .getSemanticsData();
      expect(selected.flagsCollection.isSelected, Tristate.isTrue);
      // Un seul état lu : sélectionné, pas d'interrupteur en plus.
      expect(selected.flagsCollection.isToggled, Tristate.none);

      await tester.tap(chip('Documents'));
      await tester.pump();

      expect(contents.value, isEmpty);
      expect(
        find.descendant(
          of: chip('Documents'),
          matching: find.byKey(const Key('parcel-chip-check')),
        ),
        findsNothing,
      );
      final unselected = tester
          .getSemantics(chip('Documents'))
          .getSemanticsData();
      expect(unselected.flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('plusieurs puces peuvent être cochées ensemble', (
      tester,
    ) async {
      await pump(tester, step());

      await tester.tap(chip('Documents'));
      await tester.tap(chip('Vêtements & tissus'));
      await tester.pump();

      expect(contents.value, {'Documents', 'Vêtements & tissus'});
    });

    testWidgets('une sélection existante (retour à l\'écran) est affichée '
        'cochée', (tester) async {
      contents.value = {'Documents'};
      await pump(tester, step());

      expect(
        find.descendant(
          of: chip('Documents'),
          matching: find.byKey(const Key('parcel-chip-check')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('puces sans débordement à 360 dp, en français et en anglais, '
        'avec un libellé long', (tester) async {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        await pump(
          tester,
          step(
            locale: locale,
            accepted: const [
              'Médicaments traditionnels et compléments alimentaires importés',
              'Documents',
            ],
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(chip('Documents')).height, 44);
      }
    });
  });

  group('« Autre »', () {
    testWidgets('toucher « Autre » affiche « Précisez le contenu »', (
      tester,
    ) async {
      await pump(tester, step());

      expect(otherField, findsNothing);

      await tester.tap(otherChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(otherSelected.value, isTrue);
      expect(otherField, findsOneWidget);
      expect(find.text('Précisez le contenu'), findsOneWidget);
      expect(find.text('Ex. pièces de téléphone, jouets'), findsOneWidget);
      expect(
        find.descendant(
          of: otherChip,
          matching: find.byKey(const Key('parcel-chip-check')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('le texte saisi va dans otherCtrl, retoucher « Autre » '
        'masque le champ', (tester) async {
      await pump(tester, step());
      await tester.tap(otherChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.enterText(otherField, 'pièces de téléphone');
      expect(otherCtrl.text, 'pièces de téléphone');

      await tester.tap(otherChip);
      await tester.pump();

      expect(otherSelected.value, isFalse);
      expect(otherField, findsNothing);
      // Le texte est gardé : recocher « Autre » le retrouve.
      expect(otherCtrl.text, 'pièces de téléphone');
    });

    testWidgets('« Autre » déjà coché au retour : le champ est affiché', (
      tester,
    ) async {
      otherSelected.value = true;
      otherCtrl.text = 'jouets';
      await pump(tester, step());

      expect(otherField, findsOneWidget);
      expect(find.text('jouets'), findsOneWidget);
    });
  });

  group('contenus refusés', () {
    testWidgets('contenu refusé affiché à part et non touchable', (
      tester,
    ) async {
      await pump(
        tester,
        step(accepted: const ['Documents'], refused: const ['Hi-fi']),
      );

      expect(find.text('Refusé par le voyageur'), findsOneWidget);
      expect(find.text('Hi-fi'), findsOneWidget);
      // Pas une puce de choix.
      expect(chip('Hi-fi'), findsNothing);

      await tester.tap(find.text('Hi-fi'));
      await tester.pump();

      expect(contents.value, isEmpty);
    });

    testWidgets('sans contenu refusé : pas de section', (tester) async {
      await pump(tester, step());

      expect(find.text('Refusé par le voyageur'), findsNothing);
    });
  });

  group('suggestion de grille', () {
    testWidgets('carte présente, « Ajouter » appelle onAddSuggestion', (
      tester,
    ) async {
      AnnouncementGridItemModel? added;
      await pump(
        tester,
        step(suggestions: const [_suggestion], onAdd: (i) => added = i),
      );

      expect(
        find.byKey(const ValueKey('grid-suggestion-phone')),
        findsOneWidget,
      );
      await tester.tap(find.text('Ajouter « Téléphone »'));
      await tester.pump();

      expect(added, _suggestion);
    });

    testWidgets('« Non » appelle onDismissSuggestion', (tester) async {
      AnnouncementGridItemModel? dismissed;
      await pump(
        tester,
        step(suggestions: const [_suggestion], onDismiss: (i) => dismissed = i),
      );

      final no = find.text("Mon colis n'en contient pas");
      await tester.ensureVisible(no);
      await tester.pump();
      await tester.tap(no);
      await tester.pump();

      expect(dismissed, _suggestion);
    });

    testWidgets('sans suggestion : pas de carte', (tester) async {
      await pump(tester, step());

      expect(find.byKey(const ValueKey('grid-suggestion-phone')), findsNothing);
    });
  });

  group('champs manquants', () {
    testWidgets('highlighted {photo, content} → deux messages, dans cet '
        'ordre', (tester) async {
      await pump(
        tester,
        step(highlighted: const {CreateBidField.photo, CreateBidField.content}),
      );

      final photo = find.text('Ajoutez une photo du colis');
      final content = find.text('Touchez au moins un contenu');
      expect(photo, findsOneWidget);
      expect(content, findsOneWidget);
      expect(
        tester.getTopLeft(photo).dy,
        lessThan(tester.getTopLeft(content).dy),
      );
      // Rien d'autre n'est signalé.
      expect(find.text('Écrivez ce que contient le colis'), findsNothing);
      expect(find.text('Patientez, la photo s\'envoie'), findsNothing);
    });

    testWidgets('rien de signalé sans highlighted', (tester) async {
      await pump(tester, step());

      expect(find.text('Ajoutez une photo du colis'), findsNothing);
      expect(find.text('Touchez au moins un contenu'), findsNothing);
    });

    testWidgets('photoUploading → message d\'envoi sur le cadre de la photo', (
      tester,
    ) async {
      await pump(
        tester,
        step(highlighted: const {CreateBidField.photoUploading}),
      );

      expect(find.text("Patientez, la photo s'envoie"), findsOneWidget);
      expect(find.text('Ajoutez une photo du colis'), findsNothing);
    });

    testWidgets('otherContent → message sous le champ « Autre »', (
      tester,
    ) async {
      otherSelected.value = true;
      await pump(
        tester,
        step(highlighted: const {CreateBidField.otherContent}),
      );

      final message = find.text('Écrivez ce que contient le colis');
      expect(message, findsOneWidget);
      expect(
        tester.getTopLeft(message).dy,
        greaterThan(tester.getBottomLeft(otherField).dy),
      );
    });

    testWidgets('otherContent + otherMessage → message choisi par l\'écran '
        '(contenu refusé, R11)', (tester) async {
      otherSelected.value = true;
      await pump(
        tester,
        step(
          highlighted: const {CreateBidField.otherContent},
          otherMessage: 'Refusé par le voyageur',
        ),
      );

      expect(find.text('Refusé par le voyageur'), findsOneWidget);
      expect(find.text('Écrivez ce que contient le colis'), findsNothing);
    });

    testWidgets('gridSuggestion → message sous la carte de suggestion', (
      tester,
    ) async {
      await pump(
        tester,
        step(
          suggestions: const [_suggestion],
          highlighted: const {CreateBidField.gridSuggestion},
        ),
      );

      final message = find.text(
        'Indiquez si votre colis contient « Téléphone ».',
      );
      expect(message, findsOneWidget);
      expect(
        tester.getTopLeft(message).dy,
        greaterThan(
          tester
              .getBottomLeft(
                find.byKey(const ValueKey('grid-suggestion-phone')),
              )
              .dy,
        ),
      );
      final borders = tester
          .widgetList<DecoratedBox>(
            find.byKey(const Key('missing-field-border')),
          )
          .where((d) {
            final b = (d.decoration as BoxDecoration).border! as Border;
            return b.top.color == DonyColors.terra500;
          });
      expect(borders, hasLength(1));
    });

    testWidgets('plusieurs champs signalés : une seule vibration, par le '
        'premier', (tester) async {
      await pump(tester, step());
      expect(haptics, isEmpty);

      await pump(
        tester,
        step(
          highlighted: const {CreateBidField.photo, CreateBidField.content},
          attempt: 1,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('photo prête mais contenu manquant : le contenu devient le '
        'champ qui vibre', (tester) async {
      await pump(tester, step());

      await pump(
        tester,
        step(highlighted: const {CreateBidField.content}, attempt: 1),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    });
  });

  group('anglais', () {
    testWidgets('titres, puces et messages traduits', (tester) async {
      otherSelected.value = true;
      await pump(
        tester,
        step(
          locale: AppL10n.en,
          refused: const ['Hi-fi'],
          highlighted: const {
            CreateBidField.photoUploading,
            CreateBidField.content,
            CreateBidField.otherContent,
          },
        ),
      );

      expect(find.text('Show us your parcel'), findsOneWidget);
      expect(find.text('What is inside?'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);
      expect(find.text('Describe the contents'), findsOneWidget);
      expect(find.text('Please wait, the photo is uploading'), findsOneWidget);
      expect(find.text('Tap at least one content type'), findsOneWidget);
      expect(find.text('Write what the parcel contains'), findsOneWidget);
      expect(find.text('Refused by the traveler'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('focus', () {
    testWidgets('« Autre » seul signalé : son champ prend le focus', (
      tester,
    ) async {
      otherSelected.value = true;
      await pump(tester, step());

      await pump(
        tester,
        step(highlighted: const {CreateBidField.otherContent}, attempt: 1),
      );
      await tester.pump(const Duration(milliseconds: 400));

      final field = tester.widget<TextField>(
        find.descendant(of: otherField, matching: find.byType(TextField)),
      );
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testWidgets('toucher « Autre » donne le focus au champ', (tester) async {
      await pump(tester, step());

      await tester.tap(otherChip);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final field = tester.widget<TextField>(
        find.descendant(of: otherField, matching: find.byType(TextField)),
      );
      expect(field.focusNode!.hasFocus, isTrue);
    });
  });

  group('obligatoire et « Autre » unique', () {
    testWidgets('photo et contenu marqués « Obligatoire »', (tester) async {
      await pump(tester, step());

      expect(find.text('Obligatoire'), findsNWidgets(2));
      expect(find.text('Photo du colis'), findsOneWidget);
      expect(find.text('Au moins 1 photo'), findsOneWidget);
      expect(find.textContaining('recommandé'), findsNothing);
    });

    testWidgets('« Autre » refusé par le voyageur : seulement barré', (
      tester,
    ) async {
      await pump(tester, step(refused: ['Autre']));

      expect(otherChip, findsNothing);
      expect(find.text('Autre'), findsOneWidget);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp sans débordement, ${locale.languageCode}', (
        tester,
      ) async {
        await pump(tester, step(locale: locale));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('acceptedContentLabels', () {
    test('« Autre » du voyageur ou du catalogue retiré, casse ignorée', () {
      expect(
        acceptedContentLabels(
          accepted: const ['Livres', 'autre ', 'Autres'],
          catalogLabels: const [],
          refused: const [],
        ),
        ['Livres'],
      );
      expect(
        acceptedContentLabels(
          accepted: null,
          catalogLabels: const ['Livres', 'Autre'],
          refused: const [],
        ),
        ['Livres'],
      );
    });

    test('« Autre » précisé par le voyageur (« Autres tissus ») gardé', () {
      expect(
        acceptedContentLabels(
          accepted: const ['Autres tissus'],
          catalogLabels: const [],
          refused: const [],
        ),
        ['Autres tissus'],
      );
    });

    const catalog = ['Documents', 'Vêtements & tissus', 'Hi-fi'];

    test('liste d\'acceptés fournie : renvoyée sans les refusés, casse '
        'ignorée', () {
      expect(
        acceptedContentLabels(
          accepted: const ['Vêtements', 'HI-FI', 'Livres'],
          catalogLabels: catalog,
          refused: const ['hi-fi'],
        ),
        ['Vêtements', 'Livres'],
      );
    });

    test('liste nulle : repli sur le catalogue sans les refusés '
        '(FLUTTER-8C)', () {
      expect(
        acceptedContentLabels(
          accepted: null,
          catalogLabels: catalog,
          refused: const ['Hi-fi'],
        ),
        ['Documents', 'Vêtements & tissus'],
      );
    });

    test('liste vide : repli sur le catalogue sans les refusés', () {
      expect(
        acceptedContentLabels(
          accepted: const [],
          catalogLabels: catalog,
          refused: const ['DOCUMENTS'],
        ),
        ['Vêtements & tissus', 'Hi-fi'],
      );
    });

    test('l\'ordre est conservé, rien de refusé : liste inchangée', () {
      expect(
        acceptedContentLabels(
          accepted: const ['Z', 'A', 'M'],
          catalogLabels: catalog,
          refused: const [],
        ),
        ['Z', 'A', 'M'],
      );
    });
  });

  testWidgets('« Autre » : 150 caractères au plus, compteur visible', (
    tester,
  ) async {
    otherSelected.value = true;
    await pump(tester, step());

    final field = tester.widget<TextField>(
      find.descendant(of: otherField, matching: find.byType(TextField)),
    );
    expect(field.maxLength, 150);
    expect(find.text('0/150'), findsOneWidget);

    await tester.enterText(otherField, 'x' * 200);
    await tester.pump();
    expect(otherCtrl.text.length, 150);
    expect(find.text('150/150'), findsOneWidget);
  });
}
