import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/bloc/invite_accept_cubit.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/company_stores/presentation/screens/invite_invalid_screen.dart';
import 'package:dony/features/company_stores/presentation/screens/invite_preview_screen.dart';
import 'package:dony/features/company_stores/presentation/screens/invite_waiting_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

UserModel _user(bool verified) => UserModel(
  id: 'u1',
  roles: const ['SENDER', 'TRAVELER'],
  kycStatus: verified ? 'VERIFIED' : 'NOT_STARTED',
  status: 'ACTIVE',
);

const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';
const _keeper = InvitePreviewModel(
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeName: 'Abidjan, Cocody',
);
const _traveler = InvitePreviewModel(companyName: 'Diallo Fret');

DioException _http(int status, AppException error) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
  ),
  error: error,
);

/// L'aperçu lit le store (SharedPreferences) hors de l'horloge simulée :
/// quelques images suffisent, sans attendre une animation sans fin.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);
  late _MockRepository repo;
  late _MockAnalytics analytics;
  late PendingInviteTokenStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    store = PendingInviteTokenStore();
    await store.save(_token);
  });

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 390,
    bool kycVerified = true,
    AuthState? authState,
    Stream<AuthState>? authStream,
  }) async {
    final auth = _MockAuthBloc();
    whenListen(
      auth,
      authStream ?? const Stream<AuthState>.empty(),
      initialState: authState ?? AuthAuthenticated(_user(kycVerified)),
    );
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push(kInviteRoute),
              child: const Text('accueil'),
            ),
          ),
        ),
        GoRoute(
          path: kInviteRoute,
          builder: (_, _) => BlocProvider(
            create: (_) => InviteAcceptCubit(repo, store, analytics)..load(),
            child: const InvitePreviewScreen(),
          ),
        ),
        GoRoute(
          path: kInviteWaitingRoute,
          builder: (_, _) => const InviteWaitingScreen(),
        ),
        GoRoute(
          path: kInviteInvalidRoute,
          builder: (_, state) => InviteInvalidScreen(
            unavailable:
                state.uri.queryParameters[kInviteInvalidReasonParam] ==
                kInviteInvalidReasonUnavailable,
          ),
        ),
        GoRoute(
          path: '/support',
          builder: (_, _) => const Scaffold(body: Text('support')),
        ),
        GoRoute(
          path: '/kyc/verify',
          builder: (_, state) => Scaffold(body: Text('kyc ${state.uri}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('accueil'));
    await _settle(tester);
    return router;
  }

  testWidgets('aperçu : société, rôle et magasin, boutons empilés en bas', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
    await pump(tester);
    expect(find.text(fr.inviteTitle('ETS KONE')), findsOneWidget);
    expect(
      find.text(fr.inviteRoleStorekeeperAt('Abidjan, Cocody')),
      findsOneWidget,
    );
    expect(find.text(fr.inviteBodyStorekeeper), findsOneWidget);
    expect(find.byKey(const Key('invite-kyc-notice')), findsNothing);
    final accept = tester.getRect(find.byKey(const Key('invite-accept')));
    final refuse = tester.getRect(find.byKey(const Key('invite-refuse')));
    expect(accept.bottom, lessThanOrEqualTo(refuse.top));
    // Jamais le jeton à l'écran.
    expect(find.textContaining(_token), findsNothing);
  });

  testWidgets(
    'unverified_identity_shows_verify_first (maquette Lien-identite)',
    (tester) async {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _traveler);
      await pump(tester, kycVerified: false);
      expect(find.text(fr.teamRoleTraveler), findsOneWidget);
      expect(find.text(fr.inviteKycTitle), findsOneWidget);
      expect(find.text(fr.inviteKycBody), findsOneWidget);
      expect(find.byKey(const Key('invite-accept')), findsNothing);
      final verify = tester.getRect(find.byKey(const Key('invite-verify')));
      final later = tester.getRect(find.byKey(const Key('invite-later')));
      expect(verify.bottom, lessThanOrEqualTo(later.top));
      await tester.tap(find.byKey(const Key('invite-verify')));
      await _settle(tester);
      expect(find.text('kyc /kyc/verify?next=%2Finvite'), findsOneWidget);
      expect(store.current, _token);
    },
  );

  testWidgets('« Plus tard » : retour, jeton gardé', (tester) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _traveler);
    await pump(tester, kycVerified: false);
    await tester.tap(find.byKey(const Key('invite-later')));
    await _settle(tester);
    expect(find.text('accueil'), findsOneWidget);
    expect(store.current, _token);
  });

  testWidgets(
    'accept_shows_waiting_screen : trois étapes, confirmation en attente',
    (tester) async {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
      when(() => repo.acceptInvite(_token)).thenAnswer((_) async {});
      final router = await pump(tester);
      await tester.tap(find.byKey(const Key('invite-accept')));
      await _settle(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        kInviteWaitingRoute,
      );
      expect(find.text(fr.inviteWaitingTitle), findsOneWidget);
      expect(find.text(fr.inviteStepAccount), findsOneWidget);
      expect(find.text(fr.inviteStepIdentity), findsOneWidget);
      expect(find.text(fr.inviteStepConfirmation), findsOneWidget);
      expect(find.text(fr.inviteStepPending), findsOneWidget);
      expect(store.current, isNull);
      await tester.tap(find.byKey(const Key('invite-waiting-done')));
      await _settle(tester);
      expect(find.text('accueil'), findsOneWidget);
    },
  );

  testWidgets('invalid_link_shows_generic_screen_for_all_410 (écran)', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenThrow(
      _http(410, const NetworkException('x', code: 'invite-link-invalid')),
    );
    await pump(tester);
    expect(find.text(fr.inviteInvalidTitle), findsOneWidget);
    expect(find.text(fr.inviteInvalidBody), findsOneWidget);
    expect(find.text(fr.inviteInvalidUsernameNote), findsOneWidget);
    expect(find.textContaining(_token), findsNothing);
    // Maquette Lien-expire : « Fermer » puis « Contacter le support ».
    final close = tester.getRect(find.byKey(const Key('invite-invalid-home')));
    final support = tester.getRect(
      find.byKey(const Key('invite-invalid-support')),
    );
    expect(close.bottom, lessThanOrEqualTo(support.top));
    expect(find.text(fr.commonClose), findsOneWidget);
    await tester.tap(find.byKey(const Key('invite-invalid-support')));
    await _settle(tester);
    expect(find.text('support'), findsOneWidget);
  });

  testWidgets('écran 25 : « Fermer » ramène à l’accueil', (tester) async {
    when(() => repo.previewInvite(_token)).thenThrow(
      _http(410, const NetworkException('x', code: 'invite-link-invalid')),
    );
    await pump(tester);
    await tester.tap(find.byKey(const Key('invite-invalid-home')));
    await _settle(tester);
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('identity_read_live_after_kyc_return : « Accepter » apparaît', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
    final auth = StreamController<AuthState>();
    addTearDown(auth.close);
    // Retour de la vérification : `AuthCheckRequested` met l'AuthBloc en
    // chargement, puis le profil relu est vérifié.
    await pump(tester, authState: const AuthLoading(), authStream: auth.stream);
    expect(find.byKey(const Key('invite-verify')), findsNothing);
    expect(find.byKey(const Key('invite-accept')), findsNothing);
    auth.add(AuthAuthenticated(_user(true)));
    await _settle(tester);
    expect(find.byKey(const Key('invite-accept')), findsOneWidget);
    expect(find.byKey(const Key('invite-verify')), findsNothing);
    expect(find.byKey(const Key('invite-kyc-notice')), findsNothing);
  });

  testWidgets('identité vérifiée relue en non vérifiée : « Vérifier »', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
    final auth = StreamController<AuthState>();
    addTearDown(auth.close);
    await pump(tester, authState: const AuthLoading(), authStream: auth.stream);
    auth.add(AuthAuthenticated(_user(false)));
    await _settle(tester);
    expect(find.byKey(const Key('invite-verify')), findsOneWidget);
    expect(find.text(fr.inviteKycWhy), findsOneWidget);
    expect(find.text(fr.inviteKycBody), findsOneWidget);
  });

  testWidgets('kyc_required_routes_to_kyc_and_returns_to_invite (écran)', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
    when(() => repo.acceptInvite(_token)).thenThrow(
      _http(422, const ValidationException('x', code: 'kyc-required')),
    );
    // Profil pas encore relu après la vérification : le 422 reste le filet.
    await pump(tester);
    await tester.tap(find.byKey(const Key('invite-accept')));
    await _settle(tester);
    expect(find.text('kyc /kyc/verify?next=%2Finvite'), findsOneWidget);
    expect(store.current, _token);
  });

  testWidgets('refuser : jeton oublié, retour', (tester) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _traveler);
    await pump(tester);
    await tester.tap(find.byKey(const Key('invite-refuse')));
    await _settle(tester);
    expect(find.text('accueil'), findsOneWidget);
    expect(store.current, isNull);
    verifyNever(() => repo.acceptInvite(any()));
  });

  testWidgets('refuser : refus envoyé au back avec le jeton, puis retour', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _traveler);
    when(() => repo.refuseInvite(_token)).thenAnswer((_) async {});
    await pump(tester);
    await tester.tap(find.byKey(const Key('invite-refuse')));
    await _settle(tester);
    verify(() => repo.refuseInvite(_token)).called(1);
    expect(find.text('accueil'), findsOneWidget);
    expect(store.current, isNull);
  });

  testWidgets('refuser sur un ancien back (404) : refus local, retour', (
    tester,
  ) async {
    when(() => repo.previewInvite(_token)).thenAnswer((_) async => _traveler);
    when(
      () => repo.refuseInvite(_token),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester);
    await tester.tap(find.byKey(const Key('invite-refuse')));
    await _settle(tester);
    expect(find.text('accueil'), findsOneWidget);
    expect(store.current, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('360 dp, ${locale.languageCode} : boutons sur une ligne', (
      tester,
    ) async {
      when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      _expectOneLine(tester, [l.inviteAccept, l.inviteRefuse]);
    });

    testWidgets(
      '360 dp, ${locale.languageCode} : vérifier d’abord, une ligne',
      (tester) async {
        when(() => repo.previewInvite(_token)).thenAnswer((_) async => _keeper);
        await pump(tester, locale: locale, width: 360, kycVerified: false);
        expect(tester.takeException(), isNull);
        _expectOneLine(tester, [l.inviteVerifyIdentity, l.inviteLater]);
      },
    );
  }

  testWidgets('fonction absente : texte neutre, pas de nouveau lien', (
    tester,
  ) async {
    when(
      () => repo.previewInvite(_token),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester);
    expect(find.text(fr.inviteUnavailableBody), findsOneWidget);
    expect(find.text(fr.inviteInvalidBody), findsNothing);
  });
}

void _expectOneLine(WidgetTester tester, List<String> labels) {
  for (final label in labels) {
    final button = find.widgetWithText(DonyButton, label);
    expect(button, findsOneWidget, reason: label);
    final fitted = find.descendant(
      of: button,
      matching: find.byWidgetPredicate(
        (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
      ),
    );
    final text = find.descendant(of: button, matching: find.text(label));
    if (fitted.evaluate().isNotEmpty) {
      expect(
        tester.getSize(fitted).width / tester.getSize(text).width,
        closeTo(1, 0.001),
        reason: label,
      );
    }
    expect(tester.getSize(button).height, lessThan(64), reason: label);
  }
}
