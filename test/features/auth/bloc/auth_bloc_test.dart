import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/apple_token_revoker.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/auth/data/services/local_auth_service.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

// ─── Mocks ────────────────────────────────────────────────────────────────────

class MockAuthRepository extends Mock implements AuthRepository {}

class MockLocalAuthService extends Mock implements LocalAuthService {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockAnalyticsService extends Mock implements AnalyticsService {}

class MockUserCredential extends Mock implements UserCredential {}

// ─── Fake pour AuthCredential (Google/Apple) ─────────────────────────────────

class FakeAuthCredential extends Fake implements AuthCredential {}

class FakeUserCredential extends Fake implements UserCredential {}

class MockFirebaseUser extends Mock implements User {
  String emailValue = '';
  @override
  String? get email => emailValue;
}

// Google mocks
class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockGoogleSignInAccount extends Mock implements GoogleSignInAccount {}

class MockGoogleSignInAuthentication extends Mock
    implements GoogleSignInAuthentication {}

/// Première autorisation Apple : le nom est transmis.
class _NamedAppleCredential extends FakeAppleCredential {
  @override
  String? get givenName => ' Awa ';
  @override
  String? get familyName => 'Koné';
}

// Apple fake
class FakeAppleCredential extends Fake
    implements AuthorizationCredentialAppleID {
  @override
  String? get identityToken => 'fake-id-token';
  @override
  String get authorizationCode => 'fake-auth-code';
  @override
  String? get givenName => null;
  @override
  String? get familyName => null;
  @override
  String? get email => null;
  @override
  String get userIdentifier => 'fake-user-id';
  @override
  String? get state => null;
}

// Compte non Apple sur une plateforme non Apple : revokeIfAppleUser() sort
// immédiatement, aucun appel Firebase ni boîte système dans les tests qui ne
// portent pas spécifiquement sur la révocation Apple (cf. groupe
// AuthDeleteAccountRequested pour ceux qui la couvrent).
final _inertAppleTokenRevoker = AppleTokenRevoker(
  providerIds: () => const ['phone'],
  isApplePlatform: () => false,
  fetchAuthorizationCode: () async => null,
  revoke: (_) async {},
);

void main() {
  late MockAuthRepository mockRepo;
  late MockLocalAuthService mockLocalAuth;
  late MockFirebaseAuth mockFirebaseAuth;
  late Directory tempDir;

  const testUser = UserModel(
    id: 'user-123',
    phoneNumber: '+33612345678',
    roles: ['SENDER'],
    kycStatus: 'PENDING',
    status: 'ACTIVE',
  );

  setUpAll(() async {
    registerFallbackValue(FakeAuthCredential());
    registerFallbackValue(const Duration(seconds: 30));
    // Hive setup needed for OnboardingCompleted tests
    tempDir = await Directory.systemTemp.createTemp('hive_auth_bloc_test');
    Hive.init(p.join(tempDir.path));
    await Hive.openBox('user_prefs');
    await Hive.openBox<Map>(HiveService.offlineQueueBox);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    mockRepo = MockAuthRepository();
    mockLocalAuth = MockLocalAuthService();
    mockFirebaseAuth = MockFirebaseAuth();
    await Hive.box('user_prefs').clear();
    await Hive.box<Map>(HiveService.offlineQueueBox).clear();
  });

  AuthBloc buildBloc() => AuthBloc(
    mockRepo,
    mockLocalAuth,
    firebaseAuth: mockFirebaseAuth,
    appleTokenRevoker: _inertAppleTokenRevoker,
  );

  Future<void> seedHiveUserData() async {
    await Hive.box('user_prefs').putAll({
      HiveService.kAnalyticsConsent: true,
      HiveService.kCountryCode: 'FR',
      HiveService.kCurrencyCode: 'EUR',
      HiveService.kThemeMode: 'dark',
      HiveService.kBiometricEnabled: true,
    });
    await Hive.box<Map>(
      HiveService.offlineQueueBox,
    ).add({'scanId': 'offline-scan-1', 'bidId': 'bid-123'});
  }

  void expectHiveUserDataCleared() {
    expect(Hive.box('user_prefs').isEmpty, isTrue);
    expect(Hive.box<Map>(HiveService.offlineQueueBox).isEmpty, isTrue);
  }

  // ─── AuthCheckRequested ──────────────────────────────────────────────────────

  group('AuthCheckRequested', () {
    blocTest<AuthBloc, AuthState>(
      'utilisateur Firebase null → émet AuthInitial',
      build: () {
        when(() => mockFirebaseAuth.currentUser).thenReturn(null);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthInitial>()],
    );

    blocTest<AuthBloc, AuthState>(
      'session anonyme → émet AuthInitial sans appeler GET /auth/me',
      build: () {
        // Un visiteur a bien un `currentUser`, mais aucun compte serveur :
        // `/auth/me` lui répondrait 404 à chaque démarrage. Seule l'absence
        // de session ne suffit plus à s'en garder.
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(true);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthInitial>()],
      verify: (bloc) {
        verifyNever(() => mockRepo.getProfile());
      },
    );

    blocTest<AuthBloc, AuthState>(
      'utilisateur Firebase connecté + profil backend OK → émet AuthAuthenticated',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33612345678');
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (bloc) {
        verify(() => mockRepo.getProfile()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'utilisateur Firebase connecté + backend 404 → émet AuthInitial',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33612345678');
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 404,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthInitial>()],
    );

    blocTest<AuthBloc, AuthState>(
      'utilisateur Firebase connecté + erreur réseau → émet AuthError',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33612345678');
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 500,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      '401 sur le check initial → AuthError SANS signOut (peut être transitoire, cold start backend)',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33612345678');
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 401,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verifyNever(() => mockFirebaseAuth.signOut());
      },
    );

    blocTest<AuthBloc, AuthState>(
      '403 sur le check initial → AuthError SANS signOut (peut être transitoire, cold start backend)',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33612345678');
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 403,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verifyNever(() => mockFirebaseAuth.signOut());
      },
    );
  });

  // ─── AuthRegisterRequested ───────────────────────────────────────────────────

