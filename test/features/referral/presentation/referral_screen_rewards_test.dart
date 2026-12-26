import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/referral/bloc/referral_bloc.dart';
import 'package:dony/features/referral/data/models/referee.dart';
import 'package:dony/features/referral/data/models/referral_info.dart';
import 'package:dony/features/referral/data/referral_repository.dart';
import 'package:dony/features/referral/presentation/screens/referral_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/l10n_test_helpers.dart';
import '../../../helpers/mock_analytics_backend.dart';

class _MockReferralBloc extends MockBloc<ReferralEvent, ReferralState>
    implements ReferralBloc {}

class _MockRepo extends Mock implements ReferralRepository {}

class _FakeReferralEvent extends Fake implements ReferralEvent {}

const _info = ReferralInfo(
  code: 'ABOU1890',
  shareUrl: 'https://yadony.com/r/ABOU1890',
  totalInvited: 4,
  signedUp: 4,
  rewarded: 1,
  hasBeenReferred: false,
  activeVoucherCount: 0,
  firstDelivery: 2,
  pendingRewardCount: 1,
  rewardWalletAmount: 5,
  rewardWalletCurrency: 'EUR',
  rewardDiscountPercent: 5,
);

final _referees = [
  const Referee(
    invitationId: 'inv-fatou',
    displayName: 'Fatou D.',
    status: RefereeStatus.firstDelivery,
    rewardStatus: RewardStatus.available,
  ),
  const Referee(
    invitationId: 'inv-moussa',
    displayName: 'Moussa K.',
    status: RefereeStatus.rewarded,
    rewardStatus: RewardStatus.chosen,
    rewardChoice: RewardChoice.walletCredit,
    walletAmount: 5,
    walletCurrency: 'EUR',
  ),
  Referee(
    invitationId: 'inv-awa',
    displayName: 'Awa S.',
    status: RefereeStatus.rewarded,
    rewardStatus: RewardStatus.chosen,
    rewardChoice: RewardChoice.discountCode,
    discountCode: RefereeDiscountCode(
      code: 'MERCI-7K2F',
      percent: 5,
      expiresAt: DateTime(2027, 4, 14),
    ),
  ),
  Referee(
    invitationId: 'inv-ibrahima',
    displayName: 'Ibrahima T.',
    signedUpAt: DateTime(2026, 10, 12),
  ),
];

const _feeInfo = ReferralInfo(
  code: 'JEAN1234',
  shareUrl: 'https://yadony.com/r/JEAN1234',
  totalInvited: 3,
  signedUp: 3,
  rewarded: 1,
  hasBeenReferred: false,
  activeVoucherCount: 0,
  firstDelivery: 2,
  pendingRewardCount: 1,
  rewardWalletAmount: 5,
  rewardWalletCurrency: 'EUR',
  rewardDiscountPercent: 3,
  rewardFeeDiscountPercent: 80,
  welcomeFeeDiscountPercent: 100,
  welcomeDiscountPercent: 4,
  maxRewardedReferees: 50,
  codeValidityMonths: 6,
);

/// Nombre de lignes d'un texte rendu (une boîte de sélection par ligne).
int _lineCount(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final length = tester.widget<Text>(text).data!.length;
  return paragraph
      .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: length))
      .length;
}

Finder _normalized(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data?.replaceAll(RegExp(r'\s'), ' ') == text,
);

