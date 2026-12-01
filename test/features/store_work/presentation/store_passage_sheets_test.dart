// Écrans des passages au magasin (maquettes 14 à 18, 28, 29) : contenus,
// erreurs et règle « libellé de bouton sur une ligne » à 360 dp, FR et EN.
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/presentation/screens/handover_to_carrier_screen.dart';
import 'package:dony/features/store_work/presentation/screens/parcel_already_received_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_received_screen.dart';
import 'package:dony/features/store_work/presentation/screens/store_scan_screen.dart';
import 'package:dony/features/store_work/presentation/screens/wrong_store_screen.dart';
import 'package:dony/features/store_work/presentation/widgets/number_entry_field.dart';
import 'package:dony/features/store_work/presentation/widgets/stepper_four.dart';
import 'package:dony/features/store_work/presentation/widgets/store_offline_banner.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockConnectivity extends MockCubit<ConnectivityState>
    implements ConnectivityCubit {}

const _accepted = StoreParcelModel(
  bidId: 'bid-1',
  trackingNumber: 'DON-4X7K2',
  content: 'Vêtements',
  weightKg: 12,
  senderShortName: 'Awa D.',
  status: 'ACCEPTED',
  routeLabel: 'Paris → Abidjan',
);

const _handover = StoreParcelModel(
  bidId: 'bid-5',
  trackingNumber: 'DON-55555',
  status: 'HANDED_OVER',
  side: 'DEPARTURE',
  announcementId: 'trip-1',
  tripParcelCount: 5,
);

StoreScanState _ready(StoreParcelModel parcel, StorePassage passage) =>
    StoreScanState(
      status: StoreScanStatus.ready,
      bidId: parcel.bidId,
      parcel: parcel,
      passage: passage,
      method: ScanMethod.qr,
    );

final _already = StoreScanState(
  status: StoreScanStatus.alreadyReceived,
  bidId: 'bid-2',
  number: 'DON-8M2PQ',
  actorName: 'Awa S.',
  receivedAt: DateTime.utc(2026, 11, 30, 14, 20),
  currentStoreName: 'Abidjan, Cocody',
);

const _wrong = StoreScanState(
  status: StoreScanStatus.wrongStore,
  bidId: 'bid-2',
  number: 'DON-8M2PQ',
  expectedStoreName: 'Paris 18e',
  currentStoreName: 'Abidjan, Cocody',
);

/// Polices de l'app : sans elles, Ahem fausse la mesure des libellés.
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

