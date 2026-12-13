import 'package:dony/app/router.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/core/services/replay_privacy.dart';
import 'package:dony/features/shopping/bloc/shopping_reception_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/shopping_fiche_test_helpers.dart';

class _MockRepository extends Mock implements ShoppingRepository {}

class _MockMedia extends Mock implements DonyMediaService {}

/// Réception d'un achat en ligne par le voyageur : route de premier niveau,
/// hors shell, déclarée avant la fiche `/bids/:bidId` qui ne doit pas la
/// masquer, et hors du replay comme toute fiche de colis.
void main() {
  // PosthogObserver (observers du routeur) lit WidgetsBinding.instance.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chemin et motif de la route', () {
    expect(kShoppingReceptionRoute, '/bids/:bidId/shopping/reception');
    expect(shoppingReceptionPath('b-1'), '/bids/b-1/shopping/reception');
    expect(buildShoppingReceptionRoute().path, kShoppingReceptionRoute);
  });

  test('/bids/{id}/shopping/reception est résolue par sa propre route', () {
    final match = appRouter.configuration.findMatch(
      Uri.parse(shoppingReceptionPath('bid-9')),
    );
    expect(match.isNotEmpty, isTrue);
    expect((match.matches.last.route as GoRoute).path, kShoppingReceptionRoute);
    expect(match.pathParameters['bidId'], 'bid-9');
  });

  test('déclarée avant /bids/:bidId', () {
    final paths = [
      for (final r in appRouter.configuration.routes.whereType<GoRoute>())
        r.path,
    ];
    final reception = paths.indexOf(kShoppingReceptionRoute);
    final detail = paths.indexOf('/bids/:bidId');
    expect(reception, isNonNegative);
    expect(detail, isNonNegative);
    expect(reception, lessThan(detail));
  });

  test('la fiche /bids/{id} reste résolue par sa route', () {
    final match = appRouter.configuration.findMatch(Uri.parse('/bids/bid-9'));
    expect((match.matches.last.route as GoRoute).path, '/bids/:bidId');
  });

  test('masquée dans le replay', () {
    expect(isReplaySensitivePath(shoppingReceptionPath('bid-9')), isTrue);
  });

  group('ouverture', () {
    setUp(() async {
      await getIt.reset();
      getIt.registerFactory<ShoppingReceptionCubit>(
        () => ShoppingReceptionCubit(_MockRepository(), _MockMedia()),
      );
    });

    tearDown(() => getIt.reset());

    Future<GoRouter> pump(WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/host',
        routes: [
          GoRoute(
            path: '/host',
            builder: (_, _) => const Scaffold(body: Text('host')),
          ),
          buildShoppingReceptionRoute(),
          GoRoute(
            path: '/bids/:bidId',
            builder: (_, state) =>
                Scaffold(body: Text('fiche ${state.pathParameters['bidId']}')),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      return router;
    }

    testWidgets('sans fiche en extra (lien, restauration) : la fiche '
        's\'ouvre à la place', (tester) async {
      final router = await pump(tester);
      router.go(shoppingReceptionPath('bid-9'));
      await tester.pumpAndSettle();

      expect(find.text('fiche bid-9'), findsOneWidget);
      expect(find.byType(ShoppingReceptionScreen), findsNothing);
    });

    testWidgets('avec la fiche en extra : l\'écran de réception', (
      tester,
    ) async {
      final router = await pump(tester);
      router.go(shoppingReceptionPath('bid-shop-1'), extra: shoppingTestBid());
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingReceptionScreen), findsOneWidget);
    });
  });
}
