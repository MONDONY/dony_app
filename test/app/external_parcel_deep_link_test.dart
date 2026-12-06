import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/external_parcel_deep_link.dart';
import 'package:dony/app/invite_deep_link.dart';
import 'package:dony/app/router.dart' show resolveAuthRedirect;
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mock_analytics_backend.dart';

/// 32 octets en base64url sans remplissage : la forme que le serveur émet.
const _token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la route d’ouverture est Suivi › Suivre, sans jeton', () {
    expect(kExternalParcelLinkRoute, '/tracking?mode=${SuiviMode.suivre.name}');
    expect(
      suiviModeFromQuery(
        Uri.parse(kExternalParcelLinkRoute).queryParameters['mode'],
      ),
      SuiviMode.suivre,
    );
  });

  group('resolveExternalParcelToken', () {
    test('lit le jeton des deux formes, www. accepté', () {
      for (final link in [
        'https://yadony.com/c/$_token',
        'https://yadony.com/c/$_token/',
        'https://www.yadony.com/c/$_token',
        'yadony://external-parcel?token=$_token',
      ]) {
        expect(
          resolveExternalParcelToken(Uri.parse(link)),
          _token,
          reason: link,
        );
        expect(isExternalParcelLink(Uri.parse(link)), isTrue, reason: link);
      }
    });

    test('rejette les formes inattendues', () {
      for (final link in [
        'https://autre.com/c/$_token',
        'https://yadony.com.evil.com/c/$_token',
        'http://yadony.com/c/$_token',
        'https://yadony.com/c/',
        'https://yadony.com/c',
        'https://yadony.com/c/$_token/extra',
        'https://yadony.com/i/$_token',
        'https://yadony.com/${_token}c/',
        'https://yadony.com/c/${'a' * 65}',
        'https://yadony.com/c/..%2Fadmin',
        'yadony://external-parcel',
        'yadony://external-parcel?token=',
        'yadony://external-parcel?token=${'a' * 65}',
        'yadony://external-parcel?token=..%2Fadmin',
        'yadony://external-parcel/x?token=$_token',
        'yadony://invite?token=$_token',
        'yadony://referral?code=$_token',
      ]) {
        expect(
          resolveExternalParcelToken(Uri.parse(link)),
          isNull,
          reason: link,
        );
      }
    });

    test('un jeton de 64 caractères reste accepté', () {
      final long = 'a' * 64;
      expect(
        resolveExternalParcelToken(Uri.parse('https://yadony.com/c/$long')),
        long,
      );
    });

    test('isExternalParcelLink ne confond pas les autres liens', () {
      expect(
        isExternalParcelLink(Uri.parse('https://yadony.com/i/$_token')),
        isFalse,
      );
      expect(
        isExternalParcelLink(Uri.parse('yadony://invite?token=$_token')),
        isFalse,
      );
      expect(
        isExternalParcelLink(Uri.parse('https://autre.com/c/$_token')),
        isFalse,
      );
    });
  });

  group('handleExternalParcelDeepLink', () {
    late PendingExternalClaimStore store;
    late MockAnalyticsBackend backend;
    final dispatched = <String>[];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = PendingExternalClaimStore();
      await store.ready;
      backend = MockAnalyticsBackend();
      dispatched.clear();
    });

    bool handle(String link, {required bool signedIn}) =>
        handleExternalParcelDeepLink(
          Uri.parse(link),
          store: store,
          analytics: makeEnabledAnalytics(backend)..onConfigured(),
          signedIn: signedIn,
          dispatch: dispatched.add,
        );

    test('jeton gardé, route sans jeton', () async {
      expect(handle('https://yadony.com/c/$_token', signedIn: true), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(store.current, _token);
      expect(dispatched, [kExternalParcelLinkRoute]);
      expect(dispatched.single, isNot(contains(_token)));
    });

    test('la forme yadony:// garde le jeton et ouvre la même route', () async {
      expect(
        handle('yadony://external-parcel?token=$_token', signedIn: true),
        isTrue,
      );
      await Future<void>.delayed(Duration.zero);
      expect(store.current, _token);
      expect(dispatched, [kExternalParcelLinkRoute]);
    });

    test('lien mal formé : consommé, rien d’ouvert ni de gardé', () {
      expect(handle('yadony://external-parcel?token=', signedIn: true), isTrue);
      expect(
        handle('https://yadony.com/c/${'a' * 65}', signedIn: true),
        isTrue,
      );
      expect(dispatched, isEmpty);
      expect(store.current, isNull);
    });

    test('autre lien : non traité', () {
      expect(handle('yadony://invite?token=$_token', signedIn: true), isFalse);
      expect(handle('https://autre.com/c/$_token', signedIn: true), isFalse);
      expect(dispatched, isEmpty);
      expect(store.current, isNull);
    });

    test('le jeton n’apparaît dans aucun événement analytics', () async {
      handle('yadony://external-parcel?token=$_token', signedIn: false);
      handle('https://yadony.com/c/${'a' * 65}', signedIn: false);
      await Future<void>.delayed(Duration.zero);
      final captured = verify(
        () => backend.capture(captureAny(), captureAny()),
      ).captured;
      expect(captured, contains(AnalyticsEvents.externalParcelLinkOpened));
      expect(captured.toString(), isNot(contains(_token)));
      expect(captured.toString(), contains('signed_in'));
      expect(captured.toString(), contains('valid'));
    });

    test('sans compte, la route attend la connexion puis s’ouvre', () async {
      var location = '/auth/method';
      final navigated = <String>[];
      final gate = DeepLinkGate(
        currentLocation: () => location,
        navigate: navigated.add,
      );
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      handleExternalParcelDeepLink(
        Uri.parse('https://yadony.com/c/$_token'),
        store: store,
        analytics: analytics,
        signedIn: false,
        dispatch: gate.dispatch,
      );
      expect(navigated, isEmpty);
      expect(gate.pendingRoute, kExternalParcelLinkRoute);
      location = '/auth/otp';
      gate.onLocationChanged();
      expect(navigated, isEmpty);
      location = '/home';
      gate.onLocationChanged();
      expect(navigated, [kExternalParcelLinkRoute]);
      // Le jeton attend dans le store, Suivi le consommera.
      expect(store.current, _token);
    });
  });

  group('ExternalClaimSessionWatcher', () {
    late PendingExternalClaimStore store;
    late List<String> dispatched;
    String? pending;

    ExternalClaimSessionWatcher watcher() => ExternalClaimSessionWatcher(
      store,
      pendingRoute: () => pending,
      dispatch: dispatched.add,
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = PendingExternalClaimStore();
      await store.ready;
      dispatched = [];
      pending = null;
    });

    test('déconnexion : le jeton gardé est effacé', () async {
      await store.save(_token);
      final w = watcher()..onAuthChanged(signedIn: true);
      expect(store.current, _token);
      w.onAuthChanged(signedIn: false);
      expect(store.current, isNull);
      expect(dispatched, isEmpty);
    });

    test('connexion avec un jeton en attente : Suivre est rouvert', () async {
      await store.save(_token);
      final w = watcher()..onAuthChanged(signedIn: false);
      expect(dispatched, isEmpty);
      w.onAuthChanged(signedIn: true);
      expect(dispatched, [kExternalParcelLinkRoute]);
      expect(dispatched.single, isNot(contains(_token)));
      // Le jeton reste dans le store : Suivi le consomme.
      expect(store.current, _token);
    });

    test('connexion sans jeton : rien ne se passe', () {
      watcher()
        ..onAuthChanged(signedIn: false)
        ..onAuthChanged(signedIn: true);
      expect(dispatched, isEmpty);
    });

    test(
      'démarrage connecté ou déjà retenu par la porte : pas de reprise',
      () async {
        await store.save(_token);
        // Premier état connu : connecté (démarrage), pas une connexion.
        watcher().onAuthChanged(signedIn: true);
        expect(dispatched, isEmpty);
        // Route déjà retenue par la porte : pas de doublon.
        pending = kExternalParcelLinkRoute;
        watcher()
          ..onAuthChanged(signedIn: false)
          ..onAuthChanged(signedIn: true);
        expect(dispatched, isEmpty);
      },
    );

    test('une seule reprise par connexion', () async {
      await store.save(_token);
      watcher()
        ..onAuthChanged(signedIn: false)
        ..onAuthChanged(signedIn: true)
        ..onAuthChanged(signedIn: true);
      expect(dispatched, [kExternalParcelLinkRoute]);
    });
  });

  group('visiteur sur /home : lien /c/ puis connexion', () {
    late PendingExternalClaimStore store;
    late MockAnalyticsBackend backend;
    late GoRouter router;
    late DeepLinkGate gate;
    late ExternalClaimSessionWatcher watcher;
    var signedIn = false;
    var suiviBuilds = 0;
    final claimed = <String?>[];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = PendingExternalClaimStore();
      await store.ready;
      backend = MockAnalyticsBackend();
      signedIn = false;
      suiviBuilds = 0;
      claimed.clear();
      router = GoRouter(
        initialLocation: '/home',
        // Même garde que l'application : un visiteur est renvoyé vers la
        // connexion hors des pages publiques.
        redirect: (_, state) => resolveAuthRedirect(
          matchedLocation: state.matchedLocation,
          path: state.uri.path,
          hasRealSession: signedIn,
        ),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('accueil')),
          GoRoute(
            path: '/auth/method',
            builder: (_, _) => const Text('connexion'),
          ),
          GoRoute(
            path: '/tracking',
            builder: (_, state) {
              suiviBuilds++;
              // Ce que fait Suivi à l'ouverture en mode Suivre.
              claimed.add(store.take());
              return Text('suivi ${state.uri.queryParameters['mode']}');
            },
          ),
        ],
      );
      gate = DeepLinkGate(
        currentLocation: () =>
            router.routerDelegate.currentConfiguration.uri.path,
        navigate: (route) => navigateToDeepLinkRoute(router, route),
      );
      router.routerDelegate.addListener(gate.onLocationChanged);
      watcher = ExternalClaimSessionWatcher(
        store,
        pendingRoute: () => gate.pendingRoute,
        dispatch: gate.dispatch,
      )..onAuthChanged(signedIn: false);
    });

    tearDown(() => router.dispose());

    testWidgets('Suivi s\'ouvre après la connexion et le jeton part une fois', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('accueil'), findsOneWidget);

      // Lien ouvert par le visiteur : /home n'est pas une porte, le `go` est
      // renvoyé vers la connexion par le routeur, la route est perdue.
      final analytics = makeEnabledAnalytics(backend);
      await analytics.onConfigured();
      handleExternalParcelDeepLink(
        Uri.parse('https://yadony.com/c/$_token'),
        store: store,
        analytics: analytics,
        signedIn: false,
        dispatch: gate.dispatch,
      );
      await tester.pumpAndSettle();
      expect(find.text('connexion'), findsOneWidget);
      expect(suiviBuilds, 0);
      expect(store.current, _token);

      // Connexion : la session change, l'écran de connexion est quitté.
      signedIn = true;
      watcher.onAuthChanged(signedIn: true);
      expect(gate.pendingRoute, kExternalParcelLinkRoute);
      router.go('/home');
      await tester.pumpAndSettle();

      expect(find.text('suivi suivre'), findsOneWidget);
      expect(suiviBuilds, 1);
      expect(claimed, [_token]);
      expect(store.current, isNull);
    });

    testWidgets('sans jeton en attente, la connexion n\'ouvre rien', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      signedIn = true;
      watcher.onAuthChanged(signedIn: true);
      router.go('/home');
      await tester.pumpAndSettle();
      expect(gate.pendingRoute, isNull);
      expect(find.text('accueil'), findsOneWidget);
      expect(suiviBuilds, 0);
    });
  });

  testWidgets('navigateToDeepLinkRoute : Suivre passe par go, sans empiler', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('accueil')),
        GoRoute(
          path: '/tracking',
          builder: (_, state) =>
              Text('suivi ${state.uri.queryParameters['mode']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    navigateToDeepLinkRoute(router, kExternalParcelLinkRoute);
    await tester.pumpAndSettle();
    expect(find.text('suivi suivre'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.matches.length, 1);
  });
}
