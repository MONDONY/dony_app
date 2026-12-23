import 'package:dony/app/nav_bar_compact_cubit.dart';
import 'package:dony/app/widgets/dony_nav_capsule.dart';
import 'package:dony/app/widgets/dony_nav_item.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NavBarCompactCubit cubit;
  var bodyTaps = 0;
  var itemBuilds = 0;

  setUp(() {
    cubit = NavBarCompactCubit();
    bodyTaps = 0;
    itemBuilds = 0;
  });
  tearDown(() => cubit.close());

  final page = FixedScrollMetrics(
    minScrollExtent: 0,
    maxScrollExtent: 1000,
    pixels: 300,
    viewportDimension: 600,
    axisDirection: AxisDirection.down,
    devicePixelRatio: 1,
  );
  void compact() => cubit.scrolled(page, 40);

  const icons = ['house', 'layout-grid', 'scan-line', 'message-circle', 'user'];

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(411, 914),
    double safeBottom = 24,
    int index = 0,
    List<String> labels = const [
      'Rechercher',
      'Activités',
      'Suivi',
      'Messages',
      'Moi',
    ],
    double textScale = 1,
    bool disableAnimations = false,
    bool accessibleNavigation = false,
    ThemeData? theme,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: EdgeInsets.only(bottom: safeBottom),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
            accessibleNavigation: accessibleNavigation,
          ),
          child: child!,
        ),
        home: Scaffold(
          extendBody: true,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => bodyTaps++,
            child: const SizedBox.expand(),
          ),
          bottomNavigationBar: DonyNavCapsule(
            currentIndex: index,
            itemCount: 5,
            compact: cubit,
            itemsBuilder: (compactness) {
              itemBuilds++;
              return [
                for (var i = 0; i < 5; i++)
                  DonyNavItem(
                    iconAsset: icons[i],
                    label: labels[i],
                    index: i,
                    currentIndex: index,
                    onTap: () {},
                    badgeCount: i == 3 ? 120 : 0,
                    compactness: compactness,
                  ),
              ];
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect capsule(WidgetTester tester) =>
      tester.getRect(find.byKey(const Key('nav-capsule')));

  testWidgets('entière : détachée des bords et du bas', (tester) async {
    await pump(tester);
    final rect = capsule(tester);
    expect(rect.left, 16);
    expect(rect.right, 411 - 16);
    expect(rect.height, 48);
    expect(rect.bottom, 914 - 24);
  });

  testWidgets('se réduit puis revient, sans rebâtir les onglets ni bouger la '
      'page', (tester) async {
    await pump(tester);
    final slot = tester.getSize(find.byType(DonyNavCapsule));
    final builds = itemBuilds;

    compact();
    await tester.pumpAndSettle();
    expect(capsule(tester).size, const Size(268, 38));
    expect(capsule(tester).bottom, 914 - 24, reason: 'posée au même niveau');
    expect(capsule(tester).center.dx, closeTo(411 / 2, 0.5));
    expect(find.text('Messages').hitTestable(), findsNothing);
    expect(tester.getSize(find.byType(DonyNavCapsule)), slot);

    cubit.expand();
    await tester.pumpAndSettle();
    expect(capsule(tester).height, 48);
    expect(find.text('Messages').hitTestable(), findsOneWidget);
    // Un flux Firestore serait rouvert à chaque reconstruction.
    expect(itemBuilds, builds);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chaque icône réduite garde une zone de toucher de 44 dp', (
    tester,
  ) async {
    await pump(tester);
    compact();
    await tester.pumpAndSettle();
    for (final item in find.byType(DonyNavItem).evaluate()) {
      expect(item.size!.width, greaterThanOrEqualTo(44));
      expect(item.size!.height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('les icônes restent centrées dans la capsule réduite', (
    tester,
  ) async {
    await pump(tester);
    compact();
    await tester.pumpAndSettle();
    for (final icon in find.byType(DonyIcon).evaluate()) {
      final box = icon.renderObject! as RenderBox;
      final center = box.localToGlobal(box.size.center(Offset.zero));
      expect(center.dy, closeTo(capsule(tester).center.dy, 1));
    }
  });

  testWidgets('la pastille suit l onglet choisi', (tester) async {
    for (final index in [0, 2, 4]) {
      await pump(tester, index: index);
      final pill = tester.getRect(find.byKey(const Key('nav-active-pill')));
      final item = tester.getRect(find.byType(DonyNavItem).at(index));
      expect(pill.center.dx, closeTo(item.center.dx, 0.5), reason: '$index');
    }
  });

  testWidgets('à côté de la capsule, la page reste touchable', (tester) async {
    await pump(tester);
    await tester.tapAt(Offset(6, capsule(tester).center.dy));
    expect(bodyTaps, 1);
    await tester.tapAt(capsule(tester).center);
    expect(bodyTaps, 1);
  });

  testWidgets('boutons Android : la capsule passe au-dessus, fond uni', (
    tester,
  ) async {
    await pump(tester, safeBottom: 48);
    expect(capsule(tester).bottom, 914 - 48 - 12);
    final backdrop = find.byKey(const Key('nav-system-buttons-backdrop'));
    expect(tester.getSize(backdrop), const Size(411, 48));

    await pump(tester);
    expect(backdrop, findsNothing);
  });

  testWidgets('sans marge système, garde un écart avec le bord', (
    tester,
  ) async {
    await pump(tester, safeBottom: 0);
    expect(capsule(tester).bottom, 914 - 16);
  });

  testWidgets('lecteur d écran : jamais réduite', (tester) async {
    await pump(tester, accessibleNavigation: true);
    compact();
    await tester.pumpAndSettle();
    expect(capsule(tester).height, 48);
  });

  testWidgets('animations coupées : réduite d un coup', (tester) async {
    await pump(tester, disableAnimations: true);
    compact();
    await tester.pump();
    await tester.pump();
    expect(capsule(tester).height, 38);
  });

  testWidgets('écran large : largeur limitée et centrée', (tester) async {
    await pump(tester, size: const Size(1000, 700));
    expect(capsule(tester).width, DonyNavMetrics.maxWidth);
    expect(capsule(tester).center.dx, 500);
  });

  for (final theme in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('360 dp, thème ${theme.$1}, gros texte : rien ne déborde', (
      tester,
    ) async {
      for (final labels in const [
        ['Rechercher', 'Activités', 'Suivi', 'Messages', 'Moi'],
        ['Home', 'Activity', 'Tracking', 'Messages', 'Profile'],
      ]) {
        await pump(
          tester,
          size: const Size(360, 800),
          labels: labels,
          textScale: 2,
          theme: theme.$2,
        );
        expect(tester.takeException(), isNull);
        compact();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        cubit.expand();
      }
    });
  }
}
