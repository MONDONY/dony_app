import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/external_parcel_deep_link.dart';
import 'package:dony/app/invite_deep_link.dart';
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
    test('déconnexion : le jeton gardé est effacé', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PendingExternalClaimStore();
      await store.save(_token);
      final watcher = ExternalClaimSessionWatcher(store);
      watcher.onAuthChanged(signedIn: true);
      expect(store.current, _token);
      watcher.onAuthChanged(signedIn: false);
      expect(store.current, isNull);
    });

    test('connexion ou démarrage déconnecté : le jeton reste', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PendingExternalClaimStore();
      await store.save(_token);
      final watcher = ExternalClaimSessionWatcher(store);
      // Premier état connu : déconnecté (lien reçu avant la connexion).
      watcher.onAuthChanged(signedIn: false);
      expect(store.current, _token);
      watcher.onAuthChanged(signedIn: true);
      expect(store.current, _token);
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