/// Ouvre la feuille de [state] par le même aiguillage que l'onglet Suivi.
Future<void> _open(
  WidgetTester tester,
  StoreScanState state, {
  Locale locale = AppL10n.fr,
}) async {
  // Arbre neuf : la feuille précédente ne reste pas par-dessus.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showStoreScanResult(context, state),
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

/// Libellé d'un DonyButton sur une ligne, jamais rétréci par le FittedBox.
void _expectOneLine(WidgetTester tester, Finder button) {
  // FittedBox(scaleDown) du libellé, pas celui d'une icône.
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

void main() {
  setUpAll(_loadAppFonts);

  testWidgets('« Colis reçu » au départ : frise, carte du colis, bouton vert', (
    tester,
  ) async {
    _phone360(tester);
    await _open(tester, _ready(_accepted, StorePassage.departureReceive));

    expect(find.text('Colis scanné'), findsOneWidget);
    expect(find.byType(StoreStepperFour), findsOneWidget);
    expect(find.text('Au départ'), findsOneWidget);
    expect(find.text('DON-4X7K2'), findsOneWidget);
    expect(find.text('Awa D.'), findsOneWidget);
    expect(
      find.text(
        'L\'expéditeur vous remet ce colis. Vérifiez-le, puis confirmez.',
      ),
      findsOneWidget,
    );
    final confirm = find.byKey(const Key('store-received-confirm'));
    expect(
      tester.widget<DonyButton>(confirm).variant,
      DonyButtonVariant.success,
    );
    expect(find.text('Colis reçu'), findsOneWidget);
  });

  testWidgets('« Colis reçu » à l’arrivée : le voyageur remet le colis', (
    tester,
  ) async {
    _phone360(tester);
    await _open(
      tester,
      _ready(
        const StoreParcelModel(
          bidId: 'bid-2',
          trackingNumber: 'DON-8M2PQ',
          recipientShortName: 'Mariam K.',
          status: 'IN_TRANSIT',
        ),
        StorePassage.arrivalReceive,
      ),
    );

    expect(
      find.text(
        'Le voyageur vous remet ce colis. Vérifiez-le, puis confirmez.',
      ),
      findsOneWidget,
    );
    expect(find.text('Mariam K.'), findsOneWidget);
  });

  testWidgets(
    'batch_handover_shows_count_and_queues_when_offline : « Remettre ce '
    'colis » et « Remettre les 5 colis », empilés',
    (tester) async {
      _phone360(tester);
      await _open(tester, _ready(_handover, StorePassage.handover));

      expect(find.text('Remettre ce colis'), findsOneWidget);
      expect(find.text('Remettre les 5 colis'), findsOneWidget);
      expect(
        find.text('4 autres colis de ce trajet sont au magasin.'),
        findsOneWidget,
      );
      final one = tester.getRect(find.byKey(const Key('store-handover-one')));
      final all = tester.getRect(find.byKey(const Key('store-handover-all')));
      // Empilés, le principal en haut, pleine largeur.
      expect(one.bottom, lessThanOrEqualTo(all.top));
      expect(one.width, all.width);
    },
  );

  testWidgets('remise sans lot connu : un seul bouton', (tester) async {
    _phone360(tester);
    await _open(
      tester,
      _ready(
        const StoreParcelModel(bidId: 'bid-9', status: 'HANDED_OVER'),
        StorePassage.handover,
      ),
    );
    expect(find.byKey(const Key('store-handover-one')), findsOneWidget);
    expect(find.byKey(const Key('store-handover-all')), findsNothing);
  });

  testWidgets('replay_200_shows_already_received_with_actor : qui, quand, '
      'magasin', (tester) async {
    _phone360(tester);
    await _open(tester, _already);

    expect(find.text('Colis déjà reçu'), findsOneWidget);
    expect(
      find.text('Ce colis est déjà au magasin. Rien à faire.'),
      findsOneWidget,
    );
    expect(find.text('DON-8M2PQ'), findsOneWidget);
    expect(find.text('Awa S.'), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(find.byType(ParcelAlreadyReceivedScreen), findsOneWidget);
  });

  testWidgets('wrong_store_shows_expected_store_name : magasin attendu', (
    tester,
  ) async {
    _phone360(tester);
    await _open(tester, _wrong);

    expect(find.text('Mauvais magasin'), findsOneWidget);
    expect(
      find.text('Ce colis n\'est pas pour votre magasin.'),
      findsOneWidget,
    );
    expect(find.text('Paris 18e'), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(find.byType(WrongStoreScreen), findsOneWidget);
  });

  testWidgets('mauvais magasin sans nom (403 sans expectedStoreName) : pas '
      'de ligne « Ce colis va à »', (tester) async {
    _phone360(tester);
    await _open(
      tester,
      const StoreScanState(
        status: StoreScanStatus.wrongStore,
        bidId: 'bid-2',
        number: 'DON-8M2PQ',
        currentStoreName: 'Abidjan, Cocody',
      ),
    );
    expect(find.text('Mauvais magasin'), findsOneWidget);
    expect(
      find.text('Ce colis n\'est pas pour votre magasin.'),
      findsOneWidget,
    );
    expect(find.text('Ce colis va à'), findsNothing);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
  });

  testWidgets('colis introuvable après un QR : texte propre au QR', (
    tester,
  ) async {
    _phone360(tester);
    await _open(
      tester,
      const StoreScanState(
        status: StoreScanStatus.notFound,
        bidId: 'bid-x',
        method: ScanMethod.qr,
      ),
    );
    expect(find.text('Colis introuvable'), findsOneWidget);
    expect(
      find.text('Ce colis n\'est pas dans votre magasin.'),
      findsOneWidget,
    );
    expect(find.textContaining('Vérifiez le numéro'), findsNothing);
  });

  testWidgets('colis introuvable après un numéro : « Vérifiez le numéro »', (
    tester,
  ) async {
    _phone360(tester);
    await _open(
      tester,
      const StoreScanState(
        status: StoreScanStatus.notFound,
        number: 'DON-ZZZZZ',
        method: ScanMethod.manual,
      ),
    );
    expect(
      find.text('Ce colis n\'est pas dans votre magasin. Vérifiez le numéro.'),
      findsOneWidget,
    );
  });

  testWidgets('remise : consigne au singulier pour un colis', (tester) async {
    _phone360(tester);
    await _open(
      tester,
      _ready(
        const StoreParcelModel(bidId: 'bid-9', status: 'HANDED_OVER'),
        StorePassage.handover,
      ),
    );
    expect(
      find.text(
        'Le voyageur vient chercher ce colis. Confirmez que vous le lui '
        'remettez.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('storekeeper-kyc-required : invite à vérifier l’identité', (
    tester,
  ) async {
    _phone360(tester);
    await _open(
      tester,
      const StoreScanState(status: StoreScanStatus.kycRequired, bidId: 'b'),
    );
    expect(find.text('Vérifiez votre identité'), findsOneWidget);
    expect(find.byKey(const Key('store-kyc-verify')), findsOneWidget);
  });

  testWidgets('no_network_banner_lists_what_works', (tester) async {
    final connectivity = _MockConnectivity();
    whenListen(
      connectivity,
      const Stream<ConnectivityState>.empty(),
      initialState: const ConnectivityState(status: ConnectivityStatus.offline),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<ConnectivityCubit>.value(
          value: connectivity,
          child: const Scaffold(body: StoreOfflineBanner()),
        ),
      ),
    );

    expect(find.text('Pas de réseau'), findsOneWidget);
    expect(
      find.textContaining('Vous pouvez recevoir les colis de votre liste'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Pour remettre un colis au voyageur, il faut du '
        'réseau.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('bandeau hors ligne : rien en ligne ni sans cubit', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Scaffold(body: StoreOfflineBanner())));
    expect(find.text('Pas de réseau'), findsNothing);
    final connectivity = _MockConnectivity();
    whenListen(
      connectivity,
      const Stream<ConnectivityState>.empty(),
      initialState: const ConnectivityState(),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<ConnectivityCubit>.value(
          value: connectivity,
          child: const Scaffold(body: StoreOfflineBanner()),
        ),
      ),
    );
    expect(find.text('Pas de réseau'), findsNothing);
  });

  testWidgets('saisie du numéro : « Chercher le colis » rend le texte', (
    tester,
  ) async {
    String? searched;
    var byName = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: StoreNumberEntry(
            onSearch: (n) => searched = n,
            onSearchByName: () => byName++,
          ),
        ),
      ),
    );
    expect(find.text('Le QR ne marche pas ?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'don-4x7k2');
    await tester.tap(find.text('Chercher le colis'));
    expect(searched, 'don-4x7k2');
    await tester.tap(find.text('Chercher par nom'));
    expect(byName, 1);
  });

  for (final locale in const [AppL10n.fr, AppL10n.en]) {
    final tag = locale.languageCode;
    testWidgets('buttons_one_line_fr_en_360dp ($tag)', (tester) async {
      _phone360(tester);
      final cases = <(StoreScanState, List<String>)>[
        (
          _ready(_accepted, StorePassage.departureReceive),
          ['store-received-confirm'],
        ),
        (
          _ready(_handover, StorePassage.handover),
          ['store-handover-one', 'store-handover-all'],
        ),
        (_already, ['store-already-view', 'store-already-close']),
        (_wrong, ['store-wrong-close']),
        (
          const StoreScanState(status: StoreScanStatus.kycRequired),
          ['store-kyc-verify'],
        ),
        (
          const StoreScanState(status: StoreScanStatus.offline),
          ['store-message-close'],
        ),
      ];
      for (final (state, keys) in cases) {
        await _open(tester, state, locale: locale);
        for (final key in keys) {
          _expectOneLine(tester, find.byKey(Key(key)));
        }
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: StoreNumberEntry(onSearch: (_) {}, onSearchByName: () {}),
          ),
          locale: locale,
        ),
      );
      _expectOneLine(tester, find.byKey(const Key('store-number-search')));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('frise à 360 dp en anglais : quatre étapes, rien ne déborde', (
    tester,
  ) async {
    _phone360(tester);
    await tester.pumpWidget(
      _app(
        const Scaffold(body: StoreStepperFour(current: 2)),
        locale: AppL10n.en,
      ),
    );
    expect(find.text('At departure'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les écrans existent comme widgets nommés', (tester) async {
    _phone360(tester);
    await _open(tester, _ready(_accepted, StorePassage.departureReceive));
    expect(find.byType(StoreReceivedScreen), findsOneWidget);
    await _open(tester, _ready(_handover, StorePassage.handover));
    expect(find.byType(HandoverToCarrierScreen), findsOneWidget);
  });
}
