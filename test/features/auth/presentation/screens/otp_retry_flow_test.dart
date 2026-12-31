import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/presentation/screens/email_auth_screen.dart';
import 'package:dony/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:dony/features/auth/presentation/screens/phone_auth_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pinput/pinput.dart';

import '../../../../helpers/mock_analytics_backend.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// Les deux écrans empilés, comme dans l'app : celui de la saisie reste monté
/// sous celui du code et écoute le même bloc.
void main() {
  late _MockAuthBloc bloc;
  late StreamController<AuthState> states;

  setUpAll(() {
    registerFallbackValue(const AuthOtpTimerTicked());
    getIt.registerSingleton<AnalyticsService>(
      makeEnabledAnalytics(MockAnalyticsBackend()),
    );
  });
  tearDownAll(GetIt.instance.reset);
  setUp(() {
    bloc = _MockAuthBloc();
    states = StreamController<AuthState>.broadcast();
    whenListen<AuthState>(
      bloc,
      states.stream,
      initialState: const AuthInitial(),
    );
    DonySnackbar.clearDedup();
  });
  tearDown(() async {
    await states.close();
    await bloc.close();
  });

  Future<void> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: GoRouter(
            initialLocation: location,
            routes: [
              GoRoute(
                path: '/auth/phone',
                builder: (_, _) => const PhoneAuthScreen(),
              ),
              GoRoute(
                path: '/auth/email',
                builder: (_, _) => const EmailAuthScreen(),
              ),
              GoRoute(
                path: '/auth/otp',
                builder: (_, state) => OtpVerificationScreen(
                  contact: (state.extra! as Map)['contact'] as String,
                ),
              ),
              GoRoute(
                path: '/auth/email-otp',
                builder: (_, state) => OtpVerificationScreen(
                  mode: OtpMode.email,
                  contact: (state.extra! as Map)['email'] as String,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> emit(WidgetTester tester, AuthState state) async {
    states.add(state);
    // État, navigation, puis fin de la transition.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Finder codeScreens() =>
      find.byType(OtpVerificationScreen, skipOffstage: false);

  for (final (name, location, sent) in <(String, String, AuthState)>[
    (
      'téléphone',
      '/auth/phone',
      const AuthOtpSent(verificationId: '', phoneNumber: '+2250700000000'),
    ),
    ('e-mail', '/auth/email', const AuthEmailOtpSent('a@b.com')),
  ]) {
    testWidgets('$name : code faux puis renvoi, toujours un seul écran', (
      tester,
    ) async {
      await open(tester, location);
      await emit(tester, sent);
      expect(codeScreens(), findsOneWidget);

      // Code faux : erreur, puis retour à la saisie.
      await emit(tester, const AuthLoading());
      await emit(
        tester,
        const AuthError(ValidationException('x', code: 'phone-otp-invalid')),
      );
      await emit(tester, sent);
      expect(codeScreens(), findsOneWidget);

      // Renvoi réussi : on reste sur le même écran.
      await emit(tester, const AuthLoading());
      await emit(tester, sent);
      expect(codeScreens(), findsOneWidget);
      await tester.pump(const Duration(minutes: 11));
    });
  }

  testWidgets('après un code faux, un nouveau code se vérifie', (tester) async {
    const sent = AuthOtpSent(verificationId: '', phoneNumber: '+2250700000000');
    await open(tester, '/auth/phone');
    await emit(tester, sent);
    await tester.enterText(find.byType(Pinput), '000000');
    await tester.pump();
    await emit(
      tester,
      const AuthError(ValidationException('x', code: 'phone-otp-invalid')),
    );
    await emit(tester, sent);
    await tester.enterText(find.byType(Pinput), '482913');
    await tester.pump();

    verify(
      () => bloc.add(
        const AuthPhoneVerified(verificationId: '', smsCode: '482913'),
      ),
    ).called(1);
    expect(find.textContaining('Session expirée'), findsNothing);
    await tester.pump(const Duration(minutes: 11));
  });
}
