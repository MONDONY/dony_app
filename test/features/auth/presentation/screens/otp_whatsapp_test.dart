import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/phone_code_channel.dart';
import 'package:dony/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:dony/features/auth/presentation/widgets/otp_code_field.dart';
import 'package:dony/features/auth/presentation/widgets/paste_code_button.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _phone = '+2250700000000';
const _viaWhatsApp = AuthOtpSent(
  verificationId: '',
  phoneNumber: _phone,
  channel: PhoneCodeChannel.whatsapp,
);
const _viaSms = AuthOtpSent(verificationId: '', phoneNumber: _phone);

Future<void> _loadFonts() async {
  for (final MapEntry(key: family, value: files) in const {
    'HankenGrotesk': ['SemiBold', 'Bold', 'ExtraBold'],
    'PlusJakartaSans': ['Regular', 'Medium', 'SemiBold', 'Bold'],
  }.entries) {
    final loader = FontLoader(family);
    for (final weight in files) {
      final bytes = File('assets/fonts/$family-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

void main() {
  late _MockAuthBloc bloc;
  late StreamController<AuthState> states;
  String? clipboard;
  var clipboardReads = 0;

  setUpAll(() async {
    registerFallbackValue(const AuthOtpTimerTicked());
    getIt.registerSingleton<AnalyticsService>(
      makeEnabledAnalytics(MockAnalyticsBackend()),
    );
    await _loadFonts();
  });
  tearDownAll(GetIt.instance.reset);

  setUp(() {
    bloc = _MockAuthBloc();
    states = StreamController<AuthState>.broadcast();
    clipboard = null;
    clipboardReads = 0;
    DonySnackbar.clearDedup();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method != 'Clipboard.getData') return null;
          clipboardReads++;
          return clipboard == null ? null : {'text': clipboard};
        });
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    await states.close();
    await bloc.close();
  });

  Future<void> open(
    WidgetTester tester, {
    AuthState initial = _viaWhatsApp,
    bool fromProfile = false,
    Size size = const Size(360, 800),
    double keyboard = 0,
    Locale locale = const Locale('fr'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    whenListen<AuthState>(bloc, states.stream, initialState: initial);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          initialLocation: '/auth/otp',
          routes: [
            GoRoute(
              path: '/auth/otp',
              builder: (_, _) => BlocProvider<AuthBloc>.value(
                value: bloc,
                child: OtpVerificationScreen(
                  contact: _phone,
                  fromProfile: fromProfile,
                ),
              ),
            ),
            GoRoute(
              path: '/auth/method',
              builder: (_, _) => const Scaffold(body: Text('Method Screen')),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('dit que le code est sur WhatsApp, sans lire les SMS', (
    tester,
  ) async {
    await open(tester);

    expect(find.textContaining('Code WhatsApp'), findsOneWidget);
    expect(find.text('Code envoyé sur WhatsApp au $_phone'), findsOneWidget);
    expect(find.text('Coller le code'), findsOneWidget);
    expect(find.text("Je n'ai pas WhatsApp"), findsOneWidget);
    expect(
      tester.widget<OtpCodeField>(find.byType(OtpCodeField)).readSms,
      isFalse,
    );
    expect(clipboardReads, 0, reason: 'jamais lu sans un geste');
  });

  testWidgets('code par SMS : écran d origine', (tester) async {
    await open(tester, initial: _viaSms);

    expect(find.textContaining('Code SMS'), findsOneWidget);
    expect(find.text('Code envoyé au $_phone'), findsOneWidget);
    expect(find.text('Coller le code'), findsNothing);
    expect(find.text("Je n'ai pas WhatsApp"), findsNothing);
    expect(
      tester.widget<OtpCodeField>(find.byType(OtpCodeField)).readSms,
      isTrue,
    );
  });

  testWidgets('les textes WhatsApp restent pendant l envoi et après un refus', (
    tester,
  ) async {
    await open(tester);
    for (final state in [
      const AuthLoading(),
      const AuthError(ValidationException('x', code: 'phone-otp-invalid')),
    ]) {
      states.add(state);
      await tester.pump();
      await tester.pump();
      expect(find.text('Code envoyé sur WhatsApp au $_phone'), findsOneWidget);
      expect(find.text('Coller le code'), findsOneWidget);
    }
    await tester.pump(const Duration(minutes: 11));
  });

  testWidgets('coller remplit les cases et vérifie une seule fois', (
    tester,
  ) async {
    clipboard = '482913 est votre code de vérification.';
    await open(tester);
    await tester.tap(find.text('Coller le code'));
    await tester.pump();
    await tester.pump();

    expect(
      tester.widget<OtpCodeField>(find.byType(OtpCodeField)).controller.text,
      '482913',
    );
    verify(
      () => bloc.add(
        const AuthPhoneVerified(verificationId: '', smsCode: '482913'),
      ),
    ).called(1);
  });

  testWidgets('rien à coller : on le dit, les cases ne bougent pas', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Coller le code'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Aucun code à coller'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<AuthPhoneVerified>())));
    await tester.pump(const Duration(minutes: 11));
  });

  test('un seul code de six chiffres isolé est retenu', () {
    expect(codeInText('482913'), '482913');
    expect(codeInText(' 482913\n'), '482913');
    expect(codeInText('482913 est votre code. Code : 482913'), '482913');
    for (final text in [
      null,
      '',
      '48291',
      '4829137',
      '+2250700000000',
      '111111 ou 222222',
    ]) {
      expect(codeInText(text), isNull, reason: '$text');
    }
  });

  testWidgets('« Je n ai pas WhatsApp » mène aux autres moyens', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text("Je n'ai pas WhatsApp"));
    await tester.pumpAndSettle();

    expect(find.text('Method Screen'), findsOneWidget);
  });

  testWidgets('déjà connecté (profil) : pas de lien vers la connexion', (
    tester,
  ) async {
    await open(tester, fromProfile: true);

    expect(find.text('Coller le code'), findsOneWidget);
    expect(find.text("Je n'ai pas WhatsApp"), findsNothing);
  });

  for (final (name, locale, paste, none) in [
    ('FR', const Locale('fr'), 'Coller le code', "Je n'ai pas WhatsApp"),
    ('EN', const Locale('en'), 'Paste code', "I don't have WhatsApp"),
  ]) {
    testWidgets('$name, 360 × 640, clavier ouvert : tout tient et se touche', (
      tester,
    ) async {
      if (name == 'EN') enableEnglish();
      await open(
        tester,
        size: const Size(360, 640),
        keyboard: 250,
        locale: locale,
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      for (final label in [paste, none]) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
        expect(
          tester.getSize(
            find
                .ancestor(
                  of: find.text(label),
                  matching: find.byWidgetPredicate((w) => w is TextButton),
                )
                .first,
          ),
          isA<Size>().having(
            (s) => s.height,
            'height',
            greaterThanOrEqualTo(40),
          ),
        );
      }
    });
  }
}
