// Carte d'un magasin vue par un client (fiche colis, profil public) : nom,
// adresse, horaires, pastille Ouvert / Fermé, « Itinéraire » toujours,
// « Appeler » seulement si le serveur a donné le téléphone.
import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_place_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockLauncher extends Mock implements ExternalUrlLauncher {}

class _FakeUri extends Fake implements Uri {}

StoreModel _store({
  bool openNow = true,
  String? nextChangeLabel = "jusqu'à 19h",
  String? phone,
  String name = 'Épicerie Awa',
}) => StoreModel(
  id: 's1',
  name: name,
  addressLabel: '12 rue de la Paix, 75002 Paris',
  city: 'Paris',
  country: 'FR',
  lat: 48.8686,
  lng: 2.3312,
  openNow: openNow,
  nextChangeLabel: nextChangeLabel,
  phoneE164: phone,
  openingHours: const StoreHoursModel({
    'monday': [StoreHoursRange(open: '09:00', close: '19:00')],
    'tuesday': [StoreHoursRange(open: '09:00', close: '19:00')],
    'wednesday': [StoreHoursRange(open: '09:00', close: '19:00')],
  }),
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

Widget _host(
  StoreModel store, {
  Locale locale = const Locale('fr'),
  String? title,
  double textScale = 1,
}) => MaterialApp(
  theme: AppTheme.light(),
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      child: StorePlaceCard(store: store, title: title),
    ),
  ),
);