  group('AuthRegisterRequested', () {
    blocTest<AuthBloc, AuthState>(
      'inscription réussie → émet AuthAuthenticated avec user',
      build: () {
        when(
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthRegisterRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (bloc) {
        verify(
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
        ).called(1);
        verify(() => mockLocalAuth.clearPin()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'nouvelle inscription nettoie les flags onboarding hérités du compte précédent',
      setUp: () async {
        final prefs = Hive.box('user_prefs');
        await prefs.put(HiveService.kAnalyticsConsent, true);
        await prefs.put(HiveService.kTravelerCountryUnsupported, true);
        await prefs.put(HiveService.kCountryCode, 'FR');
        await prefs.put(HiveService.kCurrencyCode, 'EUR');
      },
      build: () {
        when(
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthRegisterRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthNewAccountAuthenticated>()],
      verify: (_) {
        final prefs = Hive.box('user_prefs');
        expect(prefs.get(HiveService.kAnalyticsConsent), isNull);
        expect(prefs.get(HiveService.kTravelerCountryUnsupported), isNull);
        expect(prefs.get(HiveService.kCountryCode), isNull);
        expect(prefs.get(HiveService.kCurrencyCode), isNull);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'numéro déjà utilisé → émet AuthError avec message localisé',
      build: () {
        when(
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
        ).thenThrow(Exception('Ce numéro est déjà associé à un compte'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthRegisterRequested()),
      expect: () => [
        isA<AuthLoading>(),
        predicate<AuthState>(
          (s) => s is AuthError && s.error.code == 'phone-already-exists',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'erreur générique → émet AuthError',
      build: () {
        when(
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
        ).thenThrow(Exception('Server error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthRegisterRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  // ─── AuthLogoutRequested ─────────────────────────────────────────────────────

  group('AuthLogoutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'déconnexion → émet AuthInitial (PIN conservé)',
      build: () {
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (bloc) {
        verify(() => mockFirebaseAuth.signOut()).called(1);
        // clearPin() ne doit PAS être appelé lors d'un logout simple
        verifyNever(() => mockLocalAuth.clearPin());
      },
    );

    // Recette du 2026-09-09 : sans oubli du jeton, le compte suivant sur le
    // même téléphone recevait les pushs du compte déconnecté.
    final calls = <String>[];

    blocTest<AuthBloc, AuthState>(
      'oublie le jeton FCM de l\'appareil AVANT signOut, session encore authentifiée',
      build: () {
        calls.clear();
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {
          calls.add('signOut');
        });
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleTokenRevoker: _inertAppleTokenRevoker,
          forgetDeviceToken: () async => calls.add('forget'),
        );
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (_) => expect(calls, ['forget', 'signOut']),
    );

    blocTest<AuthBloc, AuthState>(
      'la déconnexion aboutit même si l\'oubli du jeton échoue',
      build: () {
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleTokenRevoker: _inertAppleTokenRevoker,
          forgetDeviceToken: () async => throw StateError('hors ligne'),
        );
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (_) => verify(() => mockFirebaseAuth.signOut()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'déconnexion → vide les données Hive du compte',
      setUp: seedHiveUserData,
      build: () {
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (_) => expectHiveUserDataCleared(),
    );

    // Messages de la file hors ligne propres au compte (remise refusée car
    // colis clos, photo perdue) : le compte suivant sur le téléphone ne les
    // voit jamais.
    blocTest<AuthBloc, AuthState>(
      'déconnexion → oublie les messages de la file hors ligne du compte',
      setUp: () => Hive.box('user_prefs').putAll({
        OfflineSyncService.closedScansKey: ['bid-123'],
        OfflineSyncService.lostPhotosKey: [
          {'bidId': 'bid-123', 'eventType': 'DEPART'},
        ],
      }),
      build: () {
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (_) {
        final prefs = Hive.box('user_prefs');
        expect(prefs.containsKey(OfflineSyncService.closedScansKey), isFalse);
        expect(prefs.containsKey(OfflineSyncService.lostPhotosKey), isFalse);
      },
    );
  });

  // ─── AuthSwitchAccountRequested ──────────────────────────────────────────────

  group('AuthSwitchAccountRequested', () {
    blocTest<AuthBloc, AuthState>(
      'changement de compte → efface le PIN, déconnecte, émet AuthInitial',
      build: () {
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSwitchAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (bloc) {
        // Contrairement au logout simple, le PIN DOIT être effacé : le nouveau
        // compte ne doit pas hériter du PIN du compte précédent.
        verify(() => mockLocalAuth.clearPin()).called(1);
        verify(() => mockFirebaseAuth.signOut()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'changement de compte → vide les données Hive du compte précédent',
      setUp: seedHiveUserData,
      build: () {
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSwitchAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthInitial>()],
      verify: (_) => expectHiveUserDataCleared(),
    );
  });

  // ─── AuthDeleteAccountRequested ──────────────────────────────────────────────

  group('AuthDeleteAccountRequested', () {
    blocTest<AuthBloc, AuthState>(
      'suppression réussie → émet AuthAccountDeleted',
      build: () {
        when(() => mockRepo.deleteAccount()).thenAnswer((_) async {});
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAccountDeleted>()],
      verify: (bloc) {
        verify(() => mockRepo.deleteAccount()).called(1);
        verify(() => mockLocalAuth.clearPin()).called(1);
        verify(() => mockFirebaseAuth.signOut()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'suppression réussie → vide les données Hive du compte',
      setUp: seedHiveUserData,
      build: () {
        when(() => mockRepo.deleteAccount()).thenAnswer((_) async {});
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAccountDeleted>()],
      verify: (_) => expectHiveUserDataCleared(),
    );

    blocTest<AuthBloc, AuthState>(
      'erreur suppression → émet AuthError',
      build: () {
        when(
          () => mockRepo.deleteAccount(),
        ).thenThrow(Exception('Erreur suppression'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );

    // Exigence Apple (2022) : révoquer le jeton Sign in with Apple au moment
    // de la suppression, pas seulement les jetons Firebase. Les deux tests
    // suivants couvrent ce chemin avec un vrai AppleTokenRevoker configuré
    // en compte Apple (pas le révocateur inerte de buildBloc()) : l'ordre
    // d'appel, puis — la propriété la plus importante de toute la tâche — la
    // tolérance à l'échec de révocation.

    final deleteAccountCallOrder = <String>[];
    blocTest<AuthBloc, AuthState>(
      'révoque le jeton Apple AVANT l\'appel à deleteAccount()',
      build: () {
        when(() => mockRepo.deleteAccount()).thenAnswer((_) async {
          deleteAccountCallOrder.add('deleteAccount');
        });
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleTokenRevoker: AppleTokenRevoker(
            providerIds: () => const ['apple.com'],
            isApplePlatform: () => true,
            fetchAuthorizationCode: () async {
              deleteAccountCallOrder.add('revoke');
              return 'code-frais';
            },
            revoke: (_) async {},
          ),
        );
      },
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAccountDeleted>()],
      verify: (_) {
        expect(deleteAccountCallOrder, ['revoke', 'deleteAccount']);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec de révocation Apple → la suppression aboutit quand même',
      build: () {
        when(() => mockRepo.deleteAccount()).thenAnswer((_) async {});
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleTokenRevoker: AppleTokenRevoker(
            providerIds: () => const ['apple.com'],
            isApplePlatform: () => true,
            fetchAuthorizationCode: () async => throw Exception('réseau coupé'),
            revoke: (_) async {},
          ),
        );
      },
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAccountDeleted>()],
      verify: (bloc) {
        verify(() => mockRepo.deleteAccount()).called(1);
        verify(() => mockLocalAuth.clearPin()).called(1);
        verify(() => mockFirebaseAuth.signOut()).called(1);
      },
    );
  });

  // ─── AuthUpdateProfileRequested ──────────────────────────────────────────────

  group('AuthUpdateProfileRequested', () {
    blocTest<AuthBloc, AuthState>(
      'mise à jour réussie → émet AuthProfileUpdated avec user mis à jour',
      build: () {
        const updatedUser = UserModel(
          id: 'user-123',
          firstName: 'Amadou',
          lastName: 'Diallo',
          roles: ['SENDER'],
          kycStatus: 'PENDING',
          status: 'ACTIVE',
        );
        when(
          () => mockRepo.updateProfile(
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            city: any(named: 'city'),
          ),
        ).thenAnswer((_) async => updatedUser);
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthUpdateProfileRequested(
          firstName: 'Amadou',
          lastName: 'Diallo',
        ),
      ),
      expect: () => [
        isA<AuthLoading>(),
        predicate<AuthState>(
          (s) => s is AuthProfileUpdated && s.user.firstName == 'Amadou',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'erreur mise à jour → émet AuthError',
      build: () {
        when(
          () => mockRepo.updateProfile(
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            city: any(named: 'city'),
          ),
        ).thenThrow(Exception('Erreur serveur'));
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthUpdateProfileRequested(firstName: 'Amadou')),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  // ─── AuthPhoneVerified ───────────────────────────────────────────────────────

  group('AuthPhoneVerified', () {
    blocTest<AuthBloc, AuthState>(
      'compte existant → vérifie le code côté backend puis émet [Loading, AuthAuthenticated]',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockRepo.verifyPhoneOtp('', '123456')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'nouveau numéro (404) → émet [Loading, AuthOtpVerified]',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 404,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthOtpVerified>()],
    );

    blocTest<AuthBloc, AuthState>(
      'erreur backend non-404 → émet [Loading, AuthError]',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 500,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'verifyPhoneOtp rejeté (code invalide côté backend) → émet [Loading, AuthError]',
      build: () {
        when(() => mockRepo.verifyPhoneOtp(any(), any())).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/sms-otp/verify'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/sms-otp/verify'),
              statusCode: 400,
              data: {'code': 'phone-otp-invalid', 'detail': 'Code invalide'},
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '000000'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verifyNever(() => mockFirebaseAuth.signInWithCustomToken(any()));
      },
    );
  });

  // ─── AuthPhoneVerified — cas non couverts ────────────────────────────────────

  group('AuthPhoneVerified — erreurs supplémentaires', () {
    blocTest<AuthBloc, AuthState>(
      'getProfile lance exception générique → émet AuthOtpVerified',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(Exception('parse error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthOtpVerified>()],
    );

    blocTest<AuthBloc, AuthState>(
      'signInWithCustomToken lance Exception générique → émet AuthError',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenThrow(Exception('unexpected sign-in error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  // ─── AuthCheckRequested generic exception ────────────────────────────────────

  group('AuthCheckRequested generic exception', () {
    blocTest<AuthBloc, AuthState>(
      'exception non-Dio → émet [Loading, AuthInitial]',
      build: () {
        final mockUser = MockUser();
        when(() => mockUser.isAnonymous).thenReturn(false);
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(() => mockUser.phoneNumber).thenReturn('+33699999999');
        when(() => mockRepo.getProfile()).thenThrow(Exception('timeout'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthInitial>()],
    );
  });

  // ─── État initial ────────────────────────────────────────────────────────────

  group('État initial', () {
    test('état initial est AuthInitial', () {
      expect(buildBloc().state, isA<AuthInitial>());
    });
  });

  // ─── AuthAuthenticated ───────────────────────────────────────────────────────

  group('AuthAuthenticated props', () {
    test('deux états avec le même user sont égaux', () {
      const s1 = AuthAuthenticated(testUser);
      const s2 = AuthAuthenticated(testUser);
      expect(s1, equals(s2));
    });
  });

  // ─── AuthOtpSent props ───────────────────────────────────────────────────────

  group('AuthOtpSent props', () {
    test('props contient verificationId et phoneNumber', () {
      // ignore: prefer_const_constructors
      final state = AuthOtpSent(
        verificationId: 'ver-123',
        phoneNumber: '+33612345678',
      );
      expect(state.props, containsAllInOrder(['ver-123', '+33612345678']));
    });
  });

  group('AuthLocked', () {
    test('AuthLocked constructs', () {
      // ignore: prefer_const_constructors
      final s = AuthLocked();
      expect(s, isA<AuthLocked>());
    });
  });

  // ─── AuthOtpTimerTicked ──────────────────────────────────────────────────────

  group('AuthOtpTimerTicked', () {
    blocTest<AuthBloc, AuthState>(
      'decrements secondsLeft in AuthOtpSent',
      build: buildBloc,
      seed: () => const AuthOtpSent(
        verificationId: 'ver-123',
        phoneNumber: '+33612345678',
      ),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [
        const AuthOtpSent(
          verificationId: 'ver-123',
          phoneNumber: '+33612345678',
          secondsLeft: 59,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'does not emit when secondsLeft is already 0',
      build: buildBloc,
      seed: () => const AuthOtpSent(
        verificationId: 'ver-123',
        phoneNumber: '+33612345678',
        secondsLeft: 0,
      ),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [],
    );
  });

  // ─── Scopes Google ───────────────────────────────────────────────────────────

  group('googleSignInScopes', () {
    // Régression : avec une liste vide, le plugin Android réclamait le jeton
    // d'accès sous le scope `oauth2:` seul. Google répondait MISSING_SCOPE /
    // BAD_REQUEST, l'exception remontait de `authentication`, et la connexion
    // Google échouait entièrement sur les builds réels.
    test('ne doit jamais être vide', () {
      expect(googleSignInScopes, isNotEmpty);
    });

    test('demande le scope email', () {
      expect(googleSignInScopes, contains('email'));
    });
  });

  // ─── AuthGoogleSignInRequested ───────────────────────────────────────────────

  group('AuthGoogleSignInRequested', () {
    late MockGoogleSignIn mockGoogleSignIn;
    late MockGoogleSignInAccount mockGoogleAccount;
    late MockGoogleSignInAuthentication mockGoogleAuth;

    setUp(() {
      mockGoogleSignIn = MockGoogleSignIn();
      mockGoogleAccount = MockGoogleSignInAccount();
      mockGoogleAuth = MockGoogleSignInAuthentication();

      when(
        () => mockGoogleSignIn.signIn(),
      ).thenAnswer((_) async => mockGoogleAccount);
      when(
        () => mockGoogleAccount.authentication,
      ).thenAnswer((_) async => mockGoogleAuth);
      when(() => mockGoogleAuth.accessToken).thenReturn('access-token');
      when(() => mockGoogleAuth.idToken).thenReturn('id-token');
    });

    AuthBloc buildGoogleBloc() => AuthBloc(
      mockRepo,
      mockLocalAuth,
      firebaseAuth: mockFirebaseAuth,
      googleSignIn: mockGoogleSignIn,
      appleTokenRevoker: _inertAppleTokenRevoker,
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] quand compte existant',
      build: buildGoogleBloc,
      setUp: () {
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, AuthOAuthNewUser] quand nouveau compte (404)',
      build: () {
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'newuser@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 404,
              requestOptions: RequestOptions(),
            ),
          ),
        );
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(),
        isA<AuthOAuthNewUser>().having(
          (s) => s.email,
          'email',
          'newuser@gmail.com',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Initial] quand utilisateur annule Google sign-in',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        googleSignIn: mockGoogleSignIn,
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      setUp: () {
        when(() => mockGoogleSignIn.signIn()).thenAnswer((_) async => null);
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthInitial()],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, AuthError] quand backend répond 500',
      build: buildGoogleBloc,
      setUp: () {
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 500,
              requestOptions: RequestOptions(),
            ),
          ),
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthAppleSignInRequested ────────────────────────────────────────────────

  group('AuthAppleSignInRequested', () {
    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] quand compte existant',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        appleSignIn: (_) async => FakeAppleCredential(),
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      setUp: () {
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, AuthOAuthNewUser] quand nouveau compte (404)',
      build: () {
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'newaple@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 404,
              requestOptions: RequestOptions(),
            ),
          ),
        );
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [
        const AuthLoading(),
        isA<AuthOAuthNewUser>().having(
          (s) => s.email,
          'email',
          'newaple@icloud.com',
        ),
      ],
    );

    group('nom transmis par Apple (guideline 4.8)', () {
      late List<AppleIDAuthorizationScopes> requestedScopes;

      AuthBloc newUserBloc(AuthorizationCredentialAppleID credential) {
        final user = MockFirebaseUser()..emailValue = 'nom@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(user);
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 404,
              requestOptions: RequestOptions(),
            ),
          ),
        );
        when(
          () => mockRepo.registerWithEmail(email: 'nom@icloud.com'),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (scopes) async {
            requestedScopes = scopes;
            return credential;
          },
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      }

      Future<void> signInThenRegister(AuthBloc bloc) async {
        bloc.add(const AuthAppleSignInRequested());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const AuthRegisterWithEmailRequested(email: 'nom@icloud.com'));
      }

      blocTest<AuthBloc, AuthState>(
        'demande le nom et l’enregistre à la création du compte',
        build: () {
          when(
            () => mockRepo.updateProfile(firstName: 'Awa', lastName: 'Koné'),
          ).thenAnswer((_) async => testUser);
          return newUserBloc(_NamedAppleCredential());
        },
        act: signInThenRegister,
        wait: const Duration(milliseconds: 80),
        verify: (_) {
          expect(
            requestedScopes,
            contains(AppleIDAuthorizationScopes.fullName),
          );
          verify(
            () => mockRepo.updateProfile(firstName: 'Awa', lastName: 'Koné'),
          ).called(1);
        },
      );

      blocTest<AuthBloc, AuthState>(
        'sans nom transmis (connexions suivantes) : rien n’est envoyé',
        build: () => newUserBloc(FakeAppleCredential()),
        act: signInThenRegister,
        wait: const Duration(milliseconds: 80),
        verify: (_) {
          verifyNever(
            () => mockRepo.updateProfile(
              firstName: any(named: 'firstName'),
              lastName: any(named: 'lastName'),
            ),
          );
        },
      );
    });

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, AuthError] quand backend répond 500',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        appleSignIn: (_) async => FakeAppleCredential(),
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      setUp: () {
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 500,
              requestOptions: RequestOptions(),
            ),
          ),
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthEmailOtpSendRequested ────────────────────────────────────────────────

  group('AuthEmailOtpSendRequested', () {
    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthEmailOtpSent] en cas de succès',
      build: () {
        when(() => mockRepo.sendEmailOtp('a@b.com')).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthEmailOtpSendRequested('a@b.com')),
      expect: () => [
        const AuthLoading(),
        isA<AuthEmailOtpSent>().having((s) => s.email, 'email', 'a@b.com'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si le repository lance une exception',
      build: () {
        when(
          () => mockRepo.sendEmailOtp(any()),
        ).thenThrow(Exception('network error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthEmailOtpSendRequested('a@b.com')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthEmailOtpVerifyRequested ─────────────────────────────────────────────

  group('AuthEmailOtpVerifyRequested', () {
    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthEmailOtpVerified] en cas de succès (nouveau compte)',
      build: () {
        when(
          () => mockRepo.verifyEmailOtp('a@b.com', '123456'),
        ).thenAnswer((_) async => 'custom_token_fake');
        when(
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/users/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/users/me'),
              statusCode: 404,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '123456'),
      ),
      expect: () => [
        const AuthLoading(),
        isA<AuthEmailOtpVerified>().having((s) => s.email, 'email', 'a@b.com'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si code invalide',
      build: () {
        when(
          () => mockRepo.verifyEmailOtp(any(), any()),
        ).thenThrow(Exception('invalid code'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '000000'),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthAddEmailFromProfileRequested ────────────────────────────────────────

  group('AuthAddEmailFromProfileRequested', () {
    blocTest<AuthBloc, AuthState>(
      'succès → un seul appel attachEmail (email+code), émet AuthProfileUpdated',
      build: () {
        when(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).thenAnswer((_) async => (user: testUser, sessionToken: null));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddEmailFromProfileRequested(
          email: 'a@b.com',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
      verify: (_) {
        // La vérification et l'écriture ne sont plus deux appels séparés
        verify(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).called(1);
        verifyNever(() => mockRepo.verifyEmailOtp(any(), any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec backend (409 email déjà défini) → AuthError',
      build: () {
        when(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).thenThrow(Exception('email-already-set'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddEmailFromProfileRequested(
          email: 'a@b.com',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthAddPhoneFromProfileRequested ────────────────────────────────────────

  group('AuthAddPhoneFromProfileRequested', () {
    blocTest<AuthBloc, AuthState>(
      'succès → un seul appel attachPhone (phoneNumber+code), émet AuthProfileUpdated',
      build: () {
        when(
          () => mockRepo.attachPhone(
            phoneNumber: '+221701234567',
            code: '123456',
          ),
        ).thenAnswer((_) async => (user: testUser, sessionToken: null));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddPhoneFromProfileRequested(
          phoneNumber: '+221701234567',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
      verify: (_) {
        // La vérification et l'écriture ne sont plus deux appels séparés
        verify(
          () => mockRepo.attachPhone(
            phoneNumber: '+221701234567',
            code: '123456',
          ),
        ).called(1);
        verifyNever(() => mockRepo.verifyPhoneOtp(any(), any()));
        verifyNever(() => mockFirebaseAuth.currentUser);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec backend (409 numéro déjà défini) → AuthError',
      build: () {
        when(
          () => mockRepo.attachPhone(
            phoneNumber: '+221701234567',
            code: '123456',
          ),
        ).thenThrow(Exception('phone-already-set'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddPhoneFromProfileRequested(
          phoneNumber: '+221701234567',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthPhoneDeclared (numéro sans SMS, pays bloqués) ──────────────────────

  group('AuthPhoneDeclared', () {
    const declaredUser = UserModel(
      id: 'user-123',
      roles: ['SENDER'],
      kycStatus: 'PENDING',
      status: 'ACTIVE',
      declaredPhone: '+22507000000',
      declaredPhoneLevel: 'DECLARED',
    );

    blocTest<AuthBloc, AuthState>(
      'AuthPhoneDeclared_success_emitsUserWithDeclaredPhone',
      build: () {
        when(
          () => mockRepo.declarePhone('+22507000000'),
        ).thenAnswer((_) async => declaredUser);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthPhoneDeclared('+22507000000')),
      expect: () => [
        const AuthLoading(),
        isA<AuthProfileUpdated>()
            .having(
              (s) => s.user.declaredPhone,
              'declaredPhone',
              '+22507000000',
            )
            .having((s) => s.user.phoneNumber, 'phoneNumber', isNull),
      ],
      verify: (_) {
        verify(() => mockRepo.declarePhone('+22507000000')).called(1);
        verifyNever(
          () => mockRepo.attachPhone(
            phoneNumber: any(named: 'phoneNumber'),
            code: any(named: 'code'),
          ),
        );
      },
    );

    blocTest<AuthBloc, AuthState>(
      'AuthPhoneDeclared_failure_409NotAllowed_emitsAuthErrorWithCode',
      build: () {
        when(() => mockRepo.declarePhone(any())).thenThrow(
          const ConflictException('x', code: 'phone-declare-not-allowed'),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthPhoneDeclared('+33612345678')),
      expect: () => [
        const AuthLoading(),
        isA<AuthError>().having(
          (s) => s.error.code,
          'code',
          'phone-declare-not-allowed',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthPhoneDeclared_failure_unexpected_emitsAuthError',
      build: () {
        when(() => mockRepo.declarePhone(any())).thenThrow(Exception('boom'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthPhoneDeclared('+22507000000')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // Reconnexion après rattachement (FLUTTER-4C) : le backend écrit la
  // coordonnée sur le compte Firebase, ce qui révoque le jeton de
  // rafraîchissement. Sans reconnexion, l'utilisateur était déconnecté au
  // premier rafraîchissement forcé et croyait devoir se réinscrire.
  group('reconnexion après rattachement', () {
    blocTest<AuthBloc, AuthState>(
      'email : jeton reçu → signInWithCustomToken puis AuthProfileUpdated',
      build: () {
        when(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).thenAnswer(
          (_) async => (user: testUser, sessionToken: 'session-token'),
        );
        when(
          () => mockFirebaseAuth.signInWithCustomToken('session-token'),
        ).thenAnswer((_) async => MockUserCredential());
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddEmailFromProfileRequested(
          email: 'a@b.com',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
      verify: (_) {
        verify(
          () => mockFirebaseAuth.signInWithCustomToken('session-token'),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'téléphone : jeton reçu → signInWithCustomToken puis AuthProfileUpdated',
      build: () {
        when(
          () => mockRepo.attachPhone(
            phoneNumber: '+221701234567',
            code: '123456',
          ),
        ).thenAnswer(
          (_) async => (user: testUser, sessionToken: 'session-token'),
        );
        when(
          () => mockFirebaseAuth.signInWithCustomToken('session-token'),
        ).thenAnswer((_) async => MockUserCredential());
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddPhoneFromProfileRequested(
          phoneNumber: '+221701234567',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
      verify: (_) {
        verify(
          () => mockFirebaseAuth.signInWithCustomToken('session-token'),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'sans jeton (backend antérieur) → aucune reconnexion',
      build: () {
        when(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).thenAnswer((_) async => (user: testUser, sessionToken: null));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddEmailFromProfileRequested(
          email: 'a@b.com',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
      verify: (_) {
        verifyNever(() => mockFirebaseAuth.signInWithCustomToken(any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      "reconnexion en échec → profil mis à jour quand même, pas d'erreur",
      build: () {
        when(
          () => mockRepo.attachEmail(email: 'a@b.com', code: '123456'),
        ).thenAnswer(
          (_) async => (user: testUser, sessionToken: 'session-token'),
        );
        when(
          () => mockFirebaseAuth.signInWithCustomToken('session-token'),
        ).thenThrow(FirebaseAuthException(code: 'network-request-failed'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthAddEmailFromProfileRequested(
          email: 'a@b.com',
          code: '123456',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthProfileUpdated>()],
    );
  });

  // ─── AuthRegisterWithEmailRequested ──────────────────────────────────────────

  group('AuthRegisterWithEmailRequested', () {
    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthAuthenticated] en cas de succès',
      build: () {
        when(
          () => mockRepo.registerWithEmail(email: 'a@b.com'),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com')),
      wait: const Duration(milliseconds: 50),
      expect: () => [const AuthLoading(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockLocalAuth.clearPin()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'inscription email nettoie les flags onboarding hérités du compte précédent',
      setUp: () async {
        final prefs = Hive.box('user_prefs');
        await prefs.put(HiveService.kAnalyticsConsent, false);
        await prefs.put(HiveService.kTravelerCountryUnsupported, true);
        await prefs.put(HiveService.kCountryCode, 'FR');
        await prefs.put(HiveService.kCurrencyCode, 'EUR');
      },
      build: () {
        when(
          () => mockRepo.registerWithEmail(email: 'a@b.com'),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com')),
      wait: const Duration(milliseconds: 50),
      expect: () => [const AuthLoading(), isA<AuthNewAccountAuthenticated>()],
      verify: (_) {
        final prefs = Hive.box('user_prefs');
        expect(prefs.get(HiveService.kAnalyticsConsent), isNull);
        expect(prefs.get(HiveService.kTravelerCountryUnsupported), isNull);
        expect(prefs.get(HiveService.kCountryCode), isNull);
        expect(prefs.get(HiveService.kCurrencyCode), isNull);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si register échoue',
      build: () {
        when(
          () => mockRepo.registerWithEmail(email: any(named: 'email')),
        ).thenThrow(Exception('email already exists'));
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── Fix AuthGoogleSignInRequested → AuthOAuthNewUser (nouveau user) ──────────

  group('AuthGoogleSignInRequested 404 → AuthOAuthNewUser', () {
    blocTest<AuthBloc, AuthState>(
      'émet AuthOAuthNewUser (pas AuthOtpVerified) quand GET /me retourne 404',
      build: () {
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'test@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 404,
            ),
          ),
        );
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(),
        isA<AuthOAuthNewUser>().having(
          (s) => s.email,
          'email',
          'test@gmail.com',
        ),
      ],
    );
  });

  // ─── AuthOtpTimerTicked — AuthEmailOtpSent branch ───────────────────────────

  group('AuthOtpTimerTicked — AuthEmailOtpSent', () {
    blocTest<AuthBloc, AuthState>(
      'decrements secondsLeft in AuthEmailOtpSent',
      build: buildBloc,
      seed: () => const AuthEmailOtpSent('user@example.com', secondsLeft: 30),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [
        const AuthEmailOtpSent('user@example.com', secondsLeft: 29),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'does not emit when AuthEmailOtpSent secondsLeft is already 0',
      build: buildBloc,
      seed: () => const AuthEmailOtpSent('user@example.com', secondsLeft: 0),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [],
    );
  });

  // ─── OnboardingCompleted ─────────────────────────────────────────────────────

  group('OnboardingCompleted', () {
    blocTest<AuthBloc, AuthState>(
      'writes onboarding_done=true to Hive and emits nothing',
      build: buildBloc,
      act: (bloc) => bloc.add(const OnboardingCompleted()),
      expect: () => [],
      verify: (_) {
        expect(Hive.box('user_prefs').get('onboarding_done'), isTrue);
      },
    );
  });

  // ─── _checkProfileAfterOAuth — generic exception ─────────────────────────────

  group('_checkProfileAfterOAuth — generic exception', () {
    blocTest<AuthBloc, AuthState>(
      'Google: getProfile throws generic exception → émet AuthError',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(
          () => mockRepo.getProfile(),
        ).thenThrow(Exception('unexpected parse error'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'Apple: getProfile throws generic exception → émet AuthError',
      build: () {
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(
          () => mockRepo.getProfile(),
        ).thenThrow(Exception('unexpected parse error'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── Google/Apple — currentUser?.email path ──────────────────────────────────

  group('AuthGoogleSignInRequested — currentUser.email assigned', () {
    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] et assigne email depuis currentUser',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );
  });

  group('AuthAppleSignInRequested — currentUser.email assigned', () {
    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] et assigne email depuis currentUser',
      build: () {
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );
  });

  // ─── catch(e) dans _onGoogleSignInRequested et _onAppleSignInRequested ─────

  group('OAuth outer catch(e)', () {
    blocTest<AuthBloc, AuthState>(
      'Google: signIn() throws generic exception → émet [Loading, AuthError]',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenThrow(Exception('Google play services unavailable'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'Apple: appleSignIn() throws generic exception → émet [Loading, AuthError]',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        appleSignIn: (_) async => throw Exception('Apple auth unavailable'),
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── Reprise après une erreur de code ────────────────────────────────────────

  group('après une erreur, le code en cours reste saisissable', () {
    const sent = AuthOtpSent(
      verificationId: '',
      phoneNumber: '+2250700000000',
      secondsLeft: 42,
      channel: PhoneCodeChannel.whatsapp,
    );
    const emailSent = AuthEmailOtpSent('a@b.com', secondsLeft: 42);
    DioException refused(int status, String code) => DioException(
      requestOptions: RequestOptions(path: '/auth/otp'),
      response: Response(
        requestOptions: RequestOptions(path: '/auth/otp'),
        statusCode: status,
        data: {'code': code, 'detail': 'x'},
      ),
    );

    blocTest<AuthBloc, AuthState>(
      'code faux par téléphone → erreur, puis retour à la saisie et au décompte',
      build: () {
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenThrow(refused(400, 'phone-otp-invalid'));
        return buildBloc();
      },
      seed: () => sent,
      act: (bloc) async {
        bloc.add(
          const AuthPhoneVerified(verificationId: '', smsCode: '000000'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const AuthOtpTimerTicked());
      },
      expect: () => [
        const AuthLoading(),
        isA<AuthError>(),
        sent,
        sent.copyWith(secondsLeft: 41),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'code faux par e-mail → même reprise',
      build: () {
        when(
          () => mockRepo.verifyEmailOtp(any(), any()),
        ).thenThrow(refused(400, 'email-otp-invalid'));
        return buildBloc();
      },
      seed: () => emailSent,
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '000000'),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>(), emailSent],
    );

    blocTest<AuthBloc, AuthState>(
      'renvoi refusé (429) → l ancien code reste saisissable',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp(any()),
        ).thenThrow(refused(429, 'phone-otp-rate-limit'));
        return buildBloc();
      },
      seed: () => sent,
      act: (bloc) => bloc.add(
        const AuthSendOtpRequested('+2250700000000', isResend: true),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>(), sent],
    );

    blocTest<AuthBloc, AuthState>(
      'renvoi refusé par e-mail → même reprise',
      build: () {
        when(
          () => mockRepo.sendEmailOtp(any()),
        ).thenThrow(refused(429, 'email-otp-rate-limit'));
        return buildBloc();
      },
      seed: () => emailSent,
      act: (bloc) =>
          bloc.add(const AuthEmailOtpSendRequested('a@b.com', isResend: true)),
      expect: () => [const AuthLoading(), isA<AuthError>(), emailSent],
    );

    blocTest<AuthBloc, AuthState>(
      'nouvelle demande refusée (écran du numéro) → pas de retour à l ancien code',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp(any()),
        ).thenThrow(refused(503, 'sms-otp-disabled'));
        return buildBloc();
      },
      seed: () => sent,
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33612345678')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthSendOtpRequested — envoi backend (Twilio/Africa's Talking) ──────────

  group('AuthSendOtpRequested', () {
    blocTest<AuthBloc, AuthState>(
      'succès → émet [Loading, AuthOtpSent]',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp('+33612345678'),
        ).thenAnswer((_) async => PhoneCodeChannel.sms);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33612345678')),
      expect: () => [
        const AuthLoading(),
        isA<AuthOtpSent>()
            .having((s) => s.phoneNumber, 'phoneNumber', '+33612345678')
            .having((s) => s.secondsLeft, 'secondsLeft', 60),
      ],
      verify: (_) {
        verify(() => mockRepo.sendPhoneOtp('+33612345678')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'code parti par WhatsApp → le canal suit, compte à rebours compris',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp(any()),
        ).thenAnswer((_) async => PhoneCodeChannel.whatsapp);
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const AuthSendOtpRequested('+2250700000000'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthOtpTimerTicked());
      },
      expect: () => [
        const AuthLoading(),
        const AuthOtpSent(
          verificationId: '',
          phoneNumber: '+2250700000000',
          channel: PhoneCodeChannel.whatsapp,
        ),
        const AuthOtpSent(
          verificationId: '',
          phoneNumber: '+2250700000000',
          secondsLeft: 59,
          channel: PhoneCodeChannel.whatsapp,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'rate-limit backend (429) → émet [Loading, AuthError]',
      build: () {
        when(() => mockRepo.sendPhoneOtp(any())).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/sms-otp/send'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/sms-otp/send'),
              statusCode: 429,
              data: {
                'code': 'phone-otp-rate-limit',
                'detail': 'Trop de tentatives',
              },
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33612345678')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'exception générique → émet [Loading, AuthError]',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp(any()),
        ).thenThrow(Exception('network error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33612345678')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [Loading, AuthError] quand backend répond 500',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        appleSignIn: (_) async => FakeAppleCredential(),
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      setUp: () {
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => MockUserCredential());
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(),
            response: Response(
              statusCode: 500,
              requestOptions: RequestOptions(),
            ),
          ),
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthEmailOtpSendRequested ────────────────────────────────────────────────

  group('AuthEmailOtpSendRequested', () {
    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthEmailOtpSent] en cas de succès',
      build: () {
        when(() => mockRepo.sendEmailOtp('a@b.com')).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthEmailOtpSendRequested('a@b.com')),
      expect: () => [
        const AuthLoading(),
        isA<AuthEmailOtpSent>().having((s) => s.email, 'email', 'a@b.com'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si le repository lance une exception',
      build: () {
        when(
          () => mockRepo.sendEmailOtp(any()),
        ).thenThrow(Exception('network error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthEmailOtpSendRequested('a@b.com')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthEmailOtpVerifyRequested ─────────────────────────────────────────────

  group('AuthEmailOtpVerifyRequested', () {
    blocTest<AuthBloc, AuthState>(
      'nouveau compte (404 sur verifyEmailOtp) → émet [AuthLoading, AuthEmailOtpVerified]',
      build: () {
        when(() => mockRepo.verifyEmailOtp('a@b.com', '123456')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/email/verify'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/email/verify'),
              statusCode: 404,
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '123456'),
      ),
      expect: () => [
        const AuthLoading(),
        isA<AuthEmailOtpVerified>().having((s) => s.email, 'email', 'a@b.com'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si code invalide',
      build: () {
        when(
          () => mockRepo.verifyEmailOtp(any(), any()),
        ).thenThrow(Exception('invalid code'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '000000'),
      ),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthRegisterWithEmailRequested ──────────────────────────────────────────

  group('AuthRegisterWithEmailRequested', () {
    const fakeUser = UserModel(
      id: 'user-email-1',
      email: 'a@b.com',
      roles: ['SENDER'],
      kycStatus: 'PENDING',
      status: 'ACTIVE',
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthAuthenticated] en cas de succès',
      build: () {
        when(
          () => mockRepo.registerWithEmail(email: 'a@b.com'),
        ).thenAnswer((_) async => fakeUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com')),
      wait: const Duration(milliseconds: 50),
      expect: () => [const AuthLoading(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockLocalAuth.clearPin()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'émet [AuthLoading, AuthError] si register échoue',
      build: () {
        when(
          () => mockRepo.registerWithEmail(email: any(named: 'email')),
        ).thenThrow(Exception('email already exists'));
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── Fix AuthGoogleSignInRequested → AuthOAuthNewUser (nouveau user) ──────────

  group('AuthGoogleSignInRequested 404 → AuthOAuthNewUser', () {
    blocTest<AuthBloc, AuthState>(
      'émet AuthOAuthNewUser (pas AuthOtpVerified) quand GET /me retourne 404',
      build: () {
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'test@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/me'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/me'),
              statusCode: 404,
            ),
          ),
        );
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(),
        isA<AuthOAuthNewUser>().having(
          (s) => s.email,
          'email',
          'test@gmail.com',
        ),
      ],
    );
  });

  // ─── AuthOtpTimerTicked — AuthEmailOtpSent branch ───────────────────────────

  group('AuthOtpTimerTicked — AuthEmailOtpSent', () {
    blocTest<AuthBloc, AuthState>(
      'decrements secondsLeft in AuthEmailOtpSent',
      build: buildBloc,
      seed: () => const AuthEmailOtpSent('user@example.com', secondsLeft: 30),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [
        const AuthEmailOtpSent('user@example.com', secondsLeft: 29),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'does not emit when AuthEmailOtpSent secondsLeft is already 0',
      build: buildBloc,
      seed: () => const AuthEmailOtpSent('user@example.com', secondsLeft: 0),
      act: (bloc) => bloc.add(const AuthOtpTimerTicked()),
      expect: () => [],
    );
  });

  // ─── OnboardingCompleted ─────────────────────────────────────────────────────

  group('OnboardingCompleted', () {
    blocTest<AuthBloc, AuthState>(
      'writes onboarding_done=true to Hive and emits nothing',
      build: buildBloc,
      act: (bloc) => bloc.add(const OnboardingCompleted()),
      expect: () => [],
      verify: (_) {
        expect(Hive.box('user_prefs').get('onboarding_done'), isTrue);
      },
    );
  });

  // ─── _checkProfileAfterOAuth — generic exception ─────────────────────────────

  group('_checkProfileAfterOAuth — generic exception', () {
    blocTest<AuthBloc, AuthState>(
      'Google: getProfile throws generic exception → émet AuthError',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(
          () => mockRepo.getProfile(),
        ).thenThrow(Exception('unexpected parse error'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'Apple: getProfile throws generic exception → émet AuthError',
      build: () {
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(
          () => mockRepo.getProfile(),
        ).thenThrow(Exception('unexpected parse error'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── Google/Apple — currentUser?.email path ──────────────────────────────────

  group('AuthGoogleSignInRequested — currentUser.email assigned', () {
    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] et assigne email depuis currentUser',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        final mockGoogleUser = MockGoogleSignInAccount();
        final mockGoogleAuth = MockGoogleSignInAuthentication();
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@gmail.com';
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenAnswer((_) async => mockGoogleUser);
        when(
          () => mockGoogleUser.authentication,
        ).thenAnswer((_) async => mockGoogleAuth);
        when(() => mockGoogleAuth.accessToken).thenReturn('access');
        when(() => mockGoogleAuth.idToken).thenReturn('id');
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );
  });

  group('AuthAppleSignInRequested — currentUser.email assigned', () {
    blocTest<AuthBloc, AuthState>(
      'émet [Loading, Authenticated] et assigne email depuis currentUser',
      build: () {
        final mockFirebaseUser = MockFirebaseUser()
          ..emailValue = 'user@icloud.com';
        when(
          () => mockFirebaseAuth.signInWithCredential(any()),
        ).thenAnswer((_) async => FakeUserCredential());
        when(() => mockFirebaseAuth.currentUser).thenReturn(mockFirebaseUser);
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );
  });

  // ─── catch(e) dans _onGoogleSignInRequested et _onAppleSignInRequested ─────

  group('OAuth outer catch(e)', () {
    blocTest<AuthBloc, AuthState>(
      'Google: signIn() throws generic exception → émet [Loading, AuthError]',
      build: () {
        final mockGoogleSignIn = MockGoogleSignIn();
        when(
          () => mockGoogleSignIn.signIn(),
        ).thenThrow(Exception('Google play services unavailable'));
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: mockGoogleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );

    blocTest<AuthBloc, AuthState>(
      'Apple: appleSignIn() throws generic exception → émet [Loading, AuthError]',
      build: () => AuthBloc(
        mockRepo,
        mockLocalAuth,
        firebaseAuth: mockFirebaseAuth,
        appleSignIn: (_) async => throw Exception('Apple auth unavailable'),
        appleTokenRevoker: _inertAppleTokenRevoker,
      ),
      act: (b) => b.add(const AuthAppleSignInRequested()),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthSendOtpRequested — envoi backend (2e passe, cas complémentaires) ────

  group('AuthSendOtpRequested — cas complémentaires', () {
    blocTest<AuthBloc, AuthState>(
      'succès → émet [Loading, AuthOtpSent] avec le bon numéro',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp('+33612345678'),
        ).thenAnswer((_) async => PhoneCodeChannel.sms);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33612345678')),
      expect: () => [
        const AuthLoading(),
        isA<AuthOtpSent>()
            .having((s) => s.phoneNumber, 'phoneNumber', '+33612345678')
            .having((s) => s.secondsLeft, 'secondsLeft', 60),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'échec backend → émet [Loading, AuthError]',
      build: () {
        when(
          () => mockRepo.sendPhoneOtp(any()),
        ).thenThrow(Exception('invalid-phone-number'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthSendOtpRequested('+33000')),
      expect: () => [const AuthLoading(), isA<AuthError>()],
    );
  });

  // ─── AuthUpdateProfileRequested — champs étendus (bio/languages/transportMode) ──

  group('AuthUpdateProfileRequested — champs étendus', () {
    blocTest<AuthBloc, AuthState>(
      'emits AuthProfileUpdated with bio/languages/transport',
      build: () {
        const updatedUser = UserModel(
          id: 'user-123',
          roles: ['SENDER'],
          kycStatus: 'PENDING',
          status: 'ACTIVE',
          bio: 'X',
        );
        when(
          () => mockRepo.updateProfile(
            bio: any(named: 'bio'),
            languages: any(named: 'languages'),
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            city: any(named: 'city'),
            phoneNumber: any(named: 'phoneNumber'),
          ),
        ).thenAnswer((_) async => updatedUser);
        return buildBloc();
      },
      act: (b) =>
          b.add(const AuthUpdateProfileRequested(bio: 'X', languages: ['FR'])),
      expect: () => [isA<AuthLoading>(), isA<AuthProfileUpdated>()],
      verify: (bloc) {
        verify(
          () => mockRepo.updateProfile(bio: 'X', languages: ['FR']),
        ).called(1);
      },
    );
  });

  // ─── AuthAvatarUploadRequested ────────────────────────────────────────────────

  group('AuthAvatarUploadRequested', () {
    blocTest<AuthBloc, AuthState>(
      'emits AuthProfileUpdated on avatar upload',
      build: () {
        const updatedUser = UserModel(
          id: 'user-123',
          roles: ['SENDER'],
          kycStatus: 'PENDING',
          status: 'ACTIVE',
          avatarUrl: 'https://cdn/a.jpg',
        );
        when(
          () => mockRepo.uploadAvatar(any()),
        ).thenAnswer((_) async => updatedUser);
        return buildBloc();
      },
      act: (b) => b.add(const AuthAvatarUploadRequested('/tmp/a.jpg')),
      expect: () => [isA<AuthLoading>(), isA<AuthProfileUpdated>()],
      verify: (bloc) {
        verify(() => mockRepo.uploadAvatar('/tmp/a.jpg')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthError on avatar upload failure',
      build: () {
        when(
          () => mockRepo.uploadAvatar(any()),
        ).thenThrow(Exception('Upload failed'));
        return buildBloc();
      },
      act: (b) => b.add(const AuthAvatarUploadRequested('/tmp/a.jpg')),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  // ─── Reprise des données du visiteur à l'inscription ─────────────────────────
  //
  // Le parcours téléphone passe par un custom token : l'UID du visiteur n'est
  // jamais conservé. Sans réclamation explicite, les favoris posés en mode
  // visiteur resteraient sur un compte que plus personne n'atteindrait — c'est
  // toute la promesse du mode visiteur qui tombe.

  group('Reprise des données du visiteur', () {
    late MockUser anonUser;
    late MockUser signedInUser;
    late bool switched;

    /// Simule la bascule réelle : `currentUser` renvoie le visiteur AVANT
    /// `signInWithCustomToken`, puis le compte réel APRÈS. Un simulacre qui
    /// renverrait le visiteur des deux côtés ferait passer le test du
    /// rafraîchissement pour la mauvaise raison : il interrogerait encore le
    /// visiteur, jamais le compte neuf.
    void stubGuestSession() {
      anonUser = MockUser();
      signedInUser = MockUser();
      switched = false;
      when(() => anonUser.isAnonymous).thenReturn(true);
      when(() => anonUser.getIdToken()).thenAnswer((_) async => 'token-anon');
      when(
        () => anonUser.getIdToken(true),
      ).thenAnswer((_) async => 'token-anon-frais');
      when(() => signedInUser.isAnonymous).thenReturn(false);
      when(
        () => signedInUser.getIdToken(),
      ).thenAnswer((_) async => 'token-compte');
      when(
        () => signedInUser.getIdToken(true),
      ).thenAnswer((_) async => 'token-frais');
      when(
        () => mockFirebaseAuth.currentUser,
      ).thenAnswer((_) => switched ? signedInUser : anonUser);
    }

    /// Bascule de session : bascule le simulacre de `currentUser`.
    void stubSignIn() {
      when(() => mockFirebaseAuth.signInWithCustomToken(any())).thenAnswer((
        _,
      ) async {
        switched = true;
        return MockUserCredential();
      });
      when(() => mockFirebaseAuth.signInWithCredential(any())).thenAnswer((
        _,
      ) async {
        switched = true;
        return MockUserCredential();
      });
    }

    void stubProfileNotFound() {
      when(() => mockRepo.getProfile()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/me'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/me'),
            statusCode: 404,
          ),
        ),
      );
    }

    /// OTP validé côté backend, numéro inconnu (404) → flux d'inscription.
    void stubPhoneSignInForNewAccount() {
      when(
        () => mockRepo.verifyPhoneOtp(any(), any()),
      ).thenAnswer((_) async => 'custom_token_fake');
      stubSignIn();
      stubProfileNotFound();
    }

    void stubRegister() {
      when(
        () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
      ).thenAnswer((_) async => testUser);
      when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
    }

    /// Chaîne réelle : OTP vérifié (404 → nouveau compte) puis inscription.
    Future<void> runSignupFlow(AuthBloc bloc) async {
      bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      );
      await bloc.stream.firstWhere((s) => s is AuthOtpVerified);
      bloc.add(const AuthRegisterRequested());
    }

    blocTest<AuthBloc, AuthState>(
      'capture le jeton anonyme AVANT signInWithCustomToken',
      build: () {
        // Après la bascule, `currentUser` est le nouveau compte : c'est le
        // seul instant où le jeton du visiteur est encore lisible.
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      expect: () => [isA<AuthLoading>(), isA<AuthOtpVerified>()],
      verify: (_) {
        verifyInOrder([
          () => anonUser.getIdToken(),
          () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
        ]);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'inscription depuis une session visiteur : réclame les favoris avec le jeton capturé',
      build: () {
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthOtpVerified>(),
        isA<AuthLoading>(),
        isA<AuthNewAccountAuthenticated>(),
      ],
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'réclame APRÈS la création du compte serveur (sinon 404 user-not-found)',
      build: () {
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verifyInOrder([
          () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
          () => mockRepo.claimGuestData('token-anon'),
        ]);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec de réclamation : l\'inscription réussit quand même',
      build: () {
        // Perdre ses favoris est regrettable ; être bloqué à la porte de son
        // compte tout neuf serait bien pire.
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockRepo.claimGuestData(any())).thenThrow(Exception('boom'));
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthOtpVerified>(),
        isA<AuthLoading>(),
        isA<AuthNewAccountAuthenticated>(),
      ],
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
        // L'inscription va au bout malgré l'échec.
        verify(() => mockLocalAuth.clearPin()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'inscription sans session visiteur préalable : aucune réclamation',
      build: () {
        // La grande majorité des inscriptions ne viennent pas d'un visiteur.
        when(() => mockFirebaseAuth.currentUser).thenReturn(null);
        stubPhoneSignInForNewAccount();
        stubRegister();
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthOtpVerified>(),
        isA<AuthLoading>(),
        isA<AuthNewAccountAuthenticated>(),
      ],
      verify: (_) {
        verifyNever(() => mockRepo.claimGuestData(any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'session Firebase non anonyme : aucune réclamation',
      build: () {
        final existingUser = MockUser();
        when(() => existingUser.isAnonymous).thenReturn(false);
        when(
          () => existingUser.getIdToken(true),
        ).thenAnswer((_) async => 'token-frais');
        when(() => mockFirebaseAuth.currentUser).thenReturn(existingUser);
        stubPhoneSignInForNewAccount();
        stubRegister();
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verifyNever(() => mockRepo.claimGuestData(any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'le jeton capturé n\'est réclamé qu\'une fois',
      build: () {
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) async {
        await runSignupFlow(bloc);
        await bloc.stream.firstWhere((s) => s is AuthNewAccountAuthenticated);
        // Une seconde inscription (retry utilisateur) ne doit pas rejouer une
        // réclamation avec un jeton déjà consommé.
        bloc.add(const AuthRegisterRequested());
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'force le rafraîchissement du jeton du COMPTE NEUF après inscription',
      build: () {
        // Défense en profondeur : le rafraîchissement doit porter sur le
        // compte créé, jamais sur le visiteur qu'on vient de quitter.
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => signedInUser.getIdToken(true)).called(1);
        verifyNever(() => anonUser.getIdToken(true));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'inscription par email : réclame aussi les favoris du visiteur',
      build: () {
        stubGuestSession();
        when(
          () => mockRepo.verifyEmailOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_email');
        stubSignIn();
        stubProfileNotFound();
        when(
          () => mockRepo.registerWithEmail(email: any(named: 'email')),
        ).thenAnswer((_) async => testUser);
        when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '123456'),
        );
        await bloc.stream.firstWhere((s) => s is AuthEmailOtpVerified);
        bloc.add(const AuthRegisterWithEmailRequested(email: 'a@b.com'));
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    // ── Le visiteur qui se connecte à un compte EXISTANT ────────────────────
    //
    // C'est la sortie normale du mode visiteur pour quelqu'un qui avait déjà
    // un compte : il parcourt sans se connecter, met des trajets en favori,
    // puis se connecte. Sans réclamation ici, ses favoris sont perdus.

    blocTest<AuthBloc, AuthState>(
      'connexion à un compte existant (téléphone) : réclame les favoris',
      build: () {
        stubGuestSession();
        when(
          () => mockRepo.verifyPhoneOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_fake');
        stubSignIn();
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'connexion à un compte existant (email) : réclame les favoris',
      build: () {
        stubGuestSession();
        when(
          () => mockRepo.verifyEmailOtp(any(), any()),
        ).thenAnswer((_) async => 'custom_token_email');
        stubSignIn();
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthEmailOtpVerifyRequested(email: 'a@b.com', code: '123456'),
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'connexion à un compte existant (Google) : réclame les favoris',
      build: () {
        stubGuestSession();
        stubSignIn();
        final googleSignIn = MockGoogleSignIn();
        final googleAccount = MockGoogleSignInAccount();
        final googleAuth = MockGoogleSignInAuthentication();
        when(
          () => googleSignIn.signIn(),
        ).thenAnswer((_) async => googleAccount);
        when(
          () => googleAccount.authentication,
        ).thenAnswer((_) async => googleAuth);
        when(() => googleAuth.accessToken).thenReturn('access');
        when(() => googleAuth.idToken).thenReturn('id');
        when(() => signedInUser.email).thenReturn('user@gmail.com');
        when(() => mockRepo.getProfile()).thenAnswer((_) async => testUser);
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: googleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthAuthenticated>()],
      verify: (_) {
        verify(() => mockRepo.claimGuestData('token-anon')).called(1);
      },
    );

    // ── Capture sur les parcours OAuth ──────────────────────────────────────

    blocTest<AuthBloc, AuthState>(
      'capture le jeton anonyme AVANT signInWithCredential (Google)',
      build: () {
        stubGuestSession();
        stubSignIn();
        final googleSignIn = MockGoogleSignIn();
        final googleAccount = MockGoogleSignInAccount();
        final googleAuth = MockGoogleSignInAuthentication();
        when(
          () => googleSignIn.signIn(),
        ).thenAnswer((_) async => googleAccount);
        when(
          () => googleAccount.authentication,
        ).thenAnswer((_) async => googleAuth);
        when(() => googleAuth.accessToken).thenReturn('access');
        when(() => googleAuth.idToken).thenReturn('id');
        when(() => signedInUser.email).thenReturn('user@gmail.com');
        stubProfileNotFound();
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          googleSignIn: googleSignIn,
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verifyInOrder([
          () => anonUser.getIdToken(),
          () => mockFirebaseAuth.signInWithCredential(any()),
        ]);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'capture le jeton anonyme AVANT signInWithCredential (Apple)',
      build: () {
        stubGuestSession();
        stubSignIn();
        when(() => signedInUser.email).thenReturn('user@icloud.com');
        stubProfileNotFound();
        return AuthBloc(
          mockRepo,
          mockLocalAuth,
          firebaseAuth: mockFirebaseAuth,
          appleSignIn: (_) async => FakeAppleCredential(),
          appleTokenRevoker: _inertAppleTokenRevoker,
        );
      },
      act: (bloc) => bloc.add(const AuthAppleSignInRequested()),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verifyInOrder([
          () => anonUser.getIdToken(),
          () => mockFirebaseAuth.signInWithCredential(any()),
        ]);
      },
    );

    // ── Le jeton ne survit pas à la fin de session ──────────────────────────

    blocTest<AuthBloc, AuthState>(
      'déconnexion : le jeton invité capturé est oublié',
      build: () {
        // Le garder l'exposerait à une réclamation par le compte suivant.
        stubGuestSession();
        stubPhoneSignInForNewAccount();
        stubRegister();
        when(() => mockFirebaseAuth.signOut()).thenAnswer((_) async {});
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
        );
        await bloc.stream.firstWhere((s) => s is AuthOtpVerified);
        bloc.add(const AuthLogoutRequested());
        await bloc.stream.firstWhere((s) => s is AuthInitial);
        bloc.add(const AuthRegisterRequested());
      },
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verifyNever(() => mockRepo.claimGuestData(any()));
      },
    );
  });

  // ─── Reprise des données du visiteur — analytics ─────────────────────────────

  group('Reprise des données du visiteur — analytics', () {
    late MockAnalyticsService mockAnalytics;
    late MockUser anonUser;

    setUp(() {
      mockAnalytics = MockAnalyticsService();
      when(
        () =>
            mockAnalytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});

      anonUser = MockUser();
      when(() => anonUser.isAnonymous).thenReturn(true);
      when(() => anonUser.getIdToken()).thenAnswer((_) async => 'token-anon');
      when(
        () => anonUser.getIdToken(true),
      ).thenAnswer((_) async => 'token-frais');
      when(() => mockFirebaseAuth.currentUser).thenReturn(anonUser);

      when(
        () => mockRepo.verifyPhoneOtp(any(), any()),
      ).thenAnswer((_) async => 'custom_token_fake');
      when(
        () => mockFirebaseAuth.signInWithCustomToken('custom_token_fake'),
      ).thenAnswer((_) async => MockUserCredential());
      when(() => mockRepo.getProfile()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/me'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/me'),
            statusCode: 404,
          ),
        ),
      );
      when(
        () => mockRepo.register(phoneNumber: any(named: 'phoneNumber')),
      ).thenAnswer((_) async => testUser);
      when(() => mockLocalAuth.clearPin()).thenAnswer((_) async {});
    });

    AuthBloc buildBlocWithAnalytics() => AuthBloc(
      mockRepo,
      mockLocalAuth,
      firebaseAuth: mockFirebaseAuth,
      analytics: mockAnalytics,
      appleTokenRevoker: _inertAppleTokenRevoker,
    );

    Future<void> runSignupFlow(AuthBloc bloc) async {
      bloc.add(
        const AuthPhoneVerified(verificationId: 'ver-abc', smsCode: '123456'),
      );
      await bloc.stream.firstWhere((s) => s is AuthOtpVerified);
      bloc.add(const AuthRegisterRequested());
    }

    blocTest<AuthBloc, AuthState>(
      'succès → logEvent(guest_data_claimed)',
      build: () {
        when(() => mockRepo.claimGuestData(any())).thenAnswer((_) async {});
        return buildBlocWithAnalytics();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(AnalyticsEvents.guestDataClaimed),
        ).called(1);
        verifyNever(
          () => mockAnalytics.logEvent(
            AnalyticsEvents.guestDataClaimFailed,
            properties: any(named: 'properties'),
          ),
        );
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec métier → logEvent(guest_data_claim_failed) avec le code backend',
      build: () {
        when(() => mockRepo.claimGuestData(any())).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/guest/claim'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/guest/claim'),
              statusCode: 401,
            ),
            error: const UnauthorizedException(
              'Jeton invité invalide',
              'guest-claim-invalid-token',
            ),
          ),
        );
        return buildBlocWithAnalytics();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(
            AnalyticsEvents.guestDataClaimFailed,
            properties: {'reason': 'guest-claim-invalid-token'},
          ),
        ).called(1);
        verifyNever(
          () => mockAnalytics.logEvent(AnalyticsEvents.guestDataClaimed),
        );
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec sans code métier → reason: unknown',
      build: () {
        when(
          () => mockRepo.claimGuestData(any()),
        ).thenThrow(Exception('erreur inattendue'));
        return buildBlocWithAnalytics();
      },
      act: runSignupFlow,
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(
            AnalyticsEvents.guestDataClaimFailed,
            properties: {'reason': 'unknown'},
          ),
        ).called(1);
      },
    );
  });

  // ─── AuthGuestSessionRequested ────────────────────────────────────────────────

  group('AuthGuestSessionRequested', () {
    blocTest<AuthBloc, AuthState>(
      'ouvre une session anonyme → émet [Loading, AuthGuestSessionReady]',
      build: () {
        when(
          () => mockFirebaseAuth.signInAnonymously(),
        ).thenAnswer((_) async => MockUserCredential());
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthGuestSessionRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthGuestSessionReady>()],
      verify: (_) {
        verify(() => mockFirebaseAuth.signInAnonymously()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec de signInAnonymously (hors ligne) → émet [Loading, AuthError], sans navigation optimiste',
      build: () {
        when(
          () => mockFirebaseAuth.signInAnonymously(),
        ).thenThrow(FirebaseAuthException(code: 'network-request-failed'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthGuestSessionRequested()),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verify(() => mockFirebaseAuth.signInAnonymously()).called(1);
      },
    );
  });

  // ─── AuthGuestSessionRequested — analytics (correction ronde 1) ────────────
  //
  // Sans cet event, l'entonnoir invité → inscription n'est pas mesurable
  // (cf. CLAUDE.md « Analytics — PostHog (OBLIGATOIRE) »).

  group('AuthGuestSessionRequested — analytics', () {
    late MockAnalyticsService mockAnalytics;

    setUp(() {
      mockAnalytics = MockAnalyticsService();
      when(
        () =>
            mockAnalytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
    });

    AuthBloc buildBlocWithAnalytics() => AuthBloc(
      mockRepo,
      mockLocalAuth,
      firebaseAuth: mockFirebaseAuth,
      analytics: mockAnalytics,
      appleTokenRevoker: _inertAppleTokenRevoker,
    );

    blocTest<AuthBloc, AuthState>(
      'succès → logEvent(guest_session_started)',
      build: () {
        when(
          () => mockFirebaseAuth.signInAnonymously(),
        ).thenAnswer((_) async => MockUserCredential());
        return buildBlocWithAnalytics();
      },
      act: (bloc) => bloc.add(const AuthGuestSessionRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthGuestSessionReady>()],
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(AnalyticsEvents.guestSessionStarted),
        ).called(1);
        verifyNever(
          () => mockAnalytics.logEvent(AnalyticsEvents.guestSessionFailed),
        );
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec (code Firebase connu) → logEvent(guest_session_failed, reason: code)',
      build: () {
        when(
          () => mockFirebaseAuth.signInAnonymously(),
        ).thenThrow(FirebaseAuthException(code: 'network-request-failed'));
        return buildBlocWithAnalytics();
      },
      act: (bloc) => bloc.add(const AuthGuestSessionRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(
            AnalyticsEvents.guestSessionFailed,
            properties: {'reason': 'network-request-failed'},
          ),
        ).called(1);
        verifyNever(
          () => mockAnalytics.logEvent(AnalyticsEvents.guestSessionStarted),
        );
      },
    );

    blocTest<AuthBloc, AuthState>(
      'échec (exception générique, pas de code Firebase) → reason: unknown',
      build: () {
        when(
          () => mockFirebaseAuth.signInAnonymously(),
        ).thenThrow(Exception('erreur inattendue'));
        return buildBlocWithAnalytics();
      },
      act: (bloc) => bloc.add(const AuthGuestSessionRequested()),
      wait: const Duration(milliseconds: 50),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) {
        verify(
          () => mockAnalytics.logEvent(
            AnalyticsEvents.guestSessionFailed,
            properties: {'reason': 'unknown'},
          ),
        ).called(1);
      },
    );
  });
}
