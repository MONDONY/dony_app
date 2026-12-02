// Livraison au magasin (maquettes 19, 26, 27), « Prévenir par WhatsApp »
// (18), problème au guichet (13), « Déjà remis » : contenus, états, et règle
// « libellé de bouton sur une ligne » à 360 dp, FR et EN.
import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/utils/contact_links.dart';
import 'package:dony/features/incident_report/data/datasources/incident_report_remote_datasource.dart';
import 'package:dony/features/store_work/bloc/parcel_issue_cubit.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/presentation/screens/confirm_delivery_sheet.dart';
import 'package:dony/features/store_work/presentation/screens/parcel_issue_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_deliver_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTracking extends Mock implements TrackingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockLauncher extends Mock implements ContactLinkLauncher {}

class _MockPhotos extends Mock implements IncidentReportRemoteDatasource {}

class _MockMedia extends Mock implements DonyMediaService {}

const _args = StoreDeliveryArgs(
  storeId: 's1',
  bidId: 'bid-1',
  number: 'DON-4X7K2',
  recipientShortName: 'Mariam K.',
  canNotifyRecipient: true,
);

Future<void> _loadAppFonts() async {
  const families = {
    'HankenGrotesk': [
      'HankenGrotesk-SemiBold',
      'HankenGrotesk-Bold',
      'HankenGrotesk-ExtraBold',
    ],
    'PlusJakartaSans': [
      'PlusJakartaSans-Regular',
      'PlusJakartaSans-Medium',
      'PlusJakartaSans-SemiBold',
      'PlusJakartaSans-Bold',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

Widget _app(Widget home, {Locale locale = AppL10n.fr}) => MaterialApp(
  theme: AppTheme.light(),
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void _phone360(WidgetTester tester) {
  tester.view.devicePixelRatio = 3.0;
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void _expectOneLine(WidgetTester tester, Finder button) {
  final fitted = find.descendant(
    of: button,
    matching: find.byWidgetPredicate(
      (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
    ),
  );
  expect(fitted, findsOneWidget);
  final rf = tester.renderObject<RenderFittedBox>(fitted);
  final text = find.descendant(
    of: fitted,
    matching: find.byWidgetPredicate(
      (w) => w is Text && (w.data?.isNotEmpty ?? false),
    ),
  );
  final rp = tester.renderObject<RenderParagraph>(text);
  final data = tester.widget<Text>(text).data!;
  final lines = rp
      .getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: data.length),
      )
      .map((b) => b.top)
      .toSet()
      .length;
  expect(lines, 1, reason: '"$data" sur $lines lignes');
  expect(
    rf.child!.size.width,
    lessThanOrEqualTo(rf.size.width + 0.01),
    reason: '"$data" rétréci',
  );
}

/// Bouton « ouvrir » qui lance [open] : les feuilles ont besoin d'un écran.
Future<void> _host(
  WidgetTester tester,
  void Function(BuildContext context) open, {
  Locale locale = AppL10n.fr,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => open(context),
            child: const Text('ouvrir'),
          ),
        ),
      ),
      locale: locale,
    ),
  );
  await tester.tap(find.text('ouvrir'));
  await _settle(tester);
}