void main() {
  late _MockLauncher launcher;
  final dialed = <String>[];

  setUpAll(() async {
    registerFallbackValue(_FakeUri());
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await _loadAppFonts();
  });

  setUp(() {
    launcher = _MockLauncher();
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    if (getIt.isRegistered<ExternalUrlLauncher>()) {
      getIt.unregister<ExternalUrlLauncher>();
    }
    getIt.registerSingleton<ExternalUrlLauncher>(launcher);

    dialed.clear();
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'canLaunch') return true;
          if (call.method == 'launch') {
            dialed.add((call.arguments as Map)['url'] as String);
            return true;
          }
          return null;
        });
  });

  tearDown(() {
    if (getIt.isRegistered<ExternalUrlLauncher>()) {
      getIt.unregister<ExternalUrlLauncher>();
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          null,
        );
  });

  testWidgets('montre nom, adresse, horaires et pastille Ouvert', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_store(), title: 'Remise du colis'));

    expect(find.text('Remise du colis'), findsOneWidget);
    expect(find.text('Épicerie Awa'), findsOneWidget);
    expect(find.text('12 rue de la Paix, 75002 Paris'), findsOneWidget);
    expect(find.text('Lundi au mercredi, 9h à 19h'), findsOneWidget);
    expect(find.text("Ouvert · jusqu'à 19h"), findsOneWidget);
  });

  testWidgets('magasin fermé : pastille Fermé avec le libellé du serveur', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(_store(openNow: false, nextChangeLabel: 'ouvre lundi, 9h')),
    );

    expect(find.text('Fermé · ouvre lundi, 9h'), findsOneWidget);
    expect(find.textContaining('Ouvert'), findsNothing);
  });

  testWidgets('sans téléphone : Itinéraire seul, aucun bouton Appeler', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_store()));

    expect(find.byKey(const Key('store-place-route')), findsOneWidget);
    expect(find.byKey(const Key('store-place-call')), findsNothing);
    expect(find.text('Appeler'), findsNothing);
    expect(find.textContaining('+33'), findsNothing);
  });

  testWidgets('avec téléphone : Itinéraire et Appeler côte à côte', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_store(phone: '+33142000000')));

    expect(find.byKey(const Key('store-place-route')), findsOneWidget);
    expect(find.byKey(const Key('store-place-call')), findsOneWidget);
    expect(find.text('Itinéraire'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    // Côté expéditeur, le numéro du magasin est écrit (maquette 8), groupé.
    expect(
      find.descendant(
        of: find.byKey(const Key('store-place-phone')),
        matching: find.text('+33 1 42 00 00 00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Appeler vient avant Itinéraire, comme la maquette 8', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_store(phone: '+33142000000')));

    expect(
      tester.getTopLeft(find.byKey(const Key('store-place-call'))).dx,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('store-place-route'))).dx,
      ),
    );
    // Le numéro est écrit au-dessus des boutons.
    expect(
      tester.getTopLeft(find.byKey(const Key('store-place-phone'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('store-place-call'))).dy),
    );
  });

  testWidgets('showCall faux (profil public) : ni numéro ni bouton', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StorePlaceCard(
            store: _store(phone: '+33142000000'),
            showCall: false,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('store-place-phone')), findsNothing);
    expect(find.byKey(const Key('store-place-call')), findsNothing);
    expect(find.textContaining('+33'), findsNothing);
  });

  testWidgets('sans coordonnées lisibles (0, 0) : Itinéraire inerte', (
    tester,
  ) async {
    const unlocated = StoreModel(id: 's0', name: 'Sans position');
    await tester.pumpWidget(_host(unlocated));

    final route = tester.widget<OutlinedButton>(
      find.byKey(const Key('store-place-route')),
    );
    expect(route.onPressed, isNull);
    // Libellé et icône grisés aussi, pas seulement le contour.
    final disabled = route.style!.foregroundColor!.resolve({
      WidgetState.disabled,
    });
    final scheme = Theme.of(
      tester.element(find.byKey(const Key('store-place-route'))),
    ).colorScheme;
    expect(disabled, scheme.onSurface.withValues(alpha: 0.38));
    expect(disabled, isNot(scheme.primary));
    await tester.tap(find.byKey(const Key('store-place-route')));
    await tester.pump();
    verifyNever(() => launcher.open(any()));
  });

  testWidgets('téléphone vide : traité comme absent', (tester) async {
    await tester.pumpWidget(_host(_store(phone: '  ')));

    expect(find.byKey(const Key('store-place-call')), findsNothing);
  });

  testWidgets('call_button_uses_dialer_and_route_uses_maps', (tester) async {
    await tester.pumpWidget(_host(_store(phone: '+33142000000')));

    await tester.tap(find.byKey(const Key('store-place-route')));
    await tester.pump();
    final uri =
        verify(() => launcher.open(captureAny())).captured.single as Uri;
    expect(uri.scheme, 'https');
    expect(uri.toString(), contains('48.8686'));
    expect(dialed, isEmpty);

    await tester.tap(find.byKey(const Key('store-place-call')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(dialed, ['tel:+33142000000']);
    verifyNoMoreInteractions(launcher);
  });

  for (final (name, locale, route, call) in [
    ('fr', const Locale('fr'), 'Itinéraire', 'Appeler'),
    ('en', const Locale('en'), 'Directions', 'Call'),
  ]) {
    testWidgets('$name : libellés des boutons entiers, jamais tronqués, '
        'à 360 dp et taille normale', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _host(_store(phone: '+33142000000'), locale: locale),
      );

      expect(tester.takeException(), isNull);
      for (final label in [route, call]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byWidgetPredicate(
              (w) => w is OutlinedButton,
              description: 'bouton',
            ),
            matching: find.text(label),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      }
    });
  }

  for (final (name, locale, route, call, open) in [
    ('fr', const Locale('fr'), 'Itinéraire', 'Appeler', 'Ouvert'),
    ('en', const Locale('en'), 'Directions', 'Call', 'Open'),
  ]) {
    testWidgets('$name : boutons sur une ligne à 360 dp, texte agrandi', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _host(
          _store(
            phone: '+33142000000',
            name: 'Grand magasin de la diaspora de Château-Rouge',
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
      for (final label in [route, call]) {
        final text = tester.widget<Text>(find.text(label));
        expect(text.maxLines, 1);
        expect(text.softWrap, isFalse);
        final box = tester.getSize(find.text(label));
        // Une seule ligne : hauteur d'une ligne de texte, pas de retour.
        expect(box.height, lessThan(32));
      }
      final routeButton = tester.getSize(
        find.byKey(const Key('store-place-route')),
      );
      expect(routeButton.height, greaterThanOrEqualTo(48));
      expect(find.textContaining(open), findsWidgets);
    });
  }
}
