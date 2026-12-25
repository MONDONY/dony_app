import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/l10n_test_helpers.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

/// GoRouter wrapper — widget sits on a child route so context.canPop() == true.
Widget wrapWithRouter(Widget Function(BuildContext ctx) builder) {
  final router = GoRouter(
    initialLocation: '/child',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, _) => const Scaffold(body: Text('Root')),
        routes: [
          GoRoute(
            path: 'child',
            builder: (ctx, _) => Scaffold(
              appBar: builder(ctx) as PreferredSizeWidget?,
              body: const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
}

Widget wrapAppBar(DonyAppBar appBar) => wrapWithRouter((_) => appBar);

Widget wrapSliver({bool showBack = true}) {
  final router = GoRouter(
    initialLocation: '/child',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, _) => const Scaffold(body: Text('Root')),
        routes: [
          GoRoute(
            path: 'child',
            builder: (ctx, _) => Scaffold(
              body: CustomScrollView(
                slivers: [
                  DonySliverAppBar(
                    title: 'Sliver Title',
                    showBackButton: showBack,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
}

// ─── Matcher helper ────────────────────────────────────────────────────────────

Iterable<Container> styledContainers(WidgetTester tester) =>
    tester.widgetList<Container>(find.byType(Container)).where((c) {
      final decoration = c.decoration;
      final cs = AppTheme.light().colorScheme;
      return decoration is BoxDecoration &&
          decoration.shape == BoxShape.circle &&
          decoration.color == cs.surfaceContainerHighest &&
          c.constraints == BoxConstraints.tight(const Size.square(44));
    });

// ─────────────────────────────────────────────────────────────────────────────
//  DonyAppBar
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  group('DonyAppBar', () {
    // ── Bouton retour rond ────────────────────────────────────────────────────

    testWidgets('bouton retour rond de 44, fond neutre', (tester) async {
      await tester.pumpWidget(wrapAppBar(const DonyAppBar(title: 'Test')));
      await tester.pump();

      expect(styledContainers(tester), isNotEmpty);
    });

    testWidgets('titre aligné à gauche par défaut, centré sur demande', (
      tester,
    ) async {
      await tester.pumpWidget(wrapAppBar(const DonyAppBar(title: 'Test')));
      await tester.pump();
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isFalse);

      await tester.pumpWidget(
        wrapAppBar(const DonyAppBar(title: 'Centré', centerTitle: true)),
      );
      await tester.pump();
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isTrue);
    });

    testWidgets('sous-titre : sous le titre, dans la même hauteur, même en '
        'grand texte', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        wrapAppBar(
          const DonyAppBar(title: 'Réserver Moussa', subtitle: 'Paris'),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AppBar)).height, 56);
      expect(
        tester.getTopLeft(find.text('Paris')).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.text('Réserver Moussa')).dy,
        ),
      );
    });

    // ── Default icon: chevron_left_rounded ────────────────────────────────────

    testWidgets('uses Icons.chevron_left_rounded by default', (tester) async {
      await tester.pumpWidget(wrapAppBar(const DonyAppBar(title: 'Test')));
      await tester.pump();

      final chevrons = tester
          .widgetList<Icon>(find.byType(Icon))
          .where((i) => i.icon == Icons.chevron_left_rounded);
      expect(
        chevrons,
        isNotEmpty,
        reason: 'chevron_left_rounded icon not found in DonyAppBar',
      );
    });

    // ── leadingIcon: Icons.close_rounded ─────────────────────────────────────

    testWidgets('uses Icons.close_rounded when leadingIcon is close_rounded', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapAppBar(
          const DonyAppBar(title: 'Modal', leadingIcon: Icons.close_rounded),
        ),
      );
      await tester.pump();

      final closeIcons = tester
          .widgetList<Icon>(find.byType(Icon))
          .where((i) => i.icon == Icons.close_rounded);
      expect(
        closeIcons,
        isNotEmpty,
        reason: 'close_rounded icon not found in DonyAppBar leading',
      );

      // Styled container still present
      expect(
        styledContainers(tester),
        isNotEmpty,
        reason: 'Styled container must be present for close icon too',
      );
    });

    // ── showBackButton: false ─────────────────────────────────────────────────

    testWidgets('renders no chevron when showBackButton: false', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapAppBar(const DonyAppBar(title: 'NoBack', showBackButton: false)),
      );
      await tester.pump();

      expect(
        tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.icon == Icons.chevron_left_rounded),
        isEmpty,
      );
    });

    // ── Tooltip logic ─────────────────────────────────────────────────────────

    testWidgets("tooltip is 'Retour' by default", (tester) async {
      await tester.pumpWidget(wrapAppBar(const DonyAppBar(title: 'Test')));
      await tester.pump();

      final iconButton = tester.widget<IconButton>(
        find.byType(IconButton).first,
      );
      expect(iconButton.tooltip, 'Retour');
    });

    testWidgets("tooltip is 'Fermer' when leadingIcon is provided", (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapAppBar(
          const DonyAppBar(title: 'Modal', leadingIcon: Icons.close_rounded),
        ),
      );
      await tester.pump();

      final iconButton = tester.widget<IconButton>(
        find.byType(IconButton).first,
      );
      expect(iconButton.tooltip, 'Fermer');
    });

    // ── Title rendered ────────────────────────────────────────────────────────

    testWidgets('renders the title text', (tester) async {
      await tester.pumpWidget(
        wrapAppBar(const DonyAppBar(title: 'Mon titre', showBackButton: false)),
      );
      await tester.pump();

      expect(find.text('Mon titre'), findsOneWidget);
    });

    // ── Tooltip in English ──────────────────────────────────────────────────

    testWidgets("tooltip is 'Back' in English", (tester) async {
      useEnglish();
      await tester.pumpWidget(wrapAppBar(const DonyAppBar(title: 'Test')));
      await tester.pump();

      final iconButton = tester.widget<IconButton>(
        find.byType(IconButton).first,
      );
      expect(iconButton.tooltip, 'Back');
    });

    testWidgets("tooltip is 'Close' in English when leadingIcon is provided", (
      tester,
    ) async {
      useEnglish();
      await tester.pumpWidget(
        wrapAppBar(
          const DonyAppBar(title: 'Modal', leadingIcon: Icons.close_rounded),
        ),
      );
      await tester.pump();

      final iconButton = tester.widget<IconButton>(
        find.byType(IconButton).first,
      );
      expect(iconButton.tooltip, 'Close');
    });
  });

  // ─────────────────────────────────────────────────────────────────────────────
  //  DonySliverAppBar
  // ─────────────────────────────────────────────────────────────────────────────

  group('DonySliverAppBar', () {
    testWidgets('bouton retour rond de 44, fond neutre', (tester) async {
      await tester.pumpWidget(wrapSliver());
      await tester.pump();

      expect(styledContainers(tester), isNotEmpty);
    });

    testWidgets('uses chevron_left_rounded icon', (tester) async {
      await tester.pumpWidget(wrapSliver());
      await tester.pump();

      final chevrons = tester
          .widgetList<Icon>(find.byType(Icon))
          .where((i) => i.icon == Icons.chevron_left_rounded);
      expect(chevrons, isNotEmpty);
    });

    testWidgets('renders no leading when showBackButton: false', (
      tester,
    ) async {
      await tester.pumpWidget(wrapSliver(showBack: false));
      await tester.pump();

      expect(
        tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.icon == Icons.chevron_left_rounded),
        isEmpty,
      );
    });

    testWidgets("tooltip is 'Back' in English", (tester) async {
      useEnglish();
      await tester.pumpWidget(wrapSliver());
      await tester.pump();

      final iconButton = tester.widget<IconButton>(
        find.byType(IconButton).first,
      );
      expect(iconButton.tooltip, 'Back');
    });
  });
}
