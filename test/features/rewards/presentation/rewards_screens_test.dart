import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/promo_code_sheet.dart';
import 'package:dony/features/profile/bloc/profile_refresh_signal.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/screens/rewards_screen.dart';
import 'package:dony/features/rewards/presentation/screens/wheel_rules_screen.dart';
import 'package:dony/features/rewards/presentation/widgets/profile_rewards_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../rewards_test_doubles.dart';

String _plain(String s) => s.replaceAll(RegExp('[\u00a0\u202f]'), ' ');

Finder _text(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data != null && _plain(w.data!) == text,
);

void main() {
  late MockRewardsRepository repository;
  late RecordingAnalytics analytics;

  setUpAll(() async {
    registerRewardsFallbacks();
    await loadAppFonts();
  });
  setUp(() {
    repository = MockRewardsRepository();
    analytics = RecordingAnalytics();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    ThemeData? theme,
  }) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => child)],
      errorBuilder: (_, state) =>
          Scaffold(appBar: AppBar(), body: Text('route:${state.uri}')),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme ?? AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  group('règles', () {
    Widget screen(WheelKind kind) => BlocProvider(
      create: (_) => WheelRulesCubit(repository, kind)..load(),
      child: const WheelRulesScreen(),
    );

    testWidgets('chances de gain, réglages et mentions', (tester) async {
      tester.view
        ..physicalSize = const Size(400, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      when(
        () => repository.getRules(WheelKind.normal),
      ).thenAnswer((_) async => kRules);
      await pump(tester, screen(WheelKind.normal));
      for (final line in [
        'Frais offerts',
        '2 %',
        'Jusqu\'à -80 % sur vos frais',
        '6,5 %',
        'Perdu',
        '91,5 %',
        'La roue est gratuite. Aucun achat n\'est nécessaire pour jouer.',
        'Une série donne 3 chances. Elle se termine dès que vous gagnez.',
        'Une nouvelle série arrive 5 heures après la précédente.',
        'Une chance reste valable 30 jours.',
        '2 gains au maximum par mois.',
        'Un code gagné s\'utilise une fois, dans les 14 jours.',
        'Réservée aux personnes de 18 ans et plus, dans les pays où elle est '
            'ouverte.',
        'Le tirage est fait par les serveurs de Yadony.',
        'Apple et Google ne sont ni organisateurs ni partenaires de ce jeu.',
      ]) {
        expect(_text(line), findsOneWidget, reason: line);
      }
      expect(find.textContaining('minimum de'), findsOneWidget);
      expect(find.textContaining('ne se cèdent pas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wheel-rules-terms')));
      await tester.pumpAndSettle();
      expect(find.text('route:/legal/terms'), findsOneWidget);
    });

    testWidgets('roue en or : un réglage absent n\'est pas inventé', (
      tester,
    ) async {
      when(
        () => repository.getRules(WheelKind.gold),
      ).thenAnswer((_) async => const WheelRules(chances: 3));
      await pump(tester, screen(WheelKind.gold));
      expect(find.text('Règles de la roue en or'), findsOneWidget);
      expect(find.textContaining('à chaque colis livré'), findsOneWidget);
      expect(find.textContaining('nouvelle série'), findsNothing);
      expect(find.textContaining('par mois'), findsNothing);
      expect(find.textContaining('ans et plus'), findsNothing);
    });

    testWidgets('échec puis réessai', (tester) async {
      when(
        () => repository.getRules(WheelKind.normal),
      ).thenThrow(const OfflineException());
      await pump(tester, screen(WheelKind.normal));
      when(
        () => repository.getRules(WheelKind.normal),
      ).thenAnswer((_) async => kRules);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Comment ça marche'), findsOneWidget);
    });
  });

  group('mes récompenses', () {
    final screen = BlocProvider(
      create: (_) => RewardsCubit(repository)..select(RewardStatusFilter.toUse),
      child: const RewardsScreen(),
    );
    void page(RewardStatusFilter filter, RewardPage result, {int number = 0}) =>
        when(
          () => repository.getRewards(filter, page: number),
        ).thenAnswer((_) async => result);

    testWidgets('onglets : à utiliser, utilisées, expirées', (tester) async {
      page(
        RewardStatusFilter.toUse,
        RewardPage(
          content: [
            kCode,
            Reward(
              id: 'r3',
              type: RewardType.priceCode,
              origin: RewardOrigin.referralWelcome,
              code: 'BIENVENUE',
              percent: 5,
              expiresAt: kCode.expiresAt,
            ),
          ],
        ),
      );
      page(
        RewardStatusFilter.used,
        RewardPage(
          content: [
            Reward(
              id: 'r2',
              type: RewardType.wallet,
              origin: RewardOrigin.wheelGold,
              amount: 2,
              currency: 'EUR',
              obtainedAt: DateTime(2026, 12, 20),
            ),
            Reward(
              id: 'r4',
              type: RewardType.feeCode,
              origin: RewardOrigin.referral,
              code: 'MERCI',
              percent: 100,
              usedAt: DateTime(2026, 12, 21),
            ),
          ],
        ),
      );
      page(
        RewardStatusFilter.expired,
        RewardPage(
          content: [
            Reward(
              id: 'r5',
              type: RewardType.feeCode,
              code: 'TARD',
              percent: 20,
              expiresAt: DateTime(2026, 12),
            ),
            const Reward(
              id: 'r6',
              type: RewardType.wallet,
              origin: RewardOrigin.wheel,
              amount: 1,
            ),
          ],
        ),
      );
      await pump(tester, screen);
      expect(_text('Jusqu\'à -80 % sur vos frais'), findsOneWidget);
      expect(_text('-5 % sur votre envoi'), findsOneWidget);
      expect(find.textContaining('Cadeau de bienvenue.'), findsOneWidget);
      expect(find.text('Copier'), findsNWidgets(2));
      await tester.tap(find.byKey(const Key('reward-copy-ROUE-AISS7K')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Code copié'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));

      await tester.tap(find.text('Utilisées'));
      await tester.pumpAndSettle();
      expect(_text('2 € sur votre solde'), findsOneWidget);
      expect(
        find.textContaining('Gagné à la roue en or, le 20 décembre 2026.'),
        findsOneWidget,
      );
      expect(
        find.text('Récompense de parrainage. Utilisé le 21 décembre 2026.'),
        findsOneWidget,
      );
      // Un code déjà utilisé ne se copie plus.
      expect(find.text('Copier'), findsNothing);

      await tester.tap(find.text('Expirées'));
      await tester.pumpAndSettle();
      expect(find.text('Expiré le 1er décembre 2026.'), findsOneWidget);
    });

    testWidgets('onglets vides', (tester) async {
      when(
        () => repository.getRewards(any()),
      ).thenAnswer((_) async => const RewardPage(content: []));
      await pump(tester, screen);
      expect(find.text('Aucun code à utiliser'), findsOneWidget);
      await tester.tap(find.text('Utilisées'));
      await tester.pumpAndSettle();
      expect(find.text('Aucune récompense utilisée'), findsOneWidget);
      await tester.tap(find.text('Expirées'));
      await tester.pumpAndSettle();
      expect(find.text('Aucune récompense expirée'), findsOneWidget);
    });

    testWidgets('défilement : la page suivante arrive', (tester) async {
      Reward code(int i) =>
          Reward(id: 'c$i', type: RewardType.feeCode, code: 'C$i', percent: 20);
      page(
        RewardStatusFilter.toUse,
        RewardPage(content: [for (var i = 0; i < 8; i++) code(i)], last: false),
      );
      page(
        RewardStatusFilter.toUse,
        RewardPage(content: [code(8)], page: 1),
        number: 1,
      );
      await pump(tester, screen);
      await tester.fling(find.byType(ListView), const Offset(0, -3000), 4000);
      await tester.pumpAndSettle();
      await tester.fling(find.byType(ListView), const Offset(0, -3000), 4000);
      await tester.pumpAndSettle();
      expect(find.text('C8'), findsOneWidget);
    });

    testWidgets('échec puis réessai', (tester) async {
      when(
        () => repository.getRewards(any()),
      ).thenThrow(const OfflineException());
      await pump(tester, screen);
      page(RewardStatusFilter.toUse, RewardPage(content: [kCode]));
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('ROUE-AISS7K'), findsOneWidget);
    });

    testWidgets('tirer pour rafraîchir sans réseau : le dit, garde la liste', (
      tester,
    ) async {
      page(RewardStatusFilter.toUse, RewardPage(content: [kCode]));
      await pump(tester, screen);
      when(
        () => repository.getRewards(any()),
      ).thenThrow(const OfflineException());
      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('ROUE-AISS7K'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp en ${locale.languageCode}, sombre', (tester) async {
        useSmallPhone(tester);
        page(RewardStatusFilter.toUse, RewardPage(content: [kCode]));
        await pump(tester, screen, locale: locale, theme: AppTheme.dark());
        expect(tester.takeException(), isNull);
        expect(
          find.text(locale == AppL10n.fr ? 'Copier' : 'Copy'),
          findsOneWidget,
        );
      });
    }
  });

  group('lignes de Moi', () {
    late WheelsCubit wheels;
    setUp(() {
      wheels = WheelsCubit(repository, analytics, now: () => kServerTime);
      addTearDown(wheels.close);
    });

    Future<void> tiles(WidgetTester tester, WheelsOverview? overview) async {
      if (overview == null) {
        when(repository.getWheels).thenThrow(const NotFoundException());
      } else {
        when(repository.getWheels).thenAnswer((_) async => overview);
      }
      await pump(
        tester,
        Scaffold(
          body: BlocProvider.value(
            value: wheels,
            child: const ProfileRewardsTiles(),
          ),
        ),
      );
    }

    testWidgets('prête : chances, Jouer, récompenses à utiliser', (
      tester,
    ) async {
      await tiles(tester, overviewOf(rewardsToUse: 2));
      expect(find.text('3 chances pour gagner'), findsOneWidget);
      expect(find.text('Jouer'), findsOneWidget);
      expect(find.text('2 à utiliser'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-wheel')));
      await tester.pumpAndSettle();
      expect(find.text('route:/profile/wheel?kind=normal'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      verify(repository.getWheels).called(2);
    });

    testWidgets('récompenses : ouvre l\'écran', (tester) async {
      await tiles(tester, overviewOf());
      expect(find.text('Vos codes et vos gains'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-rewards')));
      await tester.pumpAndSettle();
      expect(find.text('route:/profile/rewards'), findsOneWidget);
    });

    for (final (name, overview) in [
      ('back ancien', null),
      (
        'deux roues fermées',
        overviewOf(normal: const Wheel.closed(), gold: const Wheel.closed()),
      ),
    ]) {
      testWidgets('$name : rien', (tester) async {
        await tiles(tester, overview);
        expect(find.byType(DonyListTile), findsNothing);
      });
    }

    testWidgets('roues fermées, un code à utiliser : seule la ligne des '
        'récompenses reste', (tester) async {
      await tiles(
        tester,
        overviewOf(
          normal: const Wheel.closed(),
          gold: const Wheel.closed(),
          rewardsToUse: 1,
        ),
      );
      expect(find.byKey(const Key('profile-wheel')), findsNothing);
      expect(find.text('1 à utiliser'), findsOneWidget);
    });

    for (final (overview, title, subtitle) in [
      (
        overviewOf(
          normal: Wheel(
            status: WheelStatus.waiting,
            nextAt: DateTime(2026, 12, 25, 17),
          ),
        ),
        'Roue des récompenses',
        'Prochaines chances : 25 déc., 17:00',
      ),
      (
        overviewOf(
          normal: Wheel(
            status: WheelStatus.monthlyCap,
            capResetsAt: DateTime(2027),
          ),
        ),
        'Roue des récompenses',
        'De retour le 1er janvier',
      ),
      (
        overviewOf(normal: const Wheel(status: WheelStatus.ageRequired)),
        'Roue des récompenses',
        'Réservée aux 18 ans et plus',
      ),
      (
        overviewOf(normal: waiting(), gold: kGoldReady),
        'Roue en or',
        '3 chances pour gagner',
      ),
      (
        overviewOf(normal: const Wheel.closed()),
        'Roue en or',
        'S\'ouvre à chaque colis livré, avec de plus gros lots.',
      ),
      (
        overviewOf(
          normal: const Wheel.closed(),
          gold: const Wheel(status: WheelStatus.suspended),
        ),
        'Roue en or',
        'En pause',
      ),
    ]) {
      testWidgets('$title : $subtitle', (tester) async {
        await tiles(tester, overview);
        expect(find.text(title), findsOneWidget);
        expect(_text(subtitle), findsOneWidget);
      });
    }

    testWidgets('tirer pour rafraîchir relit la roue', (tester) async {
      await tiles(tester, overviewOf());
      notifyProfileRefreshRequested();
      await tester.pump();
      verify(repository.getWheels).called(2);
    });
  });

  testWidgets('code promo : un code à utiliser se touche et s\'applique', (
    tester,
  ) async {
    getIt.registerFactory(() => RewardCodesCubit(repository));
    addTearDown(getIt.unregister<RewardCodesCubit>);
    when(() => repository.getRewards(any())).thenAnswer(
      (_) async => RewardPage(
        content: [
          kCode,
          for (var i = 0; i < 4; i++)
            Reward(
              id: '$i',
              type: RewardType.feeCode,
              code: 'AUTRE$i',
              percent: 20,
            ),
        ],
      ),
    );
    final ctrl = TextEditingController();
    final error = ValueNotifier<String?>(null);
    addTearDown(ctrl.dispose);
    addTearDown(error.dispose);
    var applied = 0;
    await pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => PromoCodeSheet.show(
              context,
              ctrl: ctrl,
              error: error,
              onApply: () => applied++,
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Vos codes'), findsOneWidget);
    // Trois au plus : la saisie reste le geste principal.
    expect(find.byType(DonyListTile), findsNWidgets(3));
    final code = find.byKey(const Key('reward-code-ROUE-AISS7K'));
    await tester.ensureVisible(code);
    await tester.tap(code);
    expect(ctrl.text, 'ROUE-AISS7K');
    expect(applied, 1);
    expectDonyButtonLabelsFit(
      tester,
      find.byKey(const Key('donyBottomSheetFooter')),
    );
  });
}
