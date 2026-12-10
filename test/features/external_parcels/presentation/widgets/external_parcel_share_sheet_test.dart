import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_share_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_share_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../../helpers/mock_analytics_backend.dart';
import '../../../../helpers/recording_url_launcher.dart';

class _MockRepository extends Mock implements ExternalParcelRepository {}

const _share = ExternalParcelShare(
  trackingUrl: 'https://yadony.com/t/abc123',
  appUrl: 'https://yadony.com/app',
  senderMessage: 'Bonjour Awa, le colis de Moussa est enregistré.',
  recipientArrivalMessage: 'Bonjour Moussa, votre colis est arrivé.',
  senderPhone: '+33612345678',
  recipientPhone: '+221771234567',
);

ExternalParcel _parcel() => ExternalParcel(
  id: 'p-1',
  announcementId: 'trip-1',
  trackingNumber: 'DON-HY-483920',
  status: ExternalParcelStatus.arrived,
  weightKg: 12,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: 'Awa Diop',
  senderPhone: '+33612345678',
  recipientName: 'Moussa Ba',
  recipientPhone: '+221771234567',
  createdAt: DateTime.utc(2026, 12, 6),
);

void main() {
  late _MockRepository repository;
  late MockAnalyticsBackend backend;
  late RecordingUrlLauncher launcher;
  String? clipboard;

  setUp(() {
    repository = _MockRepository();
    backend = MockAnalyticsBackend();
    launcher = RecordingUrlLauncher();
    clipboard = null;
    DonySnackbar.clearDedup();
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    when(() => repository.share('p-1')).thenAnswer((_) async => _share);
    getIt.registerFactoryParam<
      ExternalParcelShareCubit,
      ExternalParcelShareArgs,
      void
    >(
      (args, _) => ExternalParcelShareCubit(
        repository,
        analytics,
        parcelId: args.parcelId,
        arrival: args.arrival,
      ),
    );
  });

  tearDown(() => getIt.reset());

  Future<void> open(
    WidgetTester tester, {
    required bool arrival,
    Locale locale = const Locale('fr'),
    double width = 360,
    bool settle = true,
  }) async {
    installUrlLauncher(launcher, addTearDown);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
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
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const Key('open'),
              onPressed: () => openExternalParcelShare(
                context,
                _parcel(),
                arrival: arrival,
                launcher: ContactLinkLauncher(),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Finder inFooter(String key) => find.descendant(
    of: find.byKey(const Key('donyBottomSheetFooter')),
    matching: find.byKey(Key(key)),
  );

  testWidgets('expéditeur à la création : titre, message prêt, trois boutons '
      'empilés dans le pied', (tester) async {
    await open(tester, arrival: false);

    expect(find.text("Prévenir l'expéditeur"), findsOneWidget);
    expect(find.text(_share.senderMessage), findsOneWidget);
    expect(find.text(_share.recipientArrivalMessage), findsNothing);
    for (final k in [
      'external-parcel-share-whatsapp',
      'external-parcel-share-sms',
      'external-parcel-share-copy',
    ]) {
      expect(inFooter(k), findsOneWidget);
    }
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('SMS'), findsOneWidget);
    expect(find.text('Copier le lien'), findsOneWidget);
    // Empilés : même largeur (pleine), l'un sous l'autre.
    final w = tester.getRect(
      find.byKey(const Key('external-parcel-share-whatsapp')),
    );
    final s = tester.getRect(
      find.byKey(const Key('external-parcel-share-sms')),
    );
    final c = tester.getRect(
      find.byKey(const Key('external-parcel-share-copy')),
    );
    expect(s.width, w.width);
    expect(c.width, w.width);
    expect(s.top, greaterThan(w.bottom - 1));
    expect(c.top, greaterThan(s.bottom - 1));
  });

  testWidgets('WhatsApp : conversation avec le numéro de l\'expéditeur', (
    tester,
  ) async {
    await open(tester, arrival: false);

    await tester.tap(find.byKey(const Key('external-parcel-share-whatsapp')));
    await tester.pumpAndSettle();

    final expected = whatsAppChatUri(
      _share.senderPhone,
      _share.senderMessage,
    )!.toString();
    expect(launcher.urls, [expected]);
    expect(expected, startsWith('https://wa.me/33612345678?text='));
    expect(launcher.modes.single, PreferredLaunchMode.externalApplication);
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelShared, {
        'channel': 'whatsapp',
        'moment': 'creation',
      }),
    ).called(1);
  });

  testWidgets('colis arrivé : titre, numéro et message du destinataire', (
    tester,
  ) async {
    await open(tester, arrival: true);

    expect(find.text('Prévenir le destinataire'), findsOneWidget);
    expect(find.text(_share.recipientArrivalMessage), findsOneWidget);
    expect(find.text(_share.senderMessage), findsNothing);

    await tester.tap(find.byKey(const Key('external-parcel-share-whatsapp')));
    await tester.pumpAndSettle();

    expect(
      launcher.urls.single,
      whatsAppChatUri(
        _share.recipientPhone,
        _share.recipientArrivalMessage,
      ).toString(),
    );
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelShared, {
        'channel': 'whatsapp',
        'moment': 'arrival',
      }),
    ).called(1);
  });

  testWidgets('numéro non international : WhatsApp sans conversation', (
    tester,
  ) async {
    when(() => repository.share('p-1')).thenAnswer(
      (_) async => const ExternalParcelShare(
        trackingUrl: 'https://yadony.com/t/abc123',
        appUrl: 'https://yadony.com/app',
        senderMessage: 'Bonjour Awa',
        recipientArrivalMessage: 'Bonjour Moussa',
        senderPhone: '0612345678',
        recipientPhone: '771234567',
      ),
    );
    await open(tester, arrival: false);

    await tester.tap(find.byKey(const Key('external-parcel-share-whatsapp')));
    await tester.pumpAndSettle();

    expect(launcher.urls, [whatsAppShareUri('Bonjour Awa').toString()]);
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelShared, {
        'channel': 'whatsapp_share',
        'moment': 'creation',
      }),
    ).called(1);
  });

  testWidgets('SMS : ouvre sms: sur le numéro, corps selon la plateforme', (
    tester,
  ) async {
    await open(tester, arrival: false);

    await tester.tap(find.byKey(const Key('external-parcel-share-sms')));
    await tester.pumpAndSettle();

    expect(launcher.urls, [
      smsUri(_share.senderPhone, _share.senderMessage).toString(),
    ]);
    expect(launcher.urls.single, startsWith('sms:+33612345678'));
    verify(
      () => backend.capture(AnalyticsEvents.externalParcelShared, {
        'channel': 'sms',
        'moment': 'creation',
      }),
    ).called(1);
  });

  testWidgets('SMS sans numéro exploitable : « Impossible d\'ouvrir l\'app »', (
    tester,
  ) async {
    when(() => repository.share('p-1')).thenAnswer(
      (_) async => const ExternalParcelShare(
        trackingUrl: 'https://yadony.com/t/abc123',
        appUrl: '',
        senderMessage: 'Bonjour',
        recipientArrivalMessage: 'Bonjour',
        senderPhone: '',
        recipientPhone: '',
      ),
    );
    await open(tester, arrival: false);

    await tester.tap(find.byKey(const Key('external-parcel-share-sms')));
    await tester.pump();

    expect(launcher.urls, isEmpty);
    expect(find.text("Impossible d'ouvrir l'app"), findsOneWidget);
    verifyNever(
      () => backend.capture(AnalyticsEvents.externalParcelShared, any()),
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets(
    'Copier le lien : trackingUrl au presse-papiers et « Lien copié »',
    (tester) async {
      await open(tester, arrival: false);

      await tester.tap(find.byKey(const Key('external-parcel-share-copy')));
      await tester.pump();

      expect(clipboard, _share.trackingUrl);
      expect(find.text('Lien copié'), findsOneWidget);
      verify(
        () => backend.capture(AnalyticsEvents.externalParcelShared, {
          'channel': 'copy',
          'moment': 'creation',
        }),
      ).called(1);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    },
  );

  testWidgets('une app qui ne s\'ouvre pas : snack, aucune mesure', (
    tester,
  ) async {
    await open(tester, arrival: false);
    launcher.result = false;

    await tester.tap(find.byKey(const Key('external-parcel-share-whatsapp')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text("Impossible d'ouvrir l'app"), findsOneWidget);
    verifyNever(
      () => backend.capture(AnalyticsEvents.externalParcelShared, any()),
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('aucun numéro ni texte dans la mesure', (tester) async {
    await open(tester, arrival: false);
    await tester.tap(find.byKey(const Key('external-parcel-share-whatsapp')));
    await tester.pumpAndSettle();

    final captured =
        verify(
              () => backend.capture(
                AnalyticsEvents.externalParcelShared,
                captureAny(),
              ),
            ).captured.single
            as Map<String, Object?>;
    expect(captured.keys, unorderedEquals(['channel', 'moment']));
    expect(captured.values.join(' '), isNot(contains('33612345678')));
    expect(captured.values.join(' '), isNot(contains('Bonjour')));
  });

  testWidgets('chargement : squelette, aucun bouton, puis les trois gestes', (
    tester,
  ) async {
    final gate = Completer<ExternalParcelShare>();
    when(() => repository.share('p-1')).thenAnswer((_) => gate.future);
    await open(tester, arrival: false, settle: false);

    expect(
      find.byKey(const Key('external-parcel-share-loading')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('external-parcel-share-whatsapp')),
      findsNothing,
    );
    expect(find.text("Prévenir l'expéditeur"), findsOneWidget);

    gate.complete(_share);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('external-parcel-share-loading')),
      findsNothing,
    );
    expect(inFooter('external-parcel-share-whatsapp'), findsOneWidget);
  });

  testWidgets('410 : contacts effacés, aucun bouton', (tester) async {
    when(() => repository.share('p-1')).thenThrow(
      const NetworkException(
        'Gone',
        code: ExternalParcelShareCubit.anonymizedCode,
      ),
    );
    await open(tester, arrival: false);

    expect(find.byKey(const Key('external-parcel-share-gone')), findsOneWidget);
    expect(find.text('Contacts effacés'), findsOneWidget);
    expect(
      find.byKey(const Key('external-parcel-share-whatsapp')),
      findsNothing,
    );
    expect(find.byKey(const Key('external-parcel-share-sms')), findsNothing);
    expect(find.byKey(const Key('external-parcel-share-copy')), findsNothing);
  });

  testWidgets('erreur réseau : message et « Réessayer » qui relit', (
    tester,
  ) async {
    var calls = 0;
    when(() => repository.share('p-1')).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return _share;
    });
    await open(tester, arrival: false);

    expect(
      find.byKey(const Key('external-parcel-share-failure')),
      findsOneWidget,
    );
    expect(inFooter('external-parcel-share-retry'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(
      find.byKey(const Key('external-parcel-share-whatsapp')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('external-parcel-share-retry')));
    await tester.pumpAndSettle();

    expect(find.text(_share.senderMessage), findsOneWidget);
    expect(
      find.byKey(const Key('external-parcel-share-whatsapp')),
      findsOneWidget,
    );
    verify(() => repository.share('p-1')).called(2);
  });

  for (final locale in [const Locale('fr'), const Locale('en')]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await open(tester, arrival: true, locale: locale);

      expect(tester.takeException(), isNull);
      final heights = <double>{};
      for (final k in [
        'external-parcel-share-whatsapp',
        'external-parcel-share-sms',
        'external-parcel-share-copy',
      ]) {
        heights.add(tester.getSize(find.byKey(Key(k))).height);
        final label = find.descendant(
          of: find.byKey(Key(k)),
          matching: find.byType(Text),
        );
        // Une seule ligne, à la taille du thème : le texte garde sa taille
        // naturelle dans le FittedBox du bouton, il n'est pas rétréci.
        expect(tester.getSize(label).height, lessThan(24));
        final box = find.descendant(
          of: find.byKey(Key(k)),
          matching: find.byType(FittedBox),
        );
        expect(
          tester.getSize(label).width,
          lessThanOrEqualTo(tester.getSize(box.last).width),
        );
      }
      expect(heights, hasLength(1));
    });
  }
}
