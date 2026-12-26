import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_moment_host.dart';
import 'package:dony/features/video_modal/data/models/parcel_role.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/features/video_modal/presentation/video_modal_gate.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../rewards_test_doubles.dart';

const _trip = WheelObjective(
  type: WheelObjectiveType.tripFirstParcel,
  chances: 3,
);
const _parcel = WheelObjective(type: WheelObjectiveType.parcelSent, chances: 3);

WheelsOverview _overview({
  Wheel normal = kReady,
  Wheel gold = kGoldLocked,
  String moment = 'TRIP_PUBLISHED',
  String content = 'NORMAL',
  String frequency = 'DAILY',
  int delaySeconds = 0,
  bool allowed = true,
}) => WheelsOverview(
  serverTime: kServerTime,
  normal: normal,
  gold: gold,
  modalAllowed: allowed,
  moments: [
    WheelMoment(
      moment: moment,
      content: content,
      frequency: frequency,
      delaySeconds: delaySeconds,
    ),
  ],
);

void main() {
  late MockRewardsRepository repository;
  late RecordingAnalytics analytics;
  late WheelsCubit wheels;
  late WheelMomentMemory memory;
  late DateTime now;
  late bool allowed;
  late bool busy;
  late String? account;
  late GoRouter router;
  late WheelSpinCubit spinning;

  final title = find.byKey(const Key('wheel-modal-title'));

  setUpAll(() async {
    registerRewardsFallbacks();
    await loadAppFonts();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VideoModalPresenter.resetForTest();
    VideoModalMoments.resetForTest();
    // Doublons filtrés à l'heure réelle, d'un test à l'autre.
    DonySnackbar.clearDedup();
    repository = MockRewardsRepository();
    analytics = RecordingAnalytics();
    now = kServerTime;
    wheels = WheelsCubit(
      repository,
      analytics,
      now: () => now,
      newKey: () => 'cle',
    );
    addTearDown(wheels.close);
    memory = WheelMomentMemory();
    allowed = true;
    busy = false;
    account = 'awa';
    when(() => repository.getRules(any())).thenAnswer((_) async => kRules);
    when(() => repository.recordDisplay(any(), any())).thenAnswer((_) async {});
  });

  void server(WheelsOverview value) =>
      when(repository.getWheels).thenAnswer((_) async => value);

  List<Object?> reported() =>
      verify(() => repository.recordDisplay(any(), captureAny())).captured;

  Future<void> run(WidgetTester tester, [int ms = 800]) async {
    for (var i = 0; i < ms; i += 100) {
      now = now.add(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    ThemeData? theme,
  }) async {
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => WheelMomentHost(
            cubit: wheels,
            memory: memory,
            accountId: () => account,
            canPresent: (context, {required onShell}) =>
                allowed && isVideoModalFrontmost(context),
            isBusy: () => busy,
            clock: () => now,
            createSpin: (kind) => spinning = WheelSpinCubit(
              repository,
              wheels,
              kind,
              source: 'modal',
            ),
            child: const Scaffold(body: TextField(key: Key('champ'))),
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
    await run(tester, 200);
  }

  void emit(VideoModalTrigger trigger, {BuildContext? origin}) =>
      VideoModalMoments.notify(
        VideoModalMoment.action(trigger),
        origin: origin,
      );

  void emitAccepted(String bidId, Set<ParcelRole> roles) =>
      VideoModalMoments.instance.emit(
        VideoModalMoment.parcelStep(
          trigger: VideoModalTrigger.parcelAccepted,
          bidId: bidId,
          roles: roles,
          variables: const {},
        ),
      );

  /// Écran de succès réel, d'où part le moment.
  Future<void> success(
    WidgetTester tester,
    VideoModalTrigger trigger, {
    VoidCallback? share,
  }) async {
    unawaited(
      Navigator.of(
        tester.element(find.byKey(const Key('champ'))),
        rootNavigator: true,
      ).push(
        MaterialPageRoute<void>(
          builder: (_) => DonySuccessScreen(
            mascotteType: DonyMascotteType.succes,
            title: 'Publié',
            subtitle: 'ok',
            ctaLabel: 'Suite',
            onCta: () {},
            modalMoment: VideoModalMoment.action(trigger),
            momentShare: share,
          ),
        ),
      ),
    );
    await run(tester, 3000);
  }

  testWidgets('moment réglé : la roue s\'ouvre, « Plus tard » est compté', (
    tester,
  ) async {
    server(_overview());
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    expect(find.text('Votre roue est prête'), findsOneWidget);
    expect(find.text('Tourner la roue'), findsOneWidget);
    expect(VideoModalPresenter.isPresenting, isTrue);

    await tester.tap(find.text('Plus tard'));
    await run(tester);
    expect(title, findsNothing);
    expect(VideoModalPresenter.isPresenting, isFalse);
    expect(reported(), ['SHOWN', 'LATER']);
    expect(analytics.events, [
      const SentEvent('wheel_modal_shown', {
        'moment': 'TRIP_PUBLISHED',
        'content': 'NORMAL',
      }),
      const SentEvent('wheel_modal_dismissed', {
        'moment': 'TRIP_PUBLISHED',
        'content': 'NORMAL',
        'action': 'later',
      }),
    ]);
  });

  testWidgets('croix : fermée, et pas deux fois le même jour', (tester) async {
    server(_overview());
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    await tester.tap(find.byKey(const Key('wheel-modal-close')));
    await run(tester);
    expect(reported(), ['SHOWN', 'CLOSED']);

    clearInteractions(repository);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    expect(title, findsNothing);
    // Déjà montrée aujourd'hui : le serveur n'est pas interrogé.
    verifyNever(repository.getWheels);
  });

  testWidgets('gain sur place : un seul PLAYED, feuille du gain, puis envoi', (
    tester,
  ) async {
    server(_overview());
    when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester, 6000);
    expect(title, findsNothing);
    expect(find.byKey(const Key('wheel-win-title')), findsOneWidget);
    expect(VideoModalPresenter.isPresenting, isTrue);
    await tester.tap(find.byKey(const Key('wheel-win-use')));
    await run(tester);
    expect(find.text('route:/parcels/send-intro'), findsOneWidget);
    expect(VideoModalPresenter.isPresenting, isFalse);
    expect(reported(), ['SHOWN', 'PLAYED']);
    expect(analytics.names, ['wheel_modal_shown', 'wheel_spun']);
  });

  testWidgets('série perdue : « Continuer » ferme, rien d\'autre compté', (
    tester,
  ) async {
    server(_overview());
    when(
      () => repository.spin(any(), any()),
    ).thenAnswer((_) async => lostWith(waiting()));
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester, 6000);
    await tester.tap(find.text('Continuer'));
    await run(tester);
    expect(title, findsNothing);
    expect(reported(), ['SHOWN', 'PLAYED']);
  });

  testWidgets('refus du serveur : la feuille se ferme sur le message', (
    tester,
  ) async {
    server(_overview());
    when(
      () => repository.spin(any(), any()),
    ).thenThrow(const ConflictException('x', code: 'wheel-not-ready'));
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester);
    expect(title, findsNothing);
    expect(find.text('La roue n\'est pas prête'), findsOneWidget);
    await run(tester, 5000);
  });

  testWidgets('clé rejetée : la feuille reste, le tour se retente', (
    tester,
  ) async {
    server(_overview());
    when(
      () => repository.spin(any(), any()),
    ).thenThrow(const ConflictException('x', code: 'wheel-key-conflict'));
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    await tester.tap(find.byKey(const Key('wheel-spin-button')));
    await run(tester);
    expect(title, findsOneWidget);
    expect(find.text('Tourner la roue'), findsOneWidget);
    await run(tester, 5000);
  });

  group('chances accordées après coup', () {
    testWidgets('relit une fois, 2 s plus tard', (tester) async {
      const earned = Wheel(
        status: WheelStatus.ready,
        chancesLeft: 3,
        chancesTotal: 3,
        seriesSource: 'PARCEL_SENT',
        segments: kSegments,
      );
      server(_overview(moment: 'PARCEL_ACCEPTED', normal: waiting()));
      await pump(tester);
      emitAccepted('b1', {ParcelRole.sender});
      await run(tester, 1500);
      expect(title, findsNothing);
      server(_overview(moment: 'PARCEL_ACCEPTED', normal: earned));
      await run(tester, 1500);
      verify(repository.getWheels).called(2);
      expect(find.text('3 chances gagnées'), findsOneWidget);
      expect(find.textContaining('Merci pour votre envoi'), findsOneWidget);
    });

    testWidgets('toujours rien : renonce en silence', (tester) async {
      server(_overview(moment: 'KYC_VERIFIED', normal: waiting()));
      await pump(tester);
      emit(VideoModalTrigger.kycVerified);
      await run(tester, 6000);
      verify(repository.getWheels).called(2);
      expect(title, findsNothing);
    });

    testWidgets('publication : pas de seconde lecture', (tester) async {
      server(_overview(content: 'OBJECTIVE', normal: waiting()));
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 4000);
      verify(repository.getWheels).called(1);
    });
  });

  testWidgets('colis accepté : une fois par colis, jamais au destinataire', (
    tester,
  ) async {
    server(_overview(moment: 'PARCEL_ACCEPTED', frequency: 'ALWAYS'));
    await pump(tester);
    emitAccepted('b1', {ParcelRole.recipient});
    await run(tester);
    verifyNever(repository.getWheels);

    emitAccepted('b1', {ParcelRole.traveler});
    await run(tester);
    expect(title, findsOneWidget);
    await tester.tap(find.text('Plus tard'));
    await run(tester);
    emitAccepted('b1', {ParcelRole.traveler});
    await run(tester);
    expect(title, findsNothing);
    emitAccepted('b2', {ParcelRole.traveler});
    await run(tester);
    expect(title, findsOneWidget);
  });

  group('laisse passer les autres', () {
    testWidgets('campagne ou avis en préparation : attend son tour', (
      tester,
    ) async {
      busy = true;
      server(_overview());
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 3000);
      expect(title, findsNothing);
      busy = false;
      await run(tester, 1500);
      expect(title, findsOneWidget);
    });

    testWidgets('modal déjà ouvert : jamais deux à la fois', (tester) async {
      final other = Completer<void>();
      unawaited(VideoModalPresenter.exclusive(() => other.future));
      expect(await VideoModalPresenter.exclusive(() async => 1), isNull);
      server(_overview());
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 2000);
      expect(title, findsNothing);
      other.complete();
      await run(tester, 1500);
      expect(title, findsOneWidget);
    });

    testWidgets('écran pris (appel, scan, paiement) : renonce après 2 min', (
      tester,
    ) async {
      allowed = false;
      server(_overview());
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 1000);
      now = now.add(const Duration(minutes: 2));
      await run(tester, 1500);
      allowed = true;
      await run(tester, 2000);
      expect(title, findsNothing);
      verifyNever(() => repository.recordDisplay(any(), any()));
    });

    testWidgets('pendant une saisie : attend', (tester) async {
      server(_overview());
      await pump(tester);
      await tester.tap(find.byKey(const Key('champ')));
      await run(tester, 200);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 2000);
      expect(title, findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await run(tester, 1500);
      expect(title, findsOneWidget);
    });

    testWidgets('chances jouées pendant l\'attente : abandonne', (
      tester,
    ) async {
      allowed = false;
      server(_overview());
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester, 500);
      server(_overview(normal: waiting()));
      await wheels.load();
      allowed = true;
      await run(tester, 2000);
      expect(title, findsNothing);
    });
  });

  group('rien à montrer', () {
    for (final (name, overview) in [
      ('limite du serveur', _overview(allowed: false)),
      ('moment éteint', _overview(moment: 'APP_OPEN')),
    ]) {
      testWidgets(name, (tester) async {
        server(overview);
        await pump(tester);
        emit(VideoModalTrigger.tripPublished);
        await run(tester, 2000);
        expect(title, findsNothing);
      });
    }

    testWidgets('visiteur, ou moment étranger à la roue : aucun appel', (
      tester,
    ) async {
      server(_overview());
      await pump(tester);
      emit(VideoModalTrigger.paymentSucceeded);
      account = null;
      emit(VideoModalTrigger.tripPublished);
      await run(tester);
      verifyNever(repository.getWheels);
    });

    testWidgets('back sans la route : un seul appel pour la session', (
      tester,
    ) async {
      when(repository.getWheels).thenThrow(const NotFoundException());
      await pump(tester);
      emit(VideoModalTrigger.tripPublished);
      await run(tester);
      emit(VideoModalTrigger.requestPublished);
      await run(tester);
      verify(repository.getWheels).called(1);
    });

    testWidgets('sans roue enregistrée : l\'hôte est inerte', (tester) async {
      await tester.pumpWidget(
        WheelMomentHost(
          cubit: null,
          memory: null,
          accountId: () => 'awa',
          canPresent: (_, {required onShell}) => true,
          isBusy: () => false,
          child: const SizedBox(),
        ),
      );
      emit(VideoModalTrigger.tripPublished);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('ouverture de l\'app', () {
    testWidgets('première ouverture du compte : rien', (tester) async {
      server(_overview(moment: 'APP_OPEN'));
      await pump(tester);
      await run(tester, 2000);
      verifyNever(repository.getWheels);
    });

    testWidgets('ensuite : après le délai réglé', (tester) async {
      await WheelMomentMemory().claimAppOpen('awa');
      server(_overview(moment: 'APP_OPEN', delaySeconds: 3));
      await pump(tester);
      await run(tester, 2000);
      expect(title, findsNothing);
      await run(tester, 2500);
      expect(title, findsOneWidget);
    });
  });

  group('objectifs', () {
    testWidgets('trajet publié : étapes, partage de l\'écran', (tester) async {
      var shared = 0;
      server(
        _overview(
          content: 'OBJECTIVE',
          normal: waiting(objectives: const [_trip]),
        ),
      );
      await pump(tester);
      await success(
        tester,
        VideoModalTrigger.tripPublished,
        share: () => shared++,
      );
      expect(find.text('Un colis et la roue s\'ouvre'), findsOneWidget);
      expect(find.text('Trajet publié'), findsOneWidget);
      expect(find.text('Premier colis accepté'), findsOneWidget);
      expect(find.text('3 chances à la roue'), findsOneWidget);
      await tester.tap(find.text('Partager mon trajet'));
      await run(tester);
      expect(shared, 1);
      expect(reported(), ['SHOWN']);
      expect(
        analytics.events.where((e) => e.name.startsWith('wheel_')).last,
        const SentEvent('wheel_objective_tapped', {
          'objective': 'TRIP_FIRST_PARCEL',
          'source': 'modal',
        }),
      );
    });

    testWidgets('demande publiée, écran sans partage : « Plus tard » seul', (
      tester,
    ) async {
      server(
        _overview(
          moment: 'REQUEST_PUBLISHED',
          content: 'OBJECTIVE',
          normal: waiting(objectives: const [_parcel]),
        ),
      );
      await pump(tester);
      await success(tester, VideoModalTrigger.requestPublished);
      expect(find.text('Un voyageur et la roue s\'ouvre'), findsOneWidget);
      expect(find.text('Demande publiée'), findsOneWidget);
      expect(find.byKey(const Key('wheel-objective-action')), findsNothing);
      await tester.tap(find.text('Plus tard'));
      await run(tester);
      expect(reported(), ['SHOWN', 'LATER']);
    });

    testWidgets('recherche sans résultat : publier une demande', (
      tester,
    ) async {
      server(
        _overview(
          moment: 'SEARCH_NO_TRIP_RESULTS',
          content: 'OBJECTIVE',
          normal: waiting(objectives: const [_parcel]),
        ),
      );
      await pump(tester);
      VideoModalMoments.notify(
        VideoModalMoment.search(
          kind: VideoModalSearchKind.trip,
          resultCount: 0,
        ),
      );
      await run(tester);
      expect(find.text('Publiez votre demande'), findsOneWidget);
      await tester.tap(find.text('Publier ma demande'));
      await run(tester);
      expect(find.text('route:/parcels/send-intro'), findsOneWidget);
    });
  });

  group('feuille fermée pendant le tour', () {
    final below = find.byType(DonySuccessScreen);
    final win = find.byKey(const Key('wheel-win-title'));

    /// Tour lancé depuis la feuille ouverte sur l'écran de succès.
    Future<void> play(WidgetTester tester) async {
      server(_overview(frequency: 'ALWAYS'));
      await pump(tester);
      await success(tester, VideoModalTrigger.tripPublished);
      await tester.tap(find.byKey(const Key('wheel-spin-button')));
    }

    Future<void> expectWinNext(WidgetTester tester) async {
      expect(title, findsNothing);
      expect(win, findsNothing);
      expect(below, findsOneWidget);
      expect(await wheels.pendingSpin(WheelKind.normal), isNotNull);
      expect(analytics.names, isNot(contains('wheel_spun')));
      emit(VideoModalTrigger.tripPublished, origin: tester.element(below));
      await run(tester);
      await run(tester);
      expect(win, findsOneWidget);
      expect(below, findsOneWidget);
      // Le résultat était gardé : aucun second appel.
      verify(() => repository.spin(any(), any())).called(1);
      expect(await wheels.pendingSpin(WheelKind.normal), isNull);
    }

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('« Plus tard »', (t) => t.tap(find.text('Plus tard'))),
      ('croix', (t) => t.tap(find.byKey(const Key('wheel-modal-close')))),
      ('geste', (t) => t.tapAt(const Offset(10, 10))),
    ]) {
      testWidgets('$name, juste avant l\'arrêt : écran du dessous intact, gain '
          'gardé', (tester) async {
        when(
          () => repository.spin(any(), any()),
        ).thenAnswer((_) async => kWin80);
        await play(tester);
        await run(tester, 3400);
        expect(spinning.state.phase, WheelSpinPhase.landing);
        await close(tester);
        await run(tester);
        await expectWinNext(tester);
      });
    }

    testWidgets('gain illisible sur la roue, reçu pendant la fermeture : gardé '
        'aussi', (tester) async {
      final answer = Completer<WheelSpin>();
      when(
        () => repository.spin(any(), any()),
      ).thenAnswer((_) => answer.future);
      await play(tester);
      await run(tester, 500);
      await tester.tap(find.text('Plus tard'));
      await tester.pump();
      answer.complete(
        WheelSpin(
          segmentIndex: 12,
          won: true,
          prize: const WheelPrize.feeCode(80),
          wheel: waiting(),
        ),
      );
      await run(tester);
      await expectWinNext(tester);
    });

    testWidgets('refus reçu pendant la fermeture : écran du dessous intact', (
      tester,
    ) async {
      final answer = Completer<WheelSpin>();
      when(
        () => repository.spin(any(), any()),
      ).thenAnswer((_) => answer.future);
      await play(tester);
      await run(tester, 500);
      await tester.tap(find.text('Plus tard'));
      await tester.pump();
      answer.completeError(
        const ConflictException('x', code: 'wheel-not-ready'),
      );
      await run(tester);
      expect(title, findsNothing);
      expect(below, findsOneWidget);
    });

    testWidgets('fenêtre posée par-dessus : seule la feuille se retire', (
      tester,
    ) async {
      when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
      await play(tester);
      await run(tester, 1000);
      unawaited(
        showDialog<void>(
          context: tester.element(below),
          builder: (_) => const Text('par-dessus'),
        ),
      );
      await run(tester, 5000);
      expect(find.text('par-dessus'), findsOneWidget);
      expect(title, findsNothing);
      expect(win, findsOneWidget);
    });

    testWidgets('écran d\'origine disparu : le gain se montre sur le shell', (
      tester,
    ) async {
      when(() => repository.spin(any(), any())).thenAnswer((_) async => kWin80);
      await play(tester);
      await run(tester, 1000);
      final route = ModalRoute.of(tester.element(below))!;
      route.navigator!.removeRoute(route);
      await run(tester, 5000);
      expect(below, findsNothing);
      expect(win, findsOneWidget);
      await tester.tap(find.byKey(const Key('wheel-win-use')));
      await run(tester);
      expect(find.text('route:/parcels/send-intro'), findsOneWidget);
    });
  });

  testWidgets('livraison scannée : jamais sur l\'écran de succès, la roue '
      'attend la fin de la notation', (tester) async {
    server(
      _overview(
        moment: 'DELIVERY_CONFIRMED',
        content: 'GOLD',
        gold: kGoldReady,
      ),
    );
    await pump(tester);
    await success(tester, VideoModalTrigger.deliveryConfirmed);
    await run(tester, 3000);
    expect(title, findsNothing);

    final navigator = Navigator.of(
      tester.element(find.byType(DonySuccessScreen)),
    );
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('notation')),
      ),
    );
    await run(tester, 2000);
    expect(find.text('notation'), findsOneWidget);
    expect(title, findsNothing);

    // Avis donné, puis sortie du scan.
    navigator.popUntil((route) => route.isFirst);
    await run(tester, 2000);
    expect(title, findsOneWidget);
  });

  group('une fenêtre par lecture du plafond', () {
    const both = [
      WheelMoment(moment: 'APP_OPEN', content: 'NORMAL', frequency: 'DAILY'),
      WheelMoment(
        moment: 'SEARCH_NO_TRIP_RESULTS',
        content: 'NORMAL',
        frequency: 'DAILY',
      ),
    ];
    final overview = WheelsOverview(
      serverTime: kServerTime,
      normal: kReady,
      gold: kGoldLocked,
      modalAllowed: true,
      moments: both,
    );

    void search() => VideoModalMoments.notify(
      VideoModalMoment.search(kind: VideoModalSearchKind.trip, resultCount: 0),
    );

    testWidgets('deux moments prêts : un seul s\'ouvre', (tester) async {
      await WheelMomentMemory().claimAppOpen('awa');
      busy = true;
      server(overview);
      await pump(tester);
      search();
      await run(tester, 1500);
      busy = false;
      await run(tester, 1500);
      expect(title, findsOneWidget);
      await tester.tap(find.text('Plus tard'));
      await run(tester, 3000);
      expect(title, findsNothing);
      expect(reported(), ['SHOWN', 'LATER']);
    });

    testWidgets('lecture partie avant la fenêtre : ignorée', (tester) async {
      await WheelMomentMemory().claimAppOpen('awa');
      busy = true;
      server(overview);
      await pump(tester);
      final slow = Completer<WheelsOverview>();
      when(repository.getWheels).thenAnswer((_) => slow.future);
      search();
      await run(tester, 300);
      busy = false;
      await run(tester, 1500);
      expect(title, findsOneWidget);
      slow.complete(overview);
      await run(tester, 500);
      await tester.tap(find.text('Plus tard'));
      await run(tester, 3000);
      expect(title, findsNothing);
      expect(reported(), ['SHOWN', 'LATER']);
    });
  });

  testWidgets('lecture ratée : aucune fenêtre sur un état ancien', (
    tester,
  ) async {
    server(_overview());
    await wheels.load();
    await pump(tester);
    when(repository.getWheels).thenThrow(const OfflineException());
    emit(VideoModalTrigger.tripPublished);
    await run(tester, 2000);
    expect(title, findsNothing);
  });

  testWidgets('roue vidée pendant que la feuille est ouverte : « Continuer »', (
    tester,
  ) async {
    server(_overview());
    await pump(tester);
    emit(VideoModalTrigger.tripPublished);
    await run(tester);
    server(_overview(normal: waiting()));
    await wheels.load();
    await run(tester, 300);
    expect(find.text('Tourner la roue'), findsNothing);
    await tester.tap(find.text('Continuer'));
    await run(tester);
    expect(title, findsNothing);
  });

  group('texte selon l\'origine de la série', () {
    for (final (source, headline, body) in [
      ('ACCOUNT_COMPLETED', '3 chances gagnées', 'Votre compte est terminé'),
      ('PARCEL_SENT', '3 chances gagnées', 'Merci pour votre envoi'),
      ('TRIP_FIRST_PARCEL', '3 chances gagnées', 'a son premier colis'),
      ('PAYMENT_METHOD_ADDED', 'Votre roue est prête', '2 chances de gagner'),
      ('COOLDOWN', 'Votre roue est prête', '2 chances de gagner'),
      ('DEMAIN', 'Votre roue est prête', '2 chances de gagner'),
      (null, 'Votre roue est prête', '2 chances de gagner'),
    ]) {
      testWidgets('$source, série entamée', (tester) async {
        server(
          _overview(
            normal: Wheel(
              status: WheelStatus.ready,
              chancesLeft: 2,
              chancesTotal: 3,
              seriesSource: source,
              segments: kSegments,
            ),
          ),
        );
        await pump(tester);
        // Le moment ne dit rien de l'origine des chances.
        emit(VideoModalTrigger.tripPublished);
        await run(tester);
        expect(find.text(headline), findsOneWidget);
        expect(find.textContaining(body), findsOneWidget);
      });
    }
  });

  testWidgets('colis livré : roue en or', (tester) async {
    server(
      _overview(
        moment: 'DELIVERY_CONFIRMED',
        content: 'GOLD',
        gold: kGoldReady,
      ),
    );
    await pump(tester);
    emit(VideoModalTrigger.deliveryConfirmed);
    await run(tester);
    expect(find.text('La roue en or est à vous'), findsOneWidget);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final (moment, trigger, content) in [
      ('TRIP_PUBLISHED', VideoModalTrigger.tripPublished, 'NORMAL'),
      ('TRIP_PUBLISHED', VideoModalTrigger.tripPublished, 'OBJECTIVE'),
      ('REQUEST_PUBLISHED', VideoModalTrigger.requestPublished, 'OBJECTIVE'),
      ('KYC_VERIFIED', VideoModalTrigger.kycVerified, 'OBJECTIVE'),
    ]) {
      testWidgets('360 dp ${locale.languageCode}, sombre : $moment $content', (
        tester,
      ) async {
        useSmallPhone(tester);
        server(
          _overview(
            moment: moment,
            content: content,
            normal: content == 'NORMAL'
                ? kReady
                : waiting(objectives: const [_trip, _parcel]),
          ),
        );
        await pump(tester, locale: locale, theme: AppTheme.dark());
        emit(trigger);
        await run(tester);
        expect(title, findsOneWidget);
        expectDonyButtonLabelsFit(
          tester,
          find.byKey(const Key('donyBottomSheetFooter')),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
