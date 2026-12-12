import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_nav_bar.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_wizard_scaffold.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/recipient_step.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/app_fonts.dart';

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeRecipientEvent()));

  late _MockRecipientBloc bloc;
  late RecipientSectionController recipient;
  late TextEditingController nameCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController valueCtrl;
  late ValueNotifier<bool> customs;
  late ValueNotifier<bool> yadony;
  late int sheetCalls;
  late Future<DesignatedUser?> Function() sheetAnswer;

  setUp(() {
    bloc = _MockRecipientBloc();
    when(() => bloc.state).thenReturn(const RecipientState());
    final repo = _MockInvitationRepo();
    when(() => repo.parcelDesignationOffered).thenReturn(true);
    if (getIt.isRegistered<RecipientInvitationRepository>()) {
      getIt.unregister<RecipientInvitationRepository>();
    }
    getIt.registerSingleton<RecipientInvitationRepository>(repo);
    recipient = RecipientSectionController();
    nameCtrl = TextEditingController();
    phoneCtrl = TextEditingController();
    valueCtrl = TextEditingController();
    customs = ValueNotifier<bool>(false);
    yadony = ValueNotifier<bool>(false);
    sheetCalls = 0;
    sheetAnswer = () async => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      getIt.unregister<RecipientInvitationRepository>();
      recipient.dispose();
      nameCtrl.dispose();
      phoneCtrl.dispose();
      valueCtrl.dispose();
      customs.dispose();
      yadony.dispose();
    });
  });

  /// Comme l'écran : `highValue` est relu à chaque frappe dans la valeur.
  Widget stepBody({
    Set<CreateBidField> highlighted = const {},
    int attempt = 0,
  }) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: valueCtrl,
    builder: (context, value, _) {
      final amount = readParcelValue(value.text, SupportedCurrency.eur);
      return RecipientStep(
        recipient: recipient,
        nameCtrl: nameCtrl,
        phoneCtrl: phoneCtrl,
        valueCtrl: valueCtrl,
        currency: SupportedCurrency.eur,
        highValue:
            amount != null && isHighValueParcel(amount, SupportedCurrency.eur),
        customsAccepted: customs,
        yadonyAccount: yadony,
        highlighted: highlighted,
        attempt: attempt,
        createRecipientBloc: () => bloc,
        openDesignateSheet: (_) {
          sheetCalls++;
          return sheetAnswer();
        },
      );
    },
  );

  Widget app(Widget home, {Locale locale = AppL10n.fr}) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Widget step({
    Set<CreateBidField> highlighted = const {},
    int attempt = 0,
    Locale locale = AppL10n.fr,
  }) => app(
    Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: stepBody(highlighted: highlighted, attempt: attempt),
      ),
    ),
    locale: locale,
  );

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  final yadonyCard = find.byKey(const Key('recipient-yadony-card'));
  final nameField = find.byKey(const Key('recipient-step-name-field'));
  final phoneField = find.byKey(const Key('recipient-step-phone-field'));
  final valueField = find.byKey(const Key('recipient-step-value-field'));

  Finder richText(String text) => find.textContaining(text, findRichText: true);

  group('compte Yadony', () {
    testWidgets('cocher « compte Yadony » ouvre la recherche ; fermer sans '
        'choix décoche', (tester) async {
      final answer = Completer<DesignatedUser?>();
      sheetAnswer = () => answer.future;
      await pump(tester, step());

      expect(find.text('Qui reçoit le colis ?'), findsOneWidget);
      expect(find.text('Le destinataire a un compte Yadony'), findsOneWidget);
      expect(
        find.text('Cochez pour le choisir par son identifiant.'),
        findsOneWidget,
      );

      await tester.tap(yadonyCard);
      await tester.pump();
      expect(sheetCalls, 1);
      expect(yadony.value, isTrue);
      expect(
        find.text('Il suit le colis dans son app et confirme la réception.'),
        findsOneWidget,
      );

      answer.complete(null);
      await tester.pump();
      await tester.pump();
      expect(yadony.value, isFalse);
      expect(recipient.username, isNull);
      expect(nameField, findsOneWidget);
    });

    testWidgets('compte choisi → DesignatedUserCard, nom et téléphone '
        'masqués', (tester) async {
      sheetAnswer = () async => const DesignatedUser('awa.diallo');
      nameCtrl.text = 'Awa';
      await pump(tester, step());
      expect(nameField, findsOneWidget);
      expect(phoneField, findsOneWidget);
      expect(find.text('Choisir dans mes destinataires'), findsOneWidget);

      await tester.tap(yadonyCard);
      await tester.pump();
      await tester.pump();

      expect(yadony.value, isTrue);
      expect(recipient.username, 'awa.diallo');
      expect(find.byType(DesignatedUserCard), findsOneWidget);
      expect(find.text('@awa.diallo'), findsOneWidget);
      expect(nameField, findsNothing);
      expect(phoneField, findsNothing);
      expect(find.text('Choisir dans mes destinataires'), findsNothing);
      expect(nameCtrl.text, isEmpty);
    });

    testWidgets('décocher efface le compte choisi', (tester) async {
      sheetAnswer = () async => const DesignatedUser('awa.diallo');
      await pump(tester, step());
      await tester.tap(yadonyCard);
      await tester.pump();
      await tester.pump();
      expect(recipient.username, 'awa.diallo');

      await tester.tap(yadonyCard);
      await tester.pump();

      expect(sheetCalls, 1);
      expect(yadony.value, isFalse);
      expect(recipient.username, isNull);
      expect(find.byType(DesignatedUserCard), findsNothing);
      expect(nameField, findsOneWidget);
    });

    testWidgets('« Changer » rouvre la recherche', (tester) async {
      sheetAnswer = () async => const DesignatedUser('awa.diallo');
      await pump(tester, step());
      await tester.tap(yadonyCard);
      await tester.pump();
      await tester.pump();

      sheetAnswer = () async => const DesignatedUser('moussa');
      await tester.tap(
        find.descendant(
          of: find.byType(DesignatedUserCard),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(sheetCalls, 2);
      expect(recipient.username, 'moussa');
      expect(yadony.value, isTrue);
    });
  });

  group('valeur et douane', () {
    testWidgets('valeur 120 → encart sans paragraphe grande valeur, avec '
        'le risque de saisie et sa case', (tester) async {
      await pump(tester, step());
      await tester.enterText(valueField, '120');
      await tester.pump();

      expect(find.text('Valeur estimée du colis'), findsOneWidget);
      expect(find.text("Prix d'achat ou de remplacement"), findsOneWidget);
      expect(richText('Colis de grande valeur.'), findsNothing);
      expect(find.textContaining('quelle que soit sa valeur'), findsOneWidget);
      expect(
        find.text(
          "J'ai pris connaissance du risque de saisie douanière, je signe & "
          "j'accepte",
        ),
        findsOneWidget,
      );
    });

    testWidgets('valeur 800 → paragraphe « Colis de grande valeur. » et case '
        'risque de saisie', (tester) async {
      await pump(tester, step());
      await tester.enterText(valueField, '800');
      await tester.pump();

      expect(richText('Colis de grande valeur.'), findsOneWidget);
      expect(
        find.text(
          "J'ai pris connaissance du risque de saisie douanière, je signe & "
          "j'accepte",
        ),
        findsOneWidget,
      );
    });

    testWidgets('800 signé puis 120 → case décochée', (tester) async {
      await pump(tester, step());
      await tester.enterText(valueField, '800');
      await tester.pump();
      final box = find.descendant(
        of: find.byType(CustomsNoticeCard),
        matching: find.byType(Checkbox),
      );
      await tester.ensureVisible(box);
      await tester.pump();
      await tester.tap(box);
      await tester.pump();
      expect(customs.value, isTrue);

      await tester.enterText(valueField, '120');
      await tester.pump();
      // Décochée après l'image, jamais pendant le build.
      await tester.pump();

      expect(customs.value, isFalse);
      expect(
        tester
            .widget<Checkbox>(
              find.descendant(
                of: find.byType(CustomsNoticeCard),
                matching: find.byType(Checkbox),
              ),
            )
            .value,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('accessibilité', () {
    testWidgets('chaque champ porte son libellé visible', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, step());

      expect(find.bySemanticsLabel('Prénom et nom'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Téléphone, il recevra le code de retrait'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Valeur estimée du colis'), findsOneWidget);
      handle.dispose();
    });

    EditableText editable(WidgetTester tester, Finder field) =>
        tester.widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );

    testWidgets('toucher le bord gauche de la ligne de valeur donne le focus '
        'au montant', (tester) async {
      await pump(tester, step());
      final label = find.text('Valeur estimée du colis');
      await tester.tapAt(tester.getRect(label).centerLeft + const Offset(2, 0));
      await tester.pump();

      expect(editable(tester, valueField).focusNode.hasFocus, isTrue);
    });

    testWidgets('toucher le libellé d\'une ligne de contact donne le focus à '
        'son champ', (tester) async {
      await pump(tester, step());
      await tester.tap(find.text('Prénom et nom'));
      await tester.pump();
      expect(editable(tester, nameField).focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Téléphone, il recevra le code de retrait'));
      await tester.pump();
      expect(editable(tester, phoneField).focusNode.hasFocus, isTrue);
    });
  });

  group('champs manquants', () {
    List<DecoratedBox> activeBorders(WidgetTester tester) => tester
        .widgetList<DecoratedBox>(find.byKey(const Key('missing-field-border')))
        .where((b) {
          final border = (b.decoration as BoxDecoration).border! as Border;
          return border.top.color == DonyColors.terra500;
        })
        .toList();

    testWidgets('{recipientName, parcelValue, customs} → trois messages et '
        'trois contours orange', (tester) async {
      await pump(tester, step());
      await pump(
        tester,
        step(
          highlighted: {
            CreateBidField.recipientName,
            CreateBidField.parcelValue,
            CreateBidField.customs,
          },
          attempt: 1,
        ),
      );

      expect(find.text('Indiquez le prénom et le nom'), findsOneWidget);
      expect(find.text('Indiquez la valeur estimée du colis'), findsOneWidget);
      expect(find.text('Cochez la case pour continuer.'), findsOneWidget);
      expect(find.text('Indiquez le numéro de téléphone'), findsNothing);
      expect(activeBorders(tester), hasLength(3));
    });

    testWidgets('téléphone vide, puis invalide', (tester) async {
      await pump(
        tester,
        step(highlighted: {CreateBidField.recipientPhone}, attempt: 1),
      );
      expect(find.text('Indiquez le numéro de téléphone'), findsOneWidget);

      await pump(
        tester,
        step(highlighted: {CreateBidField.recipientPhoneInvalid}, attempt: 2),
      );
      expect(
        find.text(
          "Numéro invalide : ajoutez l'indicatif du pays (ex. +221 77 123 45 "
          '67).',
        ),
        findsOneWidget,
      );
      expect(activeBorders(tester), hasLength(1));
    });

    testWidgets('compte Yadony coché sans compte choisi → message et contour '
        'sur la carte', (tester) async {
      yadony.value = true;
      await pump(
        tester,
        step(highlighted: {CreateBidField.recipientAccount}, attempt: 1),
      );

      expect(find.text('Choisissez le compte du destinataire'), findsOneWidget);
      expect(activeBorders(tester), hasLength(1));
      // Compte coché, aucun choisi : ni champs ni carte du compte.
      expect(nameField, findsNothing);
      expect(find.byType(DesignatedUserCard), findsNothing);
    });

    testWidgets('seul le premier champ signalé prend le focus', (tester) async {
      await pump(tester, step());
      await pump(
        tester,
        step(
          highlighted: {
            CreateBidField.recipientPhone,
            CreateBidField.parcelValue,
          },
          attempt: 1,
        ),
      );
      await tester.pump();

      final phone = tester.widget<EditableText>(
        find.descendant(of: phoneField, matching: find.byType(EditableText)),
      );
      final value = tester.widget<EditableText>(
        find.descendant(of: valueField, matching: find.byType(EditableText)),
      );
      expect(phone.focusNode.hasFocus, isTrue);
      expect(value.focusNode.hasFocus, isFalse);
    });
  });

  group('390 × 844', () {
    setUpAll(loadAppFonts);

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('valeur 800 : le bas de l\'encart douane est dans l\'écran '
          'sans défiler, ${locale.languageCode}', (tester) async {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        valueCtrl.text = '800';
        await tester.pumpWidget(
          app(
            CreateBidWizardScaffold(
              step: CreateBidStep.recipient,
              routeLabel: 'Paris → Dakar',
              onClose: () {},
              onBack: () {},
              body: stepBody(),
              bottom: CreateBidNavBar(
                step: CreateBidStep.recipient,
                onNext: () {},
                onPrevious: () {},
                showMissingHint: false,
              ),
            ),
            locale: locale,
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }

        expect(tester.takeException(), isNull);
        expect(
          richText(
            locale == AppL10n.fr
                ? 'Colis de grande valeur.'
                : 'High-value parcel.',
          ),
          findsOneWidget,
        );
        final barTop = tester
            .getTopLeft(find.byKey(const Key('step-wizard-bottom-bar')))
            .dy;
        expect(
          tester.getBottomLeft(find.byType(CustomsNoticeCard)).dy,
          lessThan(barTop),
        );
      });
    }

    testWidgets('360 dp, erreurs partout : aucun débordement', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        await tester.pumpWidget(
          step(
            locale: locale,
            highlighted: {
              CreateBidField.recipientName,
              CreateBidField.recipientPhone,
              CreateBidField.parcelValue,
              CreateBidField.customs,
            },
            attempt: 1,
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('texte à 200 %, 360 dp : ligne de valeur, encart douane et '
        'lien du carnet sans débordement', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 3000 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        await tester.pumpWidget(step(locale: locale));
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byType(RecipientStep)),
          ).scale(10),
          20,
        );
        await tester.enterText(
          find.byKey(const Key('recipient-step-value-field')),
          '800',
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('« Choisir dans mes destinataires » : cible de 44 px', (
      tester,
    ) async {
      await pump(tester, step());
      final link = find.byKey(const Key('recipient-section-pick-saved'));
      expect(link, findsOneWidget);
      expect(tester.getSize(link).height, greaterThanOrEqualTo(44));
    });
  });
}
