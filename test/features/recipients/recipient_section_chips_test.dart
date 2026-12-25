import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/recipients/bloc/designate_yadony_user_cubit.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/models/recipient.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_fonts.dart';

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockInvitations extends Mock implements RecipientInvitationRepository {}

Recipient _person(
  String name,
  String phone, {
  String country = 'CI',
  bool linked = false,
}) => Recipient(
  id: phone,
  fullName: name,
  phoneE164: phone,
  country: country,
  linkedOnYadony: linked,
);

/// Disposition en puces de [RecipientSection] : l'étape « Qui récupère le
/// colis ? » de « Réserver ».
void main() {
  late _MockRecipientBloc bloc;
  late _MockInvitations invitations;
  late RecipientSectionController controller;
  late TextEditingController name;
  late TextEditingController phone;

  final fatou = _person('Fatou Koné', '+2250700000012');
  final ibrahim = _person('Ibrahim Traoré', '+2250500000031', linked: true);

  setUpAll(() async {
    registerFallbackValue(_FakeRecipientEvent());
    await loadAppFonts();
  });

  setUp(() async {
    await getIt.reset();
    bloc = _MockRecipientBloc();
    when(() => bloc.state).thenReturn(
      RecipientState(
        status: RecipientStatus.success,
        loaded: true,
        recipients: [
          _person('Awa Ndiaye', '+221770000000', country: 'SN'),
          fatou,
          ibrahim,
          _person('Mariam Bamba', '+2250100000044'),
        ],
      ),
    );
    invitations = _MockInvitations();
    when(() => invitations.parcelDesignationOffered).thenReturn(true);
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    getIt
      ..registerSingleton<RecipientInvitationRepository>(invitations)
      ..registerSingleton<AnalyticsService>(analytics)
      ..registerFactory<RecipientBloc>(() => bloc);
    controller = RecipientSectionController();
    name = TextEditingController();
    phone = TextEditingController();
  });

  tearDown(() async {
    controller.dispose();
    name.dispose();
    phone.dispose();
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    DesignatedUser? account,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecipientSection(
              controller: controller,
              nameCtrl: name,
              phoneCtrl: phone,
              fallbackCity: 'Abidjan',
              fallbackCountry: 'CI',
              allowYadonyUser: true,
              layout: RecipientSectionLayout.chips,
              createBloc: () => bloc,
              openDesignateSheet: (_) async => account,
              children: const [Text('champs')],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(DonyChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  Finder chip(String label) => find.widgetWithText(DonyChip, label);
  bool selected(WidgetTester tester, String label) =>
      tester.widget<DonyChip>(chip(label)).selected;

  testWidgets('deux proches du pays d arrivée, le carnet, le compte Yadony', (
    tester,
  ) async {
    await pump(tester);
    expect(
      tester.widgetList<DonyChip>(find.byType(DonyChip)).map((c) => c.label),
      ['Fatou', 'Ibrahim', 'Mon carnet', 'Compte Yadony'],
    );
    expect(find.text('champs'), findsOneWidget);
    // Prénoms de proches : jamais dans le replay.
    expect(
      find.ancestor(of: chip('Fatou'), matching: find.byType(DonyReplayMask)),
      findsWidgets,
    );
  });

  testWidgets('même prénom : les noms entiers', (tester) async {
    when(() => bloc.state).thenReturn(
      RecipientState(
        loaded: true,
        recipients: [fatou, _person('Fatou Bamba', '+2250100000044')],
      ),
    );
    await pump(tester);
    expect(chip('Fatou Koné'), findsOneWidget);
    expect(chip('Fatou Bamba'), findsOneWidget);
  });

  testWidgets('un toucher remplit les champs ; les changer le désélectionne', (
    tester,
  ) async {
    await pump(tester);
    expect(selected(tester, 'Fatou'), isFalse);
    await tapChip(tester, 'Fatou');
    expect((name.text, phone.text), ('Fatou Koné', '+2250700000012'));
    expect(selected(tester, 'Fatou'), isTrue);
    expect(
      verify(
        () => bloc.add(captureAny()),
      ).captured.whereType<RecipientPicked>().single.source,
      'recent',
    );
    // Déjà dans le carnet : rien à enregistrer.
    expect(find.byType(SwitchListTile), findsNothing);

    phone.text = '+2250700000013';
    await tester.pump();
    expect(selected(tester, 'Fatou'), isFalse);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });

  testWidgets('proche déjà sur Yadony : la note, aussi au retour sur l étape', (
    tester,
  ) async {
    name.text = 'Ibrahim Traoré';
    phone.text = '+2250500000031';
    await pump(tester);
    expect(selected(tester, 'Ibrahim'), isTrue);
    expect(find.byKey(const Key('recipient-linked-on-yadony')), findsOneWidget);
  });

  testWidgets('compte Yadony : choisi, puis rendu aux champs', (tester) async {
    await pump(tester, account: const DesignatedUser('fatou225'));
    await tapChip(tester, 'Compte Yadony');
    expect(controller.username, 'fatou225');
    expect(selected(tester, 'Compte Yadony'), isTrue);
    expect(find.text('champs'), findsNothing);
    expect(find.text('@fatou225'), findsOneWidget);

    await tester.tap(find.text('Changer'));
    await tester.pumpAndSettle();
    expect(controller.username, isNull);
    expect(find.text('champs'), findsOneWidget);

    // Un proche touché remplace aussi le compte.
    await tapChip(tester, 'Compte Yadony');
    await tapChip(tester, 'Fatou');
    expect(controller.username, isNull);
    expect(name.text, 'Fatou Koné');
  });

  testWidgets('back qui ne désigne pas, carnet vide : « Mon carnet » seul', (
    tester,
  ) async {
    when(() => invitations.parcelDesignationOffered).thenReturn(false);
    when(() => bloc.state).thenReturn(const RecipientState());
    await pump(tester);
    expect(find.byType(DonyChip), findsOneWidget);
    expect(chip('Mon carnet'), findsOneWidget);
  });

  testWidgets('360 dp : la rangée glisse, rien ne déborde', (tester) async {
    await pump(tester, width: 360);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(chip('Compte Yadony'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopRight(chip('Compte Yadony')).dx,
      lessThanOrEqualTo(360),
    );
  });
}