void main() {
  late _MockTracking tracking;
  late _MockAnalytics analytics;
  late _MockLauncher launcher;

  setUpAll(() async {
    await _loadAppFonts();
    registerFallbackValue(Uri());
  });

  setUp(() {
    tracking = _MockTracking();
    analytics = _MockAnalytics();
    launcher = _MockLauncher();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  Future<StoreDeliveryCubit> pumpDeliver(
    WidgetTester tester, {
    StoreDeliveryArgs args = _args,
    Locale locale = AppL10n.fr,
  }) async {
    final cubit = StoreDeliveryCubit(
      tracking,
      analytics,
      args,
      launcher: launcher,
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(
        BlocProvider.value(value: cubit, child: const StoreDeliverScreen()),
        locale: locale,
      ),
    );
    await tester.pump();
    return cubit;
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    for (final d in code.split('')) {
      await tester.tap(find.byKey(Key('store-keypad-$d')));
      await tester.pump();
    }
  }

  group('confirmation avant « Colis livré » (maquette 26)', () {
    testWidgets('confirm_sheet_shows_short_name_and_irreversible_warning', (
      tester,
    ) async {
      _phone360(tester);
      bool? answer;
      await _host(
        tester,
        (context) async => answer = await showConfirmDeliverySheet(
          context,
          number: 'DON-4X7K2',
          recipientShortName: 'Mariam K.',
        ),
      );

      expect(find.text('Confirmer la livraison'), findsOneWidget);
      expect(find.text('Vous livrez DON-4X7K2 à Mariam K. ?'), findsOneWidget);
      expect(find.text('Vous ne pourrez plus annuler.'), findsOneWidget);
      final yes = find.byKey(const Key('store-confirm-delivery-yes'));
      final no = find.byKey(const Key('store-confirm-delivery-no'));
      expect(tester.widget<DonyButton>(yes).variant, DonyButtonVariant.success);
      // Empilés, le principal en haut.
      expect(
        tester.getRect(yes).bottom,
        lessThanOrEqualTo(tester.getRect(no).top),
      );
      _expectOneLine(tester, yes);
      _expectOneLine(tester, no);

      await tester.tap(no);
      await _settle(tester);
      expect(answer, isFalse);
    });

    testWidgets('sans prénom : « Vous livrez DON-… ? », oui → true', (
      tester,
    ) async {
      bool? answer;
      await _host(
        tester,
        (context) async => answer = await showConfirmDeliverySheet(
          context,
          number: 'DON-4X7K2',
        ),
      );
      expect(find.text('Vous livrez DON-4X7K2 ?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('store-confirm-delivery-yes')));
      await _settle(tester);
      expect(answer, isTrue);
    });

    testWidgets('EN 360 dp : libellés sur une ligne', (tester) async {
      _phone360(tester);
      await _host(
        tester,
        (context) => showConfirmDeliverySheet(
          context,
          number: 'DON-4X7K2',
          recipientShortName: 'Mariam K.',
        ),
        locale: AppL10n.en,
      );
      expect(tester.takeException(), isNull);
      _expectOneLine(
        tester,
        find.byKey(const Key('store-confirm-delivery-yes')),
      );
      _expectOneLine(
        tester,
        find.byKey(const Key('store-confirm-delivery-no')),
      );
    });
  });

  group('« Livrer le colis » (maquettes 19, 27)', () {
    testWidgets('consigne, prénom, bouton éteint avant 6 chiffres', (
      tester,
    ) async {
      _phone360(tester);
      await pumpDeliver(tester);

      expect(find.text('Livrer le colis'), findsOneWidget);
      expect(find.text('DON-4X7K2'), findsOneWidget);
      expect(find.text('Pour Mariam K.'), findsOneWidget);
      expect(
        find.text('Demandez à Mariam K. son code à 6 chiffres.'),
        findsOneWidget,
      );
      final submit = find.byKey(const Key('store-deliver-submit'));
      expect(tester.widget<DonyButton>(submit).onPressed, isNull);
      expect(
        find.text(
          'Le bouton s\'activera dès que les 6 chiffres seront entrés.',
        ),
        findsOneWidget,
      );
      _expectOneLine(tester, submit);

      await typeCode(tester, '482193');
      expect(tester.widget<DonyButton>(submit).onPressed, isNotNull);
    });

    testWidgets('« Colis livré » → confirmation → oui → livré', (tester) async {
      _phone360(tester);
      when(
        () => tracking.confirmDelivery(bidId: 'bid-1', code: '482193'),
      ).thenAnswer(
        (_) async => TrackingEventModel(
          id: 'e1',
          bidId: 'bid-1',
          eventType: 'ARRIVEE',
          scannedAt: DateTime.utc(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 2),
        ),
      );
      await pumpDeliver(tester);
      await typeCode(tester, '482193');

      await tester.tap(find.byKey(const Key('store-deliver-submit')));
      await _settle(tester);
      // Rien n'est parti avant la confirmation.
      verifyNever(
        () => tracking.confirmDelivery(
          bidId: any(named: 'bidId'),
          code: any(named: 'code'),
        ),
      );
      expect(find.text('Vous livrez DON-4X7K2 à Mariam K. ?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('store-confirm-delivery-yes')));
      await _settle(tester);
      verify(
        () => tracking.confirmDelivery(bidId: 'bid-1', code: '482193'),
      ).called(1);
      expect(find.byKey(const Key('store-delivered')), findsOneWidget);
    });

    testWidgets('« Non, revenir » : rien ne part', (tester) async {
      await pumpDeliver(tester);
      await typeCode(tester, '482193');
      await tester.tap(find.byKey(const Key('store-deliver-submit')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('store-confirm-delivery-no')));
      await _settle(tester);
      verifyNever(
        () => tracking.confirmDelivery(
          bidId: any(named: 'bidId'),
          code: any(named: 'code'),
        ),
      );
    });

    testWidgets('code faux : « Il vous reste 2 essais. », règle des 3 essais', (
      tester,
    ) async {
      _phone360(tester);
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(
        const ValidationException(
          'Code incorrect — 2 tentative(s) restante(s)',
          code: 'code-incorrect',
        ),
      );
      final cubit = await pumpDeliver(tester);
      await typeCode(tester, '111111');
      await cubit.submit();
      await tester.pump();

      expect(find.text('Code incorrect'), findsOneWidget);
      expect(find.textContaining('Il vous reste 2 essais.'), findsOneWidget);
      expect(
        find.text(
          'Après 3 essais, le code est bloqué. L\'expéditeur doit en créer un '
          'nouveau.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('code bloqué : message, saisie et bouton éteints', (
      tester,
    ) async {
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(const ValidationException('x', code: 'code-blocked'));
      final cubit = await pumpDeliver(tester);
      await typeCode(tester, '111111');
      await cubit.submit();
      await tester.pump();

      expect(find.text('Code bloqué'), findsOneWidget);
      expect(
        tester
            .widget<DonyButton>(find.byKey(const Key('store-deliver-submit')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('sans réseau : la livraison demande le réseau', (tester) async {
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(const OfflineException());
      final cubit = await pumpDeliver(tester);
      await typeCode(tester, '111111');
      await cubit.submit();
      await tester.pump();
      expect(
        find.text(
          'La livraison demande le réseau. Réessayez une fois connecté.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('notify_hidden_when_cannot_notify', (tester) async {
      await pumpDeliver(
        tester,
        args: const StoreDeliveryArgs(
          storeId: 's1',
          bidId: 'bid-1',
          number: 'DON-4X7K2',
          recipientShortName: 'Mariam K.',
        ),
      );
      expect(find.byKey(const Key('store-notify-recipient')), findsNothing);
      expect(find.text('Prévenir par WhatsApp'), findsNothing);
    });

    testWidgets('« Prévenir par WhatsApp » visible si joignable, URL au '
        'toucher', (tester) async {
      when(
        () => tracking.notifyLink(storeId: 's1', bidId: 'bid-1'),
      ).thenAnswer((_) async => 'https://wa.me/2250700000000?text=x');
      when(() => launcher.open(any())).thenAnswer((_) async => true);
      await pumpDeliver(tester);

      expect(find.text('Prévenir par WhatsApp'), findsOneWidget);
      verifyNever(
        () => tracking.notifyLink(
          storeId: any(named: 'storeId'),
          bidId: any(named: 'bidId'),
        ),
      );
      await tester.ensureVisible(
        find.byKey(const Key('store-notify-recipient')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('store-notify-recipient')));
      await _settle(tester);
      verify(
        () => tracking.notifyLink(storeId: 's1', bidId: 'bid-1'),
      ).called(1);
      verify(() => launcher.open(any())).called(1);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : rien ne déborde', (
        tester,
      ) async {
        _phone360(tester);
        await pumpDeliver(tester, locale: locale);
        expect(tester.takeException(), isNull);
        _expectOneLine(tester, find.byKey(const Key('store-deliver-submit')));
      });
    }
  });

  group('écrans de l’onglet magasin', () {
    testWidgets('rejeu 200 d’une remise : « Déjà remis », qui et quand', (
      tester,
    ) async {
      _phone360(tester);
      await _host(
        tester,
        (context) => showStoreScanResult(
          context,
          StoreScanState(
            status: StoreScanStatus.alreadyHandedOver,
            bidId: 'bid-5',
            number: 'DON-55555',
            actorName: 'Ali B.',
            receivedAt: DateTime.utc(2026, 11, 30, 14, 20),
          ),
        ),
      );
      expect(find.text('Déjà remis'), findsOneWidget);
      expect(
        find.text('Ce colis est déjà remis au voyageur. Rien à faire.'),
        findsOneWidget,
      );
      expect(find.text('Remis le'), findsOneWidget);
      expect(find.text('Ali B.'), findsOneWidget);
      expect(find.text('Colis déjà reçu'), findsNothing);
    });

    testWidgets('colis déjà livré : « Colis déjà livré »', (tester) async {
      await _host(
        tester,
        (context) => showStoreScanResult(
          context,
          const StoreScanState(
            status: StoreScanStatus.alreadyDelivered,
            bidId: 'bid-9',
            number: 'DON-99999',
          ),
        ),
      );
      expect(find.text('Colis déjà livré'), findsOneWidget);
    });

    testWidgets('passage 4 : l’aiguillage rend « livrer » sans feuille', (
      tester,
    ) async {
      StoreSheetAction? action;
      await _host(
        tester,
        (context) async => action = await showStoreScanResult(
          context,
          const StoreScanState(
            status: StoreScanStatus.ready,
            bidId: 'bid-3',
            passage: StorePassage.deliver,
            method: ScanMethod.qr,
          ),
        ),
      );
      expect(action, StoreSheetAction.deliver);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('écran 18 : « Prévenir par WhatsApp » et « Plus tard » '
        'empilés', (tester) async {
      _phone360(tester);
      StoreSheetAction? action;
      await _host(
        tester,
        (context) async => action = await showStoreScanResult(
          context,
          const StoreScanState(
            status: StoreScanStatus.notifyRecipient,
            bidId: 'bid-3',
            number: 'DON-33333',
            parcel: StoreParcelModel(
              bidId: 'bid-3',
              trackingNumber: 'DON-33333',
              recipientShortName: 'Mariam K.',
              status: 'ARRIVED',
              side: 'ARRIVAL',
              canNotifyRecipient: true,
            ),
          ),
        ),
      );
      expect(find.text('Prévenir Mariam K.'), findsOneWidget);
      final notify = find.byKey(const Key('store-notify-now'));
      final later = find.byKey(const Key('store-notify-later'));
      expect(
        tester.getRect(notify).bottom,
        lessThanOrEqualTo(tester.getRect(later).top),
      );
      _expectOneLine(tester, notify);
      _expectOneLine(tester, later);
      await tester.tap(notify);
      await _settle(tester);
      expect(action, StoreSheetAction.notifyRecipient);
    });

    testWidgets('« Colis reçu » : lien « Signaler un problème »', (
      tester,
    ) async {
      StoreSheetAction? action;
      await _host(
        tester,
        (context) async => action = await showStoreScanResult(
          context,
          const StoreScanState(
            status: StoreScanStatus.ready,
            bidId: 'bid-1',
            passage: StorePassage.departureReceive,
            method: ScanMethod.qr,
            parcel: StoreParcelModel(
              bidId: 'bid-1',
              trackingNumber: 'DON-4X7K2',
              status: 'ACCEPTED',
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('store-report-issue')));
      await _settle(tester);
      expect(action, StoreSheetAction.reportIssue);
    });
  });

  group('problème au guichet (maquette 13)', () {
    late _MockPhotos photos;
    late _MockMedia media;

    setUp(() {
      photos = _MockPhotos();
      media = _MockMedia();
    });

    ParcelIssueCubit create() => ParcelIssueCubit(
      tracking,
      photos,
      media,
      analytics,
      const ParcelIssueArgs(bidId: 'bid-1', side: ParcelIssueSide.arrival),
    );

    void stubIssue(bool created) => when(
      () => tracking.parcelIssue(
        bidId: any(named: 'bidId'),
        reason: any(named: 'reason'),
        photoKey: any(named: 'photoKey'),
        side: any(named: 'side'),
      ),
    ).thenAnswer((_) async => created);

    testWidgets('quatre gros choix à icônes, photo facultative, Envoyer '
        'éteint sans motif', (tester) async {
      _phone360(tester);
      await _host(
        tester,
        (context) =>
            openParcelIssue(context, number: 'DON-4X7K2', create: create),
      );
      expect(find.text('Signaler un problème'), findsOneWidget);
      expect(find.text('Que se passe-t-il avec DON-4X7K2 ?'), findsOneWidget);
      for (final label in [
        'Colis abîmé',
        'Colis ouvert',
        'Mauvais colis',
        'Colis manquant',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Prendre une photo'), findsOneWidget);
      final send = find.byKey(const Key('store-issue-send'));
      expect(tester.widget<DonyButton>(send).onPressed, isNull);
      _expectOneLine(tester, send);
      await tester.tap(find.text('Colis ouvert'));
      await tester.pump();
      expect(tester.widget<DonyButton>(send).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'parcel_issue_same_report_twice_shows_200_without_second_toast',
      (tester) async {
        _phone360(tester);
        // Premier signalement : créé (201), un seul message.
        stubIssue(true);
        await _host(
          tester,
          (context) =>
              openParcelIssue(context, number: 'DON-4X7K2', create: create),
        );
        await tester.tap(find.text('Colis abîmé'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('store-issue-send')));
        await _settle(tester);
        expect(
          find.text(
            'Problème signalé. La société et l\'expéditeur sont prévenus.',
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 6));
        await _settle(tester);

        // Le même, à nouveau : le back répond 200, rien de créé. La feuille le
        // dit, sans second message de succès.
        stubIssue(false);
        await tester.tap(find.text('ouvrir'));
        await _settle(tester);
        await tester.tap(find.text('Colis abîmé'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('store-issue-send')));
        await _settle(tester);
        expect(
          find.text('Ce problème est déjà signalé. Rien à refaire.'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Problème signalé. La société et l\'expéditeur sont prévenus.',
          ),
          findsNothing,
        );
        expect(find.byKey(const Key('store-issue-close')), findsOneWidget);
      },
    );

    testWidgets('EN 360 dp : choix et bouton sans débordement', (tester) async {
      _phone360(tester);
      await _host(
        tester,
        (context) =>
            openParcelIssue(context, number: 'DON-4X7K2', create: create),
        locale: AppL10n.en,
      );
      expect(tester.takeException(), isNull);
      _expectOneLine(tester, find.byKey(const Key('store-issue-send')));
    });
  });

  group('reprises de la relecture T9 (écrans)', () {
    testWidgets('(d) code faux : « Redemandez le code à {prénom} »', (
      tester,
    ) async {
      _phone360(tester);
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(
        const ValidationException(
          'Code incorrect',
          code: 'code-incorrect',
          extensions: {'remainingAttempts': 2},
        ),
      );
      final cubit = await pumpDeliver(tester);
      await typeCode(tester, '111111');
      await cubit.submit();
      await tester.pump();
      expect(
        find.text('Il vous reste 2 essais. Redemandez le code à Mariam K.'),
        findsOneWidget,
      );
    });

    testWidgets('(d) code faux sans prénom : texte d’avant', (tester) async {
      _phone360(tester);
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenThrow(
        const ValidationException(
          'Code incorrect',
          code: 'code-incorrect',
          extensions: {'remainingAttempts': 1},
        ),
      );
      final cubit = await pumpDeliver(
        tester,
        args: const StoreDeliveryArgs(
          storeId: 's1',
          bidId: 'bid-1',
          number: 'DON-4X7K2',
        ),
      );
      await typeCode(tester, '111111');
      await cubit.submit();
      await tester.pump();
      expect(
        find.text(
          'Il vous reste 1 essai. Redemandez le code au destinataire ou à '
          "l'expéditeur.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('(e) livré sans numéro : « Le colis est livré. »', (
      tester,
    ) async {
      _phone360(tester);
      when(
        () => tracking.confirmDelivery(
          bidId: 'bid-1',
          code: any(named: 'code'),
        ),
      ).thenAnswer(
        (_) async => TrackingEventModel(
          id: 'e1',
          bidId: 'bid-1',
          eventType: 'ARRIVEE',
          scannedAt: DateTime.utc(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 2),
        ),
      );
      final cubit = await pumpDeliver(
        tester,
        args: const StoreDeliveryArgs(
          storeId: 's1',
          bidId: 'bid-1',
          number: '',
        ),
      );
      await typeCode(tester, '482193');
      await cubit.submit();
      await tester.pump();
      expect(find.text('Le colis est livré. C\'est terminé.'), findsOneWidget);
      expect(find.text(" est livré. C'est terminé."), findsNothing);
    });

    testWidgets('(e) problème au guichet sans numéro : question générique', (
      tester,
    ) async {
      _phone360(tester);
      await _host(
        tester,
        (context) => openParcelIssue(
          context,
          number: '  ',
          create: () => ParcelIssueCubit(
            tracking,
            _MockPhotos(),
            _MockMedia(),
            analytics,
            const ParcelIssueArgs(
              bidId: 'bid-1',
              side: ParcelIssueSide.arrival,
            ),
          ),
        ),
      );
      expect(find.text('Que se passe-t-il avec ce colis ?'), findsOneWidget);
    });
  });
}
