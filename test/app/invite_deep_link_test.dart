import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/invite_deep_link.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/replay_privacy.dart';
import 'package:dony/features/assistant/presentation/assistant_bubble_visibility.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/company_stores/presentation/invite_routes.dart';
import 'package:dony/features/notifications/notification_route_resolver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mock_analytics_backend.dart';

const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';
const _linkId = '2b1f4c7e-9a8d-4e3f-b2a1-0c9d8e7f6a5b';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('resolveInviteToken', () {
    test('resolver_extracts_token_from_https_and_scheme', () {
      expect(
        resolveInviteToken(Uri.parse('https://yadony.com/i/$_token')),
        _token,
      );
      expect(
        resolveInviteToken(Uri.parse('https://yadony.com/i/$_token/')),
        _token,
      );
      expect(
        resolveInviteToken(Uri.parse('yadony://invite?token=$_token')),
        _token,
      );
    });

    test('rejette les formes inattendues', () {
      for (final link in [
        'https://yadony.com/i/',
        'https://yadony.com/i/court',
        'https://evil.com/i/$_token',
        'http://yadony.com/i/$_token',
        'https://yadony.com/i/$_token/extra',
        'https://yadony.com/r/$_token',
        'yadony://invite',
        'yadony://invite?token=..%2Fadmin',
        'yadony://invite/x?token=$_token',
        'yadony://referral?code=$_token',
      ]) {
        expect(resolveInviteToken(Uri.parse(link)), isNull, reason: link);
      }
    });
  });

  group('lien d’invitation par pseudo (notification)', () {
    test('yadony://invitation?linkId= ouvre les invitations sur ce lien', () {
      expect(
        resolveCompanyInvitationDeepLink(
          Uri.parse('yadony://invitation?linkId=$_linkId'),
        ),
        '$kCompanyInvitationsRoute?linkId=$_linkId',
      );
      expect(
        resolveCompanyInvitationDeepLink(
          Uri.parse('yadony://invitation?linkId=../admin'),
        ),
        isNull,
      );
      expect(
        resolveCompanyInvitationDeepLink(Uri.parse('yadony://invitation')),
        kCompanyInvitationsRoute,
      );
    });

    test('push COMPANY_INVITATION : même écran', () {
      expect(
        resolveNotificationRoute('COMPANY_INVITATION', {'linkId': _linkId}),
        '$kCompanyInvitationsRoute?linkId=$_linkId',
      );
      expect(
        resolveNotificationRoute('COMPANY_INVITATION', {'linkId': 'x'}),
        kCompanyInvitationsRoute,
      );
    });
  });

  group('handleInviteDeepLink', () {
    late PendingInviteTokenStore store;
    late MockAnalyticsBackend backend;
    final dispatched = <String>[];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = PendingInviteTokenStore();
      await store.ready;
      backend = MockAnalyticsBackend();
      dispatched.clear();
    });

    bool handle(String link, {required bool signedIn}) => handleInviteDeepLink(
      Uri.parse(link),
      store: store,
      analytics: makeEnabledAnalytics(backend)..onConfigured(),
      signedIn: signedIn,
      dispatch: dispatched.add,
    );

    test('jeton gardé, route sans jeton', () async {
      expect(handle('https://yadony.com/i/$_token', signedIn: true), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(store.current, _token);
      expect(dispatched, [kInviteRoute]);
      expect(dispatched.single, isNot(contains(_token)));
    });

    test('lien d’invitation mal formé : consommé, rien d’ouvert', () {
      expect(handle('yadony://invite?token=x', signedIn: true), isTrue);
      expect(dispatched, isEmpty);
      expect(store.current, isNull);
    });

    test('autre lien : non traité', () {
      expect(
        handle('yadony://referral?code=ABCD1234', signedIn: true),
        isFalse,
      );
      expect(dispatched, isEmpty);
    });

    test('token_never_appears_in_analytics_events', () async {
      handle('yadony://invite?token=$_token', signedIn: false);
      await Future<void>.delayed(Duration.zero);
      final calls = verify(
        () => backend.capture(captureAny(), captureAny()),
      ).captured;
      expect(calls, contains(AnalyticsEvents.companyInviteLinkOpened));
      expect(calls.toString(), isNot(contains(_token)));
    });

    test('logged_out_link_is_replayed_after_login', () async {
      var location = '/auth/method';
      final navigated = <String>[];
      final gate = DeepLinkGate(
        currentLocation: () => location,
        navigate: navigated.add,
      );
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      handleInviteDeepLink(
        Uri.parse('https://yadony.com/i/$_token'),
        store: store,
        analytics: analytics,
        signedIn: false,
        dispatch: gate.dispatch,
      );
      // Inscription en cours : retenu.
      expect(navigated, isEmpty);
      location = '/auth/otp';
      gate.onLocationChanged();
      expect(navigated, isEmpty);
      // Connecté : l'invitation s'ouvre, le jeton attend dans le store.
      location = '/home';
      gate.onLocationChanged();
      expect(navigated, [kInviteRoute]);
      expect(store.current, _token);
    });
  });

  group('shouldResumeInviteAfterSignIn', () {
    test('reprend après une connexion si un jeton attend', () {
      expect(
        shouldResumeInviteAfterSignIn(
          wasSignedIn: false,
          signedIn: true,
          hasPendingToken: true,
          pendingRoute: null,
          topLocation: '/auth/otp',
        ),
        isTrue,
      );
    });

    test(
      'pas de reprise : démarrage, déjà retenu, déjà affiché, sans jeton',
      () {
        for (final (was, pending, top, has) in [
          (null, null, '/home', true),
          (true, null, '/home', true),
          (false, kInviteRoute, '/auth/otp', true),
          (false, null, kInviteRoute, true),
          (false, null, '/home', false),
        ]) {
          expect(
            shouldResumeInviteAfterSignIn(
              wasSignedIn: was,
              signedIn: true,
              hasPendingToken: has,
              pendingRoute: pending,
              topLocation: top,
            ),
            isFalse,
            reason: '$was $pending $top $has',
          );
        }
      },
    );
  });

  test('écrans d’invitation hors replay et sans bulle de l’assistant', () {
    for (final path in [
      kInviteRoute,
      kInviteWaitingRoute,
      kInviteInvalidRoute,
      kCompanyInvitationsRoute,
    ]) {
      expect(isReplaySensitivePath(path), isTrue, reason: path);
    }
    expect(isAssistantBubbleExcludedLocation(kInviteRoute), isTrue);
    expect(isAssistantBubbleExcludedLocation(kInviteWaitingRoute), isTrue);
  });

  group('correctif round 1', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('token_cleared_on_sign_out : B ne voit jamais le lien de A', () async {
      final store = PendingInviteTokenStore();
      await store.ready;
      final dispatched = <String>[];
      final watcher = InviteSessionWatcher(
        store: store,
        pendingRoute: () => null,
        topLocation: () => '/home',
        dispatch: dispatched.add,
      );
      watcher.onAuthChanged(signedIn: true); // A, au démarrage
      await store.save(_token); // A ouvre un lien
      watcher.onAuthChanged(signedIn: false); // A se déconnecte
      await Future<void>.delayed(Duration.zero);
      expect(store.current, isNull);
      watcher.onAuthChanged(signedIn: true); // B se connecte
      expect(dispatched, isEmpty);
    });

    test('lien ouvert sans compte : repris à la connexion', () async {
      final store = PendingInviteTokenStore();
      await store.ready;
      final dispatched = <String>[];
      final watcher = InviteSessionWatcher(
        store: store,
        pendingRoute: () => null,
        topLocation: () => '/auth/otp',
        dispatch: dispatched.add,
      );
      watcher.onAuthChanged(signedIn: false);
      await store.save(_token);
      watcher.onAuthChanged(signedIn: true);
      expect(dispatched, [kInviteRoute]);
      expect(store.current, _token);
    });

    test('two_links_in_a_row : un second /invite remplace le premier', () {
      expect(inviteReplacesTop(kInviteRoute, kInviteRoute), isTrue);
      expect(inviteReplacesTop(kInviteRoute, '/home'), isFalse);
      expect(inviteReplacesTop(kInviteRoute, kInviteWaitingRoute), isFalse);
      expect(inviteReplacesTop('/profile/referral', kInviteRoute), isFalse);
    });
  });

  group('correctif round 2', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('premier événement déconnecté : le jeton n’est pas effacé', () async {
      final store = PendingInviteTokenStore();
      await store.save(_token);
      InviteSessionWatcher(
        store: store,
        pendingRoute: () => null,
        topLocation: () => '/auth/method',
        dispatch: (_) {},
      ).onAuthChanged(signedIn: false);
      await Future<void>.delayed(Duration.zero);
      expect(store.current, _token);
    });

    testWidgets('second /invite : l’écran est remplacé, pas empilé', (
      tester,
    ) async {
      var built = 0;
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('accueil')),
          GoRoute(
            path: kInviteRoute,
            builder: (_, _) {
              built++;
              return Text('aperçu $built');
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      navigateToDeepLinkRoute(router, kInviteRoute);
      await tester.pumpAndSettle();
      expect(find.text('aperçu 1'), findsOneWidget);
      navigateToDeepLinkRoute(router, kInviteRoute);
      await tester.pumpAndSettle();
      // Un nouvel aperçu (nouveau cubit, nouveau jeton)…
      expect(find.textContaining('aperçu'), findsOneWidget);
      expect(find.text('aperçu 1'), findsNothing);
      // … et un seul retour vers l'accueil.
      expect(router.routerDelegate.currentConfiguration.matches.length, 2);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('accueil'), findsOneWidget);
    });
  });
}