void main() {
  late _MockReferralBloc bloc;

  setUpAll(() async {
    registerFallbackValue(_FakeReferralEvent());
    await initializeDateFormatting('fr_FR');
  });

  setUp(() {
    bloc = _MockReferralBloc();
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1170, 9000);
    view.devicePixelRatio = 3;
    addTearDown(view.reset);
  });

  Widget wrap({
    String? prefillCode,
    bool hasCompletedTrip = false,
    ThemeData? theme,
  }) => BlocProvider<ReferralBloc>.value(
    value: bloc,
    child: MaterialApp.router(
      theme: theme,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ReferralScreen(
              prefillCode: prefillCode,
              hasCompletedTrip: hasCompletedTrip,
            ),
          ),
        ],
      ),
    ),
  );

  ReferralLoaded loaded({
    ReferralInfo info = _info,
    List<Referee>? referees,
    RefereesStatus status = RefereesStatus.loaded,
    String? choosing,
  }) => ReferralLoaded(
    info,
    referees: referees ?? _referees,
    refereesStatus: status,
    choosingInvitationId: choosing,
  );

  testWidgets('demande le chargement avec les filleuls à l\'ouverture', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(const ReferralInitial());

    await tester.pumpWidget(wrap());
    await tester.pump();

    final event =
        verify(
              () => bloc.add(captureAny(that: isA<ReferralLoadRequested>())),
            ).captured.single
            as ReferralLoadRequested;
    expect(event.includeReferees, isTrue);
  });

  testWidgets('carte « Récompense disponible » pour le filleul à choisir', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded());

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Récompense disponible'), findsOneWidget);
    expect(find.text('Fatou D. a fait son premier envoi'), findsOneWidget);
    expect(find.text('Choisir ma récompense'), findsOneWidget);
  });

  testWidgets('pendant l\'envoi du choix, le bouton est désactivé', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded(choosing: 'inv-fatou'));

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Choisir ma récompense'), findsNothing);
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('compteurs : inscrits, 1er envoi fait, gains en euros', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded());

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('4'), findsOneWidget);
    expect(find.text('Inscrits'), findsOneWidget);
    expect(find.text('1er envoi fait'), findsWidgets);
    // Seul Moussa a choisi le crédit wallet : 5 €.
    expect(_normalized('5 €'), findsOneWidget);
  });

  testWidgets('filleuls : badges, sous-textes et code copiable', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded());

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Vos filleuls'), findsOneWidget);
    expect(find.text('FD'), findsOneWidget);
    expect(find.text('À choisir'), findsOneWidget);
    expect(find.text('Obtenue'), findsNWidgets(2));
    expect(find.text('Pas encore d\'envoi'), findsOneWidget);
    expect(_normalized('5 € ajoutés à votre solde'), findsOneWidget);
    expect(find.text('MERCI-7K2F'), findsOneWidget);
    expect(find.text('Valable jusqu\'au 14 avr. 2027'), findsOneWidget);
    expect(find.text('Inscription le 12 oct.'), findsOneWidget);
  });

  testWidgets('code utilisé : ni code copiable ni validité', (tester) async {
    when(() => bloc.state).thenReturn(
      loaded(
        referees: const [
          Referee(
            invitationId: 'inv-awa',
            displayName: 'Awa S.',
            status: RefereeStatus.rewarded,
            rewardStatus: RewardStatus.chosen,
            rewardChoice: RewardChoice.discountCode,
            discountCode: RefereeDiscountCode(
              code: 'MERCI-7K2F',
              percent: 5,
              used: true,
            ),
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Code utilisé'), findsOneWidget);
    expect(find.text('MERCI-7K2F'), findsNothing);
  });

  testWidgets('liste vide : message d\'invitation', (tester) async {
    when(() => bloc.state).thenReturn(loaded(referees: const []));

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(
      find.text(
        'Personne n\'a encore utilisé votre lien. '
        'Partagez-le pour inviter vos proches.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ancien back (filleuls indisponibles) : section masquée', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(
      loaded(referees: const [], status: RefereesStatus.unavailable),
    );

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Vos filleuls'), findsNothing);
    expect(find.text('Récompense disponible'), findsNothing);
    expect(find.text('Comment ça marche'), findsOneWidget);
  });

  testWidgets('erreur sur les filleuls : Réessayer relance la liste', (
    tester,
  ) async {
    when(
      () => bloc.state,
    ).thenReturn(loaded(referees: const [], status: RefereesStatus.error));

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Impossible de charger vos filleuls.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pump();

    final event =
        verify(
              () =>
                  bloc.add(captureAny(that: isA<ReferralRefereesRequested>())),
            ).captured.single
            as ReferralRefereesRequested;
    expect(event.reset, isTrue);
  });

  testWidgets('comment ça marche : trois étapes avec le barème', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded());

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Comment ça marche'), findsOneWidget);
    expect(find.text('Partagez votre lien'), findsOneWidget);
    expect(find.text('Votre proche envoie un colis'), findsOneWidget);
    expect(find.text('Vous choisissez'), findsOneWidget);
    expect(
      _normalized(
        '5 € sur votre solde Yadony, ou un code de -5 % sur votre '
        'prochain envoi (valable 6 mois).',
      ),
      findsOneWidget,
    );
  });

  testWidgets('lien « code parrain » visible tant que non parrainé', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded());

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(
      find.text('Vous avez un code parrain ? Saisissez-le'),
      findsOneWidget,
    );
  });

  testWidgets('lien « code parrain » masqué une fois parrainé', (tester) async {
    const referred = ReferralInfo(
      code: 'ABOU1890',
      shareUrl: 'https://yadony.com/r/ABOU1890',
      totalInvited: 0,
      signedUp: 0,
      rewarded: 0,
      hasBeenReferred: true,
      activeVoucherCount: 0,
    );
    when(() => bloc.state).thenReturn(loaded(info: referred));

    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Vous avez un code parrain ? Saisissez-le'), findsNothing);
  });

  group('lien d\'invitation (prefillCode)', () {
    late _MockRepo repo;

    setUp(() {
      repo = _MockRepo();
      if (getIt.isRegistered<ReferralRepository>()) {
        getIt.unregister<ReferralRepository>();
      }
      getIt.registerSingleton<ReferralRepository>(repo);
      if (getIt.isRegistered<AnalyticsService>()) {
        getIt.unregister<AnalyticsService>();
      }
      getIt.registerSingleton<AnalyticsService>(
        makeDisabledAnalytics(MockAnalyticsBackend()),
      );
    });

    tearDown(() {
      getIt.unregister<ReferralRepository>();
      getIt.unregister<AnalyticsService>();
    });

    testWidgets('non parrainé : la saisie s\'ouvre pré-remplie, sans envoi', (
      tester,
    ) async {
      whenListen(
        bloc,
        Stream<ReferralState>.fromIterable([loaded()]),
        initialState: const ReferralLoading(),
      );

      await tester.pumpWidget(wrap(prefillCode: 'ABOU1890'));
      await tester.pumpAndSettle();

      expect(find.text('Entrer un code parrain'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'ABOU1890'), findsOneWidget);
      verifyNever(() => repo.redeemCode(any()));
    });

    testWidgets('déjà parrainé : aucune saisie proposée', (tester) async {
      const referred = ReferralInfo(
        code: 'ABOU1890',
        shareUrl: 'https://yadony.com/r/ABOU1890',
        totalInvited: 0,
        signedUp: 0,
        rewarded: 0,
        hasBeenReferred: true,
        activeVoucherCount: 0,
      );
      whenListen(
        bloc,
        Stream<ReferralState>.fromIterable([loaded(info: referred)]),
        initialState: const ReferralLoading(),
      );

      await tester.pumpWidget(wrap(prefillCode: 'ABOU1890'));
      await tester.pumpAndSettle();

      expect(find.text('Entrer un code parrain'), findsNothing);
    });
  });

  group('remise sur les frais', () {
    testWidgets('titre en mode frais, jamais « sur votre prochain envoi »', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        _normalized('Jusqu\'à -80 % sur vos frais ou 5 € de solde'),
        findsOneWidget,
      );
      expect(
        find.textContaining('sur votre prochain envoi', findRichText: true),
        findsNothing,
      );
      expect(find.textContaining('-5 %'), findsNothing);
    });

    testWidgets('étape « Vous choisissez » : jusqu\'à, durée du back', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        find.textContaining(
          'un code jusqu\'à -80 % sur vos frais (valable 6 mois)',
        ),
        findsOneWidget,
      );
    });

    testWidgets('mode prix : titre inchangé, durée tirée du back', (
      tester,
    ) async {
      const priceInfo = ReferralInfo(
        code: 'ABOU1890',
        shareUrl: 'https://yadony.com/r/ABOU1890',
        totalInvited: 0,
        signedUp: 0,
        rewarded: 0,
        hasBeenReferred: false,
        activeVoucherCount: 0,
        rewardDiscountPercent: 5,
        codeValidityMonths: 3,
      );
      when(() => bloc.state).thenReturn(loaded(info: priceInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        _normalized('5 € offerts ou -5 % sur votre prochain envoi'),
        findsOneWidget,
      );
      expect(find.textContaining('(valable 3 mois)'), findsOneWidget);
    });

    testWidgets('un seul mois : « 1 mois », sans pluriel', (tester) async {
      when(() => bloc.state).thenReturn(
        loaded(
          info: const ReferralInfo(
            code: 'A',
            shareUrl: 'https://yadony.com/r/A',
            totalInvited: 0,
            signedUp: 0,
            rewarded: 0,
            hasBeenReferred: false,
            activeVoucherCount: 0,
            codeValidityMonths: 1,
          ),
        ),
      );

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.textContaining('(valable 1 mois)'), findsOneWidget);
    });

    testWidgets('en anglais : titre, durée et pluriel', (tester) async {
      useEnglish();
      when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        _normalized('Up to 80% off your fees or €5 balance credit'),
        findsOneWidget,
      );
      expect(
        find.textContaining('up to 80% off your fees (valid for 6 months)'),
        findsOneWidget,
      );
    });

    testWidgets('« Votre proche gagne aussi » : frais de son premier envoi', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Votre proche gagne aussi'), findsOneWidget);
      expect(
        _normalized('Jusqu\'à -100 % sur les frais de son premier envoi'),
        findsOneWidget,
      );
    });

    testWidgets('bienvenue en mode prix : -X % sur son premier envoi', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        loaded(
          info: const ReferralInfo(
            code: 'A',
            shareUrl: 'https://yadony.com/r/A',
            totalInvited: 0,
            signedUp: 0,
            rewarded: 0,
            hasBeenReferred: false,
            activeVoucherCount: 0,
            welcomeDiscountPercent: 5,
          ),
        ),
      );

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Votre proche gagne aussi'), findsOneWidget);
      expect(_normalized('-5 % sur son premier envoi'), findsOneWidget);
    });

    testWidgets('back sans offre de bienvenue : section absente', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(loaded());

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Votre proche gagne aussi'), findsNothing);
    });

    for (final published in [false, true]) {
      testWidgets('feuille de choix ouverte de l\'écran : '
          '${published ? 'trajet publié, solde' : 'aucun trajet, code'} '
          'présélectionné', (tester) async {
        when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

        await tester.pumpWidget(wrap(hasCompletedTrip: published));
        await tester.pump(const Duration(milliseconds: 800));
        await tester.tap(find.text('Choisir ma récompense'));
        await tester.pumpAndSettle();

        expect(
          _normalized(published ? 'Recevoir 5 €' : 'Recevoir mon code'),
          findsOneWidget,
        );
      });
    }

    testWidgets('rien sur la roue, nulle part', (tester) async {
      when(() => bloc.state).thenReturn(loaded(info: _feeInfo));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.textContaining('roue'), findsNothing);
    });
  });

  group('plafond de filleuls atteint', () {
    const capped = Referee(
      invitationId: 'inv-capped',
      displayName: 'Binta C.',
      status: RefereeStatus.firstDelivery,
      capped: true,
    );

    testWidgets('pastille et phrase avec le plafond du back', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(loaded(info: _feeInfo, referees: const [capped]));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Maximum atteint'), findsOneWidget);
      expect(
        find.text('Maximum de 50 filleuls récompensés atteint'),
        findsOneWidget,
      );
      expect(find.text('Pas encore d\'envoi'), findsNothing);
      expect(find.text('À choisir'), findsNothing);
      expect(find.text('Récompense disponible'), findsNothing);
    });

    testWidgets('sans plafond publié : phrase générique', (tester) async {
      when(() => bloc.state).thenReturn(loaded(referees: const [capped]));

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Maximum atteint'), findsOneWidget);
      expect(
        find.text('Nombre maximum de récompenses atteint'),
        findsOneWidget,
      );
    });

    testWidgets('premier envoi livré sans plafond : ligne d\'avant', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        loaded(
          referees: const [
            Referee(
              invitationId: 'inv-x',
              displayName: 'Cheick T.',
              status: RefereeStatus.firstDelivery,
            ),
          ],
        ),
      );

      await tester.pumpWidget(wrap());
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Maximum atteint'), findsNothing);
    });
  });

  group('360 dp, boutons sur une ligne', () {
    for (final english in [false, true]) {
      testWidgets('${english ? 'EN' : 'FR'} : aucun débordement', (
        tester,
      ) async {
        await loadAppFonts();
        if (english) useEnglish();
        final view = TestWidgetsFlutterBinding.ensureInitialized()
            .platformDispatcher
            .views
            .first;
        when(() => bloc.state).thenReturn(
          loaded(
            info: _feeInfo,
            referees: [
              ..._referees,
              const Referee(
                invitationId: 'inv-capped',
                displayName: 'Binta C.',
                status: RefereeStatus.firstDelivery,
                capped: true,
              ),
            ],
          ),
        );
        final button = find.widgetWithText(
          FilledButton,
          english ? 'Choose my reward' : 'Choisir ma récompense',
        );

        // Référence : largeur confortable.
        await tester.pumpWidget(wrap(theme: AppTheme.light()));
        await tester.pump(const Duration(milliseconds: 800));
        final reference = tester.getSize(button).height;

        view.physicalSize = const Size(360 * 3, 9000);
        await tester.pumpWidget(wrap(theme: AppTheme.light()));
        await tester.pump(const Duration(milliseconds: 800));

        expect(tester.takeException(), isNull);
        expect(tester.getSize(button).height, reference);
        // Libellé sur une ligne et dans la largeur du bouton.
        final label = find.descendant(of: button, matching: find.byType(Text));
        expect(_lineCount(tester, label), 1);
        expect(
          tester.getSize(label).width,
          lessThanOrEqualTo(tester.getSize(button).width),
        );
      });
    }
  });
}
