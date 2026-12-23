import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/screens/wheel_screen.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_notifications_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/l10n_test_helpers.dart';
import '../rewards_test_doubles.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _objectives = [
  WheelObjective(type: WheelObjectiveType.parcelSent, chances: 3),
  WheelObjective(type: WheelObjectiveType.tripFirstParcel, chances: 3),
  WheelObjective(type: WheelObjectiveType.accountCompleted, chances: 3),
  WheelObjective(type: WheelObjectiveType.paymentMethodAdded, chances: 1),
];

String _plain(String s) => s.replaceAll(RegExp('[\u00a0\u202f]'), ' ');

Finder _text(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data != null && _plain(w.data!) == text,
);

enum WheelTestLeave { unseen, noAnswer }

void main() {
  late MockRewardsRepository repository;
  late RecordingAnalytics analytics;
  late WheelsCubit wheels;
  late _MockAuthBloc auth;
  late DateTime now;
  late bool notificationsAllowed;
  late GoRouter router;

  setUpAll(() async {
    registerRewardsFallbacks();
    await loadAppFonts();
  });

  setUp(() {
    // Doublons filtrés à l'heure réelle, d'un test à l'autre.
    DonySnackbar.clearDedup();
    repository = MockRewardsRepository();
    analytics = RecordingAnalytics();
    now = kServerTime;
    notificationsAllowed = true;
    wheels = WheelsCubit(
      repository,
      analytics,
      now: () => now,
      newKey: () => 'cle',
    );
    auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(const AuthInitial());
    when(() => repository.getRules(any())).thenAnswer((_) async => kRules);
    addTearDown(wheels.close);
  });

  void overview(WheelsOverview value) =>
      when(repository.getWheels).thenAnswer((_) async => value);

  Future<void> open(
    WidgetTester tester, {
    WheelKind kind = WheelKind.normal,
    Locale locale = AppL10n.fr,
    ThemeData? theme,
  }) async {
    router = GoRouter(
      initialLocation: '/wheel',
      routes: [
        GoRoute(
          path: '/wheel',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider<WheelsCubit>.value(value: wheels),
              BlocProvider(
                create: (_) => WheelSpinCubit(repository, wheels, kind),
              ),
            ],
            child: WheelScreen(
              requestNotifications: () async => notificationsAllowed,
            ),
          ),
        ),
      ],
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
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Laisse la roue finir : l'attente de l'écran a un minuteur, jamais stable.
  Future<void> run(WidgetTester tester, [int ms = 6000]) async {
    for (var i = 0; i < ms; i += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> spin(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester);
  }

  testWidgets('prête : trois chances, tourner, règles', (tester) async {
    overview(overviewOf());
    await open(tester);
    expect(find.text('Tournez, c\'est gratuit'), findsOneWidget);
    expect(find.text('3 chances'), findsOneWidget);
    expect(analytics.events, [
      const SentEvent('wheel_opened', {'kind': 'normal', 'status': 'READY'}),
    ]);
    expect(find.text('Tourner la roue'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wheel-rules-link')));
    await run(tester, 500);
    expect(find.text('route:/profile/wheel/rules?kind=normal'), findsOneWidget);
  });

  testWidgets('gain : feuille avec le code, copie, puis attente', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    overview(overviewOf());
    when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
    await open(tester);
    overview(overviewOf(normal: waiting(), rewardsToUse: 1));
    await spin(tester);

    final title = tester.widget<Text>(find.byKey(const Key('wheel-win-title')));
    expect(_plain(title.data!), 'Gagné : jusqu\'à -80 % sur vos frais');
    final terms = tester.widget<Text>(find.byKey(const Key('wheel-win-terms')));
    expect(
      _plain(terms.data!),
      'À utiliser avant le 6 janvier 2027, une seule fois. '
      'Frais minimum de 1 € par envoi.',
    );
    expectDonyButtonLabelsFit(
      tester,
      find.byKey(const Key('donyBottomSheetFooter')),
    );
    await tester.tap(find.byKey(const Key('wheel-win-copy')));
    await run(tester, 300);
    expect(copied, ['ROUE-AISS-7K2F']);

    await tester.tap(find.byKey(const Key('wheel-win-later')));
    await run(tester, 600);
    expect(_text('5 h 0 min'), findsOneWidget);
    expect(find.byKey(const Key('wheel-spin-button')), findsNothing);
  });

  testWidgets('gain : « Envoyer un colis » ouvre l\'envoi', (tester) async {
    overview(overviewOf());
    when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
    await open(tester);
    await spin(tester);
    await tester.tap(find.byKey(const Key('wheel-win-use')));
    await run(tester, 600);
    expect(find.text('route:/parcels/send-intro'), findsOneWidget);
  });

  testWidgets('frais offerts : aucun frais minimum annoncé', (tester) async {
    overview(overviewOf());
    when(() => repository.spin(any(), any())).thenAnswer(
      (_) async => WheelSpin(
        segmentIndex: 9,
        won: true,
        prize: const WheelPrize.feeCode(100),
        code: 'C',
        wheel: waiting(),
      ),
    );
    await open(tester);
    await spin(tester);
    expect(find.text('Gagné : frais offerts'), findsWidgets);
    expect(find.text('À utiliser une seule fois.'), findsOneWidget);
  });

  testWidgets('règles illisibles : le minimum est dit sans montant', (
    tester,
  ) async {
    overview(overviewOf());
    when(() => repository.getRules(any())).thenThrow(const OfflineException());
    when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
    await open(tester);
    await spin(tester);
    expect(find.textContaining('Un minimum de frais reste dû'), findsOneWidget);
  });

  testWidgets('perdu : chances restantes, puis « Continuer » à la fin', (
    tester,
  ) async {
    const two = Wheel(
      status: WheelStatus.ready,
      chancesLeft: 2,
      chancesTotal: 3,
      segments: kSegments,
    );
    overview(overviewOf());
    when(
      () => repository.spin(any(), any()),
    ).thenAnswer((_) async => lostWith(two));
    await open(tester);
    await spin(tester);
    expect(find.text('Perdu cette fois'), findsOneWidget);
    expect(find.text('Il vous reste 2 chances.'), findsOneWidget);
    expect(find.text('Tourner la roue'), findsOneWidget);

    when(
      () => repository.spin(any(), any()),
    ).thenAnswer((_) async => lostWith(waiting()));
    await spin(tester);
    expect(
      find.text('C\'était votre dernière chance de la série.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Continuer'));
    await run(tester, 300);
    expect(find.byKey(const Key('wheel-countdown')), findsOneWidget);
  });

  testWidgets('lecteur d\'écran : le nombre de chances restantes est juste', (
    tester,
  ) async {
    overview(overviewOf());
    when(() => repository.spin(any(), any())).thenAnswer(
      (_) async => lostWith(
        const Wheel(
          status: WheelStatus.ready,
          chancesLeft: 2,
          chancesTotal: 3,
          segments: kSegments,
        ),
      ),
    );
    await open(tester);
    await spin(tester);
    expect(
      tester.takeAnnouncements().map((a) => a.message),
      contains('Perdu cette fois. Il vous reste 2 chances.'),
    );
  });

  group('tour resté sans résultat', () {
    Future<void> leaveOne(WheelTestLeave how) async {
      final ticket = await wheels.beginSpin(WheelKind.normal);
      if (how == WheelTestLeave.unseen) wheels.keepUnseen(ticket, kWin80);
    }

    testWidgets('gain pas vu : la feuille s\'ouvre à la prochaine ouverture', (
      tester,
    ) async {
      overview(overviewOf(normal: waiting()));
      await leaveOne(WheelTestLeave.unseen);
      await open(tester);
      await run(tester, 800);
      expect(find.byKey(const Key('wheel-win-title')), findsOneWidget);
      verifyNever(() => repository.spin(any(), any()));
      await tester.tap(find.byKey(const Key('wheel-win-later')));
      await run(tester, 600);
      expect(find.byKey(const Key('wheel-countdown')), findsOneWidget);
    });

    testWidgets('clé en attente, roue en attente : rejouée, gain montré', (
      tester,
    ) async {
      overview(overviewOf(normal: waiting()));
      when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
      await leaveOne(WheelTestLeave.noAnswer);
      await open(tester);
      await run(tester, 800);
      verify(() => repository.spin(WheelKind.normal, 'cle')).called(1);
      expect(find.byKey(const Key('wheel-win-title')), findsOneWidget);
    });

    testWidgets('finalement perdu : dit sans tourner la roue', (tester) async {
      overview(overviewOf(normal: waiting()));
      when(
        () => repository.spin(any(), any()),
      ).thenAnswer((_) async => lostWith(kReady));
      await leaveOne(WheelTestLeave.noAnswer);
      await open(tester);
      await run(tester, 500);
      expect(
        find.text('Votre dernier tour : perdu cette fois.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wheel-countdown')), findsOneWidget);
      await run(tester, 5000);
    });

    testWidgets('retour pendant le tour : jamais bloqué, gain gardé', (
      tester,
    ) async {
      overview(overviewOf());
      when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
      await open(tester);
      await tester.tap(find.byKey(const Key('wheel-spin-button')));
      await run(tester, 800);
      router.go('/ailleurs');
      await run(tester, 800);
      expect(find.text('route:/ailleurs'), findsOneWidget);
      router.go('/wheel');
      await run(tester, 1200);
      expect(find.byKey(const Key('wheel-win-title')), findsOneWidget);
    });
  });

  testWidgets('lot inconnu : une récompense, vers « Mes récompenses »', (
    tester,
  ) async {
    overview(overviewOf());
    when(() => repository.spin(any(), any())).thenAnswer(
      (_) async => WheelSpin(
        segmentIndex: 3,
        won: true,
        prize: const WheelPrize.unknown(),
        wheel: waiting(),
      ),
    );
    await open(tester);
    await spin(tester);
    expect(find.text('Gagné : une récompense'), findsWidgets);
    expect(
      find.text('Votre gain est rangé dans Mes récompenses.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('wheel-win-terms')), findsNothing);
    await tester.tap(find.text('Voir mes récompenses'));
    await run(tester, 600);
    expect(find.text('route:/profile/rewards'), findsOneWidget);
  });

  testWidgets('hors ligne : aucun résultat, « Réessayer » rejoue', (
    tester,
  ) async {
    overview(overviewOf());
    when(
      () => repository.spin(any(), any()),
    ).thenThrow(const OfflineException());
    await open(tester);
    await spin(tester);
    expect(find.textContaining('votre tour est gardé'), findsOneWidget);
    expect(find.text('Perdu cette fois'), findsNothing);

    when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
    await tester.tap(find.text('Réessayer'));
    await run(tester);
    expect(find.byKey(const Key('wheel-win-title')), findsOneWidget);
    verify(() => repository.spin(WheelKind.normal, 'cle')).called(2);
  });

  testWidgets('refus du serveur : message, état relu', (tester) async {
    overview(overviewOf());
    when(
      () => repository.spin(any(), any()),
    ).thenThrow(const ConflictException('x', code: 'wheel-not-ready'));
    await open(tester);
    overview(overviewOf(normal: waiting()));
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester, 800);
    expect(find.text('La roue n\'est pas prête'), findsOneWidget);
    expect(find.byKey(const Key('wheel-countdown')), findsOneWidget);
    await run(tester, 5000);
  });

  testWidgets('attente : le compte à rebours descend puis relit la roue', (
    tester,
  ) async {
    overview(overviewOf(normal: waiting()));
    await open(tester);
    expect(find.text('Vos 3 prochaines chances dans'), findsOneWidget);
    expect(_text('5 h 0 min'), findsOneWidget);
    now = now.add(const Duration(hours: 4, minutes: 59, seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(_text('30 s'), findsOneWidget);

    clearInteractions(repository);
    overview(overviewOf());
    now = now.add(const Duration(seconds: 31));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    verify(repository.getWheels).called(1);
    expect(find.text('Tourner la roue'), findsOneWidget);
  });

  testWidgets('attente dépassée, serveur en retard : relit sans marteler', (
    tester,
  ) async {
    overview(overviewOf(normal: waiting()));
    await open(tester);
    clearInteractions(repository);
    // Le serveur se croit encore à 14:59:59 à chaque lecture.
    when(repository.getWheels).thenThrow(const OfflineException());
    now = now.add(const Duration(hours: 6));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    verify(repository.getWheels).called(1);
  });

  for (final (type, route) in [
    (WheelObjectiveType.parcelSent, '/parcels/send-intro'),
    (WheelObjectiveType.tripFirstParcel, '/trips/publish-intro'),
    (WheelObjectiveType.accountCompleted, '/kyc/verify?back=1'),
    (WheelObjectiveType.paymentMethodAdded, '/payments/commission-method'),
  ]) {
    testWidgets('objectif ${type.wire} → $route', (tester) async {
      overview(overviewOf(normal: waiting(objectives: _objectives)));
      await open(tester);
      final tile = find.byKey(Key('wheel-objective-${type.wire}'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await run(tester, 600);
      expect(find.text('route:$route'), findsOneWidget);
      expect(
        analytics.events.last,
        SentEvent('wheel_objective_tapped', {
          'objective': type.wire,
          'source': 'screen',
        }),
      );
      clearInteractions(repository);
      router.pop();
      await run(tester, 600);
      verify(repository.getWheels).called(1);
    });
  }

  testWidgets('compte vérifié : « Terminer mon compte » ouvre le profil', (
    tester,
  ) async {
    when(() => auth.state).thenReturn(
      const AuthAuthenticated(
        UserModel(
          id: 'u',
          roles: ['SENDER'],
          kycStatus: 'VERIFIED',
          status: 'ACTIVE',
        ),
      ),
    );
    overview(overviewOf(normal: waiting(objectives: _objectives)));
    await open(tester);
    final tile = find.byKey(const Key('wheel-objective-ACCOUNT_COMPLETED'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await run(tester, 600);
    expect(find.text('route:/profile/edit'), findsOneWidget);
  });

  testWidgets('objectif déjà donné : coché, sans action', (tester) async {
    overview(
      overviewOf(
        normal: waiting(
          objectives: const [
            WheelObjective(
              type: WheelObjectiveType.accountCompleted,
              chances: 3,
              done: true,
            ),
          ],
        ),
      ),
    );
    await open(tester);
    expect(find.text('Chances déjà reçues'), findsOneWidget);
    await tester.tap(find.text('Terminer mon compte'));
    await run(tester, 400);
    expect(find.textContaining('route:'), findsNothing);
  });

  testWidgets('plafond du mois : jour de retour, pas de « rejouez »', (
    tester,
  ) async {
    overview(
      overviewOf(
        normal: Wheel(
          status: WheelStatus.monthlyCap,
          capResetsAt: DateTime(2027),
          objectives: _objectives,
        ),
      ),
    );
    await open(tester);
    expect(find.text('1er janvier'), findsOneWidget);
    expect(find.text('Ou rejouez tout de suite'), findsNothing);
    expect(find.byKey(const Key('wheel-objective-PARCEL_SENT')), findsNothing);
  });

  group('rappel', () {
    final toggle = find.byKey(const Key('wheel-reminder-switch'));

    testWidgets('notifications ouvertes : enregistré, sans feuille', (
      tester,
    ) async {
      overview(overviewOf(normal: waiting()));
      when(
        () => repository.setReminder(enabled: true),
      ).thenAnswer((_) async {});
      await open(tester);
      await tester.tap(toggle);
      await run(tester, 400);
      expect(tester.widget<Switch>(toggle).value, isTrue);
      expect(find.text('Autorisez les notifications'), findsNothing);
    });

    testWidgets('notifications coupées : feuille vers les réglages', (
      tester,
    ) async {
      notificationsAllowed = false;
      overview(overviewOf(normal: waiting()));
      when(
        () => repository.setReminder(enabled: true),
      ).thenAnswer((_) async {});
      await open(tester);
      await tester.tap(toggle);
      await run(tester, 600);
      expect(find.text('Autorisez les notifications'), findsOneWidget);
    });

    testWidgets('échec : revient et le dit', (tester) async {
      overview(overviewOf(normal: waiting()));
      when(
        () => repository.setReminder(enabled: true),
      ).thenThrow(const OfflineException());
      await open(tester);
      await tester.tap(toggle);
      await run(tester, 400);
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
      await run(tester, 5000);
    });

    testWidgets('désactivation : ni permission ni feuille', (tester) async {
      notificationsAllowed = false;
      overview(overviewOf(normal: waiting(), reminderEnabled: true));
      when(
        () => repository.setReminder(enabled: false),
      ).thenAnswer((_) async {});
      await open(tester);
      await tester.tap(toggle);
      await run(tester, 400);
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(find.text('Autorisez les notifications'), findsNothing);
    });
  });

  testWidgets('la feuille ouvre les réglages de notifications', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      localizedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                showWheelNotificationsSheet(
                  context,
                  openSettings: () async => opened++,
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wheel-open-notification-settings')));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('Autorisez les notifications'), findsNothing);
  });

  group('majorité', () {
    setUp(
      () => overview(
        overviewOf(normal: const Wheel(status: WheelStatus.ageRequired)),
      ),
    );

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp, ${locale.languageCode} : confirmée, la roue '
          's\'ouvre', (tester) async {
        useSmallPhone(tester);
        when(repository.confirmAdult).thenAnswer((_) async {});
        await open(tester, locale: locale);
        await run(tester, 600);
        expectDonyButtonLabelsFit(tester, find.byType(WheelScreen));
        overview(overviewOf());
        await tester.tap(find.byKey(const Key('wheel-age-confirm')));
        await run(tester, 300);
        verify(repository.confirmAdult).called(1);
        expect(find.byKey(const Key('wheel-spin-button')), findsOneWidget);
      });
    }

    testWidgets('échec : le dit, la question reste', (tester) async {
      when(repository.confirmAdult).thenThrow(const OfflineException());
      await open(tester);
      await run(tester, 600);
      await tester.tap(find.text('J\'ai 18 ans ou plus'));
      await run(tester, 400);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('J\'ai 18 ans ou plus'), findsOneWidget);
      await run(tester, 5000);
    });

    testWidgets('« Pas encore » quitte l\'écran', (tester) async {
      await open(tester);
      await run(tester, 600);
      await tester.tap(find.text('Pas encore'));
      await run(tester, 600);
      expect(find.text('route:/profile'), findsOneWidget);
      verifyNever(repository.confirmAdult);
    });
  });

  testWidgets('roue fermée', (tester) async {
    overview(overviewOf(normal: const Wheel.closed()));
    await open(tester);
    await run(tester, 600);
    expect(find.text('La roue n\'est pas disponible'), findsOneWidget);
  });

  testWidgets('route inconnue du back : roue indisponible', (tester) async {
    when(repository.getWheels).thenThrow(const NotFoundException());
    await open(tester);
    await run(tester, 600);
    expect(find.text('La roue n\'est pas disponible'), findsOneWidget);
  });

  testWidgets('échec à l\'ouverture : réessayer', (tester) async {
    when(repository.getWheels).thenThrow(const OfflineException());
    await open(tester);
    await run(tester, 600);
    overview(overviewOf());
    await tester.tap(find.text('Réessayer'));
    await run(tester, 300);
    expect(find.text('Tourner la roue'), findsOneWidget);
  });

  testWidgets('chargement : aucun message', (tester) async {
    final answer = Completer<WheelsOverview>();
    when(repository.getWheels).thenAnswer((_) => answer.future);
    await open(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    answer.complete(overviewOf());
    await tester.pump();
    await tester.pump();
    expect(find.text('Tourner la roue'), findsOneWidget);
  });

  group('roue en or', () {
    testWidgets('prête : lots de solde, gain expliqué, portefeuille', (
      tester,
    ) async {
      overview(overviewOf(gold: kGoldReady));
      when(() => repository.spin(any(), any())).thenAnswer(
        (_) async => const WheelSpin(
          segmentIndex: 4,
          won: true,
          prize: WheelPrize.wallet(2, 'EUR'),
          wheel: kGoldLocked,
        ),
      );
      await open(tester, kind: WheelKind.gold);
      expect(find.text('La roue en or est à vous'), findsOneWidget);
      expect(find.textContaining('Gagnez du solde Yadony'), findsOneWidget);
      expect(
        Theme.of(
          tester.element(find.text('La roue en or est à vous')),
        ).scaffoldBackgroundColor,
        DonyColors.ink800,
      );
      await spin(tester);
      expect(_text('Gagné : 2 € sur votre solde'), findsWidgets);
      expect(find.textContaining('colis payés en espèces'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wheel-win-use')));
      await run(tester, 600);
      expect(find.text('route:/payments/wallet'), findsOneWidget);
    });

    testWidgets('fermée puis en pause : explication et règles', (tester) async {
      overview(overviewOf());
      await open(tester, kind: WheelKind.gold);
      await run(tester, 600);
      expect(find.text('La roue en or est fermée'), findsOneWidget);
      overview(overviewOf(gold: const Wheel(status: WheelStatus.suspended)));
      await wheels.load();
      await run(tester, 600);
      expect(find.text('La roue en or est en pause'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wheel-rules-link')));
      await run(tester, 600);
      expect(find.text('route:/profile/wheel/rules?kind=gold'), findsOneWidget);
    });

    testWidgets('carte depuis la roue normale', (tester) async {
      overview(overviewOf(normal: waiting(), gold: kGoldReady));
      await open(tester);
      expect(find.text('3 chances pour gagner'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wheel-gold-card')));
      await run(tester, 600);
      expect(find.text('route:/profile/wheel?kind=gold'), findsOneWidget);
    });

    testWidgets('masquée si elle est fermée au pays', (tester) async {
      overview(overviewOf(normal: waiting(), gold: const Wheel.closed()));
      await open(tester);
      expect(find.byKey(const Key('wheel-gold-card')), findsNothing);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final kind in WheelKind.values) {
      testWidgets('360 dp, ${locale.languageCode}, ${kind.wire} : '
          'libellés entiers, rien ne déborde', (tester) async {
        useSmallPhone(tester);
        overview(overviewOf(gold: kGoldReady));
        when(
          () => repository.spin(any(), any()),
        ).thenAnswer((_) async => kWin80);
        await open(tester, kind: kind, locale: locale, theme: AppTheme.dark());
        expectDonyButtonLabelsFit(tester, find.byType(WheelScreen));
        await spin(tester);
        expectDonyButtonLabelsFit(
          tester,
          find.byKey(const Key('donyBottomSheetFooter')),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('360 dp, ${locale.languageCode} : attente', (tester) async {
      useSmallPhone(tester);
      overview(overviewOf(normal: waiting(objectives: _objectives)));
      await open(tester, locale: locale);
      expect(tester.takeException(), isNull);
      for (final type in WheelObjectiveType.values) {
        expect(
          find.byKey(Key('wheel-objective-${type.wire}'), skipOffstage: false),
          findsOneWidget,
        );
      }
    });
  }
}
