import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/models/recipient.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/l10n_test_helpers.dart';

class MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class FakeRecipientEvent extends Fake implements RecipientEvent {}

class MockAnalyticsService extends Mock implements AnalyticsService {}

class MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

const _r1 = Recipient(
  id: 'r-1',
  fullName: 'Mamadou Diallo',
  phoneE164: '+221771234567',
  city: 'Dakar',
  country: 'SN',
);

void main() {
  setUpAll(() => registerFallbackValue(FakeRecipientEvent()));

  late MockRecipientBloc sectionBloc;
  late MockAnalyticsService analytics;
  late RecipientSectionController controller;
  late TextEditingController nameCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController cityCtrl;

  setUp(() {
    sectionBloc = MockRecipientBloc();
    when(() => sectionBloc.state).thenReturn(const RecipientState());
    controller = RecipientSectionController();
    nameCtrl = TextEditingController();
    phoneCtrl = TextEditingController();
    cityCtrl = TextEditingController();

    // RecipientPickerSheet (Task 8) logge un event via getIt<AnalyticsService>
    // dans son initState — nécessaire dès qu'un test ouvre le picker.
    analytics = MockAnalyticsService();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    if (getIt.isRegistered<AnalyticsService>()) {
      getIt.unregister<AnalyticsService>();
    }
    getIt.registerSingleton<AnalyticsService>(analytics);
  });

  tearDown(() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    cityCtrl.dispose();
    if (getIt.isRegistered<RecipientBloc>()) {
      getIt.unregister<RecipientBloc>();
    }
    if (getIt.isRegistered<AnalyticsService>()) {
      getIt.unregister<AnalyticsService>();
    }
  });

  // [scrollable] : les écrans réels (CreateBidScreen, complete_details_screen)
  // embarquent toujours `RecipientSection` dans un `SingleChildScrollView`,
  // qui donne au Column interne une hauteur non bornée — un débordement
  // vertical y est donc structurellement impossible. Le placer nu en
  // `Scaffold.body` (comme le font les tests existants ci-dessous) le borne
  // artificiellement à la hauteur de l'écran, un piège qui ne se manifeste
  // qu'à 200 % avec un contenu plus haut que l'écran de test. `scrollable`
  // reproduit le vrai conteneur pour les tests qui en ont besoin.
  Widget buildSut({
    String? fallbackCity,
    String? fallbackCountry,
    bool scrollable = false,
  }) {
    final section = RecipientSection(
      controller: controller,
      nameCtrl: nameCtrl,
      phoneCtrl: phoneCtrl,
      cityCtrl: cityCtrl,
      fallbackCity: fallbackCity,
      fallbackCountry: fallbackCountry,
      createBloc: () => sectionBloc,
      children: const [SizedBox.shrink()],
    );
    return MaterialApp(
      home: Scaffold(
        body: scrollable ? SingleChildScrollView(child: section) : section,
      ),
    );
  }

  testWidgets('initial state shows picker button', (tester) async {
    await tester.pumpWidget(buildSut());
    await tester.pump();

    expect(find.text('Choisir un destinataire'), findsOneWidget);
    expect(find.text('Changer'), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('manual edit of a selected recipient reverts to manual state', (
    tester,
  ) async {
    // Bloc utilisé en interne par RecipientPickerSheet.show() — distinct du
    // bloc de la section, injecté via `getIt` (comportement réel du picker).
    final pickerBloc = MockRecipientBloc();
    when(() => pickerBloc.state).thenReturn(
      const RecipientState(status: RecipientStatus.success, recipients: [_r1]),
    );
    getIt.registerFactory<RecipientBloc>(() => pickerBloc);

    await tester.pumpWidget(buildSut());
    await tester.pump();

    await tester.tap(find.text('Choisir un destinataire'));
    await tester.pumpAndSettle();

    // Seul destinataire de la liste → présélectionné automatiquement.
    await tester.tap(find.text('Confirmer ce destinataire'));
    await tester.pumpAndSettle();

    // État 2 : carte sélectionnée, champs prérempli.
    expect(find.text('Changer'), findsOneWidget);
    expect(nameCtrl.text, _r1.fullName);
    expect(phoneCtrl.text, _r1.phoneE164);

    // L'utilisateur modifie manuellement le nom → invalide la sélection.
    nameCtrl.text = 'Un Autre Nom';
    await tester.pump();

    expect(find.text('Changer'), findsNothing);
    expect(find.text('Choisir un destinataire'), findsOneWidget);
  });

  testWidgets('destinataire « Dans Yadony » choisi : mention sous le champ', (
    tester,
  ) async {
    const linked = Recipient(
      id: 'r-9',
      fullName: 'Awa Diop',
      phoneE164: '+221770000009',
      city: 'Dakar',
      country: 'SN',
      linkedOnYadony: true,
    );
    final pickerBloc = MockRecipientBloc();
    when(() => pickerBloc.state).thenReturn(
      const RecipientState(
        status: RecipientStatus.success,
        recipients: [linked],
      ),
    );
    getIt.registerFactory<RecipientBloc>(() => pickerBloc);

    await tester.pumpWidget(buildSut());
    await tester.pump();
    expect(find.byKey(const Key('recipient-linked-on-yadony')), findsNothing);

    await tester.tap(find.text('Choisir un destinataire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer ce destinataire'));
    await tester.pumpAndSettle();

    expect(
      find.text('Dans Yadony : il suivra le colis dans l\'app.'),
      findsOneWidget,
    );

    // Un autre numéro saisi à la main : la mention disparaît.
    phoneCtrl.text = '+221770000010';
    await tester.pump();
    expect(find.byKey(const Key('recipient-linked-on-yadony')), findsNothing);
  });

  testWidgets('destinataire non lié : aucune mention', (tester) async {
    final pickerBloc = MockRecipientBloc();
    when(() => pickerBloc.state).thenReturn(
      const RecipientState(status: RecipientStatus.success, recipients: [_r1]),
    );
    getIt.registerFactory<RecipientBloc>(() => pickerBloc);

    await tester.pumpWidget(buildSut());
    await tester.pump();
    await tester.tap(find.text('Choisir un destinataire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer ce destinataire'));
    await tester.pumpAndSettle();

    expect(find.text('Changer'), findsOneWidget);
    expect(find.byKey(const Key('recipient-linked-on-yadony')), findsNothing);
  });

  testWidgets(
    'editing city only does not clear a selected recipient (regression)',
    (tester) async {
      final pickerBloc = MockRecipientBloc();
      when(() => pickerBloc.state).thenReturn(
        const RecipientState(
          status: RecipientStatus.success,
          recipients: [_r1],
        ),
      );
      getIt.registerFactory<RecipientBloc>(() => pickerBloc);

      await tester.pumpWidget(buildSut());
      await tester.pump();
      await tester.tap(find.text('Choisir un destinataire'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer ce destinataire'));
      await tester.pumpAndSettle();

      expect(find.text('Changer'), findsOneWidget);

      cityCtrl.text = 'Rufisque';
      await tester.pump();

      // Toujours sélectionné : seule la ville a changé.
      expect(find.text('Changer'), findsOneWidget);
    },
  );

  testWidgets(
    'reloads the recipient list even when the picker is dismissed without '
    'picking anything (fix 3: avoids a stale toggle after in-sheet create)',
    (tester) async {
      final pickerBloc = MockRecipientBloc();
      when(() => pickerBloc.state).thenReturn(
        const RecipientState(
          status: RecipientStatus.success,
          recipients: [_r1],
        ),
      );
      getIt.registerFactory<RecipientBloc>(() => pickerBloc);

      await tester.pumpWidget(buildSut());
      await tester.pump();

      // sectionBloc.add() is called once with RecipientLoaded in initState.
      verify(() => sectionBloc.add(const RecipientLoaded())).called(1);

      await tester.tap(find.text('Choisir un destinataire'));
      await tester.pumpAndSettle();

      // Dismiss the sheet without confirming (close button -> pops null).
      await tester.tap(find.byType(IconButton).first);
      await tester.pumpAndSettle();

      // Still on the initial state (no recipient selected)...
      expect(find.text('Choisir un destinataire'), findsOneWidget);
      // ...but the section's own bloc was reloaded a second time, so a
      // recipient created-then-abandoned inside the sheet is reflected in
      // `_phoneIsKnown`/`_toggleVisible` right away.
      verify(() => sectionBloc.add(const RecipientLoaded())).called(1);
    },
  );

  testWidgets('toggle hidden when phone matches a saved recipient', (
    tester,
  ) async {
    when(() => sectionBloc.state).thenReturn(
      const RecipientState(status: RecipientStatus.success, recipients: [_r1]),
    );

    await tester.pumpWidget(buildSut());
    await tester.pump();

    nameCtrl.text = 'Mamadou Diallo';
    phoneCtrl.text = _r1.phoneE164; // déjà connu
    await tester.pump();

    expect(find.byType(SwitchListTile), findsNothing);

    // Un numéro valide mais inconnu fait apparaître le toggle : preuve que
    // le gate dépend bien de la connaissance du numéro, pas d'un blocage
    // permanent.
    phoneCtrl.text = '+221781112233';
    await tester.pump();

    expect(find.byType(SwitchListTile), findsOneWidget);
  });

  testWidgets(
    'maybeSaveManualEntry dispatches RecipientCreated with phone-derived country',
    (tester) async {
      when(
        () => sectionBloc.state,
      ).thenReturn(const RecipientState(loaded: true));
      await tester.pumpWidget(buildSut(fallbackCity: 'Dakar'));
      await tester.pump();

      nameCtrl.text = 'Fatou Ndiaye';
      phoneCtrl.text = '+221771112233'; // -> SN via countryFromPhone
      await tester.pump();

      expect(find.byType(SwitchListTile), findsOneWidget);

      controller.maybeSaveManualEntry();

      // captureAny récupère tout ce qui a transité par add() (y compris le
      // RecipientLoaded de initState) → on isole le seul RecipientCreated.
      final captured = verify(() => sectionBloc.add(captureAny())).captured;
      final created = captured.whereType<RecipientCreated>();
      expect(created, hasLength(1));
      final event = created.single;
      expect(event.fullName, 'Fatou Ndiaye');
      expect(event.phoneE164, '+221771112233');
      expect(event.country, 'SN');
      expect(event.city, 'Dakar'); // cityCtrl vide → fallbackCity
    },
  );

  testWidgets('deux sections sur le même controller : le dispose de la '
      'première ne retire pas le hook de la seconde', (tester) async {
    when(
      () => sectionBloc.state,
    ).thenReturn(const RecipientState(loaded: true));
    RecipientSection section(Key key) => RecipientSection(
      key: key,
      controller: controller,
      nameCtrl: nameCtrl,
      phoneCtrl: phoneCtrl,
      cityCtrl: cityCtrl,
      fallbackCity: 'Dakar',
      createBloc: () => sectionBloc,
      children: const [SizedBox.shrink()],
    );
    Widget host(List<Widget> children) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: Column(children: children)),
      ),
    );

    // Première section, puis la seconde montée à côté (transition), puis la
    // première démontée.
    await tester.pumpWidget(host([section(const Key('a'))]));
    await tester.pumpWidget(
      host([section(const Key('a')), section(const Key('b'))]),
    );
    await tester.pumpWidget(host([section(const Key('b'))]));
    await tester.pump();

    nameCtrl.text = 'Fatou Ndiaye';
    phoneCtrl.text = '+221771112233';
    await tester.pump();

    controller.maybeSaveManualEntry();

    final captured = verify(() => sectionBloc.add(captureAny())).captured;
    expect(captured.whereType<RecipientCreated>(), hasLength(1));
  });

  testWidgets(
    'maybeSaveManualEntry uses fallbackCountry over phone-derived country',
    (tester) async {
      when(
        () => sectionBloc.state,
      ).thenReturn(const RecipientState(loaded: true));
      await tester.pumpWidget(
        buildSut(fallbackCity: 'Dakar', fallbackCountry: 'CI'),
      );
      await tester.pump();

      nameCtrl.text = 'Ama Koffi';
      phoneCtrl.text =
          '+221771234567'; // -> SN via countryFromPhone (different from CI)
      await tester.pump();

      expect(find.byType(SwitchListTile), findsOneWidget);

      controller.maybeSaveManualEntry();

      // fallbackCountry='CI' should win over phone-derived 'SN'
      final captured = verify(() => sectionBloc.add(captureAny())).captured;
      final created = captured.whereType<RecipientCreated>();
      expect(created, hasLength(1));
      final event = created.single;
      expect(event.fullName, 'Ama Koffi');
      expect(event.phoneE164, '+221771234567');
      expect(event.country, 'CI'); // fallbackCountry wins, not 'SN' from phone
      expect(event.city, 'Dakar');
    },
  );

  testWidgets('FLUTTER-7T : carnet pas encore chargé, rien n\'est enregistré', (
    tester,
  ) async {
    // État initial du bloc recréé au montage : liste vide, jamais chargée.
    await tester.pumpWidget(buildSut(fallbackCity: 'Dakar'));
    await tester.pump();

    nameCtrl.text = 'Mamadou Diallo';
    phoneCtrl.text = _r1.phoneE164;
    await tester.pump();

    controller.maybeSaveManualEntry();

    verifyNever(() => sectionBloc.add(any(that: isA<RecipientCreated>())));
  });

  testWidgets(
    'FLUTTER-7T : numéro déjà dans le carnet chargé, rien n\'est enregistré',
    (tester) async {
      when(() => sectionBloc.state).thenReturn(
        const RecipientState(
          status: RecipientStatus.success,
          recipients: [_r1],
          loaded: true,
        ),
      );
      await tester.pumpWidget(buildSut(fallbackCity: 'Dakar'));
      await tester.pump();

      nameCtrl.text = 'Mamadou';
      phoneCtrl.text = _r1.phoneE164;
      await tester.pump();

      controller.maybeSaveManualEntry();

      verifyNever(() => sectionBloc.add(any(that: isA<RecipientCreated>())));
    },
  );

  testWidgets('maybeSaveManualEntry does nothing when toggle off', (
    tester,
  ) async {
    await tester.pumpWidget(buildSut(fallbackCity: 'Dakar'));
    await tester.pump();

    nameCtrl.text = 'Fatou Ndiaye';
    phoneCtrl.text = '+221771112233';
    await tester.pump();

    expect(find.byType(SwitchListTile), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();

    controller.maybeSaveManualEntry();

    verifyNever(() => sectionBloc.add(any(that: isA<RecipientCreated>())));
  });

  testWidgets(
    'carte destinataire sélectionné (_SelectedCard) : aucun débordement à '
    '200 % avec un nom, un numéro et une ville longs',
    (tester) async {
      const longRecipient = Recipient(
        id: 'r-long',
        fullName: 'Jean Baptiste Mamadou Alioune Cheikh Ibrahima Ndiaye',
        phoneE164: '+221771234567',
        city: 'Ouagadougou Secteur Quinze',
        country: 'SN',
      );
      final pickerBloc = MockRecipientBloc();
      when(() => pickerBloc.state).thenReturn(
        const RecipientState(
          status: RecipientStatus.success,
          recipients: [longRecipient],
        ),
      );
      getIt.registerFactory<RecipientBloc>(() => pickerBloc);

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // scrollable: true — reproduit le SingleChildScrollView de tout écran
      // réel embarquant RecipientSection (CreateBidScreen,
      // complete_details_screen) : le Column interne y a une hauteur non
      // bornée, un débordement vertical y est structurellement impossible.
      await tester.pumpWidget(buildSut(scrollable: true));
      await tester.pump();

      await tester.tap(find.text('Choisir un destinataire'));
      await tester.pumpAndSettle();

      // Un seul destinataire dans la liste → présélectionné automatiquement.
      await tester.tap(find.text('Confirmer ce destinataire'));
      await tester.pumpAndSettle();

      // État 2 : _SelectedCard est bien affichée (nom/relation, résumé
      // nom · téléphone · ville, bouton Changer).
      expect(find.text('Changer'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Preuve directe, pas seulement l'absence d'exception : une
      // troncature par maxLines:1 + ellipsis ne lève jamais d'exception
      // (c'est exactement la classe de défaut que ce test doit couvrir).
      // On mesure la hauteur RENDUE du texte récap (nom · téléphone ·
      // ville, repéré par le numéro qui n'apparaît nulle part ailleurs à
      // l'écran) et on la compare à la hauteur d'UNE seule ligne pour ce
      // même style et cette même échelle de texte, calculée avec un
      // TextPainter indépendant. Si la troncature revenait, le texte
      // rendu ferait exactement une ligne et l'assertion échouerait.
      final summaryFinder = find.textContaining(longRecipient.phoneE164);
      expect(summaryFinder, findsOneWidget);
      final summaryWidget = tester.widget<Text>(summaryFinder);
      final renderedHeight = tester.getSize(summaryFinder).height;

      // Même échelle que celle forcée plus haut (textScaleFactorTestValue).
      const testTextScale = 2.0;
      final oneLineHeight = (TextPainter(
        text: TextSpan(text: 'A', style: summaryWidget.style),
        textDirection: TextDirection.ltr,
        textScaler: const TextScaler.linear(testTextScale),
      )..layout()).height;

      expect(
        renderedHeight,
        greaterThan(oneLineHeight * 1.3),
        reason:
            'le résumé nom · téléphone · ville doit occuper plusieurs '
            'lignes à 200 % avec ce contenu long ; une seule ligne '
            "(hauteur ≈ oneLineHeight) signifierait qu'un maxLines:1 a été "
            'réintroduit et tronque silencieusement la ville',
      );
    },
  );

  group('countryFromPhone', () {
    test('+221 -> SN', () {
      expect(countryFromPhone('+221771234567'), 'SN');
    });

    test('+225 -> CI', () {
      expect(countryFromPhone('+22507891234'), 'CI');
    });

    test('+223 -> ML', () {
      expect(countryFromPhone('+22370001122'), 'ML');
    });

    test('+237 -> CM', () {
      expect(countryFromPhone('+237691234567'), 'CM');
    });

    test('unknown prefix defaults to SN', () {
      expect(countryFromPhone('+33612345678'), 'SN');
    });
  });

  testWidgets('en anglais : bouton initial traduit', (tester) async {
    useEnglish();
    await tester.pumpWidget(buildSut());
    await tester.pump();

    expect(find.text('Choose a recipient'), findsOneWidget);
  });

  group('disposition wizard', () {
    late ValueNotifier<bool> yadony;

    setUp(() => yadony = ValueNotifier<bool>(false));
    tearDown(() {
      yadony.dispose();
      if (getIt.isRegistered<RecipientInvitationRepository>()) {
        getIt.unregister<RecipientInvitationRepository>();
      }
    });

    void offerDesignation(bool offered) {
      final repo = MockInvitationRepo();
      when(() => repo.parcelDesignationOffered).thenReturn(offered);
      getIt.registerSingleton<RecipientInvitationRepository>(repo);
    }

    Widget wizard() => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: RecipientSection(
            controller: controller,
            nameCtrl: nameCtrl,
            phoneCtrl: phoneCtrl,
            allowYadonyUser: true,
            layout: RecipientSectionLayout.wizard,
            yadonyAccount: yadony,
            wrapYadonyCard: (card) =>
                KeyedSubtree(key: const Key('yadony-frame'), child: card),
            createBloc: () => sectionBloc,
            openDesignateSheet: (_) async => null,
            children: const [Text('champs groupés')],
          ),
        ),
      ),
    );

    testWidgets('carte Yadony habillée par l\'hôte, au-dessus des champs et '
        'du lien vers le carnet', (tester) async {
      offerDesignation(true);
      await tester.pumpWidget(wizard());
      await tester.pump();

      expect(
        find.descendant(
          of: find.byKey(const Key('yadony-frame')),
          matching: find.byKey(const Key('recipient-yadony-card')),
        ),
        findsOneWidget,
      );
      final cardY = tester
          .getTopLeft(find.byKey(const Key('recipient-yadony-card')))
          .dy;
      final fieldsY = tester.getTopLeft(find.text('champs groupés')).dy;
      final linkY = tester
          .getTopLeft(find.text('Choisir dans mes destinataires'))
          .dy;
      expect(cardY, lessThan(fieldsY));
      expect(fieldsY, lessThan(linkY));
      // Ni l'ancien bouton du carnet ni celui du compte Yadony.
      expect(find.text('Choisir un destinataire'), findsNothing);
      expect(
        find.byKey(const Key('recipient-section-yadony-user')),
        findsNothing,
      );
    });

    testWidgets('désignation non offerte par le back : pas de carte Yadony', (
      tester,
    ) async {
      offerDesignation(false);
      await tester.pumpWidget(wizard());
      await tester.pump();

      expect(find.byKey(const Key('recipient-yadony-card')), findsNothing);
      expect(find.text('champs groupés'), findsOneWidget);
    });

    testWidgets('case cochée sans désignation proposée : champs affichés, '
        'case remise à faux', (tester) async {
      offerDesignation(false);
      yadony.value = true;
      await tester.pumpWidget(wizard());
      await tester.pump();

      expect(find.byKey(const Key('recipient-yadony-card')), findsNothing);
      expect(find.text('champs groupés'), findsOneWidget);
      expect(find.text('Choisir dans mes destinataires'), findsOneWidget);
      expect(yadony.value, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('le lien ouvre le carnet ; le destinataire choisi remplit les '
        'champs, qui restent affichés', (tester) async {
      offerDesignation(true);
      final pickerBloc = MockRecipientBloc();
      when(() => pickerBloc.state).thenReturn(
        const RecipientState(
          status: RecipientStatus.success,
          recipients: [_r1],
        ),
      );
      getIt.registerFactory<RecipientBloc>(() => pickerBloc);

      await tester.pumpWidget(wizard());
      await tester.pump();
      await tester.tap(find.text('Choisir dans mes destinataires'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer ce destinataire'));
      await tester.pumpAndSettle();

      expect(nameCtrl.text, _r1.fullName);
      expect(phoneCtrl.text, _r1.phoneE164);
      expect(find.text('champs groupés'), findsOneWidget);
      expect(find.text('Changer'), findsNothing);
    });
  });
}
