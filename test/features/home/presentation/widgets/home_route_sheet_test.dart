import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/presentation/widgets/home_route_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/app_fonts.dart';

const _abidjan = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  source: HomeRouteSource.recent,
);
const _dakar = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  source: HomeRouteSource.request,
);
const _bamako = HomeRoute(
  departureCity: 'Lyon',
  arrivalCity: 'Bamako',
  source: HomeRouteSource.alert,
);
final _trip = HomeRoute(
  departureCity: 'Marseille',
  arrivalCity: 'Douala',
  source: HomeRouteSource.trip,
  departureDate: DateTime(2027, 1, 2),
);

Finder _row(HomeRoute route) => find.byKey(
  Key('home-route-pick-${route.departureCity}-${route.arrivalCity}'),
);

const _other = Key('home-route-other');

void main() {
  late List<HomeRoutePick?> results;
  late List<String?> sheetNames;

  setUp(() {
    results = [];
    sheetNames = [];
  });

  Future<void> open(
    WidgetTester tester, {
    required Future<List<HomeRoute>> routes,
    HomeRoute current = _abidjan,
    Locale locale = AppL10n.fr,
    ThemeData? theme,
    double textScale = 1,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await showHomeRouteSheet(
                  context,
                  routes: routes,
                  current: current,
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ],
      observers: [_Names(sheetNames)],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme ?? AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  bool selected(WidgetTester tester, HomeRoute route) => tester
      .getSemantics(_row(route))
      .flagsCollection
      .isSelected
      .toBoolOrNull()!;

  testWidgets('titre, origines et route actuelle marquée', (tester) async {
    await open(
      tester,
      routes: Future.value([_abidjan, _dakar, _bamako, _trip]),
    );
    final l = AppL10n.current;
    expect(find.text(l.homeRouteSheetTitle), findsOneWidget);
    expect(find.text(l.homeRouteSheetSubtitle), findsOneWidget);
    expect(find.text('Paris\u00A0→ Abidjan'), findsOneWidget);
    expect(find.text(l.homeRouteOriginRecent), findsOneWidget);
    expect(find.text(l.homeRouteOriginRequest), findsOneWidget);
    expect(find.text(l.homeRouteOriginAlert), findsOneWidget);
    expect(find.text('Votre départ du sam. 2 janv.'), findsOneWidget);
    expect(selected(tester, _abidjan), isTrue);
    expect(selected(tester, _dakar), isFalse);
    expect(sheetNames, contains('/sheet/home/route'));
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets('une seule ligne bouton par route, d\'au moins 44 px', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester, routes: Future.value([_dakar]));
    expect(
      tester.getSemantics(_row(_dakar)),
      matchesSemantics(
        label:
            '${AppL10n.current.tripPosterCaptionCorridor('Paris', 'Dakar')}\n'
            '${AppL10n.current.homeRouteOriginRequest}',
        isButton: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    for (final finder in [_row(_abidjan), _row(_dakar), find.byKey(_other)]) {
      expect(tester.getSize(finder).height, greaterThanOrEqualTo(44));
    }
    handle.dispose();
  });

  testWidgets('toucher une autre route rend HomeRoutePicked', (tester) async {
    await open(tester, routes: Future.value([_abidjan, _dakar]));
    await tester.tap(_row(_dakar));
    await tester.pumpAndSettle();
    expect((results.single! as HomeRoutePicked).route, _dakar);
    expect(find.byKey(_other), findsNothing);
  });

  testWidgets('toucher la route déjà choisie ferme et rend null', (
    tester,
  ) async {
    await open(tester, routes: Future.value([_abidjan, _dakar]));
    await tester.tap(_row(_abidjan));
    await tester.pumpAndSettle();
    expect(results, [null]);
    expect(find.byKey(_other), findsNothing);
  });

  testWidgets('« Autre trajet » rend HomeRouteOther', (tester) async {
    await open(tester, routes: Future.value([_dakar]));
    await tester.tap(find.byKey(_other));
    await tester.pumpAndSettle();
    expect(results.single, isA<HomeRouteOther>());
  });

  testWidgets('route actuelle absente de la liste : présente et marquée', (
    tester,
  ) async {
    await open(tester, routes: Future.value([_dakar, _bamako]));
    expect(selected(tester, _abidjan), isTrue);
    expect(
      tester.getTopLeft(_row(_abidjan)).dy,
      lessThan(tester.getTopLeft(_row(_dakar)).dy),
    );
  });

  testWidgets('pas de doublon, casse et espaces ignorés', (tester) async {
    const same = HomeRoute(
      departureCity: ' paris ',
      arrivalCity: 'ABIDJAN',
      source: HomeRouteSource.alert,
    );
    await open(tester, routes: Future.value([same, _dakar, _dakar]));
    expect(_row(same), findsNothing);
    expect(_row(_abidjan), findsOneWidget);
    expect(_row(_dakar), findsOneWidget);
  });

  testWidgets('pendant la lecture : route actuelle et « Autre trajet »', (
    tester,
  ) async {
    final completer = Completer<List<HomeRoute>>();
    await open(tester, routes: completer.future);
    expect(selected(tester, _abidjan), isTrue);
    expect(find.byKey(_other), findsOneWidget);
    completer.complete([_dakar]);
    await tester.pumpAndSettle();
    expect(_row(_dakar), findsOneWidget);
  });

  testWidgets('« Autre trajet » utilisable pendant la lecture', (tester) async {
    await open(tester, routes: Completer<List<HomeRoute>>().future);
    await tester.tap(find.byKey(_other));
    await tester.pumpAndSettle();
    expect(results.single, isA<HomeRouteOther>());
  });

  testWidgets('lecture en erreur : les deux restent, sans message', (
    tester,
  ) async {
    final completer = Completer<List<HomeRoute>>();
    await open(tester, routes: completer.future);
    completer.completeError(Exception('réseau'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_row(_abidjan), findsOneWidget);
    expect(find.byKey(_other), findsOneWidget);
    expect(find.textContaining('réseau'), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp, texte à 130 %, sombre, ${locale.languageCode}', (
      tester,
    ) async {
      await loadAppFonts();
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const long = HomeRoute(
        departureCity: 'Boulogne-Billancourt',
        arrivalCity: 'San-Pédro de Côte d\'Ivoire',
        source: HomeRouteSource.recent,
      );
      await open(
        tester,
        routes: Future.value([long, _dakar, _bamako, _trip]),
        locale: locale,
        theme: AppTheme.dark(),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(_row(long), findsOneWidget);
    });
  }
}

class _Names extends NavigatorObserver {
  _Names(this.names);

  final List<String?> names;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    names.add(route.settings.name);
  }
}
